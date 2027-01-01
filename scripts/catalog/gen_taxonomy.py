#!/usr/bin/env python3
"""
Taxonomy Seed Generator (gen_taxonomy.py)
Generates the core SQL migration, mobile assets JSON, and AI service JSON from
catalog/taxonomy/v1.yaml per ADR-0009, FR-050, FR-051, and research R6, and the
category synonyms of both from catalog/taxonomy/synonyms.fa.yaml (007 T003). Also
hands the merchant list of the AI service to the phone (007 T010).
"""

from __future__ import annotations

import json
import os
import re
import shutil
import sys
from typing import Any, Dict, List, Optional
import yaml

ID_PATTERN = re.compile(r"^[a-z]+(\.[a-z_]+)?$")

MIN_SYNONYMS = 3
# Spellings the searches on both sides treat as the same letter.
SAME_LETTER = str.maketrans({"ي": "ی", "ى": "ی", "ك": "ک", "\u200c": " "})

RECEIPT_COLOR_TOKENS = {
    "stamp-green",
    "stamp-teal",
    "stamp-amber",
    "stamp-purple",
    "stamp-blue",
    "stamp-red",
    "ink",
    "faded-ink",
    "paper",
    "desk",
    "marker-yellow",
    "marker-soft-yellow",
}

M01_ALIGNED_LABELS = [
    "خوراک و سوپرمارکت",
    "کافه و کافی‌شاپ",
    "رستوران و فست‌فود",
    "حمل‌ونقل و تاکسی اینترنتی",
    "قبوض و اینترنت",
    "اجاره و شارژ ساختمان",
    "پزشکی و درمان",
    "پوشاک و خرید شخصی",
]

M01_DISPLAY_GROUP_HEADERS = [
    "مخارج مصرفی و روزمره",
    "امور منزل و قبوض",
    "سلامت، درمان و پوشاک",
]


class TaxonomyValidationError(Exception):
    """Raised when taxonomy schema or invariant validation fails."""
    pass


def load_taxonomy(path: str = "catalog/taxonomy/v1.yaml") -> dict[str, Any]:
    with open(path, "r", encoding="utf-8") as f:
        return yaml.safe_load(f)


