# Contracts: Admin Portal (018)

| Contract | Authority | Status |
|---|---|---|
| `/admin/v1/auth/*`, `/admin/v1/{templates,template-drafts*,proposals*,bundles*,quality}`, `/v1/catalog/{skeletons,parse-stats}` | `services/core/api/openapi.yaml` (fragment [openapi-admin.yaml](openapi-admin.yaml)) | sealed 2026-11-15 |
| `TemplateInductionService`, `QualityService`, `TemplateProposed` | `proto/smartfinance/ai/v1/admin.proto` (T005) | sealed; `TemplateInductionService` implemented (T018, T019) |
| Event routing key `template.proposed` (ai → core) | events proto (007) + this message | draft |
| Skeleton placeholder vocabulary | `testdata/skeleton-vectors.json` (T004) | shared Dart ↔ Go ↔ Python; the AI service also reads the spec's `[مبلغ]` and core's `{amount}` spelling |

Go ports: `AdminCredentialRepository`, `TemplateDraftRepository`, `ProposalRepository`, `ParseStatsRepository`, `AIAdminClient` (`SubmitSkeletons`, `ListClusterSamples`, `RejectProposal`, `GetQualityStats`).
