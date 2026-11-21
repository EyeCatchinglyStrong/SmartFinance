# Research: Shared Spaces (013)

- **R1 Allocation**: reuse `kernel/money.Allocate(total, weights)` (largest remainder, ties by participant order). Equal → weights all 1; percent → weights = bp. Exact → validated sum. Shared vectors `testdata/split-allocation-vectors.json` (≥ 60 cases incl. 1 Rial / 3, 20 members, 0-weight) used by Go and Dart tests.
- **R2 Balance**: `balance(m) = Σ paid_by(m).total − Σ shares(m) + Σ confirmed settlements from m − Σ confirmed settlements to m`. One SQL query with `SUM` per member over `space_expenses`/`space_expense_shares`/`space_settlements` (deleted rows excluded). Sum of balances is always 0 (asserted).
- **R3 Greedy plan**: sort creditors and debtors by absolute balance desc (ties by member id); match largest pair, transfer `min`, repeat. ≤ n−1 transfers. Property test against random balance vectors.
- **R4 Per-space DEK**: `spaces.dek_wrapped` (AES-256-GCM key wrapped by the KEK from 005's key provider). Encrypt `name`, `space_members.nickname`, `space_expenses.description` with AAD = `space_id|table|column|row_id`. Destroying a space destroys its DEK. A deleted user's nickname is overwritten with a tombstone (`kind = deleted`).
- **R5 Invite code**: 40 bits from `crypto/rand`, Crockford base32 (8 chars, no I/L/O/U). Stored `HMAC-SHA256(pepper, code)` with `invite_expires_at`. Join failures counted in Redis `space_join_fail:{device_id}` (10/h) → 429 with `Retry-After`.
- **R6 Idempotency**: reuse 005/007 Idempotency middleware (Redis, 24 h, key scoped by user + route); same key + different body → 409.
- **R7 Authorization**: `SpaceMembershipMiddleware` loads membership by (space_id, user_id); missing → 404 problem; `RequireSpaceRole(owner)` → 403.
- **R8 Device cache**: drift `space_cache(space_id PK, json TEXT, fetched_at INTEGER)`; JSON is the last `SpaceDetail`; encrypted at rest by SQLCipher like everything else. Cleared on logout and shredding.
- **R9 Share summary**: text from ARB template; PNG via `RepaintBoundary.toImage` of the settlement slip; `share_plus` with a temp file deleted after share.
