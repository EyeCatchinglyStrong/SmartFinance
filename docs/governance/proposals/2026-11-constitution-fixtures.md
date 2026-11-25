# Proposal: clarify the test-fixture rule in Article VI, Section 2

- **Status**: Under review. Not ratified until the project leads approve the pull request that carries this wording. Do not merge without their approval (006 T046).
- **Raised by**: feature 006 (SMS ingestion), task T004, from the clarification recorded in `specs/006-sms-ingestion/spec.md`
- **Amends**: `.specify/memory/constitution.md`, Article VI, Section 2
- **Version change on approval**: 2.1.0 to 2.1.1 (wording clarification, no new obligation)
- **Decision needed from**: the project leads (Governance & Amendments, point 2)

## Problem

Article VI, Section 2 currently says:

> Bank SMS parser templates must be verified against committed real-world notification test fixtures.

Read literally, this asks the team to commit real bank notifications to the repository. That conflicts with rules the constitution and the repo already set:

| Rule | Where | Conflict |
|---|---|---|
| INV-1: raw SMS and notification payloads never leave the device | Article V | A committed real message has left the device. |
| INV-2: account numbers, full card numbers, IBANs, person names, and raw balances are scrubbed | Article V | A real message contains exactly these values. |
| Privacy in design work: use synthetic or scrubbed financial information | Article VII, Section 3 | The same principle, applied to design work. |
| Never put real SMS bodies, card numbers, IBANs, names, or balances in code, fixtures, mockups, prompts, or commits | `CLAUDE.md`, hard stop 4 | Direct conflict with "committed real-world fixtures". |
| FR-040: fixtures use real bank message layouts with synthetic values only | `specs/006-sms-ingestion/spec.md` | The feature spec already requires the opposite of the literal reading. |

What the parser tests actually need is the **format** of real messages (wording, line breaks, separators, digit style). They do not need the real values.

## Proposed wording

Replace the sentence in Article VI, Section 2 with:

> Bank SMS parser templates must be verified against committed test fixtures that reproduce real bank message formats with synthetic values only (no real customer data).

"Synthetic" covers every value in a message: amounts, card digits, balances, dates, times, names, and tracking codes.

## How the rule is enforced

The clarification adds no new work. Feature 006 already enforces it:

- `scripts/catalog/scrub_check.py` (006 T002, FR-040) fails CI on Luhn-valid 16-digit numbers, `IR` plus 24-digit strings, `09xxxxxxxxx` mobile numbers, and person names that are not in `catalog/templates/synthetic-names.txt`. It also runs from pre-commit.
- Real example messages are collected on team devices only and converted to synthetic fixtures there. Real texts are never committed or shared outside the person's device (`specs/006-sms-ingestion/spec.md`, Assumptions).
- No component may log message bodies (FR-041).

## Impact

- **Code and tests**: none. This is a wording change.
- **Other documents**: `AGENTS.md`, `CLAUDE.md`, and feature 006 already say synthetic values only, so they stay as they are.
- **Risk of not changing it**: the constitution outranks every other document, so a reviewer could fairly reject synthetic fixtures as non-compliant, or a contributor could commit real messages believing the constitution asks for it.

## What approval involves

Ratification is by the project leads, not by the task that drafted this text. If the leads approve:

1. Edit Article VI, Section 2 in `.specify/memory/constitution.md` to the proposed wording.
2. Change the footer to `**Version**: 2.1.1`, keeping the original ratification date and noting the amendment date.
3. Move this file's status to "Ratified" with the date and the names of the approving leads, or delete it, whichever the team prefers for proposals.

Lead approvals:

| Lead | Decision | Date |
|---|---|---|
| | | |
| | | |
