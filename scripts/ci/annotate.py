#!/usr/bin/env python3
"""Turn tool reports into GitHub Actions annotations and job-summary lines.

  annotate.py lint  <golangci-lint json report> [--prefix services/core]
  annotate.py junit <junit xml> [<junit xml> ...]

GitHub shows only a few annotations per step, so lint findings are grouped into
one annotation per linter that lists every finding. Failed tests get one
annotation each (first 10). The script never fails the job: the step that ran
the tool already did.
"""
import json
import os
import sys
import xml.etree.ElementTree as ET

MAX_MESSAGE = 60000  # annotation messages are capped at 64 KB
MAX_TEST_ANNOTATIONS = 10


def _data(text):
    return text.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")


def _prop(text):
    return _data(text).replace(":", "%3A").replace(",", "%2C")


def annotate(level, title, message):
    print(f"::{level} title={_prop(title)}::{_data(message[:MAX_MESSAGE])}")


def summary(lines):
    path = os.environ.get("GITHUB_STEP_SUMMARY")
    if path:
        with open(path, "a", encoding="utf-8") as out:
            out.write("\n".join(lines) + "\n")


def lint(report, prefix):
    with open(report, encoding="utf-8") as handle:
        issues = (json.load(handle) or {}).get("Issues") or []
    if not issues:
        summary(["### golangci-lint", "No findings."])
        return
    groups = {}
    for issue in issues:
        pos = issue.get("Pos") or {}
        name = pos.get("Filename", "?")
        path = f"{prefix.rstrip('/')}/{name}" if prefix else name
        text = f"{path}:{pos.get('Line', 0)}:{pos.get('Column', 0)}: {issue.get('Text', '')}"
        groups.setdefault(issue.get("FromLinter", "unknown"), []).append(text)
    rows = ["### golangci-lint", "", "| Linter | Findings |", "|---|---|"]
    for linter, items in sorted(groups.items(), key=lambda kv: -len(kv[1])):
        annotate("error", f"golangci-lint {linter}: {len(items)} finding(s)", "\n".join(items))
        rows.append(f"| {linter} | {len(items)} |")
    summary(rows)


def junit(paths):
    rows = ["### Go tests", "", "| Report | Tests | Failed | Skipped |", "|---|---|---|---|"]
    failures = []
    for path in paths:
        if not os.path.exists(path):
            continue
        cases = list(ET.parse(path).getroot().iter("testcase"))
        failed = [c for c in cases if c.find("failure") is not None or c.find("error") is not None]
        skipped = [c for c in cases if c.find("skipped") is not None]
        rows.append(f"| {os.path.basename(path)} | {len(cases)} | {len(failed)} | {len(skipped)} |")
        failures.extend(failed)
    for case in failures[:MAX_TEST_ANNOTATIONS]:
        node = case.find("failure") if case.find("failure") is not None else case.find("error")
        detail = (node.get("message") or "") + "\n" + (node.text or "")
        annotate("error", f"Test failed: {case.get('classname', '')} {case.get('name', '')}".strip(), detail.strip())
    if len(failures) > MAX_TEST_ANNOTATIONS:
        annotate("error", "More failed tests", f"{len(failures) - MAX_TEST_ANNOTATIONS} more failed tests are not annotated.")
    summary(rows)


def main(argv):
    if len(argv) >= 3 and argv[1] == "lint":
        prefix = argv[argv.index("--prefix") + 1] if "--prefix" in argv else ""
        lint(argv[2], prefix)
    elif len(argv) >= 3 and argv[1] == "junit":
        junit(argv[2:])
    else:
        print(__doc__, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
