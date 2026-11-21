import hashlib
from collections.abc import Callable
from pathlib import Path

import httpx
import pytest

from smartfinance_ai.retrieval import ModelFileError, ModelSpec, download_model, missing_files
from smartfinance_ai.retrieval.model import MULTILINGUAL_E5_SMALL, ModelFile

ONNX = b"onnx-bytes" * 100
TOKENIZER = b'{"tokenizer": true}'


def _file(path: str, data: bytes) -> ModelFile:
    return ModelFile(path, hashlib.sha256(data).hexdigest(), len(data))


SPEC = ModelSpec(
    repo="org/model",
    revision="abc1234def",
    onnx=_file("onnx/model.onnx", ONNX),
    tokenizer=_file("onnx/tokenizer.json", TOKENIZER),
    dim=4,
)
SERVED = {"model.onnx": ONNX, "tokenizer.json": TOKENIZER}


def _client(
    handler: Callable[[httpx.Request], httpx.Response],
) -> tuple[httpx.Client, list[httpx.Request]]:
    seen: list[httpx.Request] = []

    def record(request: httpx.Request) -> httpx.Response:
        seen.append(request)
        return handler(request)

    return httpx.Client(base_url="https://hub.test", transport=httpx.MockTransport(record)), seen


def _serve(request: httpx.Request) -> httpx.Response:
    data = SERVED[request.url.path.rsplit("/", 1)[-1]]
    if "range" in request.headers:
        start = int(request.headers["range"].removeprefix("bytes=").rstrip("-"))
        return httpx.Response(206, content=data[start:])
    return httpx.Response(200, content=data)


def test_model_id_pins_the_revision() -> None:
    assert SPEC.model_id == "org/model@abc1234"
    assert MULTILINGUAL_E5_SMALL.model_id == "intfloat/multilingual-e5-small@614241f"


def test_downloads_verifies_and_places_files(tmp_path: Path) -> None:
    client, seen = _client(_serve)

    fetched = download_model(SPEC, tmp_path, client)

    assert fetched == ["model.onnx", "tokenizer.json"]
    assert seen[0].url.path == "/org/model/resolve/abc1234def/onnx/model.onnx"
    assert (tmp_path / "model.onnx").read_bytes() == ONNX
    assert missing_files(SPEC, tmp_path) == []
    assert not list(tmp_path.glob("*.part"))


def test_skips_files_already_present_and_valid(tmp_path: Path) -> None:
    download_model(SPEC, tmp_path, _client(_serve)[0])
    client, seen = _client(_serve)

    assert download_model(SPEC, tmp_path, client) == []
    assert seen == []


def test_resumes_a_partial_download(tmp_path: Path) -> None:
    (tmp_path / "model.onnx.part").write_bytes(ONNX[:300])
    client, seen = _client(_serve)

    download_model(SPEC, tmp_path, client)

    assert seen[0].headers["range"] == "bytes=300-"
    assert (tmp_path / "model.onnx").read_bytes() == ONNX


def test_restarts_when_the_server_ignores_the_range(tmp_path: Path) -> None:
    (tmp_path / "model.onnx.part").write_bytes(b"stale")
    client, _ = _client(lambda r: httpx.Response(200, content=SERVED[r.url.path.split("/")[-1]]))

    download_model(SPEC, tmp_path, client)

    assert (tmp_path / "model.onnx").read_bytes() == ONNX


def test_discards_an_oversized_partial_file(tmp_path: Path) -> None:
    (tmp_path / "tokenizer.json.part").write_bytes(b"x" * (len(TOKENIZER) + 1))

    download_model(SPEC, tmp_path, _client(_serve)[0])

    assert (tmp_path / "tokenizer.json").read_bytes() == TOKENIZER


def test_rejects_a_file_whose_hash_does_not_match(tmp_path: Path) -> None:
    client, _ = _client(lambda _: httpx.Response(200, content=b"tampered"))

    with pytest.raises(ModelFileError, match="sha256"):
        download_model(SPEC, tmp_path, client)

    assert list(tmp_path.iterdir()) == []


def test_missing_files_checks_presence_and_size(tmp_path: Path) -> None:
    (tmp_path / "model.onnx").write_bytes(ONNX[:-1])

    assert missing_files(SPEC, tmp_path) == ["model.onnx", "tokenizer.json"]