def validate_taxonomy(data: dict[str, Any]) -> dict[str, Any]:
    if not isinstance(data, dict):
        raise TaxonomyValidationError("Root of taxonomy document must be a mapping")

    version = data.get("taxonomy_version")
    if not isinstance(version, int) or version < 1:
        raise TaxonomyValidationError(f"Invalid taxonomy_version: {version}")

    roots = data.get("roots")
    if not isinstance(roots, list) or len(roots) == 0:
        raise TaxonomyValidationError("Taxonomy must contain a non-empty 'roots' list")

    seen_ids: set[str] = set()

    for root in roots:
        root_id = root.get("id")
        if not root_id or not isinstance(root_id, str):
            raise TaxonomyValidationError(f"Root missing required field: 'id'")

        for req in ["label_fa", "label_en", "icon", "color", "kind"]:
            if req not in root or not root[req]:
                raise TaxonomyValidationError(f"Root '{root_id}' missing required field: '{req}'")

        if not ID_PATTERN.match(root_id):
            raise TaxonomyValidationError(f"Root ID '{root_id}' does not match required pattern {ID_PATTERN.pattern}")

        if root_id in seen_ids:
            raise TaxonomyValidationError(f"Duplicate ID detected: '{root_id}'")
        seen_ids.add(root_id)

        color = root.get("color")
        if color not in RECEIPT_COLOR_TOKENS:
            raise TaxonomyValidationError(f"Invalid color token '{color}' in root '{root_id}'. Must be one of {RECEIPT_COLOR_TOKENS}")

        leaves = root.get("leaves", [])
        if not isinstance(leaves, list):
            raise TaxonomyValidationError(f"Leaves in root '{root_id}' must be a list")

        for leaf in leaves:
            leaf_id = leaf.get("id")
            if not leaf_id or not isinstance(leaf_id, str):
                raise TaxonomyValidationError(f"Leaf in root '{root_id}' missing required field: 'id'")

            for req in ["label_fa", "label_en", "icon"]:
                if req not in leaf or not leaf[req]:
                    raise TaxonomyValidationError(f"Leaf '{leaf_id}' missing required field: '{req}'")

            if not ID_PATTERN.match(leaf_id):
                raise TaxonomyValidationError(f"Leaf ID '{leaf_id}' does not match required pattern {ID_PATTERN.pattern}")

            expected_prefix = f"{root_id}."
            if not leaf_id.startswith(expected_prefix):
                raise TaxonomyValidationError(f"Leaf ID '{leaf_id}' does not start with parent root prefix '{expected_prefix}'")

            if leaf_id in seen_ids:
                raise TaxonomyValidationError(f"Duplicate ID detected: '{leaf_id}'")
            seen_ids.add(leaf_id)

    # Validate display groups
    display_groups = data.get("display_groups", [])
    if not isinstance(display_groups, list):
        raise TaxonomyValidationError("'display_groups' must be a list")

    group_headers = {g.get("label_fa") for g in display_groups if isinstance(g, dict)}
    for expected_header in M01_DISPLAY_GROUP_HEADERS:
        if expected_header not in group_headers:
            raise TaxonomyValidationError(f"Required M01 display group header '{expected_header}' missing")

    # Validate every leaf belongs to exactly one display group
    for root in roots:
        root_id = root["id"]
        for leaf in root.get("leaves", []):
            leaf_id = leaf["id"]
            matched: list[str] = []
            for g in display_groups:
                members = set(g.get("members", []))
                if leaf_id in members or root_id in members:
                    matched.append(g.get("id", ""))
            if len(matched) != 1:
                raise TaxonomyValidationError(
                    f"Leaf '{leaf_id}' must belong to exactly one display group, found: {matched}"
                )

    # Validate M01 labels exist
    all_fa_labels = set()
    for root in roots:
        all_fa_labels.add(root["label_fa"])
        for leaf in root.get("leaves", []):
            all_fa_labels.add(leaf["label_fa"])

    for label in M01_ALIGNED_LABELS:
        if label not in all_fa_labels:
            raise TaxonomyValidationError(f"Required M01 label '{label}' missing from taxonomy")

    return data


def validate_synonyms(data: dict[str, Any], taxonomy: dict[str, Any]) -> dict[str, list[str]]:
    """Every leaf has enough phrases, and a phrase means one category."""
    if data.get("taxonomy_version") != taxonomy["taxonomy_version"]:
        raise TaxonomyValidationError(
            f"Synonyms are for taxonomy version {data.get('taxonomy_version')}, "
            f"not {taxonomy['taxonomy_version']}"
        )
    synonyms = data["synonyms"]
    leaves = {leaf["id"] for root in taxonomy["roots"] for leaf in root.get("leaves", [])}
    if set(synonyms) != leaves:
        raise TaxonomyValidationError(
            f"Synonyms must name every leaf and nothing else, check: {sorted(set(synonyms) ^ leaves)}"
        )

    owner: dict[str, str] = {}
    for leaf_id, phrases in synonyms.items():
        if len(phrases) < MIN_SYNONYMS:
            raise TaxonomyValidationError(f"'{leaf_id}' needs at least {MIN_SYNONYMS} synonyms")
        for phrase in phrases:
            folded = " ".join(phrase.translate(SAME_LETTER).casefold().split())
            if not folded:
                raise TaxonomyValidationError(f"'{leaf_id}' has an empty synonym")
            if folded in owner:
                raise TaxonomyValidationError(
                    f"Synonym '{phrase}' of '{leaf_id}' is already one of '{owner[folded]}'"
                )
            owner[folded] = leaf_id
    return synonyms


