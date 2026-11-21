#!/usr/bin/env python3
"""Export spec-kit tasks (specs/0NN-*/tasks.md) to GitHub issues via gh CLI.

Usage: python3 scripts/planning/github_issues_sync.py . [--dry-run]   (needs an authenticated `gh` CLI)
Idempotent and resumable:
  1. ensures labels and milestones,
  2. closes duplicate issues for the same (feature, task) (keeps the lowest number),
  3. edits existing issues whose title/body no longer match tasks.md,
  4. creates issues for tasks that have none.
"""
import csv, glob, json, os, re, subprocess, sys, tempfile, time

REPO = "EyeCatchinglyStrong/SmartFinance"
BRANCH = os.environ.get("SPECS_BRANCH", "sprint1/docs/speckit-specs-and-tasks")
BLOB = f"https://github.com/{REPO}/blob/{BRANCH}"

DOMAIN_COLORS = {"front": "0E7C86", "back": "2A3F9E", "devops": "A8480A", "ai": "6A3FA0", "design": "1F7A4D"}
DOMAIN_DESC = {"front": "Flutter app and Kotlin capture adapter", "back": "Go core-api / core-worker",
               "devops": "CI/CD, containers, infra, observability", "ai": "Python AI service, prompts, evals",
               "design": "Receipt design system and mockups"}
PRIO_COLORS = {"P1": "B3261E", "P2": "A8480A", "P3": "5E5D53"}
EXTRA = {
    "type:task": "1E1E1A",
    "type:feature": "0E7C86",
    "type:chore": "5E5D53",
    "type:bug": "B3261E",
    "type:spike": "F3F1EA",
    "blocked:design": "F6EBB4",
}


def gh(args, retries=8):
    for attempt in range(retries):
        r = subprocess.run(["gh"] + args, capture_output=True, text=True)
        if r.returncode == 0:
            return r.stdout
        err = r.stderr.strip()
        if "already exists" in err:
            return ""
        wait = min(60, 5 * (attempt + 1))
        if "rate limit" in err.lower() or "secondary" in err.lower():
            wait = 90
        print(f"  gh failed ({err[:140]}), retry in {wait}s", flush=True)
        time.sleep(wait)
    raise SystemExit(f"gh {' '.join(args[:3])} failed permanently")


def parse_feature(d):
    name = os.path.basename(d.rstrip("/"))
    spec = open(os.path.join(d, "spec.md"), encoding="utf-8").read()
    tmd = open(os.path.join(d, "tasks.md"), encoding="utf-8").read()
    tm = re.search(r"^# Feature Specification: (.+)$", spec, re.M)
    prio = {m.group(1): m.group(2) for m in re.finditer(r"### User Story (\d+) - .*?\(Priority: (P\d)\)", spec)}
    tasks, phase = [], ""
    for line in tmd.splitlines():
        if line.startswith("## Phase"):
            phase = line[3:].strip()
        m = re.match(r"- \[ \] (T\d{3,}) (\[P\] )?(?:\[US(\d+)\] )?\[(front|back|devops|ai|design)\] (.*)$", line)
        if not m:
            continue
        tid, par, us, dom, desc = m.groups()
        p = prio.get(us, "P2") if us else ("P3" if "Polish" in phase else "P1")
        tasks.append(dict(id=tid, parallel=bool(par), us=us, domain=dom, desc=desc.strip(), phase=phase, priority=p))
    return dict(num=name[:3], name=name, title=tm.group(1) if tm else name, tasks=tasks)


def short_title(desc, limit=110):
    d = re.sub(r"\s+", " ", desc.replace("`", "")).strip()
    return d if len(d) <= limit else d[:limit].rsplit(" ", 1)[0].rstrip(",;:(") + " …"


def make_title(f, t):
    return f"[{f['num']}] {t['id']}: {short_title(t['desc'])}"


def classify_type_label(t):
    """Classify task as type:feature or type:chore (type:bug is reserved for defects)."""
    if t.get("us") or "User Story" in t.get("phase", ""):
        return "type:feature"
    if t.get("domain") == "devops" or "Polish" in t.get("phase", "") or "Setup" in t.get("phase", ""):
        return "type:chore"
    return "type:feature"


def load_estimates(root_dir):
    estimates = {}
    for csv_name in ("sprint1-assignments.csv", "next-tasks.csv"):
        path = os.path.join(root_dir, "docs", "planning", csv_name)
        if os.path.exists(path):
            with open(path, encoding="utf-8") as fh:
                for row in csv.DictReader(fh):
                    estimates[(row["feature"][:3], row["task"])] = row
    return estimates


def make_body(f, t, existing, estimates=None):
    def link_ref(m):
        feat, tid = (m.group(1) or f["num"]), m.group(2)
        n = existing.get((feat, tid))
        return f"{m.group(0)} (#{n})" if n else m.group(0)
    desc_linked = re.sub(r"(?:(\d{3}) )?\b(T\d{3,})\b", link_ref, t["desc"])
    est_line = ""
    if estimates and (f["num"], t["id"]) in estimates:
        row = estimates[(f["num"], t["id"])]
        est_line = f" · **Estimate**: {row.get('size', '?')} ({row.get('careful_h', '?')}h careful / {row.get('trust_h', '?')}h trust)"
    return "\n".join([
        f"**Feature**: [{f['name']}]({BLOB}/specs/{f['name']}/spec.md) — {f['title']}",
        f"**Task**: `{t['id']}` · **Domain**: `[{t['domain']}]` · **Priority**: {t['priority']}"
        + (f" · **User story**: US{t['us']}" if t["us"] else "")
        + (" · **Parallelizable** `[P]`" if t["parallel"] else "")
        + est_line,
        f"**Phase**: {t['phase']}", "", "### Task", desc_linked, "", "### References",
        f"- Tasks & dependency order: [{f['name']}/tasks.md]({BLOB}/specs/{f['name']}/tasks.md)",
        f"- Plan: [{f['name']}/plan.md]({BLOB}/specs/{f['name']}/plan.md) · Contracts: [{f['name']}/contracts/]({BLOB}/specs/{f['name']}/contracts/README.md)",
        f"- Validation: [{f['name']}/quickstart.md]({BLOB}/specs/{f['name']}/quickstart.md)",
        "", "### Definition of done",
        "- Tests written first and failing, then passing (Constitution Art. VI)",
        "- `make verify` green; contracts unchanged or updated through the plan",
        "- Synthetic data only; PR links this issue (`Closes #…`)", "",
        "_Exported from spec-kit `tasks.md`. Links point to the planning branch until PR #31 merges._",
    ])


