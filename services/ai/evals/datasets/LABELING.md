# Labeling `golden_v1.jsonl`

How the 337 rows of the classification golden set were written and labeled (007 T005,
research R4). Every row is synthetic: no SMS body, card, IBAN, phone number or person name
comes from a real account. Brand names (اسنپ, دیجی‌کالا, …) are public businesses.

## Rows

| ids | rows | source |
|---|--:|---|
| g001–g056 | 56 | hand-written while building the cascade (2026-10) |
| g057–g176 | 120 | one variant per curated seed merchant not already in the set, cycling through the ways a bank message mangles a name: plain, `شعبه N`, `خرید از …`, `پرداخت اینترنتی … ترمینال N`, the Latin alias, Arabic ي/ك, ZWNJ replaced by a space |
| g177–g320 | 144 | hand-written generic merchants for every leaf category, including the 18 the first 56 rows never covered (`income.freelance`, `income.gift`, `transport.vehicle`, `shopping.home`, `housing.*`, `financial.lending`, `transfer.from_person`, …) |
| g321–g324 | 4 | refunds: a credit from a merchant people pay |
| g325–g330 | 6 | a card number, an IBAN or a phone number that the device masked as `[redacted]`, and one `<CARD>` placeholder. Until 2027-01 these rows (and g056) held invented numbers in the clear; the PII gate now refuses such a text, so they show what arrives after scrubbing |
| g331–g337 | 7 | deliberately ambiguous names |

The curated list got 520 more businesses in 2027-01. None of them is in this set, on purpose: a row
that the dictionary answers tests nothing but the dictionary, and `unseen` has to stay true.

## Tags

`seed`: the text is a curated dictionary merchant (or a mangled form of one).
`keyword`: the text contains a dictionary keyword (کافه, اشتراک, شهریه) but is not a
dictionary merchant. `unseen`: neither; retrieval or the LLM must answer. `hard`: the
keyword points at another category (اشتراک فیلم is streaming, not subscriptions;
ماهانه contains the airline ماهان), or the name is genuinely ambiguous. The rest
(`noise`, `branch`, `latin`, `arabic-letters`, `zwnj`, `web`, `masked`, `placeholder`,
`direction`) describe what was done to the text.

## Labeling rules

1. Label what the money was spent on, from the merchant text alone, as a user would.
2. A credit from a merchant someone pays is `income.refund`, whatever the merchant is.
3. Where the curated seed already names the exact text, the row takes the seed's label.
   No row may contradict the dictionary (checked: 0 conflicts). This is why
   «عوارض شهرداری» is not in the set as `financial.taxes`: the seed files it under
   `transport.parking_tolls`, and the tax row uses «عوارض نوسازی» instead.
4. Ambiguous names get the more specific reading and the `hard` tag: «کافه رستوران» is a
   restaurant, «داروخانه و لوازم آرایشی» a pharmacy, «خرید شارژ اینترنت همراه» a mobile
   bill.

## Agreement

| labeler | rows | status |
|---|--:|---|
| 1 | 337 | done: g001–g056 by Roham, g057–g337 drafted with an AI coding assistant under the rules above, 2026-12-09 |
| 2 | 0 | **pending**: an independent pass by a second team member, blind to `expected` |

Research R4 asks for two-labeler agreement. Until labeler 2 has gone through the set, treat
the labels as one person's judgement. To record the pass: copy the file without the
`expected` field, label it, and put Cohen's kappa and every disagreement (with the
resolution) in this section. Start with the 20 rows the LLM run disagreed with (see the
README); they are the likeliest labeling mistakes as well as model mistakes.