def escape_sql_string(val: Optional[str]) -> str:
    if val is None:
        return "NULL"
    escaped = val.replace("'", "''")
    return f"'{escaped}'"


def flatten_categories(data: dict[str, Any]) -> tuple[list[dict[str, Any]], list[dict[str, Any]]]:
    """Flattens taxonomy data into roots and leaves lists with full attributes."""
    version = data["taxonomy_version"]
    roots: list[dict[str, Any]] = []
    leaves: list[dict[str, Any]] = []
    
    order = 1
    for r in data["roots"]:
        root_obj = {
            "id": r["id"],
            "parent_id": None,
            "taxonomy_version": version,
            "label_fa": r["label_fa"],
            "label_en": r["label_en"],
            "description_fa": r.get("description_fa"),
            "icon": r["icon"],
            "color_token": r["color"],
            "kind": r["kind"],
            "sort_order": order,
            "is_active": 1,
        }
        roots.append(root_obj)
        order += 1

    for r in data["roots"]:
        root_color = r["color"]
        root_kind = r["kind"]
        for l in r.get("leaves", []):
            leaf_obj = {
                "id": l["id"],
                "parent_id": r["id"],
                "taxonomy_version": version,
                "label_fa": l["label_fa"],
                "label_en": l["label_en"],
                "description_fa": l.get("description_fa"),
                "icon": l["icon"],
                "color_token": root_color,
                "kind": root_kind,
                "sort_order": order,
                "is_active": 1,
            }
            leaves.append(leaf_obj)
            order += 1

    return roots, leaves


def generate_sql_up(version: int, roots: list[dict[str, Any]], leaves: list[dict[str, Any]]) -> str:
    lines = [
        "-- SmartFinance core database migration",
        f"-- 000006_seed_taxonomy_v{version}.up.sql",
        f"-- Generated from catalog/taxonomy/v{version}.yaml. DO NOT EDIT DIRECTLY.",
        "",
        "INSERT INTO core.taxonomy_versions (version, published_at, id_mapping)",
        f"VALUES ({version}, '2026-11-07 00:00:00+00', '[]'::jsonb)",
        "ON CONFLICT (version) DO NOTHING;",
        "",
        "-- Root categories (15)",
        "INSERT INTO core.taxonomy_categories (",
        "    id, parent_id, taxonomy_version, label_fa, label_en, description_fa, icon, color_token, kind, sort_order, is_active",
        ") VALUES",
    ]

    def row_sql(c: dict[str, Any]) -> str:
        p_id = escape_sql_string(c["parent_id"])
        desc = escape_sql_string(c["description_fa"])
        l_fa = escape_sql_string(c["label_fa"])
        l_en = escape_sql_string(c["label_en"])
        icon = escape_sql_string(c["icon"])
        color = escape_sql_string(c["color_token"])
        kind = escape_sql_string(c["kind"])
        cid = escape_sql_string(c["id"])
        return (
            f"    ({cid}, {p_id}, {c['taxonomy_version']}, {l_fa}, {l_en}, {desc}, "
            f"{icon}, {color}, {kind}, {c['sort_order']}, {c['is_active']})"
        )

    root_rows = ",\n".join(row_sql(c) for c in roots) + ";"
    lines.append(root_rows)
    lines.append("")
    lines.append("-- Leaf categories (47)")
    lines.append("INSERT INTO core.taxonomy_categories (")
    lines.append("    id, parent_id, taxonomy_version, label_fa, label_en, description_fa, icon, color_token, kind, sort_order, is_active")
    lines.append(") VALUES")
    leaf_rows = ",\n".join(row_sql(c) for c in leaves) + ";"
    lines.append(leaf_rows)
    lines.append("")
    return "\n".join(lines)


