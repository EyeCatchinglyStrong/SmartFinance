.PHONY: help docs-diagrams

help: ## Show this help message
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-22s\033[0m %s\n", $$1, $$2}'

docs-diagrams: ## Render Mermaid architecture diagrams to PNG (data-model-device.png, data-model-core.png, data-model-ai.png)
	@./scripts/docs/render-diagrams.sh
