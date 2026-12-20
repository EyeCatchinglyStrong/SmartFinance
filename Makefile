.PHONY: help setup ci-governance proto-lint generate-proto generate-mobile-api generate-mobile-l10n contracts-breaking core-format-check core-lint ai-format-check ai-lint ai-test ai-coverage mobile-format-check mobile-lint mobile-test mobile-coverage docs-diagrams generate catalog-test check-generated check-generated-mobile core-test core-test-integration core-coverage migrate-up migrate-down run-core-api core-ping-ai dev-secrets stack-up stack-down stack-reset stack-logs stack-ps images images-push

# Command used to run Go tests. CI overrides it to produce JUnit XML, for example:
#   make core-test CORE_TEST_RUNNER='gotestsum --junitfile junit.xml --'
CORE_TEST_RUNNER ?= go test
# Extra flags for golangci-lint, for example --output.json.path=lint-report.json
CORE_LINT_ARGS ?=
FLUTTER ?= flutter
FLUTTER_TEST_ARGS ?=

# Compose stack and image coordinates. IMAGE_* come from the environment, then
# deploy/compose/.env, then these defaults.
COMPOSE_ENV ?= deploy/compose/.env
COMPOSE = docker compose -f deploy/compose/compose.yaml --env-file deploy/compose/versions.env --env-file $(COMPOSE_ENV)
IMAGE_REGISTRY ?= $(or $(shell sed -n 's/^IMAGE_REGISTRY=//p' $(COMPOSE_ENV) 2>/dev/null),ghcr.io/eyecatchinglystrong)
IMAGE_TAG ?= $(or $(shell sed -n 's/^IMAGE_TAG=//p' $(COMPOSE_ENV) 2>/dev/null),dev)

