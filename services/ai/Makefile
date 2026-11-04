.DEFAULT_GOAL := check
IMAGE ?= smartfinance-ai:dev
PYTHON_IMAGE ?= python:3.12-slim

.PHONY: sync fmt lint typecheck test check docker-build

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

test:
	uv run pytest --cov --cov-report=term

check: lint typecheck test   ## everything CI runs

docker-build:
	docker build --build-arg PYTHON_IMAGE=$(PYTHON_IMAGE) -t $(IMAGE) .
