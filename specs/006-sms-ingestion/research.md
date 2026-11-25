# Research: On-Device Ingestion (006)

## R1. Native capture
- **SMS**: `BroadcastReceiver` for `android.provider.Telephony.SMS_RECEIVED` (manifest-registered, priority default). `Telephony.Sms.Intents.getMessagesFromIntent` concatenates multipart PDUs. Sender check against `SharedPreferences` allow-list (written via `updateAllowList`, updated whenever a bundle activates). `goAsync()` + inbox append in < 1 s.
- **Notifications**: `NotificationListenerService.onNotificationPosted`; allow-listed `sbn.packageName`; text = `EXTRA_TITLE` + `EXTRA_BIG_TEXT` (fallback `EXTRA_TEXT`); key = `sbn.key` + `postTime` → content hash. Group summaries and ongoing notifications are skipped.
- **Inbox**: Jetpack Security `EncryptedFile` is deprecated (2025); use a small SQLite file encrypted at row level with AES-256-GCM, key in Android Keystore (`KeyGenParameterSpec`, no user-auth requirement so background works). Table `inbox(content_hash PK, channel, sender, body_enc, iv, received_at)`.
- **Processing trigger**: `WorkManager.enqueueUniqueWork("process-inbox", KEEP, OneTimeWorkRequest)` with an expedited request when allowed. The worker starts a headless `FlutterEngine` running the Dart entrypoint `@pragma('vm:entry-point') ingestMain()` via the `workmanager` plugin's callback dispatcher. The foreground app also drains on resume.
- **Backfill**: `ContentResolver.query(Telephony.Sms.Inbox.CONTENT_URI, …, "address IN (?) AND date >= ?", …, "date ASC")`, paged by `_id`.

## R2. Pattern subset & dual engines
- Go `regexp` is RE2: compile = safety proof. Extra lint rejects constructs Dart interprets differently: `\b` semantics with Persian (disallowed; use explicit classes), `(?i)` on Persian (no-op), `$` multiline differences (patterns run with explicit `(?s)` off and anchors banned except `^`/`$` at the ends). Allowed: literals, classes, `\d` (normalized to ASCII first, since normalizers run on the input before matching), `\s`, groups, named groups, alternation, bounded quantifiers `{m,n}` with n ≤ 64, `*?`/`+?`.
- **Order**: input → `persian_digits` (whole message) → template match → per-field normalizers. Dart uses `RegExp(pattern, unicode: true)` with named groups translated from `(?P<x>` to `(?<x>`.
- **Parity**: `catalog/templates/*.yaml` fixtures run in Go (`api catalog validate`) and in Dart (`test/ingestion/template_fixtures_test.dart` loading the same YAML via `make generate` → `apps/mobile/test/fixtures/templates.json`).

## R3. Canonical JSON & signing
- Canonical form: RFC 8785 (JCS). Go: `github.com/gowebpki/jcs`; Dart: verify over the exact transported bytes (the server sends base64url of the canonical bytes, so the device doesn't re-canonicalize). Signature: Ed25519 (`crypto/ed25519`; Dart `cryptography`). Pinned keys: `apps/mobile/lib/core/catalog/pinned_keys.dart` (current + next `key_id` → public key).
- Baseline bundle: `make generate` signs nothing. A CI release step (`api catalog publish --dry-run --out apps/mobile/assets/catalog/bundle.v1.json`) produces the signed baseline using the catalog key from a CI secret; it is committed by the release process (devops task). Dev builds may use a dev key pair pinned only in debug flavor.

## R4. Dedupe & transfer matching
- Dedupe per 003 research R8 (3-min buckets, check current + adjacent bucket). Merge rule: keep the first transaction; fill missing fields (reference code, balance) from the second; link the second raw message.
- Transfer matcher: on each insert, search the opposite direction, same amount, a different account, |Δt| ≤ 10 min, not already grouped, not in the unlink list; choose min |Δt|, tie → lower id. Runs inside the same DB transaction.

## R5. Scrubber
- Card: `(?:\d[ -]?){16}` + Luhn → mask. IBAN: `IR\d{24}`. Phones: `(?:\+98|0098|0)?9\d{9}`. Names: tokens after `name_markers` (bundle) up to 3 words, plus the template's `counterparty` group → removed from `merchant_text`, kept only in device-only `counterparty_name`. Account numbers: `\d{2,4}[-.]\d{2,4}[-.]\d{4,10}` patterns → mask.
- Vectors: `testdata/scrubber-vectors.json` (≥ 40 cases, synthetic), shared with the AI second gate (007).

## R6. Merchant key
- NFC → Arabic→Persian letters (ي→ی, ك→ک, ة→ه) → remove ZWNJ/diacritics/tatweel → lowercase Latin → strip `*`, `#`, digits sequences ≥ 3 (branch/terminal IDs) → collapse spaces → trim. Version `mk1` stored in the bundle (`merchant_key_version`), with shared vectors `testdata/merchant-key-vectors.json` for Dart + Python (007).

## R7. Taxonomy & templates endpoints
- Served from Postgres with Redis cache (`catalog:taxonomy:v{n}`, `catalog:bundle:latest`), `ETag` = `"v{version}-{sha256[:16]}"`. Guest token required (stops anonymous scraping and enables rate limits) — 60 req/device/hour.
