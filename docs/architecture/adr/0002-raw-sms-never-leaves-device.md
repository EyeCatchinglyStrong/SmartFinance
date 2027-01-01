# ADR-0002: Raw SMS never leaves the device, scrub before send

- **Status:** Proposed
- **Date:** 2026-10-18
- **Deciders:** All leads
- **Supersedes / Superseded by:** —

## Context

The cloud needs *some* signal to classify unknown merchants and to learn new SMS formats. Raw SMS contains account and card numbers, balances, and sometimes counterparty names. FS §6.2 requires "scrub before send". The open question is *what exactly* may cross the boundary, and how to make that rule hard to break by accident.

## Decision

1. **No API accepts a raw SMS or notification body.** Only derived, scrubbed fields cross the boundary:
   - Classification gets `{merchant_text (scrubbed), direction, amount_bucket, bank_id, txn_type}`.
   - Learning a format gets a **masked skeleton** (all values replaced by typed placeholders). It is sent only after the user previews it and consents **per sample**.
2. The device extracts the user's own fields locally, with templates or the generic fallback parser. The cloud never extracts values from text.
3. The scrubber is the **only constructor** of a `ScrubbedText` type, and outbound DTOs accept only `ScrubbedText`. The compiler enforces the boundary.
4. The AI service runs a second, independent PII gate (defense in depth). A hit is redacted and alerted. *(Amended 2027-01-01, 007 FR-030: a hit is **blocked** and alerted. Repairing it hid a broken scrubber, and what one pattern repaired another could still have missed. Only speech, which is transcribed in the service itself, is redacted.)*
5. Exact amounts are not sent for classification; only `floor(log10(amount))` is.

## Alternatives considered

| Option | Pros | Cons |
|--------|------|------|
| **A. Derived fields + consented skeletons (chosen)** | Minimal exposure. Enforceable by types and API shape. | Cloud can't help extract fields from an unknown format immediately. The fallback parser is less accurate. |
| B. Send raw SMS to the LLM for extraction | Best extraction accuracy for unknown formats | Violates the privacy promise. LLM provider sees account data. |
| C. Send scrubbed full text (regex-masked) | Better extraction | Regex scrubbing of free text can't reliably catch names, so residual risk is too high to send without consent |
| D. Nothing leaves the device | Maximal privacy | No learning. Coverage decays as banks change formats. |

## Consequences

**Positive**
- QA-1 is achievable and testable.
- Users get a crisp, honest transparency page ("this is exactly what we send").

**Negative / accepted trade-offs**
- Unknown formats get lower-quality extraction until a template is published (hours to a day, QA-2).
- Classification loses some signal (exact amount, full text). Measured in evals; expected to be small.

## Revisit when

- Evals show amount precision materially improves accuracy (> 2 pp). Then consider finer buckets.
- An on-device LLM becomes viable for extraction. Then do extraction locally with no exposure.
