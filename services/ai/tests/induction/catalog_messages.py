"""The invented bank messages behind today's templates, as the device would mask them."""

from functools import cache
from pathlib import Path
from typing import Any, NamedTuple

import yaml

from tests.induction.device import device_skeleton

TEMPLATES = Path(__file__).parents[4] / "catalog" / "templates"


class CatalogMessage(NamedTuple):
    template_id: str
    bank_id: str
    message: str
    skeleton: str
    expect: dict[str, Any]


@cache
def templates() -> dict[str, dict[str, Any]]:
    """The templates written by hand, by id."""
    return {
        template["id"]: template
        for path in sorted(TEMPLATES.glob("*.yaml"))
        for template in yaml.safe_load(path.read_text("utf-8")).get("templates") or ()
    }


@cache
def catalog_messages() -> tuple[CatalogMessage, ...]:
    found = []
    for template in templates().values():
        for fixture in template["fixtures"]:
            skeleton = device_skeleton(fixture["input"])
            if skeleton is not None:
                found.append(
                    CatalogMessage(
                        template["id"],
                        template["bank_id"],
                        fixture["input"],
                        skeleton,
                        fixture["expect"],
                    )
                )
    return tuple(found)
