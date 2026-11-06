# ADR-0009: Global category taxonomy, user categories mapped to it

- **Status:** Proposed
- **Date:** 2026-10-18
- **Deciders:** AI, Frontend leads
- **Supersedes / Superseded by:** —

## Context

Users want their own categories ("Coffee with friends", "Freelance – Client X"). Global learning needs a shared label space: if every user had free-form categories, no correction could improve anyone else's predictions, and the LLM output couldn't be constrained to an enum.

## Decision

- A **versioned global taxonomy**: two levels, about 20 top-level and about 80 leaf categories, with stable dotted IDs (`food.groceries`) and Persian and English labels. It is distributed as a catalog artifact.
- **Every user category must map to a global parent.** The AI predicts global IDs only. The device maps them to the user's custom category through L0 rules (merchant → user category) or through the default mapping.
- Taxonomy changes are migrations: `taxonomy_version` bumps, and a mapping table `old_id → new_id` ships with the bundle.

## Alternatives considered

| Option | Pros | Cons |
|--------|------|------|
| **A. Global taxonomy + mapping (chosen)** | Shared learning. Enum-constrained LLM. Comparable metrics. | Users can't create a category unrelated to any parent (an "Other" parent exists). |
| B. Fully free-form user categories | Max flexibility | No global learning. LLM output unconstrained. Evals meaningless. |
| C. Fixed taxonomy, no custom categories | Simplest | Poor fit for freelancers and families (FS §3 user groups). |

## Consequences

**Positive**
- Corrections from many users strengthen one knowledge base (ADR-0005, §7.4).
- Hallucinated categories are structurally impossible.

**Negative / accepted trade-offs**
- The taxonomy needs governance (owner: AI lead + product owner). Changes need a migration.

## Revisit when

- More than ~15 % of user categories map to "Other". Then the taxonomy is missing something.
