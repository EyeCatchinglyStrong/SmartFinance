# Receipt Design System

The Receipt design system is the visual source of truth for SmartFinance. It embodies the metaphor of ink on paper ("جوهر روی کاغذ؛ هر ردیف یک قلم، هر رنگ یک مُهر") with sharp edges, physical paper slips, and stamp-like financial feedback states.

## Canonical Sources & Platforms

1. **Google Stitch Project (Cloud Design Platform & MCP)**:
   - **Project Name:** `projects/5923017220977550729` (SmartFinance - Receipt Design System)
   - **Web Console:** [stitch.withgoogle.com](https://stitch.withgoogle.com)
   - **Design System Asset:** `assets/f03d6f478c40466797de5572a4cf631d` (Ink Receipt System)
   - **Specification Manifest:** [`DESIGN.md`](DESIGN.md)

2. **Local Standalone Mockup Assets**:
   - All 16 mobile screens and 10 interactive modals/sheets are authored as standalone HTML and rendered to PNG screenshots under [`screens/`](screens/).
   - Every screen and modal is interconnected with realistic clickable mock navigation (nav bars, buttons, sheet triggers, and back links).
   - Every screen is tracked in the official [Approval Register](SCREEN_CATALOG.md).

## Reference Artifacts

- [Foundations reference](reference/receipt-v1/foundations/Main.dc.html)
- [Components reference](reference/receipt-v1/components/Components.dc.html)
- [Design Tokens & Guidelines](DESIGN.md)
- [Screen Approval Catalog](SCREEN_CATALOG.md)

The supplied pages establish the Receipt language: Persian RTL content, IBM Plex Sans Arabic typography, semantic finance colors, a 4px spacing scale, sharp edges, ledger rows, and stamp-like feedback states. They are reference mockups only. Do not copy their exported React runtime or inline markup into the Flutter or admin applications.

## Canonical Workflow

1. Maintain shared tokens and components in [`DESIGN.md`](DESIGN.md).
2. Get human designer approval for design system token changes.
3. Use the approved design tokens in feature screens (`docs/design-system/screens/`).
4. Get human approval for the screen before `[front]` implementation begins.

See the [Design Mockup & Approval Workflow Guide](../guidelines/design-mockup-workflow.md) for setup, approval records, and agent operating rules.
