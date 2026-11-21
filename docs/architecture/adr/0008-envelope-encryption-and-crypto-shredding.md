# ADR-0008: Envelope encryption and crypto-shredding for server-side user data

- **Status:** Proposed
- **Date:** 2026-10-18
- **Deciders:** Backend, DevOps leads
- **Supersedes / Superseded by:** —

## Context

For users who opt into sync (ADR-0001), `core` stores a replica. FS requires full user deletion, and the course requires automated backups (FS #39). Deleting a user from the live DB is easy. Deleting them from every backup is not: the usual answers are "wait for retention to expire" or "restore, delete, re-dump", and the second is impractical. We also want a DB breach to expose as little as possible, while still letting SQL aggregate amounts for dashboards (FS #45).

## Decision

- Each user gets a random **DEK** (AES-256-GCM). It is stored only **wrapped** by a **KEK** held outside the DB (K8s Secret or Vault).
- **Free-text and identifying columns** are encrypted with the DEK at the application layer: `merchant_text`, account `alias`, `note`, crypto addresses (if synced).
- **Numeric and categorical columns** (`amount_minor`, `category_id`, `occurred_at`) stay plaintext, protected by access control and disk encryption, so SQL rollups work.
- **Deletion** destroys the DEK first (crypto-shredding), then deletes rows. Encrypted fields in every backup become unreadable immediately. Plaintext numeric fields age out with backup retention (7 days).

## Alternatives considered

| Option | Pros | Cons |
|--------|------|------|
| **A. Selective envelope encryption + crypto-shredding (chosen)** | Immediate effective deletion of identifying text, including backups. Aggregation still in SQL. | App-level crypto complexity. Numeric fields remain readable until retention expires. |
| B. Disk/TDE encryption only | Transparent | Doesn't help against SQL-level breach or backup deletion |
| C. Encrypt every column | Strongest | No SQL aggregation. Dashboard must be precomputed client-side. Backend perf work impossible. |
| D. E2EE (client-held keys) | Server blind | See ADR-0001 option C |

## Consequences

**Positive**
- QA-8 is achievable and demonstrable.
- A breach of DB plus backups without the KEK reveals amounts and categories but no merchants, notes, or aliases.

**Key-outside-backup rule (amended 2026-11-21, 017 R2)**
- Wrapped DEKs MUST reside in `core.user_keys` (never on `core.users`).
- Automated `pg_dump` backups MUST exclude `core.user_keys` (`--exclude-table=core.user_keys`).
- `core.user_keys` is backed up separately to the secret store with a **1-day retention** window.
- Deleting the `core.user_keys` row is the crypto-shred: a restored backup plus the KEK cannot decrypt a deleted user's fields, and after 1 day no copy of the wrapped DEK exists anywhere.

**Negative / accepted trade-offs**
- Encrypted columns can't be searched server-side. Search runs on device anyway.
- KEK rotation procedure required (re-wrap DEKs, no data re-encryption).

## Revisit when

- A compliance requirement demands immediate removal of *all* fields from backups. Then encrypt numerics too and move aggregation to precomputed encrypted rollups.
