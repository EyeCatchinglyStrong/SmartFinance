import hashlib
import json
import re
from pathlib import Path
import pytest
import yaml

SQL_UP_PATH = Path("services/core/migrations/000006_seed_taxonomy_v1.up.sql")
MOBILE_JSON_PATH = Path("apps/mobile/assets/catalog/taxonomy.v1.json")
AI_KNOWLEDGE_JSON_PATH = Path("services/ai/src/smartfinance_ai/knowledge/data/taxonomy_v1.json")
AI_CATALOG_JSON_PATH = Path("services/ai/src/smartfinance_ai/catalog/taxonomy_v1.json")
SYNONYMS_YAML_PATH = Path("catalog/taxonomy/synonyms.fa.yaml")
MOBILE_SYNONYMS_PATH = Path("apps/mobile/assets/catalog/category_synonyms.fa.json")
AI_SYNONYMS_PATH = Path("services/ai/src/smartfinance_ai/catalog/synonyms_v1.json")
AI_MERCHANTS_PATH = Path("services/ai/src/smartfinance_ai/knowledge/data/merchant_seed_v1.json")
MOBILE_MERCHANTS_PATH = Path("apps/mobile/assets/catalog/merchant_seed_v1.json")


def extract_canonical_sql(path: Path) -> list[dict[str, str]]:
    content = path.read_text(encoding="utf-8")
    # Matches SQL rows: ('id', parent, version, 'label_fa', 'label_en', desc, 'icon', 'color', 'kind', sort_order, is_active)
    row_pattern = re.compile(
        r"\(\s*'([a-z]+(?:\.[a-z_]+)?)'\s*,\s*(?:NULL|'[a-z]+')\s*,\s*\d+\s*,\s*'([^']+)'\s*,\s*'([^']+)'\s*,\s*(?:NULL|'[^']*')\s*,\s*'[^']+'\s*,\s*'[^']+'\s*,\s*'([a-z]+)'\s*,\s*\d+\s*,\s*\d+\s*\)"
    )
    matches = row_pattern.findall(content)
    categories = [
        {"id": m[0], "kind": m[3], "label_en": m[2], "label_fa": m[1]}
        for m in matches
    ]
    categories.sort(key=lambda c: c["id"])
    return categories


def extract_canonical_mobile(path: Path) -> list[dict[str, str]]:
    data = json.loads(path.read_text(encoding="utf-8"))
    categories = [
        {"id": c["id"], "kind": c["kind"], "label_en": c["label_en"], "label_fa": c["label_fa"]}
        for c in data["categories"]
    ]
    categories.sort(key=lambda c: c["id"])
    return categories


def extract_canonical_ai(path: Path) -> list[dict[str, str]]:
    data = json.loads(path.read_text(encoding="utf-8"))
    categories = [
        {"id": c["id"], "kind": c["kind"], "label_en": c["label_en"], "label_fa": c["label_fa"]}
        for c in data["categories"]
    ]
    categories.sort(key=lambda c: c["id"])
    return categories


def compute_canonical_hash(categories: list[dict[str, str]]) -> str:
    canonical_json = json.dumps(categories, sort_keys=True, ensure_ascii=False)
    return hashlib.sha256(canonical_json.encode("utf-8")).hexdigest()


def test_generated_taxonomy_parity():
    assert SQL_UP_PATH.exists(), f"Missing SQL migration: {SQL_UP_PATH}"
    assert MOBILE_JSON_PATH.exists(), f"Missing mobile JSON: {MOBILE_JSON_PATH}"
    assert AI_KNOWLEDGE_JSON_PATH.exists(), f"Missing AI knowledge JSON: {AI_KNOWLEDGE_JSON_PATH}"
    assert AI_CATALOG_JSON_PATH.exists(), f"Missing AI catalog JSON: {AI_CATALOG_JSON_PATH}"

    sql_cats = extract_canonical_sql(SQL_UP_PATH)
    mob_cats = extract_canonical_mobile(MOBILE_JSON_PATH)
    ai_cats = extract_canonical_ai(AI_KNOWLEDGE_JSON_PATH)
    ai_cat_cats = extract_canonical_ai(AI_CATALOG_JSON_PATH)

    # All outputs must contain exactly 62 categories (15 roots + 47 leaves)
    assert len(sql_cats) == 62, f"Expected 62 categories in SQL seed, found {len(sql_cats)}"
    assert len(mob_cats) == 62, f"Expected 62 categories in mobile JSON, found {len(mob_cats)}"
    assert len(ai_cats) == 62, f"Expected 62 categories in AI knowledge JSON, found {len(ai_cats)}"
    assert len(ai_cat_cats) == 62, f"Expected 62 categories in AI catalog JSON, found {len(ai_cat_cats)}"

    # Exact equality of extracted categories
    assert sql_cats == mob_cats, "Mismatch between SQL seed and mobile categories"
    assert mob_cats == ai_cats, "Mismatch between mobile and AI knowledge categories"
    assert ai_cats == ai_cat_cats, "Mismatch between AI knowledge and AI catalog categories"

    # Canonical SHA-256 hash parity
    hash_sql = compute_canonical_hash(sql_cats)
    hash_mob = compute_canonical_hash(mob_cats)
    hash_ai = compute_canonical_hash(ai_cats)
    hash_ai_cat = compute_canonical_hash(ai_cat_cats)

    assert hash_sql == hash_mob == hash_ai == hash_ai_cat


def test_generated_synonyms_parity():
    source = yaml.safe_load(SYNONYMS_YAML_PATH.read_text(encoding="utf-8"))
    for path in (MOBILE_SYNONYMS_PATH, AI_SYNONYMS_PATH):
        generated = json.loads(path.read_text(encoding="utf-8"))
        assert generated == {
            "synonyms": source["synonyms"],
            "version": source["taxonomy_version"],
        }, f"{path} is out of date"


def test_the_phone_ships_the_merchants_of_the_service():
    """FR-037: what the dictionary of the service knows, the phone answers by itself."""
    assert MOBILE_MERCHANTS_PATH.read_bytes() == AI_MERCHANTS_PATH.read_bytes()
