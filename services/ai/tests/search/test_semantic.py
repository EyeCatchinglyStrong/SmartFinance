import json
from pathlib import Path

import grpc
import pytest

from smartfinance.ai.v1 import knowledge_pb2, knowledge_pb2_grpc
from smartfinance_ai.config import Settings
from smartfinance_ai.evals.search import SearchCase, evaluate_search, load_search_cases
from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.knowledge.taxonomy import TaxonomyError
from smartfinance_ai.privacy import PersonalDataError
from smartfinance_ai.retrieval import InMemoryVectorIndex, index_pairs
from smartfinance_ai.search import SemanticSearch, keyword_categories, search_terms
from smartfinance_ai.server.app import build_components, build_server
from tests.retrieval.fakes import TrigramEmbedder

TAXONOMY = load_taxonomy(1)


def _search(min_score: float = -1.0, max_gap: float = 2.0) -> SemanticSearch:
    embedder = TrigramEmbedder()
    merchants = InMemoryVectorIndex(embedder.dim)
    index_pairs(
        merchants, embedder, [("کافه لمیز", "food.cafe"), ("پمپ بنزین آزادی", "transport.fuel")]
    )
    return SemanticSearch(
        embedder,
        TAXONOMY,
        merchants,
        min_score=min_score,
        max_gap=max_gap,
        merchant_min_similarity=0.3,
    )


class TestTerms:
    def test_cover_every_leaf_except_generic_ones_and_exclude_the_fallback(self) -> None:
        categories = {category_id for _, category_id in search_terms(TAXONOMY)}

        assert {c.id for c in TAXONOMY.leaves()} <= categories
        assert "other" not in categories

    def test_terms_for_another_taxonomy_fail_at_load(self) -> None:
        class OtherVersion:
            version = 99

        with pytest.raises(TaxonomyError):
            search_terms(OtherVersion())  # type: ignore[arg-type]


class TestSearch:
    def test_finds_categories_and_merchants(self) -> None:
        result = _search().search("کافه لمیز", limit=3)

        assert result.categories[0].category_id == "food.cafe"
        assert result.merchants[0].text == "کافه لمیز"
        assert result.model_id == "fake/trigram@0"

    def test_scores_are_ranked_and_limited(self) -> None:
        result = _search().search("کافه", limit=2)

        scores = [c.score for c in result.categories]
        assert scores == sorted(scores, reverse=True)
        assert len(scores) <= 2

    def test_nothing_close_means_nothing_found(self) -> None:
        result = _search(min_score=1.5).search("xyzzy plugh")

        assert result.categories == ()
        assert result.merchants == ()

    def test_a_gap_below_the_best_category_drops_the_rest(self) -> None:
        wide = _search().search("کافه", limit=5)
        narrow = _search(max_gap=0.0).search("کافه", limit=5)

        assert len(wide.categories) == 5
        assert [c.category_id for c in narrow.categories] == [wide.categories[0].category_id]

    def test_labels_are_not_returned_as_merchants(self) -> None:
        search = _search()

        result = search.search("بنزین")

        assert all(m.text != "بنزین" for m in result.merchants)

    def test_a_query_with_personal_data_is_refused_before_the_model(self) -> None:
        embedder = TrigramEmbedder()
        search = SemanticSearch(embedder, TAXONOMY, InMemoryVectorIndex(embedder.dim))
        calls = len(embedder.calls)

        with pytest.raises(PersonalDataError, match="card_number, phone"):
            search.search("پرداخت به کارت 6037 9912 3456 7893 و 09121234567")

        assert len(embedder.calls) == calls

    @pytest.mark.parametrize("query", ["", "   ", "[redacted]", "45128899"])
    def test_query_with_nothing_left_is_empty_not_an_error(self, query: str) -> None:
        assert _search().search(query).categories == ()

    def test_long_query_is_cut(self) -> None:
        embedder = TrigramEmbedder()
        search = SemanticSearch(embedder, TAXONOMY, InMemoryVectorIndex(embedder.dim))

        search.search("ا" * 100_000)

        assert len(embedder.calls[-1][0]) <= 200


def test_keyword_baseline_only_matches_shared_words() -> None:
    pairs = [("قهوه", "food.cafe"), ("بنزین", "transport.fuel")]

    assert keyword_categories("پول قهوه", pairs) == {"food.cafe": 1}
    assert keyword_categories("کافی شاپ", pairs) == {}


class TestEval:
    def test_scores_semantic_keyword_and_out_of_scope(self) -> None:
        cases = [
            SearchCase("1", "قهوه", "food.cafe", "paraphrase"),
            SearchCase("2", "xyzzy", "food.cafe"),
            SearchCase("3", "plugh", None, "out_of_scope"),
        ]

        report = evaluate_search(_search(min_score=0.05, max_gap=0.0), cases, TAXONOMY)

        assert report.n == 3
        assert report.keyword_hit_at_3 == 0.5
        assert report.semantic_hit_at_1 == report.semantic_hit_at_3 == 0.5
        assert report.paraphrase_semantic_hit_at_3 == 1.0
        assert report.keyword_out_of_scope_false_positives == 0.0
        assert report.misses == ("2",)
        assert "keyword" in report.to_markdown()

    def test_bundled_dataset_is_valid(self, tmp_path: Path) -> None:
        cases = load_search_cases(Path("evals/datasets/search_v1.jsonl"), TAXONOMY)

        assert len(cases) >= 30
        assert {c.split for c in cases} == {"tune", "holdout"}
        assert any(c.expected is None for c in cases)
        bad = tmp_path / "bad.jsonl"
        bad.write_text(json.dumps({"id": "1", "query": "x", "expected": "nope"}), encoding="utf-8")
        with pytest.raises(ValueError, match="nope"):
            load_search_cases(bad, TAXONOMY)


class TestGrpc:
    async def test_semantic_search_rpc(self) -> None:
        components = build_components(Settings(_env_file=None), embedder=TrigramEmbedder())
        server, _ = build_server(components)
        port = server.add_insecure_port("127.0.0.1:0")
        await server.start()
        try:
            async with grpc.aio.insecure_channel(f"127.0.0.1:{port}") as channel:
                stub = knowledge_pb2_grpc.KnowledgeServiceStub(channel)
                response = await stub.SemanticSearch(
                    knowledge_pb2.SemanticSearchRequest(
                        query="داروخانه", limit=3, taxonomy_version=1
                    )
                )
                with pytest.raises(grpc.aio.AioRpcError) as stale:
                    await stub.SemanticSearch(
                        knowledge_pb2.SemanticSearchRequest(query="x", taxonomy_version=99)
                    )
                with pytest.raises(grpc.aio.AioRpcError) as empty:
                    await stub.SemanticSearch(knowledge_pb2.SemanticSearchRequest(query=" "))
                with pytest.raises(grpc.aio.AioRpcError) as personal:
                    await stub.SemanticSearch(
                        knowledge_pb2.SemanticSearchRequest(query="کارت 6037 9912 3456 7893")
                    )
        finally:
            await server.stop(0)

        assert response.categories[0].category_id == "health.pharmacy"
        assert response.model_id == "fake/trigram@0"
        assert stale.value.code() == grpc.StatusCode.FAILED_PRECONDITION
        assert empty.value.code() == grpc.StatusCode.INVALID_ARGUMENT
        assert personal.value.code() == grpc.StatusCode.INVALID_ARGUMENT
        assert personal.value.details() == "the text holds personal data: card_number"
