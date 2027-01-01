.DEFAULT_GOAL := check
IMAGE ?= smartfinance-ai:dev
PYTHON_IMAGE ?= python:3.12-slim
COV_MIN ?= 80
# Each of these has to reach COV_MIN on its own (007 FR-042): a good average can hide one bad
# package. storage/ and workers/ need real services, README.md#test-coverage says more.
COV_PACKAGES ?= evals induction knowledge learning llm normalization observability pipeline \
	privacy quality rag retrieval search server voice

PROTO_ROOT := ../../proto
PROTO_FILES := $(shell find $(PROTO_ROOT) -name '*.proto')

COMPOSE_TEST := docker compose -f docker-compose.test.yml -p smartfinance-ai-test
TEST_ENV := SF_AI_TEST_POSTGRES_DSN=postgresql://sf_ai:sf_ai_test@127.0.0.1:55432/sf_ai_test \
	SF_AI_TEST_REDIS_URL=redis://127.0.0.1:56379/0 \
	SF_AI_TEST_RABBITMQ_URL=amqp://guest:guest@127.0.0.1:55672/

.PHONY: sync fmt lint typecheck test cov-packages test-integration check model eval eval-search eval-ledger-search eval-voice eval-rag test-stt e2e e2e-down docker-build proto proto-check

sync:          ## install locked deps (incl. dev) into .venv
	uv sync --frozen

fmt:           ## auto-format and fix lint issues
	uv run ruff format .
	uv run ruff check --fix .

lint:
	uv run ruff format --check .
	uv run ruff check .

typecheck:
	uv run mypy src tests

test:          ## unit tests + coverage: term, htmlcov/, coverage.xml; fails under $(COV_MIN)%
	uv run pytest --cov --cov-report=term --cov-report=html --cov-report=xml \
		--cov-fail-under=$(COV_MIN)
	@$(MAKE) --no-print-directory cov-packages

cov-packages:  ## after a run with --cov: fails if one of COV_PACKAGES is under $(COV_MIN)%
	@failed=0; for package in $(COV_PACKAGES); do \
		printf '%-14s ' $$package; \
		uv run coverage report --include="src/smartfinance_ai/$$package/*" --format=total \
			--fail-under=$(COV_MIN) || failed=1; \
	done; exit $$failed

test-integration:   ## tests against real Postgres, Redis, RabbitMQ (needs Docker; containers stay up)
	$(COMPOSE_TEST) up -d --wait
	$(TEST_ENV) uv run pytest tests/integration

test-stt:      ## speech recognition against the real provider (needs SF_AI_TEST_STT=1 and a recording)
	SF_AI_TEST_STT=1 uv run pytest tests/integration/test_stt.py -v -s --no-cov

check: lint typecheck test   ## everything CI runs

model:         ## fetch the pinned embedding model for the retrieval level (resumable)
	uv run smartfinance-ai download-model

eval: model    ## offline eval on the golden set, gated (QA-10)
	SF_AI_LOG_LEVEL=ERROR uv run smartfinance-ai eval --gates evals/gates.offline.json

eval-search: model   ## semantic vs keyword search on labeled queries, held-out split, gated
	SF_AI_LOG_LEVEL=ERROR uv run smartfinance-ai eval-search --min-hit-at-3 0.9

eval-ledger-search: model  ## a question about the ledger to its filter, held-out split, gated (SC-007)
	SF_AI_LOG_LEVEL=ERROR uv run smartfinance-ai eval-ledger-search --min-categories 0.8 --min-dates 0.9

eval-voice:          ## voice labelling: which row a loose Persian phrase picks, gated
	SF_AI_LOG_LEVEL=ERROR uv run smartfinance-ai eval-voice --min-accuracy 0.9

eval-rag: model      ## help assistant retrieval on labeled questions, held-out split, gated
	SF_AI_LOG_LEVEL=ERROR uv run smartfinance-ai eval-rag --min-hit-at-3 0.8

e2e: model           ## the real image with real Postgres, Redis, RabbitMQ, checked from outside
	$(COMPOSE_TEST) --profile e2e up -d --build --wait postgres redis rabbitmq
	$(COMPOSE_TEST) --profile e2e up -d --build ai-migrate ai-api ai-worker
	uv run python scripts/e2e_smoke.py $(E2E_ARGS)

e2e-down:            ## remove the test containers and their data
	$(COMPOSE_TEST) --profile e2e down -v

docker-build:
	docker build --build-arg PYTHON_IMAGE=$(PYTHON_IMAGE) -t $(IMAGE) .

proto:         ## regenerate Python code from ../../proto into src/smartfinance
	rm -rf src/smartfinance
	uv run python -m grpc_tools.protoc -I $(PROTO_ROOT) \
		--python_out=src --grpc_python_out=src \
		--mypy_out=src --mypy_grpc_out=src \
		$(PROTO_FILES)
	find src/smartfinance -type d -exec touch {}/__init__.py \;

proto-check: proto   ## fail if committed generated code is stale
	@test -z "$$(git status --porcelain -- src/smartfinance)" \
		|| (echo "generated code is stale: run 'make proto' and commit"; git status --short -- src/smartfinance; exit 1)
