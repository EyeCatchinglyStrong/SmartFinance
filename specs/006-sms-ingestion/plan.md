# Implementation Plan: On-Device SMS & Notification Ingestion

**Branch**: `006-sms-ingestion` (implementation: `sprint1/feat/app-sms-capture` [front], `sprint1/feat/core-template-catalog` [back], from `main`) | **Date**: 2026-11-06 | **Spec**: [spec.md](spec.md)

## Summary

- **Kotlin**: a thin capture layer (SMS receiver + notification listener with allow-lists, and a Keystore-encrypted native inbox drained by a WorkManager headless engine).
- **Dart pipeline**: verified template engine with an RE2-safe subset, normalizers, fallback parser, scrubber, merchant key, dedupe on ±3-min fingerprints, transfer matcher (10 min), account discovery, balance tracking, a classifier port (L1 default), backfill (90 days), and M05 notifications.
- **Backend**: `catalog validate|publish` CLI (RE2 + fixtures + Ed25519 signing) and `GET /v1/catalog/{taxonomy,templates}` with ETag and Redis.
- **Data**: template YAMLs for 6 banks, with real layouts and synthetic values, scrub-checked in CI. Both engines run every fixture.

Contracts: `openapi.yaml` catalog paths and `catalog/templates/bundle.schema.json` (sealed). Decisions are in [research.md](research.md).

## Technical Context

**Language/Version**: Kotlin (Android), Dart/Flutter, Go 1.24

**Primary Dependencies**: `workmanager` plugin, Android Keystore, `telephony` APIs; Dart `cryptography`, `yaml` (dev, fixtures); Go `gowebpki/jcs`, `crypto/ed25519`, `gopkg.in/yaml.v3`, `santhosh-tekuri/jsonschema/v6`

**Storage**: device `raw_messages`/`transactions`/`accounts`/`template_bundles`; native encrypted inbox; core `template_bundles` + Redis cache

**Testing**: Dart unit (engine, normalizers, scrubber, key, dedupe, matcher, pipeline with fake channel) + fixture parity; Kotlin unit (allow-list, inbox encryption) + instrumented tests; emulator e2e with `adb emu sms send`; Go validator/publisher tests + integration for endpoints

**Target Platform**: Android 26+ (Doze/background limits respected)

**Performance Goals**: SMS → ledger p95 < 30 s in background; backfill 300 msgs < 60 s; per-message pipeline < 50 ms

**Constraints**: INV-1 (no text off-device), INV-2 (scrub before `pending_classifications`), INV-3 (offline baseline bundle), INV-7 (int64 amounts), ADR-0006/0014

**Scale/Scope**: 6 banks × ~6 message types ≈ 36 templates, ≥ 108 fixtures; 2 endpoints; 1 CLI

## Constitution Check

| Rule | Status | Evidence |
|---|---|---|
| Art. I tags | PASS | `[front]` Kotlin + Dart; `[back]` catalog CLI/endpoints + template data; `[devops]` CI parity, signing key, baseline release |
| Art. II §2 contracts | PASS | openapi catalog paths + bundle JSON Schema sealed |
| Art. VI §2 parser fixtures in CI | PASS w/ amendment | Real layouts + synthetic values (user decision 2026-11-06); constitution wording clarification proposed (T046) for leads |
| INV-1/2/3/7 | PASS | See constraints; SC-006 soak traffic capture |
| Art. VII | PASS (N/A) | No new UI |

## Project Structure

```text
catalog/templates/{bundle.schema.json,banks.yaml,bank-mellat.yaml,bank-melli.yaml,bank-pasargad.yaml,bank-saderat.yaml,bank-tejarat.yaml,blubank.yaml,ignore.yaml,synthetic-names.txt}
scripts/catalog/scrub_check.py
testdata/{scrubber-vectors.json,merchant-key-vectors.json}
services/core/
├── cmd/api/catalog.go                                  # validate/publish
├── internal/usecase/catalog/{validate.go,publish.go,get_taxonomy.go,get_bundle.go}
├── internal/infrastructure/catalog/{loader.go,re2lint.go,fixtures.go,signer.go}
└── internal/presentation/controllers/v1/catalog_controller.go
apps/mobile/
├── android/app/src/main/kotlin/ir/smartfinance/capture/{SmsReceiver.kt,FinanceNotificationListener.kt,NativeInbox.kt,AllowList.kt,CapturePlugin.kt}
├── lib/ingestion/{pipeline.dart,ingest_main.dart,backfill.dart,inbox_bridge.dart}
├── lib/ingestion/parse/{template_engine.dart,normalizers.dart,fallback_parser.dart,pattern_lint.dart}
├── lib/ingestion/privacy/{scrubber.dart,merchant_key.dart}
├── lib/ingestion/ledger/{deduper.dart,transfer_matcher.dart,account_discovery.dart}
├── lib/ingestion/classify/template_hint_classifier.dart   # L1 default
├── lib/core/catalog/{bundle_service.dart,pinned_keys.dart,taxonomy_service.dart}
├── assets/catalog/bundle.v1.json                           # signed baseline
└── test/ingestion/**  integration_test/ingestion_test.dart
```

## Implementation Phases

1. Contracts + vectors + scrub-check + bank metadata (banks.yaml with senders, packages, BINs).
2. Go validator/publisher + endpoints (TDD).
3. Template authoring per bank (parallel, `[back]`), gated by both engines.
4. Dart engine + privacy + ledger logic (TDD) → pipeline.
5. Kotlin capture + inbox + WorkManager (TDD + instrumented).
6. Bundle service (verify/activate) + baseline bundle release.
7. Backfill + notifications, e2e soak.

## Risks

| Risk | Mitigation |
|---|---|
| Headless engine unreliable on some OEMs | Foreground drain on resume; ADR-0014 revisit trigger; "last captured" metric |
| Dart RegExp vs Go RE2 divergence | Restricted subset + dual-engine fixture CI |
| Real texts leaking into fixtures | scrub_check in pre-commit and CI; review rule in PR template |
| Play SMS policy | APK distribution; notification-only mode first-class |

## Complexity Tracking

| Item | Why | Simpler alternative rejected |
|---|---|---|
| Native encrypted inbox in addition to SQLCipher DB | Capture must work when the Dart engine (which holds the DB key) isn't running (ADR-0014) | Writing directly to the SQLCipher DB from Kotlin would duplicate key handling and schema knowledge in two languages |
