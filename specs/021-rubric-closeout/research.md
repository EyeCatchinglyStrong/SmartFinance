# Research: Rubric Close-Out (021)

- **R1 Figma**: Mockups are HTML; rebuild frames in Figma by hand from the approved PNGs (import as reference layers, then trace with library components) so the prototype is editable, not screenshots. `html.to.design`-style import plugins are acceptable for speed if the result uses library components.
- **R2 Structurizr**: DSL is text (reviewable in PRs); `structurizr/cli export -format png` needs a renderer, so use Structurizr Lite in Docker + Puppeteer export script, or export PlantUML and render with the PlantUML Docker image.
- **R3 Isolation**: Postgres REPEATABLE READ raises `40001` on write conflicts instead of silently losing updates; with the single-statement LWW upsert (016 R2) conflicts are rare, so a 3-attempt retry is enough. Settlement confirm uses `SELECT … FOR UPDATE` plus REPEATABLE READ.