def task_section(body):
    m = re.search(r"### Task\n(.*?)\n\n### References", body or "", re.S)
    return re.sub(r" \(#\d+\)", "", m.group(1)).strip() if m else None


def body_file(text):
    with tempfile.NamedTemporaryFile("w", delete=False, suffix=".md", encoding="utf-8") as tf:
        tf.write(text)
        return tf.name


def in_scope(num):
    """SPECKIT_FEATURES limits the sync to a range like 012-021 (default: every feature)."""
    rng = os.environ.get("SPECKIT_FEATURES")
    if not rng:
        return True
    lo, _, hi = rng.partition("-")
    return int(lo) <= int(num) <= int(hi or lo)


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else "."
    dry = "--dry-run" in sys.argv
    estimates = load_estimates(root)
    features = [parse_feature(d) for d in sorted(glob.glob(os.path.join(root, "specs/0*/")))
                if in_scope(os.path.basename(d.rstrip("/"))[:3])]
    total = sum(len(f["tasks"]) for f in features)
    print(f"{len(features)} features, {total} tasks", flush=True)

    # labels + milestones
    if not dry:
        for dom, col in DOMAIN_COLORS.items():
            gh(["label", "create", dom, "--repo", REPO, "--color", col, "--description", DOMAIN_DESC[dom], "--force"])
        for p, col in PRIO_COLORS.items():
            gh(["label", "create", f"priority:{p}", "--repo", REPO, "--color", col, "--force"])
        for t, col in EXTRA.items():
            gh(["label", "create", t, "--repo", REPO, "--color", col, "--force"])
        for f in features:
            gh(["label", "create", f"feature:{f['name']}", "--repo", REPO, "--color", "5E5D53", "--description", f["title"][:100], "--force"])
    ms = {m["title"]: m["number"] for m in json.loads(gh(["api", f"repos/{REPO}/milestones?state=all&per_page=100"]))}
    for f in features:
        f["milestone"] = f"{f['num']} {f['name'][4:]}"
        if f["milestone"] not in ms and not dry:
            gh(["api", f"repos/{REPO}/milestones", "-f", f"title={f['milestone']}", "-f",
                f"description={f['title']} — {BLOB}/specs/{f['name']}/spec.md"])
    print("labels/milestones ok", flush=True)

    # existing issues (all states), grouped by key
    issues = json.loads(gh(["issue", "list", "--repo", REPO, "--state", "all", "--limit", "2000", "--json", "number,title,body,state"]))
    groups = {}
    for i in issues:
        m = re.match(r"\[(\d{3})\] (T\d{3,}):", i["title"])
        if m:
            groups.setdefault((m.group(1), m.group(2)), []).append(i)
    existing = {}
    dupes = 0
    for k, lst in groups.items():
        lst.sort(key=lambda x: x["number"])
        existing[k] = lst[0]["number"]
        for extra in lst[1:]:
            if extra["state"] == "OPEN":
                dupes += 1
                print(f"duplicate #{extra['number']} of #{lst[0]['number']} {k}", flush=True)
                if not dry:
                    gh(["issue", "close", str(extra["number"]), "--repo", REPO, "--reason", "not planned",
                        "--comment", f"Duplicate of #{lst[0]['number']} (created twice by a retried request)."])
    print(f"{len(existing)} task issues exist, {dupes} duplicates closed", flush=True)
    byn = {i["number"]: i for i in issues}

    # sync changed + create missing
    edited = created = 0
    for f in features:
        for t in f["tasks"]:
            key = (f["num"], t["id"])
            title = make_title(f, t)
            if key in existing:
                cur = byn[existing[key]]
                if cur["title"] != title or task_section(cur["body"]) != t["desc"]:
                    edited += 1
                    print(f"edit #{cur['number']} {key}", flush=True)
                    if not dry:
                        path = body_file(make_body(f, t, existing, estimates))
                        gh(["issue", "edit", str(cur["number"]), "--repo", REPO, "--title", title, "--body-file", path])
                        os.unlink(path)
                        time.sleep(1.0)
                continue
            created += 1
            if dry:
                continue
            labels = [t["domain"], f"feature:{f['name']}", classify_type_label(t), f"priority:{t['priority']}"]
            if re.search(r"[Bb]locked by", t["desc"]):
                labels.append("blocked:design")
            path = body_file(make_body(f, t, existing, estimates))
            out = gh(["issue", "create", "--repo", REPO, "--title", title, "--body-file", path,
                      "--label", ",".join(labels), "--milestone", f["milestone"]])
            os.unlink(path)
            num = int(out.strip().rsplit("/", 1)[-1])
            existing[key] = num
            print(f"#{num} {title[:90]}", flush=True)
            time.sleep(1.2)
    print(f"DONE edited={edited} created={created} total={len(existing)}", flush=True)


if __name__ == "__main__":
    main()