help: ## Show this help message
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-22s\033[0m %s\n", $$1, $$2}'

setup: ## Download pinned local tools (openapi-generator-cli) into .tools/
	@sh scripts/setup-openapi-generator.sh

ci-governance: ## Check branch name and commit subjects against git-workflow.md (needs origin/main fetched)
	@BRANCH_NAME="$$(git branch --show-current)" bash scripts/ci/check-branch-name.sh
	@bash scripts/ci/check-commits.sh
	@bash scripts/ci/tests/check-branch-name_test.sh
	@bash scripts/ci/tests/check-commits_test.sh

docs-diagrams: ## Render Mermaid architecture diagrams to PNG (data-model-device.png, data-model-core.png, data-model-ai.png)
	@./scripts/docs/render-diagrams.sh

check-diagrams: ## Verify all Mermaid blocks in docs/architecture/*.md render and C4 exports are fresh
	@./scripts/ci/check_diagrams.sh

proto-lint: ## Lint protobuf contracts with buf
	cd proto && buf lint

generate-proto: ## Generate Go gRPC stubs from proto/ (needs buf; plugins come from services/core go.mod)
	cd proto && buf generate

generate-mobile-api: ## Generate deterministic Dart REST client smartfinance_api from openapi.yaml
	@bash scripts/generate-mobile-api.sh

generate-mobile-l10n: ## Generate Dart localization files from ARB templates
	@cd apps/mobile && $(FLUTTER) gen-l10n

generate: ## Generate taxonomy seed files for core, mobile, and ai
	@uv run --with pyyaml python scripts/catalog/gen_taxonomy.py

catalog-test: ## Run taxonomy generator and parity tests
	@PYTHONPATH=. uv run --with pytest --with pyyaml pytest scripts/catalog/

TAXONOMY_GENERATED_PATHS := catalog/ services/core/migrations/000006_seed_taxonomy_v1.*.sql apps/mobile/assets/catalog/taxonomy.v1.json services/ai/src/smartfinance_ai/catalog/taxonomy_v1.json services/ai/src/smartfinance_ai/knowledge/data/taxonomy_v1.json
MOBILE_GENERATED_PATHS := apps/mobile/packages/smartfinance_api/ apps/mobile/lib/core/l10n/generated/ apps/mobile/drift_schemas/ apps/mobile/test/generated_migrations/

define check-generated-paths
	@git diff --cached --exit-code HEAD -- $(1)
	@git diff --exit-code -- $(1)
	@untracked=$$(git status --porcelain --untracked-files=normal -- $(1) | grep '^??' || true); \
	if [ -n "$$untracked" ]; then echo "Untracked generated files detected:"; echo "$$untracked"; exit 1; fi
endef

check-generated: generate ## Verify generated taxonomy files have no drift
	$(call check-generated-paths,$(TAXONOMY_GENERATED_PATHS))

check-generated-mobile: generate-mobile-api generate-mobile-l10n mobile-drift-schema ## Verify generated Flutter artifacts have no drift
	$(call check-generated-paths,$(MOBILE_GENERATED_PATHS))

contracts-breaking: ## Fail if proto/ or openapi.yaml break the contract on origin/main (INV-10)
	@bash scripts/ci/contracts-breaking.sh

core-format-check: ## Check gofmt -s formatting of services/core (generated code excluded)
	@cd services/core && files=$$(find . -name '*.go' -not -path './tests/archtest/testdata/*' -not -path './internal/infrastructure/grpc/gen/*' -not -name '*.pb.go' -not -name '*_gen.go') && \
	out=$$(gofmt -l -s $$files) && \
	if [ -n "$$out" ]; then echo "These files need gofmt -s:"; echo "$$out"; exit 1; fi

core-lint: ## Run golangci-lint on services/core
	@cd services/core && golangci-lint run $(CORE_LINT_ARGS)

ai-format-check: ## Check ruff formatting in services/ai
	@cd services/ai && uv run ruff format --check .

ai-lint: ## Run ruff lint and mypy in services/ai
	@cd services/ai && uv run ruff check . && uv run mypy src tests

ai-test: ## Run pytest in services/ai
	@cd services/ai && uv run pytest -q --junitxml=junit.xml

ai-coverage: ## Run pytest with coverage reports in services/ai
	@cd services/ai && uv run pytest --cov --cov-report=term --cov-report=html --cov-report=xml --junitxml=junit.xml

.PHONY: mobile-drift-schema
mobile-drift-schema: ## Export the current device schema (v2) and generate migration verification helpers
	@cd apps/mobile && mkdir -p drift_schemas test/generated_migrations
	@cd apps/mobile && dart run drift_dev schema dump lib/data/local/app_database.dart drift_schemas/drift_schema_v2.json
	@cd apps/mobile && dart run drift_dev schema generate drift_schemas test/generated_migrations

mobile-format-check: ## Check dart formatting in apps/mobile
	@cd apps/mobile && dart format --output=none --set-exit-if-changed lib test

mobile-lint: ## Check mobile design tokens and database access, then analyze Flutter source
	@bash scripts/check-design-tokens.sh
	@bash scripts/check-table-access.sh
	@cd apps/mobile && $(FLUTTER) analyze

mobile-test: ## Run mobile tests with coverage
	@cd apps/mobile && $(FLUTTER) test --coverage $(FLUTTER_TEST_ARGS)

mobile-coverage: ## Run mobile tests with coverage and check >=85% receipt/format gate
	@cd apps/mobile && $(FLUTTER) test --coverage $(FLUTTER_TEST_ARGS)
	@bash scripts/check-mobile-coverage.sh

core-test: ## Run core service tests with race detector
	@cd services/core && $(CORE_TEST_RUNNER) -race ./...

core-test-integration: ## Run core service integration tests
	@cd services/core && CORE_DATABASE_URL="$${CORE_DATABASE_URL:-postgres://sf_core_app:sf_core_app_dev@127.0.0.1:5432/smartfinance?sslmode=disable}" CORE_MIGRATE_DATABASE_URL="$${CORE_MIGRATE_DATABASE_URL:-postgres://sf_core:sf_core_dev@127.0.0.1:5432/smartfinance?sslmode=disable}" $(CORE_TEST_RUNNER) -tags=integration -race -v ./tests/integration/...

core-coverage: ## Run core service tests with statement coverage gates (SC-008)
	@./services/core/scripts/coverage-gate.sh

migrate-up: ## Run database migrations up
	@cd services/core && go run ./cmd/migrate up

migrate-down: ## Rollback one database migration
	@cd services/core && go run ./cmd/migrate down

run-core-api: ## Run core-api server locally
	@cd services/core && go run ./cmd/api

core-ping-ai: ## Ping the AI service over gRPC and check request-id propagation (needs AI_GRPC_ADDR)
	@cd services/core && go run ./cmd/api ping-ai --request-id demo-req-0001

perf-seed: ## Generate deterministic synthetic k6 seed manifest
	@uv run python3 perf/k6/seed/seed.py

perf-run: ## Run k6 load suite against BASE_URL (default VUS=50)
	@k6 run -e VUS=$${VUS:-50} perf/k6/scenarios/api_load.js

perf-compare: ## Compare two performance snapshots A=... B=...
	@uv run python3 perf/report/build.py --a "$${A:-baseline}" --b "$${B:-after}"

dev-secrets: ## Generate deploy/compose/secrets and deploy/compose/.env (keeps existing; FORCE=1 overwrites)
	@./scripts/dev/gen-secrets.sh $(if $(FORCE),--force)

stack-up: ## Build and start the compose stack, wait until healthy
	$(COMPOSE) up -d --build --wait --wait-timeout 180

stack-down: ## Stop the compose stack (keeps volumes)
	$(COMPOSE) down

stack-reset: ## Stop the compose stack and delete its volumes
	$(COMPOSE) down -v

stack-logs: ## Follow compose stack logs
	$(COMPOSE) logs -f --tail=100

stack-ps: ## Show compose stack containers
	$(COMPOSE) ps

images: ## Build core and ai images tagged IMAGE_REGISTRY/smartfinance-{core,ai}:IMAGE_TAG
	docker build -f deploy/docker/core.Dockerfile -t $(IMAGE_REGISTRY)/smartfinance-core:$(IMAGE_TAG) .
	docker build -f deploy/docker/ai.Dockerfile -t $(IMAGE_REGISTRY)/smartfinance-ai:$(IMAGE_TAG) .

images-push: ## Build linux/amd64 images and push them (needs docker login)
	docker buildx build --platform linux/amd64 --push -f deploy/docker/core.Dockerfile -t $(IMAGE_REGISTRY)/smartfinance-core:$(IMAGE_TAG) .
	docker buildx build --platform linux/amd64 --push -f deploy/docker/ai.Dockerfile -t $(IMAGE_REGISTRY)/smartfinance-ai:$(IMAGE_TAG) .
