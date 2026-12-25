# Architecture Decision Records

We record every architecturally significant decision as an ADR (format based on MADR). An ADR is **immutable once Accepted**. To change a decision, write a new ADR that supersedes the old one and link the two.

**Statuses:** `Proposed` → `Accepted` → (`Deprecated` | `Superseded by NNNN`)

**When to write one:** the decision is hard to reverse, crosses a team boundary, changes a quality attribute, or deviates from the feasibility study.

| ADR | Title | Status | Quality attributes |
|-----|-------|--------|--------------------|
| [0001](0001-local-first-device-as-system-of-record.md) | Local-first: device is the system of record | Proposed | Privacy, reliability |
| [0002](0002-raw-sms-never-leaves-device.md) | Raw SMS never leaves the device | Proposed | Privacy |
| [0003](0003-modular-monolith-plus-ai-service.md) | Modular monolith + separate AI service | Proposed | Simplicity, modifiability |
| [0004](0004-ai-service-in-python.md) | AI service implemented in Python | Proposed | Modifiability, accuracy |
| [0005](0005-hybrid-classification-cascade.md) | Confidence-gated hybrid classification cascade | Proposed | Cost, accuracy, privacy |
| [0006](0006-parser-templates-as-versioned-data.md) | Parser templates as signed, versioned data | Proposed | Evolvability, security |
| [0007](0007-sync-grpc-plus-async-rabbitmq-with-outbox.md) | gRPC for interactive, RabbitMQ for bulk, transactional outbox | Proposed | Reliability, performance |
| [0008](0008-envelope-encryption-and-crypto-shredding.md) | Envelope encryption and crypto-shredding | Proposed | Privacy, compliance |
| [0009](0009-global-taxonomy-with-user-mapping.md) | Global taxonomy with user categories mapped to it | Proposed | Accuracy, learning |
| [0010](0010-provider-agnostic-llm-gateway.md) | Provider-agnostic LLM gateway with self-hosted fallback | Proposed | Availability, cost |
| [0011](0011-single-postgres-cluster-schema-per-service.md) | Single Postgres cluster, schema-per-service | Proposed | Operability, isolation |
| [0012](0012-contract-first-rest-external-grpc-internal.md) | Contract-first: REST external, gRPC internal | Proposed | Modifiability, team scaling |
| [0013](0013-web-scope-mvp.md) | Web is admin-only in MVP | Proposed | Privacy, scope |
| [0014](0014-thin-native-capture-dart-owns-logic.md) | Thin Kotlin capture, Dart owns all logic | Proposed | Testability, reliability |
| [0015](0015-flutter-riverpod-go-router.md) | Use Flutter Riverpod and go_router for mobile state management and routing | Proposed | Testability, modifiability |
| [0016](0016-calm-money-v2-design-system.md) | Adopt Calm money (v2) alongside Receipt (v1) | Accepted | Modifiability, UX |
| [0017](0017-server-side-persian-stt.md) | Server-side Persian speech-to-text, and an LLM that picks the transaction | Proposed | Usability, privacy |

New ADR: copy [`template.md`](template.md), take the next number, open a PR, and get at least one reviewer from every affected team.
