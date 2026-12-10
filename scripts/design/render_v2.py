#!/usr/bin/env python3
"""Render v2 mockups: docs/design-system/screens/<name>_v2.html -> <name>_v2.png.

Screenshots only the `.app` frame (420px mobile, or 1440px for `.app.desk`) at 2x.
Usage: python3 scripts/design/render_v2.py [name_substring ...]
Requires playwright (python) and /usr/bin/google-chrome.
"""
import pathlib
import sys

from playwright.sync_api import sync_playwright

SCREENS = pathlib.Path(__file__).resolve().parents[2] / "docs/design-system/screens"


def main(filters: list[str]) -> int:
    files = sorted(SCREENS.glob("*_v2.html"))
    if filters:
        files = [f for f in files if any(s in f.name for s in filters)]
    with sync_playwright() as p:
        browser = p.chromium.launch(executable_path="/usr/bin/google-chrome", args=["--no-sandbox"])
        page = browser.new_page(viewport={"width": 1500, "height": 1000}, device_scale_factor=2)
        for f in files:
            page.goto(f.as_uri())
            page.wait_for_load_state("networkidle")
            page.evaluate("document.fonts.ready")
            frame = page.locator(".app").first
            out = f.with_suffix(".png")
            frame.screenshot(path=str(out))
            print("rendered", out.name)
        browser.close()
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
