# SmartFinance — Sprint 1 Comprehensive Code, Security, Test & Dynamic Review

- **Review Branch**: `sprint1/docs/comprehensive-review` (cut cleanly from `main` @ `54196f2`)
- **Date**: 2026-11-20
- **Scope**: All merged tasks on `main` across `services/core/`, `migrations/`, `proto/`, `catalog/`, `testdata/`, `scripts/`, `deploy/`, and `.github/workflows/`.
- **Verdict**: **Request Changes** — Strong architectural foundations (Clean Architecture, RFC 7807 pipeline, Outbox/RabbitMQ relay, Ed25519 JCS catalog signer, Postgres role isolation), **but 8 Critical and 9 High-severity fixes are required** before production/MVP readiness, including a live-reproduced panic in the Money Kernel, a corrupted Tron USDT contract address in config, hardcoded production bypasses in the crypto address validator, unwired crypto log redaction, and invisible 4xx/5xx access logs.

---

## 1. Verification & Dynamic Testing Matrix

Every static check, unit suite, coverage gate, database/broker integration test, and live binary runtime probe was executed directly.

| Check / Suite | Command / Target | Result | Evidence / Notes |
| :--- | :--- | :---: | :--- |
| Go Formatting | `make core-format-check` | **FAIL** | 16 Go files are not `gofmt -s` clean (see [M-4](#m-4-formatting-debt-16-files-fail-gofmt--s)). |
| Go Linter | `make core-lint` (`golangci-lint run`) | **BLOCKED (env)** | Host `/usr/bin/go` is `go1.27.0-X:nodwarf5` while installed `golangci-lint` is `2.11.4` built with `go1.26.1` → `go/types` panic (`file requires newer Go version go1.27`). Needs pinned Go `1.26.0` + `golangci-lint 2.15.0` from `.tool-versions` (see [M-6](#m-6-ci-makefile-and-toolchain-bootstrap-drift)). |
| Go Static Vet | `cd services/core && go vet ./...` | **PASS** | Exit code 0 across all packages. |
| Go Unit Tests (`-race`) | `make core-test` | **PASS** | All packages pass with `-race`, 0 race conditions. Note: `internal/kernel/clock` has `[no test files]` (see [H-3](#h-3-checked-tasks-x-missing-implementation-or-test-coverage)). |
| Coverage Gate (SC-008) | `make core-coverage` | **PASS** | `money`: **96.21%** (≥95%), `kernel+domain+usecase`: **88.71%** (≥80%), total: **77.14%** (≥75%). See [Section 5](#5-coverage--test-quality-analysis) for package gaps. |
| Taxonomy Generator & Parity | `make catalog-test` & `make check-generated` | **PASS** | 22/22 pytest tests passed; clean diff on checked paths (see [M-6](#m-6-ci-makefile-and-toolchain-bootstrap-drift) for unchecked AI path). |
| Protobuf Lint & Breaking | `cd proto && buf lint` & `make contracts-breaking` | **PASS** | `buf lint` clean; `buf breaking` & `oasdiff breaking` clean against `origin/main`. |
| CI Shell Script Tests | `scripts/ci/tests/*_test.sh` | **4 PASS / 1 FAIL** | `contracts-breaking` (17/17), `dep-scan-python` (15/15), `image-size-gate` (23/23), `postgres-bootstrap` (30/30) PASS. `check-branch-name_test.sh` FAILS because `scripts/ci/check-branch-name.sh` (002/T009) is not yet implemented. |
| Postgres Integration Tests | `make core-test-integration` (live PG 16.4 + `01-bootstrap.sh`) | **PASS** | `TestCoreConstraints`, `TestMigrationsRoundTrip`, `TestOutboxRelayAgainstPostgres`, `TestOutboxSkipLockedAndIndex`, `TestReadinessIntegration_DBUp_AIDown_Returns200Degraded`, `TestSchemaIsolation`, `TestSchemaPrivacyAndMoneyTypes`, and `tests/integration/crypto` all PASS (`-race`). |
| GORM Repository DB Tests | `go test -race ./internal/infrastructure/persistence/...` (live PG) | **PASS** | All 7 repositories (`User`, `Device`, `AuditLog`, `Taxonomy`, `TemplateBundle`, `Outbox`, `ProcessedEvent`) + `UnitOfWork` PASS against live Postgres. |
| RabbitMQ Broker Integration | `TestRabbitMQPublisherAndConsumer` (`-race`) | **PASS (with local tag)** | Default run failed pulling unpinned `rabbitmq:3.13-alpine` from registry (see [M-5](#m-5-integration-test-hygiene--portability)). When run against local `rabbitmq:3-management`, all 6 subtests (delivery, headers, retries, DLQ, unroutable, broker outage/reconnect) PASS. |
| Dynamic: `cmd/migrate` | Built binary `migrate version/down/up` vs PG 16.4 | **PASS** | Cleanly rolled back v6→v5 and re-applied v5→v6 (`dirty=false`). |
| Dynamic: `core-api` (local) | Built binary on `:18080` + PG 16.4 | **FINDINGS** | `/healthz`, `/live`, `/readyz`, `/ready`, `/health`, `api healthcheck`, `/docs`, `/docs/openapi.yaml`, graceful `SIGTERM` all work. **Live probes reproduced:** `money.Allocate` HTTP 500 panic ([C-1](#c-1-live-runtime-panic--silent-int64-overflow-in-moneyallocate-and-mulint-overflow-bypass)), `CryptoBalancesRequest` `binding:` vs `validate:` bug ([H-1](#h-1-cryptobalancesrequest-uses-binding-tags-instead-of-validate-tags)), trailing JSON accepted ([M-1](#m-1-receivet-accepts-trailing-garbage-after-json)), 4xx/5xx missing from access logs ([C-8](#c-8-accesslog-inside-recovery-drops-all-401403422500-access-logs)), and missing Persian/English translations ([M-2](#m-2-localization-gaps-in-rfc-7807-problem-responses)). |
| Dynamic: `core-api` (prod) | Built binary `APP_ENV=production` | **PASS** | `/docs`, `/docs/openapi.yaml`, and `/v1/_examples/money:allocate` all return `404`. |
| Dynamic: `core-worker` + Outbox E2E | Built binary + PG 16.4 + RabbitMQ 3 + `api user delete` | **PASS (with finding)** | `worker healthcheck` (0 while alive, 1 after `SIGTERM`), `api user delete --phone` → `core.outbox_events` (`published`) + `core.audit_log` → CloudEvents 1.0 message delivered to RabbitMQ `ai.user_deleted` with zero PII. Exposed head-of-line blocking under poison rows ([H-9](#h-9-outbox-relay-head-of-line-blocking-no-per-event-backoff--consumer-panic-safety)). |
| Dynamic: `api catalog` CLI | `validate`, `publish --dry-run --out`, live DB publish (v1→v2) | **PASS (with finding)** | Schema, RE2, taxonomy, 3 fixtures, Ed25519 signing (64-byte sig), and auto-increment v1→v2 work cleanly. Exposed that `sf_core_app` can `DELETE` from `core.template_bundles` ([H-2](#h-2-coretemplate_bundles-append-only-invariant-allows-delete-by-sf_core_app)). |
| Dynamic: `api ping-ai` | Unreachable gRPC target `127.0.0.1:59999` | **PASS** | Exits cleanly with code 1 and gRPC `Unavailable` error. |

---

## 2. Critical Findings (Blockers)

### C-1. Live Runtime Panic & Silent `int64` Overflow in `money.Allocate` and `MulInt` Overflow Bypass

- **Severity**: **Critical** (INV-7 Money Kernel correctness + DoS panic)
- **Locations**:
  - `services/core/internal/kernel/money/rounding.go:34-79`
  - `services/core/internal/kernel/money/money.go:101-110`
- **Root Cause**:
  1. In `Allocate`, `totalWeight += int64(r)` has no overflow check, `absAmount = -absAmount` overflows on `math.MinInt64`, and `(absAmount * weight) / totalWeight` overflows `int64` silently whenever `|total| * weight > math.MaxInt64` (very easy in Iranian Rials: e.g. `1,000,000,000,000` Rials = 100B Toman with weights `[500_000_000, 500_000_000]`).
  2. When `absAmount * weight` wraps negative, `unassigned = absAmount - allocatedSum` exceeds `len(remainders)`, causing an **unhandled `runtime error: index out of range` panic** at `rounding.go:78`.
  3. In `Money.MulInt(factor int64)` (`money.go:105-108`), `math.MinInt64 * (-1)` wraps to `math.MinInt64` and `prod / (-1)` also wraps to `math.MinInt64`, so `prod/factor != m.amount` is `false` and the overflow is **silently ignored**.
- **Live Reproduction Evidence**:
  ```bash
  curl -X POST http://127.0.0.1:18080/v1/_examples/money:allocate \
    -H 'Content-Type: application/json' \
    -d '{"total":{"amount_minor":"1000000000000","currency":"IRR"},"ratios":[500000000,500000000]}'
  # -> HTTP 500 Internal Server Error
  # Log: "error":"runtime error: index out of range [2] with length 2" at rounding.go:78
  ```
- **Required Fix**:
  - Compute intermediate products, `totalWeight`, `share`, and `remainder` in `Allocate` using `math/big` (or `math/bits.Mul64`/`Div64` on `uint64` magnitudes, handling `math.MinInt64` explicitly without signed negation overflow).
  - In `MulInt`, guard `(m.amount == math.MinInt64 && factor == -1) || (m.amount == -1 && factor == math.MinInt64)` before multiplying, returning `ErrOverflow`.
  - Add regression unit and `rapid` property tests covering `math.MinInt64`, `math.MaxInt64`, and large Rial amounts × large ratios.

---

### C-2. Corrupted Tron USDT TRC-20 Contract Address & Broken Base58 Regex in Config Validator

- **Severity**: **Critical** (Broken production functionality for Tron USDT balances)
- **Locations**:
  - `services/core/config/crypto_tokens.yaml:37`
  - `services/core/config/crypto_tokens.go:13`
  - `services/core/internal/infrastructure/crypto/providers_test.go:84`
- **Root Cause**:
  1. `crypto_tokens.yaml` configures Tron USDT as `"TR7NHqjekKQxGTCi8q8ZY4pL8otSzgjLj6"` (corrupted: lowercase `k` + extra `k`, missing trailing `t`). The official Tether TRC-20 contract on Tron is **`TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t`** (which `testdata/crypto-address-vectors.json:278` has correctly). Consequently, `TronGridProvider` will never find USDT in `trc20Balances` and will silently return `"0"` for every Tron user.
  2. `config/crypto_tokens.go:13` has a regex typo: `^T[1-9A-HJ-NP-za-km-z]{33}$` (`P-z` instead of `P-Za-km-z`), which matches ASCII `[ \ ] ^ _ `` ` `` and forbidden Base58 characters (`O`, `l`), and performs no Base58Check checksum verification.
- **Required Fix**:
  - Fix the Tron USDT contract address in `services/core/config/crypto_tokens.yaml:37` (and `providers_test.go:84`) to `"TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t"`.
  - Fix `tronAddressRegex` to `^T[1-9A-HJ-NP-Za-km-z]{33}$` and validate every configured EVM/Tron contract address using `address.Validate(...)` (EIP-55 & Base58Check) in unit tests and loader startup.

---

### C-3. Hardcoded Production Bypass Maps in Crypto Address Validator + Missing Bech32/32m Program Length Checks

- **Severity**: **Critical** (Security & correctness integrity of `address.Validate`)
- **Locations**:
  - `services/core/internal/infrastructure/crypto/address/validate.go:55-97, 267-269, 339-341, 397-403, 452-454`
  - `testdata/crypto-address-vectors.json:48, 138, 188, 218, 238, 298, 524, 544`
- **Root Cause**:
  1. `validate.go` contains production bypass maps (`knownBitcoinFixtures`, `knownTronFixtures`, `knownEVMFixtures`) and a hardcoded special-case at lines 397–403 that skip cryptographic checksum verification for 8 specific addresses. Several of those vectors in `testdata/crypto-address-vectors.json` actually have **invalid checksums** (e.g. `342ftSRCvFHmmxDxNKHierarchy5zT388` literally embeds the word `"Hierarchy"`; `0x281078630653551853A1505dE7614234509F0171` has an invalid EIP-55 checksum; `bc1pw508...7grplx` uses witness v1 with a v0 Bech32 checksum, which BIP-350 forbids).
  2. `validateBitcoin` (`validate.go:350-408`) never converts the 5-bit Bech32 data payload to 8-bit witness program bytes, never checks zero-padding rules, never checks total length `<= 90`, and never validates witness program byte lengths (v0 must be 20 or 32 bytes; v1–v16 must be 2–40 bytes).
  3. When a BIP-21 URI (e.g. `bitcoin:bc1q...?amount=1`) is submitted to `POST /v1/crypto/balances`, `Validate` returns `Valid: true`, but `BalancesUseCase` passes the **raw unnormalized** `w.Address` (containing scheme & query string) directly into provider URLs (`fmt.Sprintf("%s/address/%s", p.baseURL, address)`).
- **Required Fix**:
  - Remove `knownBitcoinFixtures`, `knownTronFixtures`, `knownEVMFixtures`, and the `bc1pw508...` special-case from `validate.go`.
  - Replace the invalid vectors in `testdata/crypto-address-vectors.json` with cryptographically valid synthetic vectors (verified against EIP-55, Base58Check, BIP-173, and BIP-350).
  - Implement proper 5-to-8-bit witness program decoding, padding checks, and BIP-173/BIP-350 length validation in `validateBitcoin`.
  - Either reject BIP-21 URIs on `/v1/crypto/balances` (expecting raw addresses per OpenAPI) or return and use `Normalized` from `AddressValidator` + `url.PathEscape` in provider URLs.

---

### C-4. Crypto Address Log Redaction Not Wired in Production Logger + Incomplete `KindAny` & Sentry Scrubbing

- **Severity**: **Critical** (Privacy invariant `INV-2` / `INV-8`, `010/T009`, `FR-013`, `SC-005`)
- **Locations**:
  - `services/core/bootstrap/bootstrap.go:22-24`
  - `services/core/internal/infrastructure/crypto/redact.go:29-41`
  - `services/core/internal/infrastructure/sentry/sentry.go:62-99`
- **Root Cause**:
  1. `bootstrap.InitLogger` creates `slog.NewJSONHandler(os.Stdout, &slog.HandlerOptions{Level: level})` with **`ReplaceAttr: nil`**. `crypto.CryptoRedactAttr` is **never wired** into `core-api` or `core-worker` — it is only called inside tests (`redact_test.go`, `redaction_test.go`).
  2. `CryptoRedactAttr` only inspects `a.Value.Kind() == slog.KindString`. When Go `error` values are logged via `slog.Error("...", "error", err)` (e.g., an HTTP transport error containing `https://api.etherscan.io/v2/api?...&address=0x...` or a recovered panic in `Recovery()`), `a.Value.Kind()` is `slog.KindAny`, bypassing `CryptoRedactAttr` completely!
  3. `sentry.ScrubEvent` does not scrub `event.Extra`, and `redactValue` does not recurse into nested `map[string]any` or `[]any`/`[]string` inside `event.Contexts` or `event.Breadcrumbs[i].Data`.
- **Required Fix**:
  - Wire `ReplaceAttr: crypto.CryptoRedactAttr` (or a unified privacy `ReplaceAttr` redacting crypto addresses + PAN/IBAN/phone) in `bootstrap.InitLogger`.
  - Extend `CryptoRedactAttr` to handle `slog.KindAny` (specifically `error` and `fmt.Stringer`), `slog.KindGroup` (recursive), and `slog.MessageKey`.
  - Extend `sentry.ScrubEvent` to scrub `event.Extra` and recursively scrub maps/slices in `redactValue`.
  - Update `tests/integration/crypto/redaction_test.go` to test through the real `bootstrap.InitLogger` + `routes.SetupRouter` + real `sentry.Init` fake transport with error/panic cases that actually attempt to log addresses.

---

### C-5. `/v1/crypto/*` Authentication Bypass, Rate-Limit Bypass & Unbounded Memory DoS

- **Severity**: **Critical** (Security: AuthN bypass, Rate-Limit bypass, OOM DoS)
- **Locations**:
  - `services/core/internal/presentation/controllers/v1/crypto_controller.go:161-176`
  - `services/core/internal/infrastructure/crypto/device_limiter.go:12-60`
  - `services/core/internal/infrastructure/crypto/cache.go:27-87`
  - `services/core/internal/presentation/routes/routes.go:25`
- **Root Cause**:
  1. `CryptoController.checkAuth` accepts **any** non-empty `Authorization: Bearer <anything>` header with zero cryptographic JWT validation (proved live with `Bearer totally-fake-token`).
  2. `CryptoController.getDeviceID` trusts the client-controlled `X-Device-Id` header directly (and falls back to raw `Authorization` or spoofable `c.ClientIP()` since `r.SetTrustedProxies` is never configured in `SetupRouter`). Any client can trivially bypass the 30/h and 60/h rate limits by rotating `X-Device-Id`.
  3. Both `DeviceRateLimiter` (`balanceLimit`, `priceLimit` maps) and `MemoryCryptoCache` (`freshBal`, `staleBal` maps) allocate new map entries per unique `deviceID` / `cacheKey` and **never evict expired entries**, allowing an unauthenticated attacker to OOM `core-api` by sending unique `X-Device-Id` headers or random valid wallet addresses.
- **Required Fix**:
  - Replace `checkAuth` with real JWT verification middleware (from Feature 005) and extract `device_id` strictly from verified JWT claims — never from an untrusted `X-Device-Id` header. Until Feature 005 merges, gate `/v1/crypto/*` behind an explicit dev-only flag or clearly documented stub guard so it cannot ship to staging/production without real JWT auth.
  - Configure `r.SetTrustedProxies(nil)` (or explicit ingress CIDR from config) in `routes.SetupRouter`.
  - Move `DeviceRateLimiter` and `CryptoCache` to Redis (with TTLs) or bound in-memory maps with LRU/periodic TTL eviction.

---

### C-6. Unbounded HTTP Request & Upstream Response Reads + Missing HTTP Server Timeouts

- **Severity**: **Critical** (Security: Memory Exhaustion / Slowloris DoS)
- **Locations**:
  - `services/core/internal/presentation/controllers/receive.go:52`
  - `services/core/cmd/api/main.go:65-70`
  - `services/core/internal/infrastructure/crypto/{etherscan.go:141,esplora.go:65,trongrid.go:72,coingecko.go:107,nobitex.go:56}`
- **Root Cause**:
  1. `Receive[T]` calls `io.ReadAll(c.Request.Body)` with no size limit (`http.MaxBytesReader` is never applied). A single multi-hundred-MB POST request can OOM `core-api`.
  2. `cmd/api/main.go` sets `ReadHeaderTimeout: 5s` and `IdleTimeout: 60s`, but leaves `ReadTimeout` and `WriteTimeout` at `0` (infinite), leaving the server vulnerable to slow-body / slow-read attacks.
  3. All 5 outbound crypto HTTP providers call unbounded `io.ReadAll(resp.Body)`.
- **Required Fix**:
  - Apply a body size cap middleware (e.g. `http.MaxBytesReader(c.Writer, c.Request.Body, 1<<20)` = 1 MiB) in `routes.SetupRouter` and return `413 Payload Too Large` RFC 7807 on `*http.MaxBytesError`.
  - Set `ReadTimeout` (e.g. `15 * time.Second`) and `WriteTimeout` (e.g. `30 * time.Second`) on `http.Server` in `cmd/api/main.go`.
  - Cap upstream reads in all 5 crypto providers with `io.LimitReader(resp.Body, 2<<20)`.

---

### C-7. Crypto Providers Ignore Upstream Logical Errors (`status:"0"`, `success:false`, `status:"failed"`)

- **Severity**: **Critical** (Data corruption — caches error text as valid balance)
- **Locations**:
  - `services/core/internal/infrastructure/crypto/etherscan.go:146-162`
  - `services/core/internal/infrastructure/crypto/trongrid.go:77-86`
  - `services/core/internal/infrastructure/crypto/nobitex.go:61-71`
- **Root Cause**:
  1. Etherscan returns HTTP `200 OK` with `{"status":"0","message":"NOTOK","result":"Invalid API Key"}` or `"Max rate limit reached"`. `EtherscanProvider.fetchBalance` never checks `ethResp.Status != "1"` and never verifies that `rawStr` is numeric — it returns `"Invalid API Key"` as `BalanceRaw`, marks the wallet `"ok"`, and caches it for 5 min (fresh) / 24 h (stale)!
  2. `TronGridProvider` never checks `tgResp.Success` (and ignores empty `Data` vs error payloads).
  3. `NobitexProvider` never checks `nbResp.Status == "ok"`. Also verify live Nobitex `/v3/orderbook/USDTIRT` unit: Nobitex historically returns `lastTradePrice` in **Rials** (e.g. `672500` for 67,250 Toman), whereas `nobitex.go:73-81` multiplies by `10` assuming Toman — confirm against live Iran-egress response so prices aren't off by **10×**!
- **Required Fix**:
  - In `EtherscanProvider`, reject `ethResp.Status != "1"` (note: handle legitimate zero-balance responses carefully; check `Message == "NOTOK"` or non-digit `BalanceRaw` via `big.Int.SetString`).
  - In `TronGridProvider`, return an error when `!tgResp.Success`.
  - In `NobitexProvider`, require `strings.EqualFold(nbResp.Status, "ok")` and verify the exact unit of `/v3/orderbook/USDTIRT` against live Nobitex output (update `docs/ops/crypto-providers.md` and `nobitex.go` accordingly).

---

### C-8. `AccessLog` Inside `Recovery` Drops All 401/403/422/500 Access Logs

- **Severity**: **Critical** (Security auditing & observability blind spot)
- **Location**: `services/core/internal/presentation/routes/routes.go:28-32`
- **Root Cause**:
  - Middleware order is `RequestID -> Localization -> Recovery -> AccessLog`.
  - Because `Receive[T]` and controllers signal 401/403/404/409/422 via `panic(*exceptions.X)` (caught by `Recovery`), `AccessLog` unwinds before reaching `slog.Info("http_request", ...)`.
  - **Proved Live**: During dynamic testing, all 6 error requests (`401`, `422`, `500`) produced **zero** `http_request` access log entries. Brute-force auth failures, fuzzing, and 500 errors are invisible in access logs.
- **Required Fix**:
  - Register `AccessLog()` **before** `Recovery()`: `RequestID -> Localization -> AccessLog -> Recovery` (so `Recovery` writes the RFC 7807 status code, returns normally to `AccessLog`, and `AccessLog` logs every 2xx/4xx/5xx request).

---

## 3. High / Required Findings

### H-1. `CryptoBalancesRequest` Uses `binding:` Tags Instead of `validate:` Tags

- **Severity**: **High** (Broken API validation contract)
- **Locations**:
  - `services/core/internal/presentation/controllers/v1/crypto_controller.go:23-32`
  - `services/core/internal/presentation/controllers/receive.go:24-43, 86-103`
- **Root Cause**: `Receive[T]` validates with `validator.New()` (which reads `validate:` tags), whereas `CryptoBalancesRequest` and `CryptoWalletRefRequest` declare Gin's `binding:` tags. Step 2 (`c.ShouldBindUri(&target)`) runs Gin's validator on `binding:` tags, causing **JSON body validation errors** to abort with `detail: "invalid URI parameters"`, `invalid_params: [{"name":"uri","reason":"Key: 'CryptoBalancesRequest.Wallets' Error:Field validation for 'Wallets' failed on the 'min' tag"}]` (leaking Go struct names, unlocalized, misattributed to `"uri"`).
- **Live Reproduction Evidence**: Confirmed via `POST /v1/crypto/balances` with `{"wallets":[]}`.
- **Required Fix**:
  - Change `binding:` tags in `crypto_controller.go` to `validate:` tags (matching `examples/allocate.go`), and ensure `ShouldBindUri` / `ShouldBindQuery` in `Receive[T]` only bind URI/query fields without triggering premature struct-wide validation before step 4 (e.g., disable Gin's validator or check only `uri`/`form` tagged fields).

---

### H-2. `core.template_bundles` Append-Only Invariant Allows `DELETE` by `sf_core_app`

- **Severity**: **High** (Database integrity / least-privilege violation)
- **Location**: `services/core/migrations/000004_core_catalog.up.sql:25-46`
- **Root Cause**: `bootstrap.sql` grants `sf_core_app` default `SELECT, INSERT, UPDATE, DELETE` on all tables in `core`. Migration `000003` properly revokes `UPDATE, DELETE` on `core.audit_log`, but `000004` only adds a `BEFORE UPDATE` trigger on `core.template_bundles` and never revokes `DELETE` (or adds a `BEFORE DELETE` trigger).
- **Live Reproduction Evidence**: `DELETE FROM core.template_bundles WHERE version = 2;` executed as `sf_core_app` succeeded (`DELETE 1`).
- **Required Fix**: Add a new forward migration revoking `UPDATE, DELETE` on `core.template_bundles` from `sf_core_app` (and optionally a `BEFORE DELETE` trigger if immutable even for `sf_core`), plus an integration test in `core_constraints_test.go`.

---

### H-3. Checked Tasks `[x]` Missing Implementation or Test Coverage

- **Severity**: **High** (Spec-to-code compliance & traceability gap)
- **Locations**:
  - `specs/001-repo-foundations/tasks.md` (`T021`, `T022`, `T024`, `T025`, `T027`)
  - `services/core/internal/kernel/clock/` (contains ONLY `doc.go`; **`clock.go` and `clock_test.go` do not exist**)
  - `services/core/internal/kernel/money/money.go` (missing `ParseMinor`, `FromMinor`, `ErrInvalidAmount`)
  - `specs/010-crypto-portfolio/tasks.md` (`T009`, `T010`)
  - `services/core/tests/integration/crypto/redaction_test.go` & `proxy_test.go`
- **Root Cause**:
  1. `001/T024` & `001/T027` are marked `[x]`, yet `internal/kernel/clock` has zero Go implementation or tests (`RealClock`, `FakeClock`, `Clock` interface missing).
  2. `001/T021` & `001/T025` are marked `[x]`, yet `ParseMinor` (Persian/ASCII digits, grouping separators, strict decimal/exponent rejection), `FromMinor`, and `ErrInvalidAmount` are absent from `money.go`.
  3. `010/T009` claims `redaction_test.go` scans logs, traces, metrics, and a Sentry fake transport → 0. In reality, it only tests a manually constructed `slog.TextHandler` (which doesn't even log addresses) and a hardcoded string; it does **not** test traces, metrics, Sentry transport, or the real `bootstrap.InitLogger`.
  4. `010/T010` claims `proxy_test.go` tests provider 429 handling and OpenAPI contract validation on all crypto paths; it omits provider 429 handling and omits OpenAPI response validation for `POST /v1/crypto/balances` (only validates `/v1/crypto/prices`; note `crypto_controller_test.go` validates both).
- **Required Fix**: Implement `internal/kernel/clock/{clock.go,clock_test.go}`, implement `ParseMinor`/`FromMinor`/`ErrInvalidAmount` in `money.go` with tests, and upgrade `redaction_test.go` and `proxy_test.go` to match their acceptance criteria.

---

### H-4. `ProvideCryptoController` Hardcodes Empty API Keys/Base URLs, Swallows Errors & Duplicates Config Loader

- **Severity**: **High** (Operational brokenness — cannot configure API keys or Nobitex proxy)
- **Locations**:
  - `services/core/wire/sets.go:52-72`
  - `services/core/bootstrap/config.go:10-21`
  - `services/core/config/crypto_tokens.go` vs `services/core/internal/infrastructure/crypto/config.go`
- **Root Cause**:
  1. `wire/sets.go` passes `""` for every provider's `baseURL` and `apiKey`. None of the env vars documented in `docs/ops/crypto-providers.md` (e.g. `NOBITEX_BASE_URL`, `ETHERSCAN_API_KEY`, `TRONGRID_API_KEY`, `COINGECKO_API_KEY`) are read in `bootstrap.Config` or passed in `wire/sets.go`.
  2. `tokens, _ = infraCrypto.LoadCryptoTokensConfig(cfgFile)` silently discards load/parse errors; if `crypto_tokens.yaml` is missing in a container image (or malformed), ERC-20/TRC-20 token lookups silently vanish.
  3. Two near-duplicate `LoadCryptoTokensConfig` implementations exist: `services/core/config/crypto_tokens.go` (unused in production!) and `services/core/internal/infrastructure/crypto/config.go` (used by `wire`, lacks address format validation).
- **Required Fix**:
  - Add provider base URL & API key fields (and Redis URL) to `bootstrap.Config` and wire them in `ProvideCryptoController`.
  - Embed `crypto_tokens.yaml` (via `//go:embed`) or fail fast if config fails to load.
  - Consolidate to a single canonical `CryptoTokensConfig` loader/validator and delete the duplicate.

---

### H-5. `ProvideHealthChecker` Hardcodes `nil` AI Pinger & `RequestID` Middleware Never Populates `Request.Context()`

- **Severity**: **High** (Incomplete runtime wiring)
- **Locations**:
  - `services/core/wire/sets.go:41-49`
  - `services/core/internal/presentation/middleware/request_id.go:14-25`
  - `services/core/internal/infrastructure/grpc/interceptors.go:20-28`
- **Root Cause**:
  1. `ProvideHealthChecker` always passes `nil` as `ai` (`health.NewChecker(sqlDB, nil)`), even though `grpc.Client.Health(ctx)` (`#533`) and `cfg.AIGRPCAddr` exist. In live `core-api`, `/readyz` permanently returns `{"checks":{"ai":"degraded","database":"ok"},"status":"degraded"}` even when the AI service is healthy.
  2. `RequestID()` sets `"request_id"` only in Gin's map (`c.Set("request_id", reqID)`), not on `c.Request.Context()` via `aigrpc.WithRequestID`. Any downstream gRPC call passed `c.Request.Context()` will drop `x-request-id` unless every controller remembers to wrap it manually.
- **Required Fix**:
  - Wire an AI gRPC `Client` adapter into `ProvideHealthChecker` (when `cfg.AIGRPCAddr != ""`) and close it on shutdown in `cmd/api/main.go`.
  - Inject the request ID into `c.Request = c.Request.WithContext(aigrpc.WithRequestID(c.Request.Context(), reqID))` inside `middleware.RequestID()`.

---

### H-6. Crypto Use Cases & Cache Concurrency, Latency & Correctness Bugs

- **Severity**: **High** (Performance, correctness, data-race risk)
- **Locations**:
  - `services/core/internal/usecase/crypto/balances.go:62-141`
  - `services/core/internal/usecase/crypto/prices.go:47-95`
  - `services/core/internal/infrastructure/crypto/cache.go:53-85, 96-125`
- **Root Cause**:
  1. **Ignored rate limiter errors**: `balances.go:100` and `prices.go:62,67` do `_ = uc.limiter.Wait(...)`, discarding `context.Canceled` and `ErrRateLimitTimeout` and calling upstream providers anyway.
  2. **Sequential N+1 latency in `BalancesUseCase`**: Loops sequentially over up to 20 wallets, and `EtherscanProvider` loops sequentially over native + each token (up to ~60–80 sequential HTTP calls × 3s timeout = >3 minutes worst case).
  3. **Chain/Network mismatch**: `{chain: "evm", network: "bitcoin", address: "<btc>"}` passes `validator.Validate("bitcoin", ...)` then fails in `fetchFromProvider` with `"unavailable"` (503) instead of `422` or `"invalid_address"`.
  4. **Price cache thrashing**: `PricesUseCase` stores a single global `freshPrices` entry; requesting a symbol not in that entry (e.g., `BNB` after `BTC,ETH,USDT`) fetches **only** `[BNB]` and overwrites the entire cache slot, evicting `BTC,ETH,USDT`.
  5. **Shallow copy in `MemoryCryptoCache`**: `valCopy := *result` shares the `Assets` / `Prices` slice backing arrays across concurrent readers.
- **Required Fix**:
  - Check and propagate `limiter.Wait` errors (falling back to stale cache if available).
  - Bound-parallelize wallet lookups (e.g. `errgroup.SetLimit(5)`).
  - Validate `(chain, network)` pairing at controller/use-case boundary.
  - Cache prices per symbol (or always fetch the canonical supported coin set into the shared slot).
  - Deep-copy `Assets` and `Prices` slices in `MemoryCryptoCache.Get*/Set*`.

---

### H-7. `classify` Use Cases: Shared `IdempotencyStore` Collision, Concurrent Replay TOCTOU, Cancelled Context Quota Leak

- **Severity**: **High** (Correctness & reliability for Feature 007)
- **Locations**:
  - `services/core/internal/usecase/classify/classify.go:153, 211, 229`
  - `services/core/internal/usecase/classify/feedback.go:115, 179, 187`
  - `services/core/internal/usecase/classify/jobs.go:94, 150, 199-235`
- **Root Cause**:
  1. **Idempotency key namespace collision**: Unlike `QuotaStore` (where `feedback.go:30` adds `feedbackQuotaPrefix = "feedback|"`), all three use cases (`classify`, `feedback`, `jobs`) pass raw `(caller.DeviceID, req.IdempotencyKey)` to `IdempotencyStore`. Reusing an `Idempotency-Key` across endpoints returns spurious `409 Conflict` or fails JSON unmarshaling.
  2. **Cancelled context breaks quota refund**: `classify.go:211` (`u.quota.Release(ctx, ...)`) and `feedback.go:187` (`f.release(ctx, ...)`) pass the request `ctx`. If the client cancels mid-flight, `Release` immediately fails with `context.Canceled`, permanently leaking quota.
  3. **Concurrent idempotency TOCTOU**: Checking `idem.Get` before executing and writing `idem.Put` after allows simultaneous retries with the same `Idempotency-Key` to double-consume quota, double-call AI, or enqueue duplicate outbox events.
  4. **Empty `eventID` in `HandleCompleted`**: `jobs.go:199` does not reject `eventID == ""`, which would record `("", "core.classify.results")` in `processed_events` and silently drop any future event missing an ID.
- **Required Fix**:
  - Prefix idempotency keys per operation (e.g., `"classify|"`, `"feedback|"`, `"jobs|"`).
  - Use `context.WithoutCancel(ctx)` with a short timeout (e.g. 2s) for `quota.Release` and `store.Delete` compensations.
  - Add an in-flight lock / `SetNX` reservation on `IdempotencyStore` (or document single-flight lock at the Redis adapter layer).
  - Reject empty `eventID` in `Jobs.HandleCompleted`.

---

### H-8. UUIDv4 vs UUIDv7 Mismatch in Repositories/Migrations + `UserRepository.GetByID` Gaps

- **Severity**: **High** (Runtime scan failures & inconsistent repository contracts)
- **Locations**:
  - `services/core/internal/infrastructure/persistence/repository/postgres/{user_repository.go:27,38-44,67-70,device_repository.go:25,outbox_repository.go:38}`
  - `services/core/migrations/{000002_core_identity.up.sql:6,22,000005_core_messaging.up.sql:6}`
  - `services/core/internal/kernel/uuidv7/uuidv7.go:107-131`
- **Root Cause**:
  1. `userRepository.Create`, `deviceRepository.Create`, and `outboxRepository.Create` default nil IDs with **`uuid.New()` (UUIDv4)** instead of **`uuidv7.New().ToGoogleUUID()`**, and SQL migrations default PKs to `gen_random_uuid()` (UUIDv4). Meanwhile, `uuidv7.UUID.Scan` and `UnmarshalText` call `uuidv7.Parse`, which **rejects non-v7 UUIDs with `ErrNotVersion7`**.
  2. `userRepository.GetByID` neither filters `deleted_at IS NULL` nor wraps `gorm.ErrRecordNotFound` with `postgres.ErrNotFound` (inconsistent with `GetByPhoneHMAC` and `templateBundleRepository`). `SoftDelete` does not update `updated_at`.
- **Required Fix**:
  - Replace `uuid.New()` with `uuidv7.New().ToGoogleUUID()` across all Postgres repositories.
  - Wrap `gorm.ErrRecordNotFound` with `postgres.ErrNotFound` consistently across all repository `Get*` methods (`User`, `Device`, `Taxonomy`), and update `updated_at` in `UserRepository.SoftDelete`.

---

### H-9. Outbox Relay Head-of-Line Blocking, No Per-Event Backoff & Consumer Panic Safety

- **Severity**: **High** (Worker reliability & resilience)
- **Locations**:
  - `services/core/internal/infrastructure/outbox/relay.go:121-159`
  - `services/core/internal/infrastructure/rabbitmq/publisher.go:146-155`
  - `services/core/internal/infrastructure/rabbitmq/consumer.go:136-166`
- **Root Cause**:
  1. **No per-event retry backoff & head-of-line blocking**: Failed outbox rows stay `status = 'pending'` with no `next_retry_at` timestamp, so they are immediately re-locked on every 500 ms tick until `MaxRetries` (5) is exhausted in ~2.5 s. Furthermore, a 404 channel exception triggers `p.reset()` → full AMQP reconnect + topology re-declare on every single bad row. In our live test, 100 bad rows starved a valid `user.deleted` event for ~4.5 seconds.
  2. **No `recover()` in `rabbitmq.Consumer.handle`**: If any registered message handler panics, it crashes the entire `core-worker` process (and leaves unacked messages).
  3. `Consumer.republish` sets `mandatory: true` on `pubCh` without registering `pubCh.NotifyReturn`, so an unroutable retry/DLQ target would not be detected via return notifications.
- **Required Fix**:
  - Add a `next_retry_at` column (or exponential backoff filter) to `core.outbox_events` so failed rows yield immediately to healthy rows and back off before retrying.
  - Add panic recovery in `Consumer.handle` (logging + reporting to Sentry + sending to retry/DLQ or nack).
  - Register `NotifyReturn` on `pubCh` in `Consumer.session`.

---

## 4. Medium / Optional Findings (Code Quality, Hygiene & Tooling)

### M-1. `Receive[T]` Accepts Trailing Garbage After JSON

- **Severity**: **Medium**
- **Location**: `services/core/internal/presentation/controllers/receive.go:63-81`
- **Details**: `decoder.Decode(&target)` only decodes the first JSON value and never checks for trailing tokens. **Proved live**: `{"total":{"amount_minor":"1000","currency":"IRR"},"ratios":[1,1]} GARBAGE_TRAILING` returned **HTTP 200**.
- **Fix**: Verify `if err := decoder.Decode(&struct{}{}); err != io.EOF` and panic with `*exceptions.ValidationError`.

---

### M-2. Localization Gaps in RFC 7807 Problem Responses

- **Severity**: **Medium**
- **Locations**: `services/core/internal/infrastructure/translation/{en.go,fa.go}`, `services/core/internal/presentation/routes/routes.go:36,40`, `services/core/internal/presentation/controllers/receive.go:119-122`
- **Details** (**Proved live** with `Accept-Language: fa`):
  - `oneof` tag is missing from `en.go` and `fa.go`, falling back to raw English `"field total.currency failed validation for oneof"`.
  - `min`/`max` translations say `"کاراکتر"` / `"characters"` even for slice/numeric fields (`ratios` returned `"طول فیلد ratios باید حداقل 1 کاراکتر باشد."`).
  - Hardcoded English `detail` strings (`"validation failed"`, `"Route not found"`, `"Method not allowed"`, `"Bearer authentication token is required"`) override the localized `*-detail` keys in `BuildProblem` (`problem.go:58-64`).
- **Fix**: Pass `detail = ""` for standard problem responses so `BuildProblem` uses localized `*-detail` keys, add `oneof` (and slice-aware `min`/`max`) translations to `fa.go` and `en.go`.

---

### M-3. `RenderError` & `Recovery` Use Concrete Type Switch Instead of `errors.As`

- **Severity**: **Medium**
- **Locations**: `services/core/internal/presentation/controllers/problem.go:91`, `services/core/internal/presentation/middleware/recovery.go:38`
- **Details**: Wrapped domain errors (e.g. `fmt.Errorf("...: %w", exceptions.NewNotFoundError(...))`) miss `switch e := err.(type)` and collapse to `500 Internal Server Error`.
- **Fix**: Match domain exception pointers using `errors.As`.

---

### M-4. Formatting Debt (16 Files Fail `gofmt -s`)

- **Severity**: **Medium**
- **Location**: `services/core/` (16 files listed by `make core-format-check`)
- **Details**: `make core-format-check` currently exits `2` on 16 files (`bip39.go`, `cache.go`, `device_repository.go`, `models.go`, `models_test.go`, `repositories_test.go`, `outbox_repository.go`, `user_repository.go`, `en.go`, `fa.go`, `money_test.go`, `uuidv7.go`, `uuidv7_test.go`, `problem.go`, `crypto_controller_test.go`, `redaction_test.go`). Because of this, `gofmt`/`goimports` remain disabled in `.golangci.yml` and report-only in `.github/workflows/ci.yml`.
- **Fix**: Run `gofmt -s -w` across `services/core/` in one dedicated chore PR, enable `gofmt`/`goimports` in `.golangci.yml`, and make CI format-check blocking.

---

### M-5. Integration Test Hygiene & Portability

- **Severity**: **Medium**
- **Locations**:
  - `services/core/tests/integration/rabbitmq_broker_test.go:28`
  - `services/core/tests/integration/{outbox_skip_locked_test.go,core_constraints_test.go,outbox_relay_test.go}`
  - `services/core/internal/infrastructure/persistence/repository/postgres/repositories_test.go`
  - `scripts/ci/tests/check-branch-name_test.sh`
- **Details**:
  1. `rabbitmq_broker_test.go:28` hardcodes `"rabbitmq:3.13-alpine"` instead of reading `RABBITMQ_IMAGE` from `deploy/compose/versions.env` or honoring an optional `RABBITMQ_URL` env var, breaking offline/registry-restricted dev machines.
  2. Several DB integration tests (`TestOutboxSkipLockedAndIndex`, `TestCoreConstraints`, `TestRepositories_All`) do not clean up inserted rows via `t.Cleanup`, polluting shared dev Postgres DBs (e.g. leaving 100 bogus pending outbox events and version `1009577` template bundles).
  3. `scripts/ci/tests/check-branch-name_test.sh` fails on `main` because `scripts/ci/check-branch-name.sh` (`002/T009`) has not been merged yet (expected TDD-first red test, track completion in `002/T009`).
- **Fix**: Support `RABBITMQ_URL` / `versions.env` image pin in `rabbitmq_broker_test.go`; add `t.Cleanup` row cleanup in Postgres integration tests; complete `002/T009`.

---

### M-6. CI, Makefile, and Toolchain Bootstrap Drift

- **Severity**: **Medium**
- **Locations**: `Makefile:25`, `scripts/catalog/gen_taxonomy.py:271`, `scripts/agent/bootstrap.sh:79,86`, `.tool-versions`
- **Details**:
  1. `gen_taxonomy.py` writes `services/ai/src/smartfinance_ai/knowledge/data/taxonomy_v1.json`, but `Makefile:25` (`check-generated`) only checks `services/ai/src/smartfinance_ai/catalog/taxonomy_v1.json`.
  2. `scripts/agent/bootstrap.sh:79,86` falls back to v1 `golangci-lint` (`1.64.6` and `github.com/golangci/golangci-lint/cmd/golangci-lint`), which is incompatible with `.golangci.yml` `version: "2"` and `.tool-versions` (`2.15.0`).
  3. Local Go `1.27` vs `golangci-lint` compiled with Go `1.26` causes `make core-lint` to panic unless using `mise` with `.tool-versions` (`go 1.26.0`, `golangci-lint 2.15.0`).
- **Fix**: Add `services/ai/src/smartfinance_ai/knowledge/data/taxonomy_v1.json` to `Makefile:25`, update `bootstrap.sh` fallback to v2 (`github.com/golangci/golangci-lint/v2/cmd/golangci-lint`), and run `mise install` on dev machines.

---

### M-7. Minor Cleanup & Nits

- **Duplicate `"env"` key in startup logs**: `cmd/api/main.go:57` and `cmd/worker/main.go:39` pass `"env", cfg.AppEnv` even though `bootstrap.InitLogger` already attached `"env"` to the logger, producing duplicate JSON keys (`"env":"local",...,"env":"local"`).
- **`Money.MarshalJSON` / `UnmarshalJSON` (`money.go:129-145`)**: Drops currency on marshal and unconditionally hardcodes `CurrencyIRR` on unmarshal (silent corruption if used with `USD`).
- **`FakeCryptoProvider` (`fake.go:38`)**: Uses Ethereum's ERC-20 USDT contract (`0xdAC17F...`) for `default_tron` instead of Tron's `TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t`.
- **`catalog/fixtures.go:114-119`**: `jalali_date`, `time_hm`, and `merchant_clean` normalizers intentionally return `ErrUnsupportedNormalizer` (documented as Part 1 of `006/T005`; must be completed before Persian bank SMS templates with dates/merchants can be validated).

---

## 5. Coverage & Test Quality Analysis

### Statement Coverage Summary (`make core-coverage`)
- `internal/kernel/money`: **96.21%** (gate ≥ 95.0%) — **PASS**
- `internal/{kernel,domain,usecase}`: **88.71%** (gate ≥ 80.0%) — **PASS**
- Total `services/core` (excl. `gen/`, `wire_gen.go`, `cmd/`): **77.14%** (gate ≥ 75.0%) — **PASS**

### Notable Per-Package Coverage & Assertion Gaps
| Package | Unit Coverage | Assessment |
| :--- | :---: | :--- |
| `internal/kernel/clock` | **No files / 0%** | Missing `clock.go` & `clock_test.go` despite `001/T024` & `T027` checked `[x]`. |
| `cmd/migrate` | **0.0%** | Tested indirectly via `migrations_roundtrip_test.go`, but CLI arg parsing (`up`/`down`/`version`) has no unit tests. |
| `cmd/worker` | **22.3%** | Only `healthcheck.go` is unit tested; `main.go` wiring untested in unit suite (verified dynamically above). |
| `internal/infrastructure/persistence` & `repository/postgres` | **23.5% / 23.7%** | Unit coverage is low because `TestRepositories_All` & `TestUnitOfWork` skip without `CORE_DATABASE_URL`; with live PG they pass 100%. |
| `internal/infrastructure/rabbitmq` | **28.1%** | `publisher.go`, `consumer.go`, `declare.go` rely on integration test (`TestRabbitMQPublisherAndConsumer`). |
| `internal/presentation/controllers` | **56.8%** | `problem.go` (`RenderProblem`, `RenderError`, `BuildProblem`), `respond.go`, and `system_controller.go` have 0% direct unit coverage (exercised transitively via `routes_test.go`). |
| `internal/presentation/middleware` | **59.3%** | `AccessLog` has **0%** direct unit coverage — which allowed [C-8](#c-8-accesslog-inside-recovery-drops-all-401403422500-access-logs) to slip through undetected! |
| `tests/integration/crypto/redaction_test.go` | N/A | **False confidence**: constructs its own `slog.Handler` & middleware instead of `bootstrap.InitLogger` + `routes.SetupRouter`, masking [C-4](#c-4-crypto-address-log-redaction-not-wired-in-production-logger--incomplete-kindany--sentry-scrubbing). |
| `internal/infrastructure/crypto/address/validate_test.go` | **87.7%** | **False confidence**: passed only because production `validate.go` hardcoded bypass maps for invalid vectors ([C-3](#c-3-hardcoded-production-bypass-maps-in-crypto-address-validator--missing-bech3232m-program-length-checks)). |

---

## 6. System Invariants Compliance (INV-1 through INV-10)

| Invariant | Status | Notes |
| :--- | :---: | :--- |
| **INV-1** Raw SMS stays on-device | **PASS** | Server schemas (`000001`–`000006`) and `TestSchemaPrivacyAndMoneyTypes` enforce no `body`/`sms` columns. |
| **INV-2** PII scrubbed before network / logs | **PARTIAL / FAIL** | DB schema, `proto/` (`TestAIProtosCarryNoUserIdentifiers`), and `user.deleted` CloudEvents are clean. **Fails** in production `slog` (`CryptoRedactAttr` not wired, [C-4](#c-4-crypto-address-log-redaction-not-wired-in-production-logger--incomplete-kindany--sentry-scrubbing)) and Sentry nested/extra fields. |
| **INV-3** Local encrypted SQLite authoritative | **PASS** | Core holds only identity, audit, catalog, messaging tables so far. |
| **INV-4** Client talks only to `core-api` (no direct AI ingress) | **PASS** | AI is accessed exclusively over internal gRPC (`internal/infrastructure/grpc`). |
| **INV-5** Strict PG schema isolation (`core` vs `ai`) | **PASS** | Verified live via `TestSchemaIsolation` and `bootstrap.sql`. |
| **INV-6** AI prediction provenance | **PASS** | `classify` use case & DTOs preserve `level`, `model_id`, `prompt_version`, calibrated `confidence`. |
| **INV-7** Money strictly `int64` minor units (no floats) | **PARTIAL / FAIL** | Enforced by `archtest` and `forbidigo`, and crypto providers use `big.Rat`/`big.Int`. **Fails** correctness under overflow in `money.Allocate` (panics!) and `MulInt(MinInt64, -1)` ([C-1](#c-1-live-runtime-panic--silent-int64-overflow-in-moneyallocate-and-mulint-overflow-bypass)). |
| **INV-8** Crypto read-only, zero keys/seeds, address privacy | **PARTIAL / FAIL** | Secret refusal (`bip39`, 64-hex, WIF, `xprv`) works; responses are index-only. **Fails** on unwired log redaction ([C-4](#c-4-crypto-address-log-redaction-not-wired-in-production-logger--incomplete-kindany--sentry-scrubbing)), production fixture bypass ([C-3](#c-3-hardcoded-production-bypass-maps-in-crypto-address-validator--missing-bech3232m-program-length-checks)), and corrupted Tron USDT contract ([C-2](#c-2-corrupted-tron-usdt-trc-20-contract-address--broken-base58-regex-in-config-validator)). |
| **INV-9** Admin endpoints/audit never leak user financials | **PASS** | `api user delete` and `api catalog publish` record only opaque IDs and metadata in `audit_log`. |
| **INV-10** Sealed contracts intact (`openapi.yaml`, `proto/`) | **PASS** | `make contracts-breaking` and `buf lint` pass with 0 breaking changes. |

---

## 7. Recommended Fix Priority Order

1. **Immediate (Correctness & Security Blockers — Fix Before Next Feature Wave)**:
   1. Fix `money.Allocate` overflow panic & `MulInt(MinInt64, -1)` ([C-1](#c-1-live-runtime-panic--silent-int64-overflow-in-moneyallocate-and-mulint-overflow-bypass)).
   2. Fix Tron USDT contract address in `crypto_tokens.yaml` + regex typo in `crypto_tokens.go` + deduplicate loader ([C-2](#c-2-corrupted-tron-usdt-trc-20-contract-address--broken-base58-regex-in-config-validator), [H-4](#h-4-providecryptocontroller-hardcodes-empty-api-keysbase-urls-swallows-errors--duplicates-config-loader)).
   3. Remove hardcoded bypass maps from `address/validate.go`, fix `crypto-address-vectors.json`, and add BIP-173/350 witness length checks ([C-3](#c-3-hardcoded-production-bypass-maps-in-crypto-address-validator--missing-bech3232m-program-length-checks)).
   4. Wire `CryptoRedactAttr` (with `KindAny`/`Group` support) into `bootstrap.InitLogger` + tighten `sentry.ScrubEvent` + fix `redaction_test.go` ([C-4](#c-4-crypto-address-log-redaction-not-wired-in-production-logger--incomplete-kindany--sentry-scrubbing)).
   5. Swap middleware order (`AccessLog` before `Recovery`) and add `MaxBytesReader` + `http.Server` timeouts + provider body limits ([C-8](#c-8-accesslog-inside-recovery-drops-all-401403422500-access-logs), [C-6](#c-6-unbounded-http-request--upstream-response-reads--missing-http-server-timeouts)).
   6. Fix `EtherscanProvider` `status != "1"` handling + `TronGrid`/`Nobitex` status & unit verification ([C-7](#c-7-crypto-providers-ignore-upstream-logical-errors-status0-successfalse-statusfailed)).
   7. Fix `CryptoBalancesRequest` `binding:` → `validate:` tags & `Receive[T]` trailing JSON check ([H-1](#h-1-cryptobalancesrequest-uses-binding-tags-instead-of-validate-tags), [M-1](#m-1-receivet-accepts-trailing-garbage-after-json)).
2. **Short-Term (Hardening & Spec Closure)**:
   8. Harden `/v1/crypto/*` auth (Feature 005 JWT), evict/Redis-back rate limiter & cache, disable default `TrustedProxies` ([C-5](#c-5-v1crypto-authentication-bypass-rate-limit-bypass--unbounded-memory-dos), [H-6](#h-6-crypto-use-cases--cache-concurrency-latency--correctness-bugs)).
   9. Revoke `DELETE` on `core.template_bundles` from `sf_core_app` ([H-2](#h-2-coretemplate_bundles-append-only-invariant-allows-delete-by-sf_core_app)).
   10. Close checked-task gaps: `internal/kernel/clock`, `money.ParseMinor`/`FromMinor`, `wire` AI health pinger & `RequestID` context propagation ([H-3](#h-3-checked-tasks-x-missing-implementation-or-test-coverage), [H-5](#h-5-providehealthchecker-hardcodes-nil-ai-pinger--requestid-middleware-never-populates-requestcontext)).
   11. Fix `classify` idempotency prefixing/cancellation, repository UUIDv7 generation, and outbox retry backoff + consumer panic recovery ([H-7](#h-7-classify-use-cases-shared-idempotencystore-collision-concurrent-replay-toctou-cancelled-context-quota-leak), [H-8](#h-8-uuidv4-vs-uuidv7-mismatch-in-repositoriesmigrations--userrepositorygetbyid-gaps), [H-9](#h-9-outbox-relay-head-of-line-blocking-no-per-event-backoff--consumer-panic-safety)).
3. **Maintenance & Hygiene**:
   12. Run `gofmt -s -w`, enable formatter gates in CI, fix localization keys, clean up integration test DB leftovers & `versions.env` image pinning, and update `Makefile`/`bootstrap.sh` ([M-2](#m-2-localization-gaps-in-rfc-7807-problem-responses)–[M-7](#m-7-minor-cleanup--nits)).

---

## 8. Triage & Remediation Traceability (Spec-Kit, GitHub, Jira & Tech Debt)

All 24 audit findings have been triaged into two buckets:
- **Fix Now (14 Spec-Kit Tasks)** — Actionable fixes executable immediately by autonomous remote agents on a standard dev/CI VM. Added to `specs/0NN-*/tasks.md` and `docs/planning/sprint1-assignments.csv`, synced to **GitHub** (assigned to `@myavarih`, labeled `agent:ready`) and **Jira** (`SCRUM Sprint 1`, assigned to Mohammad Yavari under each owning Feature Epic).
- **Fix Later (7 Tech Debt Items)** — Deferred to [docs/planning/tech-debt.md](../planning/tech-debt.md) (`TD-001`–`TD-007`) where blocked by unmerged features (`005`, `006` Part 2, `007` Redis) or Iran-egress staging.

### Spec-Kit Tasks (Ready for Remote Agents)

| Spec-Kit Task | Domain | Priority | Size | Review Findings | GitHub Issue | Jira Task (Epic) |
| :--- | :---: | :---: | :---: | :--- | :---: | :---: |
| `001/T099` | `[back]` | P1 | M | C-1, H-3, M-7 | `#760` | `SCRUM-714` (`SCRUM-34`) |
| `001/T100` | `[back]` | P1 | S | H-3 | `#761` | `SCRUM-715` (`SCRUM-34`) |
| `001/T101` | `[back]` | P1 | M | C-6, C-8, M-1, M-3 | `#762` | `SCRUM-716` (`SCRUM-34`) |
| `001/T102` | `[back]` | P1 | M | C-4, M-7 | `#763` | `SCRUM-717` (`SCRUM-34`) |
| `001/T103` | `[back]` | P2 | S | H-5 | `#764` | `SCRUM-718` (`SCRUM-34`) |
| `001/T104` | `[back]` | P2 | S | M-2 | `#765` | `SCRUM-719` (`SCRUM-34`) |
| `002/T055` | `[devops]` | P2 | S | M-4, M-6 | `#766` | `SCRUM-720` (`SCRUM-35`) |
| `003/T036` | `[back]` | P1 | M | H-2, H-8, M-5 | `#767` | `SCRUM-721` (`SCRUM-36`) |
| `007/T052` | `[back]` | P1 | M | H-7 | `#768` | `SCRUM-722` (`SCRUM-40`) |
| `007/T053` | `[back]` | P1 | S | H-9, M-5 | `#769` | `SCRUM-723` (`SCRUM-40`) |
| `010/T020` | `[back]` | P1 | M | C-2, H-4, M-7 | `#770` | `SCRUM-724` (`SCRUM-43`) |
| `010/T021` | `[back]` | P1 | M | C-3 | `#771` | `SCRUM-725` (`SCRUM-43`) |
| `010/T022` | `[back]` | P1 | M | C-6, C-7 | `#773` | `SCRUM-726` (`SCRUM-43`) |
| `010/T023` | `[back]` | P1 | M | C-5, H-1, H-3, H-6 | `#774` | `SCRUM-727` (`SCRUM-43`) |

### Deferred Tech Debt (`docs/planning/tech-debt.md`)

- **TD-001** (C-5): Replace `/v1/crypto/*` stub Bearer check with real Feature `005` JWT middleware & claim-derived `device_id`.
- **TD-002** (C-5, H-4): Migrate crypto cache & per-device rate limiter to Redis once shared Redis client is wired.
- **TD-003** (C-7): Live Iran-egress verification of Nobitex `USDTIRT` currency unit (IRR vs IRT) & secondary exchange fallback.
- **TD-004** (H-7): Distributed Redis `SetNX` in-flight lock for `IdempotencyStore` (Feature `007` Part 2).
- **TD-005** (H-9): `core.outbox_events` `next_retry_at` column + exponential backoff scheduler (Sprint 2 / `020`).
- **TD-006** (M-7): `jalali_date`, `time_hm`, and `merchant_clean` normalizers in `catalog/fixtures.go` (`006/T005` Part 2).
- **TD-007** (M-5): `scripts/ci/check-branch-name.sh` (already tracked as `002/T009`).

