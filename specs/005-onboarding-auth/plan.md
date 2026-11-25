# Implementation Plan: Onboarding, Permissions, Phone OTP Auth & App Lock

**Branch**: `005-onboarding-auth` (implementation on `sprint1/feat/core-auth` [back] and `sprint1/feat/app-onboarding-auth` [front], both from `main`) | **Date**: 2026-11-06 | **Spec**: [spec.md](spec.md)

## Summary

- **Mobile**: S01, M03 (permissions + capture mode), S16 (phone OTP with SMS/Bale, ALTCHA solved in an isolate), M04 (Argon2id PIN + strong biometric, 60 s auto-lock, FLAG_SECURE), the router redirect guard, secure token storage with a refresh interceptor, and the device key pair.
- **Backend**: device challenge/register, EdDSA JWT access tokens with `aud`/`role`, Redis refresh-token families with reuse detection, OTP generate/verify in Redis with a Ferz delivery adapter and a fake, ALTCHA, GCRA rate limits with standard headers, RBAC middleware plus `/admin/v1/stats`, the admin grant CLI, envelope-encrypted phone storage, and audit entries. The user upsert, device link, and audit write share one UnitOfWork transaction.

Contracts are sealed in `openapi.yaml`. Decisions are in [research.md](research.md).

## Technical Context

**Language/Version**: Go 1.24, Dart/Flutter, Kotlin (channel methods)

**Primary Dependencies**: golang-jwt/jwt v5, altcha-lib-go, go-redis v9 + redis_rate v10, `crypto/*` stdlib; Flutter `cryptography`, `flutter_secure_storage`, `local_auth`, `permission_handler`, `dio` (generated client), `patrol` (e2e)

**Storage**: core `users`, `devices`, `audit_log` (003); Redis keys (data-model.md); device secure storage + `app_settings`

**Testing**: Go unit (use cases with fakes for provider/clock), integration (testcontainers Postgres + Redis, httptest Ferz), contract tests against openapi (kin-openapi), Flutter unit/widget/golden, patrol e2e (nightly)

**Target Platform**: Android 26+; Linux containers

**Performance Goals**: auth endpoints p95 < 150 ms at 50 VUs (fake provider); ALTCHA solve ≤ 1.5 s on mid-range device; cold start to Dashboard < 1.5 s

**Constraints**: INV-2 (no plaintext phone server-side, masked in logs), INV-3 (guest works offline, no network in onboarding), INV-9 (admin aggregates only), rubric #2/#11/#17/#26/#29/#31/#55/#62

**Scale/Scope**: 9 endpoints, 4 screens/modals, 1 new mockup (c06)

## Constitution Check

| Rule | Status | Evidence |
|---|---|---|
| Art. I tags | PASS | `[back]` API; `[front]` app + Kotlin; `[devops]` secrets/compose/CI e2e; `[design]` c06 |
| Art. II §2 contracts | PASS | openapi.yaml paths + schemas + examples sealed (validator OK) |
| Art. VII design gate | PASS w/ gate | S01, S16, M03, M04 approved; c06 states pending → their `[front]` tasks blocked |
| INV-2 | PASS | phone_hmac/phone_enc, masked logs, code-only SMS |
| INV-3 | PASS | lazy device registration; guest fully local |
| INV-4 | PASS | only core-api URL |
| INV-9 | PASS | `/admin/v1/stats` aggregates |
| Art. VI TDD, mocks only external | PASS | Ferz via httptest, clock fake; real Postgres/Redis |

## Project Structure

```text
services/core/
├── internal/domain/{entities/user.go,device.go, enums/role.go,channel.go, exceptions/auth.go}
├── internal/domain/ports/{otp_provider.go,captcha.go,tokens.go,rate_limiter.go,encryptor.go}
├── internal/usecase/auth/{register_device.go,send_otp.go,verify_otp.go,refresh.go,logout.go,me.go}
├── internal/usecase/admin/{stats.go,grant_role.go}
├── internal/infrastructure/{otp/fake,otp/ferz,captcha/altcha,tokens/jwt,tokens/refresh_redis,ratelimit/redis,crypto/envelope,redis/client.go}
├── internal/presentation/middleware/{auth.go,require_role.go,rate_limit.go,client_ip.go}
├── internal/presentation/controllers/v1/{devices_controller.go,auth_controller.go,me_controller.go}
├── internal/presentation/controllers/admin/stats_controller.go
├── cmd/api/admin.go                      # admin grant/revoke subcommands
└── tests/integration/auth/**
apps/mobile/
├── lib/features/onboarding/{splash_permissions_page.dart,sms_rationale_sheet.dart,onboarding_controller.dart}
├── lib/features/auth/{login_page.dart,auth_controller.dart,phone_normalizer.dart,altcha_solver.dart}
├── lib/features/lock/{lock_page.dart,pin_setup_page.dart,app_lock_controller.dart,pin_hasher.dart}
├── lib/core/identity/{device_identity.dart,token_store.dart,auth_interceptor.dart}
├── lib/app/redirect.dart
├── android/.../capture/CapturePlugin.kt  (+ notification access + FLAG_SECURE)
└── integration_test/{onboarding_skip_test.dart,onboarding_grant_test.dart,sign_in_test.dart}
docs/security/abuse-protection.md
docs/design-system/screens/c06_onboarding_auth_states.{html,png}
```

## Implementation Phases

1. c06 mockup (gates PIN setup, denied state, OTP error states).
2. Backend foundations: Redis client, secrets loading, encryptor, phone hasher, token issuer, refresh store, rate limiter, auth + role middleware (TDD).
3. Backend flows: device register → captcha → OTP send/verify (UoW) → refresh/logout → me → admin stats + CLI.
4. Mobile: identity + token store + interceptor → onboarding (S01/M03/permissions) → S16 → lock (M04 + setup) → redirect guard.
5. E2E (patrol) + devops (secrets, compose env, CI nightly e2e).

## Risks

| Risk | Mitigation |
|---|---|
| Ferz API details differ from public docs | Adapter behind port; contract fixture captured from the dashboard; fake used everywhere but staging |
| ALTCHA too slow on low-end phones | Difficulty configurable; measured task; isolate keeps UI responsive |
| Play policy for SMS permission | APK distribution (architecture §16); notification-only mode first-class |
| Refresh rotation races (parallel requests) | Single-flight refresh in the interceptor; 10 s grace where the previous token maps to the same new pair |

## Complexity Tracking

None.
