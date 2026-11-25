# Data Model: Repo Foundations (001)

No business tables in this feature (those come in feature 003). These are the value objects and runtime records the skeleton defines.

## Money (kernel value object, Go `kernel/money`, Dart `core/money`)

| Field | Type | Rules |
|---|---|---|
| `amount` | int64 minor units | Any int64. Sign carries direction only where a caller chooses; ledger entities (003) store positive amounts plus `direction`. |
| `currency` | `Currency` (3 upper-case letters) | Must be in the allow-list: `IRR` (and `USD` reserved for crypto display) |

Operations and invariants:

- `Add`/`Sub`: same currency, else `ErrCurrencyMismatch`. Result outside int64 → `ErrOverflow`.
- `MulInt(n int64)`: overflow-checked.
- `Allocate(ratios []int64)`: `len ≥ 1`, all `≥ 0`, sum `> 0`, else `ErrInvalidAllocation`. Largest-remainder method; `Σ parts == total` always; parts differ from exact proportional share by < 1 minor unit.
- `ParseMinor(s string)`: accepts `-?[0-9۰-۹]+` with optional `,`/`٬` grouping. Rejects `.`, `e`, whitespace inside, more than 19 digits.
- Display (Dart and Go test helpers only): Toman = `amount / 10` (integer division); Rial mode shows the full amount. Persian digits plus `٬` grouping. No floating-point operation anywhere.
- JSON wire form: `{"amount_minor": "<int64 as string>", "currency": "IRR"}` (see `openapi.yaml#/components/schemas/Money`).

## Currency

ISO 4217 alphabetic code. A value type with constructor validation; zero value is invalid.

## UUIDv7 (`kernel/uuidv7`)

Generated with RFC 9562 layout (48-bit ms timestamp). An injectable `Generator` interface (`New() uuid.UUID`) with a deterministic fake for tests. Monotonic within one process.

## Clock (`kernel/clock`)

`interface { Now() time.Time }`. `RealClock` returns UTC. `FakeClock` with `Set`/`Advance` for tests.

## ProblemDocument (presentation)

| Field | Type | Rules |
|---|---|---|
| `type` | URI | `https://smartfinance.ir/problems/<slug>`. Slugs are stable: `validation-failed`, `not-found`, `conflict`, `unauthorized`, `forbidden`, `method-not-allowed`, `internal-error` |
| `title` | string | Localized (`fa` default, `en`) |
| `status` | int | 400–599, equals the HTTP status |
| `detail` | string? | Localized; never a stack trace, SQL, hostname, or internal error text |
| `instance` | string | Request path |
| `request_id` | string | Same value as the `X-Request-Id` response header |
| `invalid_params[]` | `{name, reason}` | Only for `validation-failed`; `name` is the JSON path |

Mapping from typed domain exceptions (`domain/exceptions`): `ValidationError`→422, `NotFoundError`→404, `ConflictError`→409, `UnauthorizedError`→401, `ForbiddenError`→403, anything else / panic→500 `internal-error`.

## RequestContext

| Field | Source | Rules |
|---|---|---|
| `request_id` | `X-Request-Id` header if it matches `^[A-Za-z0-9-]{8,64}$`, else new UUIDv7 | Echoed in response header, problem documents, every log line, gRPC metadata `x-request-id` |
| `traceparent` | W3C header or generated | Forwarded on gRPC metadata |
| `locale` | `Accept-Language` | `fa` (default) or `en` |

## HealthReport

`Liveness {status: "alive"}`. `Readiness {status: ready|degraded|not_ready, checks: map[name]ok|degraded|fail}`.

| Status | Condition |
|---|---|
| `ready` | All checks `ok` |
| `degraded` | DB `ok`, an optional check (AI) is `degraded`/`fail` → HTTP 200 |
| `not_ready` | A required check (DB) is `fail` → HTTP 503 |

## LocalVault (mobile)

State machine for the encrypted local database:

```text
[uninitialized] --first launch: generate 32-byte key, store in Keystore, create DB--> [open]
[uninitialized] --DB file exists, key found, PRAGMA key ok--> [open]
[uninitialized] --DB file exists, key missing or wrong--> [keyUnavailable]   (file never deleted; 005 handles UX)
[uninitialized] --SQLCipher not linked (cipher_version empty)--> [cipherMissing] (fail closed, no plaintext DB)
```

The key never leaves secure storage except to open the DB. It is never logged, never sent over the network, and never put in Riverpod state.

## Database schemas (INV-5)

| Schema | Owner role | Used by | 001 contents |
|---|---|---|---|
| `core` | `sf_core` | core-api, core-worker, core-migrate | `schema_migrations` (golang-migrate) + baseline no-op |
| `ai` | `sf_ai` | ai-api, ai-worker | empty |

No grants across schemas. `public` schema is closed to `PUBLIC`.
