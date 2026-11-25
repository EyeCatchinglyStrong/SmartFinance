# Implementation Plan: Web Admin Portal, Template Studio & Quality Dashboard

**Branch**: `018-admin-portal` (`sprint4/feat/core-admin` [back], `sprint4/feat/ai-template-induction` [ai], `sprint4/feat/admin-web` [front], `sprint4/feat/app-skeleton-upload` [front], `sprint4/chore/admin-web-deploy` [devops], from `main`) | **Date**: 2026-11-15 | **Spec**: [spec.md](spec.md)

## Summary

- **Backend**: admin credentials + login/refresh/logout/password with lockout and audit; template drafts with optimistic concurrency; `:test` on 006's Go validator; publish via 006's publish use case with TOTP step-up; device `skeletons` and `parse-stats` endpoints with PII gate; gRPC client for the new AI services; core-worker consumer for `template.proposed`; quality proxy.
- **AI**: `TemplateInductionService` (second PII gate, dedupe, clustering, LLM proposal with provenance, k ≥ 3), `QualityService` aggregates from prediction and feedback tables, outbox event `template.proposed`.
- **Admin web**: `apps/admin_web` Flutter Web (RTL, Receipt desktop), A01–A03 + c25/c26, generated Dart client for the admin tag, in-memory access token + cookie refresh.
- **Mobile**: c27 consent, skeleton builder on the generic-fallback path, parse-stat aggregator, upload job.
- **DevOps**: Nginx `/admin/` static + CSP, Compose wiring, admin build in CI and image publish.
- **Contracts**: REST in `openapi.yaml` ([openapi-admin.yaml](contracts/openapi-admin.yaml)); gRPC draft [admin.proto.draft](contracts/admin.proto.draft) → `proto/smartfinance/ai/v1/admin.proto`; event `TemplateProposed` added to the events proto.

## Technical Context

Go 1.24 (`pquerna/otp` TOTP, `alexedwards/argon2id`), Python 3.12 (grpcio, existing LLM gateway, pgvector not needed here), Flutter Web 3.x, Nginx · Testing: Go unit/integration, route-table RBAC test, Python pytest + hypothesis red-team for the PII gate, Flutter web widget/golden tests, Playwright smoke against the built admin web · Constraints: INV-1, INV-4, INV-5, INV-6, INV-9, ADR-0006.

## Constitution Check

| Rule | Status | Evidence |
|---|---|---|
| Art. I | PASS | Five domains, one tag per task |
| Art. II §2 | PASS | REST fragment + proto draft written in this plan |
| Art. VII | PASS w/ gate | A01–A03 approved; c25–c27, A01 errors pending |
| INV-1/4/5 | PASS | Placeholders only; device → core → AI; skeletons only in `ai` |
| INV-9 | PASS | Contract test on every admin response |

## Project Structure

```text
services/core/migrations/0000NN_core_admin.{up,down}.sql
services/core/internal/usecase/admin/{auth.go,drafts.go,test_draft.go,publish.go,templates.go,proposals.go,quality.go}
services/core/internal/usecase/catalog/{skeletons.go,parse_stats.go}
services/core/internal/infrastructure/grpc/ai_admin_client.go
services/core/internal/presentation/controllers/admin/{auth_controller.go,templates_controller.go,quality_controller.go}
services/core/cmd/worker/template_proposed_consumer.go
proto/smartfinance/ai/v1/admin.proto
services/ai/src/smartfinance_ai/induction/{servicer.py,pii_gate_skeleton.py,cluster.py,propose.py,prompts/template_induction_v1.md}
services/ai/src/smartfinance_ai/quality/{servicer.py,aggregates.py}
services/ai/src/smartfinance_ai/storage/migrations/NNNN_template_induction.sql
apps/admin_web/{pubspec.yaml,lib/{main.dart,auth/,studio/,quality/,theme/}}
apps/mobile/lib/features/ingestion/{skeleton_builder.dart,parse_stats.dart,catalog_upload_job.dart}
deploy/compose/nginx/templates/default.conf.template (admin location)
deploy/docker/admin-web.Dockerfile
```

## Complexity Tracking

| Item | Why needed | Simpler option rejected because |
|---|---|---|
| Separate admin credential factor (password + TOTP) | Approved A01 design; admin compromise is the highest-impact account | Phone OTP alone is SIM-swap-prone for operators |
| Proposals mirrored into `core` | Admin UI lists them without an AI round-trip; INV-5 forbids cross-schema reads | Querying `ai` from core would violate INV-5 |
