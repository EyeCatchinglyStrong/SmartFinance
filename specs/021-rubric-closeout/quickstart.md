# Quickstart & Validation: Rubric Close-Out (021)

```bash
make docs-diagrams                                   # Mermaid renders
docker run --rm -v $PWD/docs/architecture/c4:/usr/local/structurizr structurizr/lite   # view C4
make core-test-integration TEST=concurrency
```
1. README Figma link opens the prototype; journeys clickable.
2. `specs/RUBRIC-COVERAGE.md`: every #1–#62 row Done with evidence or reason.
