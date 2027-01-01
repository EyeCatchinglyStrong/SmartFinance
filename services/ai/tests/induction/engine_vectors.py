"""Proposed templates for the engines that run them: core's, when an admin tests and publishes
one, and the phone's (018 T020). This service only has a port of them.

``testdata/template-proposal-vectors.json`` holds templates that were made here, and messages
whose values are known. ``TestProposalVectors`` in core and ``proposal_vectors_test.dart`` in
the app read them. A change of what is proposed needs the file written again::

    uv run python -m tests.induction.engine_vectors
"""

import hashlib
import json
import random
from pathlib import Path
from typing import Any

import yaml

from smartfinance_ai.induction.draft import draft
from tests.induction.invented import SHOPS, Format, propose

VECTORS = Path(__file__).parents[4] / "testdata/template-proposal-vectors.json"
BANK = "bank-mellat"  # core refuses a template of a bank it does not know
MESSAGES = 5  # three a template is made from, and two it has not seen
_NAMES = {"amount": "amount_minor", "merchant": "merchant_text", "balance": "balance_after_minor"}

FORMATS = {
    "one field on each line": Format(
        order=("bank", "amount", "card", "shop", "balance", "date"),
        between="\n",
        colon=": ",
        comma=",",
        unit=" ریال",
        sign="",
        word="خرید",
        amount_label="مبلغ: ",
        shop_label="پذیرنده: ",
        balance_label="مانده",
        persian_digits=False,
    ),
    "one line in Persian digits": Format(
        order=("bank", "account", "amount", "balance", "time"),
        between=" ",
        colon=":",
        comma="٬",
        unit="",
        sign="",
        word="واریز",
        amount_label="",
        shop_label="",
        balance_label="مانده",
        persian_digits=True,
    ),
    "only a sign tells the direction": Format(
        order=("bank", "card", "amount", "balance", "time"),
        between="\n",
        colon=":",
        comma=",",
        unit="",
        sign="behind",
        word="",
        amount_label="",
        shop_label="",
        balance_label="موجودی کارت ****N",
        persian_digits=False,
    ),
    "toman without separators": Format(
        order=("bank", "shop", "amount", "date"),
        between="، ",
        colon=": ",
        comma="",
        unit=" تومان",
        sign="",
        word="برداشت",
        amount_label="",
        shop_label="از ",
        balance_label="مانده",
        persian_digits=True,
    ),
    "a balance behind its account": Format(
        order=("bank", "amount", "note", "balance"),
        between=" - ",
        colon=" : ",
        comma="،",
        unit=" ريال",
        sign="before",
        word="واریز",
        amount_label="مبلغ ",
        shop_label="",
        balance_label="مانده حساب 12345N",
        persian_digits=False,
    ),
    "a transfer": Format(
        order=("bank", "amount", "account", "date"),
        between="\n",
        colon=" ",
        comma=",",
        unit=" ریال",
        sign="before",
        word="انتقال",
        amount_label="",
        shop_label="",
        balance_label="مانده",
        persian_digits=True,
    ),
}


def vectors() -> list[dict[str, Any]]:
    found = []
    for name, invented in FORMATS.items():
        rng = random.Random(name)  # noqa: S311
        messages = [invented.message(rng, shop) for shop in rng.sample(SHOPS, k=MESSAGES)]
        cluster = hashlib.sha256(name.encode()).hexdigest()[:32]
        text = draft(propose(invented, messages), BANK, cluster)
        template = yaml.safe_load(text)
        del template["fixtures"]
        found.append(
            {
                "name": name,
                "yaml": text,
                "template": template,  # the same for an engine that reads no YAML
                "messages": [
                    {"input": message, "expect": {_NAMES.get(k, k): v for k, v in values.items()}}
                    for message, values in messages
                ],
            }
        )
    return found


def main() -> None:
    VECTORS.write_text(
        json.dumps({"vectors": vectors()}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )


if __name__ == "__main__":
    main()
