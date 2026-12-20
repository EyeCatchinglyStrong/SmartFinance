# Quickstart & Validation: Onboarding & Auth (005)

```bash
make dev-secrets && make stack-up          # Postgres + Redis + core-api (OTP_PROVIDER=fake)
make core-test-integration                 # auth suite (200/401/403/404/409/422/429/503, rollback, reuse)
make mobile-test                           # onboarding/auth/lock unit + widget tests
make mobile-e2e                            # patrol flows on emulator (nightly in CI)
```

## Backend walkthrough (US4)

```bash
B=localhost:8080/api
N=$(curl -s -X POST $B/v1/devices/challenge | jq -r .nonce)
# sign N with a test key → scripts/dev/sign-nonce.sh
curl -s -X POST $B/v1/devices/register -d @register.json        # 201 + guest tokens
curl -s -H "Authorization: Bearer $GUEST" $B/v1/me               # 403
curl -s -H "Authorization: Bearer $GUEST" -X POST $B/v1/auth/otp/send -d '{"phone":"+989123456789","channel":"sms","captcha":""}'   # 422 captcha-required
scripts/dev/altcha-solve.sh | ... otp/send                       # 202
curl -s "$B/_test/otp/last?phone_hmac=…"                         # (ci only) code
... otp/verify                                                   # 200 user tokens
for i in $(seq 6); do ... otp/send; done                         # 6th → 429 + Retry-After
curl -s -H "Authorization: Bearer $USER" $B/admin/v1/stats       # 403
go run ./cmd/api admin grant --phone +989123456789               # audit entry
... refresh twice with the same token                            # 2nd → 401, family revoked
```

## Mobile walkthrough (US1–US3)

1. Fresh install in airplane mode → S01 → «فعلاً بدون دسترسی ادامه بده» → Dashboard placeholder. The network log is empty (SC-003).
2. Reinstall → «چرا پیامک؟» (M03) → grant SMS, grant notification access → `permissions_state_json` shows both granted, capture mode `full`.
3. S16 with the stack running: `۰۹۱۲۳۴۵۶۷۸۹` → SMS → code from the fake provider log → signed in. Wrong code shows remaining tries. Wait 61 s → resend.
4. Lock: S02 lock button → set PIN (c06) → background 61 s → M04 → wrong ×5 → 30 s cooldown → fingerprint unlock.

## Measured

- **SC-002 (2026-12-20, Ferz live SMS check, `005/T048`)**:
  - Channel: `sms` (Bale skipped — SMS-only OTP confirmed sufficient).
  - Endpoint: `POST https://gateway.ferzz.ir/send` (Iran egress required).
  - API round-trip: `273 ms` (HTTP `200`, `code: ACCEPTED`).
  - End-to-end SMS arrival on handset: `≤ 30 s` (**PASS**, target `< 45 s`).
  - Error mapping confirmed: invalid token → HTTP `403` (`T02`), invalid destination → HTTP `400` (`D01`).
- SC-001, SC-005: pending measurement.
