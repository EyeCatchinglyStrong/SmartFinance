import copy
import re
import pytest
import yaml

from scripts.catalog.gen_taxonomy import (
    ID_PATTERN,
    RECEIPT_COLOR_TOKENS,
    M01_ALIGNED_LABELS,
    M01_DISPLAY_GROUP_HEADERS,
    TaxonomyValidationError,
    load_taxonomy,
    validate_synonyms,
    validate_taxonomy,
)

YAML_PATH = "catalog/taxonomy/v1.yaml"
SYNONYMS_PATH = "catalog/taxonomy/synonyms.fa.yaml"


@pytest.fixture
def raw_taxonomy():
    with open(YAML_PATH, "r", encoding="utf-8") as f:
        return yaml.safe_load(f)


def test_accepts_v1_yaml(raw_taxonomy):
    validated = validate_taxonomy(raw_taxonomy)
    assert len(validated["roots"]) == 15
    total_leaves = sum(len(r.get("leaves", [])) for r in validated["roots"])
    assert total_leaves == 47


def test_reject_duplicate_ids(raw_taxonomy):
    bad = copy.deepcopy(raw_taxonomy)
    # duplicate root id
    bad_root = copy.deepcopy(bad["roots"][0])
    bad["roots"].append(bad_root)
    with pytest.raises(TaxonomyValidationError, match="Duplicate ID"):
        validate_taxonomy(bad)


def test_reject_leaf_id_not_starting_with_root(raw_taxonomy):
    bad = copy.deepcopy(raw_taxonomy)
    bad["roots"][0]["leaves"].append({
        "id": "food.salary",
        "label_fa": "نامعتبر",
        "label_en": "Invalid",
        "icon": "error",
    })
    with pytest.raises(TaxonomyValidationError, match="does not start with parent root"):
        validate_taxonomy(bad)


@pytest.mark.parametrize("invalid_id", [
    "Food",           # uppercase
    "food-item",      # hyphen not allowed by regex ^[a-z]+(\.[a-z_]+)?$
    "food.item.sub",  # multiple dots
    "123food",        # digits
    "food.",          # trailing dot
    ".food",          # leading dot
])
def test_reject_invalid_id_regex(raw_taxonomy, invalid_id):
    bad = copy.deepcopy(raw_taxonomy)
    bad["roots"][0]["id"] = invalid_id
    with pytest.raises(TaxonomyValidationError, match="does not match required pattern"):
        validate_taxonomy(bad)


@pytest.mark.parametrize("missing_field", ["label_fa", "label_en", "icon"])
def test_reject_missing_required_fields_leaf(raw_taxonomy, missing_field):
    bad = copy.deepcopy(raw_taxonomy)
    leaf = bad["roots"][0]["leaves"][0]
    del leaf[missing_field]
    with pytest.raises(TaxonomyValidationError, match=f"missing required field: '{missing_field}'"):
        validate_taxonomy(bad)


@pytest.mark.parametrize("missing_field", ["label_fa", "label_en", "icon", "color", "kind"])
def test_reject_missing_required_fields_root(raw_taxonomy, missing_field):
    bad = copy.deepcopy(raw_taxonomy)
    root = bad["roots"][0]
    del root[missing_field]
    with pytest.raises(TaxonomyValidationError, match=f"missing required field: '{missing_field}'"):
        validate_taxonomy(bad)


def test_reject_invalid_color_token(raw_taxonomy):
    bad = copy.deepcopy(raw_taxonomy)
    bad["roots"][0]["color"] = "#FF0000"  # hex color instead of token name
    with pytest.raises(TaxonomyValidationError, match="Invalid color token"):
        validate_taxonomy(bad)


def test_m01_aligned_labels_exist(raw_taxonomy):
    validated = validate_taxonomy(raw_taxonomy)
    all_fa_labels = set()
    for r in validated["roots"]:
        all_fa_labels.add(r["label_fa"])
        for l in r.get("leaves", []):
            all_fa_labels.add(l["label_fa"])

    for expected_label in M01_ALIGNED_LABELS:
        assert expected_label in all_fa_labels, f"Expected M01 label '{expected_label}' not found"


def test_display_groups_contain_m01_headers(raw_taxonomy):
    validated = validate_taxonomy(raw_taxonomy)
    group_fa_headers = {g["label_fa"] for g in validated.get("display_groups", [])}
    for expected_header in M01_DISPLAY_GROUP_HEADERS:
        assert expected_header in group_fa_headers, f"Expected display group header '{expected_header}' not found"


def test_every_leaf_belongs_to_exactly_one_display_group(raw_taxonomy):
    validated = validate_taxonomy(raw_taxonomy)
    display_groups = validated.get("display_groups", [])
    
    for root in validated["roots"]:
        root_id = root["id"]
        for leaf in root.get("leaves", []):
            leaf_id = leaf["id"]
            matched_groups = []
            for g in display_groups:
                members = set(g.get("members", []))
                if leaf_id in members or root_id in members:
                    matched_groups.append(g["id"])
            assert len(matched_groups) == 1, (
                f"Leaf '{leaf_id}' under root '{root_id}' matched {len(matched_groups)} "
                f"display groups: {matched_groups}"
            )


@pytest.fixture
def raw_synonyms():
    return load_taxonomy(SYNONYMS_PATH)


def test_accepts_the_synonym_list(raw_synonyms, raw_taxonomy):
    synonyms = validate_synonyms(raw_synonyms, raw_taxonomy)
    leaves = {leaf["id"] for root in raw_taxonomy["roots"] for leaf in root["leaves"]}
    assert set(synonyms) == leaves
    assert all(len(phrases) >= 3 for phrases in synonyms.values())


@pytest.mark.parametrize(
    ("change", "message"),
    [
        (lambda d: d["synonyms"].pop("food.cafe"), "food.cafe"),
        (lambda d: d["synonyms"].update({"food.brunch": ["a", "b", "c"]}), "food.brunch"),
        (lambda d: d["synonyms"].update({"food": ["a", "b", "c"]}), "food"),
        (lambda d: d["synonyms"].update({"food.cafe": ["قهوه", "coffee"]}), "at least 3"),
        (lambda d: d["synonyms"].update({"food.cafe": ["قهوه", " ", "coffee"]}), "empty"),
        (lambda d: d["synonyms"]["food.cafe"].append("بنزین"), "بنزین"),
        (lambda d: d["synonyms"]["food.cafe"].append("Coffee"), "Coffee"),
        (lambda d: d["synonyms"]["food.cafe"].append("كافي شاپ"), "كافي شاپ"),
        (lambda d: d.update({"taxonomy_version": 2}), "version"),
    ],
    ids=[
        "leaf without synonyms",
        "unknown leaf",
        "root",
        "too few",
        "blank phrase",
        "phrase of another category",
        "same phrase in other case",
        "same phrase with Arabic letters",
        "other taxonomy version",
    ],
)
def test_rejects_a_bad_synonym_list(raw_synonyms, raw_taxonomy, change, message):
    change(raw_synonyms)
    with pytest.raises(TaxonomyValidationError, match=message):
        validate_synonyms(raw_synonyms, raw_taxonomy)
