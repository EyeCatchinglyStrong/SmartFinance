workspace "SmartFinance" "Privacy-first personal finance manager (mobile, Go core, Python AI)" {

    model {
        user = person "SmartFinance User" "Manages personal & shared finances on Android; opts into sync or cloud classification."
        admin = person "Catalog / Ops Admin" "Reviews induced SMS templates, resolves label conflicts, monitors quality."

        smsProvider = softwareSystem "SMS Gateway (Kavenegar)" "Sends OTP login codes." "External"
        llmProvider = softwareSystem "Cloud LLM Gateway" "Fallback categorization for masked/scrubbed SMS skeletons only." "External"
        cryptoProviders = softwareSystem "Public Blockchain & Price APIs" "Etherscan, Esplora, TronGrid, CoinGecko, Nobitex (read-only public queries)." "External"

        smartfinance = softwareSystem "SmartFinance" "Zero-manual-entry personal finance manager with on-device PII scrubbing." {
            mobileApp = container "Android Mobile App" "Flutter + Kotlin SMS/Notification capture, SQLCipher + Drift local DB, on-device PII scrubber." "Flutter / Kotlin"
            adminWeb = container "Admin Portal" "Web console for template studio, conflict queue, and quality dashboard." "Web SPA"

            coreApi = container "core-api" "Go Clean Architecture REST API: auth, sync, shared spaces, crypto proxy, classify orchestration, admin." "Go / Gin" {
                presentation = component "Presentation Layer" "Gin routes, RFC 7807 Problem Details, RequestID, Localization, Metrics, Auth/RBAC middleware." "Go / Gin"
                usecases = component "Application Use Cases" "Classify, Account Deletion Registry, Catalog Publish, Crypto Balances/Prices, Spaces, Sync." "Go"
                domain = component "Domain & Kernel" "Entities, Ports (UnitOfWork, Repositories), Money int64 Rial kernel, Clock, UUIDv7." "Go"
                infrastructure = component "Infrastructure Adapters" "GORM/pgx repositories, RunInTx retry, Envelope encryption, Redis cache/limiter, gRPC AI client, Outbox, Sentry." "Go"

                presentation -> usecases "Invokes"
                usecases -> domain "Uses ports & kernel"
                infrastructure -> domain "Implements ports"
            }

            coreWorker = container "core-worker" "Go background worker: transactional outbox relay and RabbitMQ consumers." "Go"
            aiApi = container "ai-api" "Python gRPC service: PII gate, classification cascade (dictionary -> pgvector retrieval -> LLM), semantic search, RAG." "Python 3.12 / gRPC"
            aiWorker = container "ai-worker" "Python background worker: consumes feedback.submitted, user.deleted, template induction." "Python 3.12"

            postgres = container "PostgreSQL + pgvector" "Authoritative server store with strict schema isolation (core vs ai) and core.user_keys." "PostgreSQL 16"
            redis = container "Redis" "Rate limiting (GCRA), refresh token families, catalog & summary caching." "Redis 7"
            rabbitmq = container "RabbitMQ" "Async domain events (sf.events): feedback.submitted, user.deleted, classify jobs." "RabbitMQ 3"
        }

        # Context & Container relationships
        user -> mobileApp "Captures SMS, views ledger, budgets, spaces, crypto"
        admin -> adminWeb "Manages templates & quality"

        mobileApp -> coreApi "Calls REST/JSON over HTTPS (no direct AI ingress)"
        adminWeb -> coreApi "Calls /admin/v1/* over HTTPS"

        coreApi -> postgres "Reads/writes core schema (GORM/pgx)"
        coreApi -> redis "Rate limits, sessions, cache"
        coreApi -> aiApi "Categorize, Search, Health, Admin RPCs (gRPC)"
        coreApi -> smsProvider "Sends OTP SMS"
        coreApi -> cryptoProviders "Fetches public balances & prices (no private keys)"

        coreWorker -> postgres "Polls core.outbox (FOR UPDATE SKIP LOCKED)"
        coreWorker -> rabbitmq "Publishes & consumes domain events"

        aiApi -> postgres "Reads/writes ai schema + pgvector"
        aiApi -> redis "Cascade cache & budget"
        aiApi -> llmProvider "Fallback LLM call (scrubbed only)"

        aiWorker -> rabbitmq "Consumes feedback.submitted & user.deleted"
        aiWorker -> postgres "Updates ai schema votes & templates"
    }

    views {
        systemContext smartfinance "SystemContext" "SmartFinance System Context (C4 Level 1)" {
            include *
            autoLayout
        }

        container smartfinance "Containers" "SmartFinance Container Diagram (C4 Level 2)" {
            include *
            autoLayout
        }

        component coreApi "CoreApiComponents" "core-api Clean Architecture Components (C4 Level 3)" {
            include *
            autoLayout
        }

        styles {
            element "Software System" {
                background #1168bd
                color #ffffff
            }
            element "External" {
                background #686868
                color #ffffff
            }
            element "Person" {
                shape Person
                background #08427b
                color #ffffff
            }
            element "Container" {
                background #438dd5
                color #ffffff
            }
            element "Component" {
                background #85bbf0
                color #000000
            }
        }
    }
}