def generate_sql_down(version: int) -> str:
    return f"""-- SmartFinance core database migration rollback
-- 000006_seed_taxonomy_v{version}.down.sql
-- Generated from catalog/taxonomy/v{version}.yaml. DO NOT EDIT DIRECTLY.

DELETE FROM core.taxonomy_categories WHERE taxonomy_version = {version};
DELETE FROM core.taxonomy_versions WHERE version = {version};
"""


def generate(
    source_yaml: str = "catalog/taxonomy/v1.yaml",
    sql_up_path: str = "services/core/migrations/000006_seed_taxonomy_v1.up.sql",
    sql_down_path: str = "services/core/migrations/000006_seed_taxonomy_v1.down.sql",
    mobile_json_path: str = "apps/mobile/assets/catalog/taxonomy.v1.json",
    ai_knowledge_json_path: str = "services/ai/src/smartfinance_ai/knowledge/data/taxonomy_v1.json",
    ai_catalog_json_path: str = "services/ai/src/smartfinance_ai/catalog/taxonomy_v1.json",
    synonyms_yaml: str = "catalog/taxonomy/synonyms.fa.yaml",
    mobile_synonyms_path: str = "apps/mobile/assets/catalog/category_synonyms.fa.json",
    ai_synonyms_path: str = "services/ai/src/smartfinance_ai/catalog/synonyms_v1.json",
    ai_merchants_path: str = "services/ai/src/smartfinance_ai/knowledge/data/merchant_seed_v1.json",
    mobile_merchants_path: str = "apps/mobile/assets/catalog/merchant_seed_v1.json",
) -> None:
    data = load_taxonomy(source_yaml)
    validated = validate_taxonomy(data)
    synonyms = validate_synonyms(load_taxonomy(synonyms_yaml), validated)
    version = validated["taxonomy_version"]

    roots, leaves = flatten_categories(validated)
    all_categories = roots + leaves

    # 1. SQL migrations
    os.makedirs(os.path.dirname(sql_up_path), exist_ok=True)
    with open(sql_up_path, "w", encoding="utf-8") as f:
        f.write(generate_sql_up(version, roots, leaves))

    os.makedirs(os.path.dirname(sql_down_path), exist_ok=True)
    with open(sql_down_path, "w", encoding="utf-8") as f:
        f.write(generate_sql_down(version))

    # 2. Mobile JSON
    mobile_data = {
        "categories": all_categories,
        "display_groups": validated.get("display_groups", []),
        "id_mapping": validated.get("id_mapping", []),
        "published_at": 1730937600,
        "version": version,
    }
    os.makedirs(os.path.dirname(mobile_json_path), exist_ok=True)
    with open(mobile_json_path, "w", encoding="utf-8") as f:
        json.dump(mobile_data, f, ensure_ascii=False, indent=2, sort_keys=True)
        f.write("\n")

    # 3. AI Service JSON
    ai_categories = [
        {
            "id": c["id"],
            "kind": c["kind"],
            "label_en": c["label_en"],
            "label_fa": c["label_fa"],
        }
        for c in all_categories
    ]
    ai_data = {
        "categories": ai_categories,
        "migrations": validated.get("id_mapping", []),
        "version": version,
    }

    for path in [ai_knowledge_json_path, ai_catalog_json_path]:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as f:
            json.dump(ai_data, f, ensure_ascii=False, indent=2, sort_keys=True)
            f.write("\n")

    # 4. Synonyms, the same file for the category picker and the AI search
    for path in [mobile_synonyms_path, ai_synonyms_path]:
        with open(path, "w", encoding="utf-8") as f:
            json.dump(
                {"synonyms": synonyms, "version": version},
                f,
                ensure_ascii=False,
                indent=2,
                sort_keys=True,
            )
            f.write("\n")

    # 5. Merchants. The phone answers the same ones without a network call (007 FR-037). It
    # gets the names and builds its own keys from them.
    shutil.copyfile(ai_merchants_path, mobile_merchants_path)


if __name__ == "__main__":
    generate()
    print("Taxonomy files successfully generated.")
