# Design Mockup & Approval Workflow

This guide governs SmartFinance's local-first design workflow, screen mockup authoring, and human approval gate. It applies to Codex, Antigravity, all other agents, and human contributors.

## Non-Negotiable Rules

1. **Design Before Implementation:** Every user-facing screen, modal, or flow must have an approved standalone HTML + PNG mockup in `docs/design-system/screens/` before its `[front]` implementation begins.
2. **Design System (Calm money v2 / Receipt v1):** Per **ADR-0016**, new mockups and v2 screens follow **Calm money v2** (`docs/design-system/screens/_v2.css`), while Receipt v1 mockups (`#2A2926` desk, `#F3F1EA` paper, 0px corners) remain preserved:
   - Soft canvas (`#F4F5FA`), white rounded cards (`#FFFFFF`, `16px`–`22px` radii, soft elevation shadows)
   - Indigo primary (`#4F46E5`), pill buttons/chips (`999px`), floating bottom nav with central mic FAB
   - Semantic soft-tinted badges (`green-50`, `red-50`, `amber-50`, `teal-50`, `purple-50`, `primary-50`)
   - Tabular Persian numerals (`font-variant-numeric: tabular-nums`) and Toman display formatting (`int64` Rials in storage)
3. **100% Offline & Independent:**
   - Use embedded local fonts (`docs/design-system/fonts/fonts.css` with IBM Plex Sans Arabic). Zero external network requests during rendering.
   - Use crisp inline SVGs for all icons. Zero external web-font dependencies.
4. **Human Designer Approval Required:** Only the human designer (Mohammad Yavari) can approve a screen design. Agents may propose, code, render, and record approval upon explicit human sign-off; they never approve their own work.
5. **No Robotic Jargon:** Zero internal developer jargon (`INV-*` codes, ASCII dividers, fake SHA hashes, `AUTH_MODE=LOCAL_ONLY`). All Persian copy must be natural, respectful, and user-friendly.
6. **Privacy Guarantees:** Use only synthetic or scrubbed financial data in mockups, screenshots, and prompts. Never place raw SMS, real card/IBAN numbers, or actual balances in any design artifact (`INV-1`, `INV-2`).

---

## Directory Structure & Asset Layout

All design artifacts are version-controlled in git:

```text
docs/design-system/
├── DESIGN.md                     # Design system tokens and specifications
├── SCREEN_CATALOG.md             # Authoritative approval register for all screens
├── fonts/
│   ├── fonts.css                 # Standalone Base64 embedded font bundle
│   └── ibm-plex-sans-arabic-*.ttf
├── screens/
│   ├── s01_splash_permissions.html
│   ├── s01_splash_permissions.png
│   ├── s02_dashboard.html
│   ├── s02_dashboard.png
│   └── ... (S01 to S15 + Modals & Overlays)
└── reference/                    # Reference design tokens
```

---

## Screen Authoring & Headless Rendering Protocol

For each new screen, modal, or flow:

### 1. Author Semantic HTML Mockup
Create `docs/design-system/screens/<screen_id>_<name>.html` with:
- Direction `dir="rtl"` and `lang="fa"`.
- Local font stylesheet: `<link rel="stylesheet" href="../fonts/fonts.css"/>`.
- Tailwind CSS configuration matching theme colors (`paper`, `ink`, `faded-ink`, `desk`, stamps, markers).
- Exact 420px mobile viewport container (`w-full max-w-md bg-paper receipt-zigzag-bottom shadow-2xl relative mb-16 border-t-4 border-ink`).

### 2. Render Headless Screenshot
Execute Chrome headless command locally:
```bash
google-chrome-stable --headless=new --disable-gpu --no-sandbox --window-size=420,1350 --screenshot=docs/design-system/screens/<screen_id>_<name>.png docs/design-system/screens/<screen_id>_<name>.html
```

### 3. Review & Human Approval Gate
1. Present the rendered PNG and direct file links to the human designer.
2. Address any requested typography, spacing, or copy adjustments.
3. Upon human approval (`"approved"`), update `docs/design-system/SCREEN_CATALOG.md` with:
   - Screen ID and Title
   - Local asset links (`.html` and `.png`)
   - Approval status (`APPROVED`)
   - Approved By (Mohammad Yavari) and Approval Date.
4. Record the approved mockup links in the feature's `spec.md` and `tasks.md`.
5. Only then may the Flutter `[front]` implementation begin.
