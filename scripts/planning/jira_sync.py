#!/usr/bin/env python3
"""Sync spec-kit tasks into Jira Cloud (Epics per feature, Tasks per task).

Run from the repository root. Env: JIRA_EMAIL (required), JIRA_SITE, JIRA_PROJECT, JIRA_BOARD,
JIRA_TOKEN_FILE (default ~/.config/smartfinance/jira-token, chmod 600, never commit it).

Usage:
  jira_sync.py discover                      # print project, issue types, fields, users, sprints
  jira_sync.py sync [--dry-run] [--limit N]  # create missing, update changed (idempotent)

Reads: specs/0NN-*/tasks.md + spec.md, docs/planning/sprint1-assignments.csv (owner, size),
GitHub issue numbers via `gh issue list`. Token: ~/.config/smartfinance/jira-token (never printed).
State: ~/.config/smartfinance/jira-map.json (feature/task -> Jira key).
"""
import base64, csv, glob, http.client, json, os, re, subprocess, sys, time, urllib.error, urllib.parse, urllib.request

SITE = os.environ.get("JIRA_SITE", "https://mohammadsomething.atlassian.net")
PROJECT = os.environ.get("JIRA_PROJECT", "SCRUM")
BOARD = int(os.environ.get("JIRA_BOARD", "1"))
EMAIL = os.environ.get("JIRA_EMAIL") or sys.exit("Set JIRA_EMAIL to the Atlassian account email that owns the token")
GH_REPO = "EyeCatchinglyStrong/SmartFinance"
BRANCH = os.environ.get("SPECS_BRANCH", "sprint1/docs/speckit-specs-and-tasks")
BLOB = f"https://github.com/{GH_REPO}/blob/{BRANCH}"
ROOT = os.getcwd()
CFG = os.path.expanduser("~/.config/smartfinance")
MAP_PATH = os.path.join(CFG, "jira-map.json")
TOKEN_PATH = os.environ.get("JIRA_TOKEN_FILE", os.path.join(CFG, "jira-token"))
TOKEN = open(TOKEN_PATH).read().strip()
AUTH = "Basic " + base64.b64encode(f"{EMAIL}:{TOKEN}".encode()).decode()
POINTS = {"S": 1, "M": 2, "M+": 3, "L": 3, "L+": 5, "design": 1, "data": 3, "data+": 3, "S+": 1, "design+": 1}
PRIORITY = {"P1": "High", "P2": "Medium", "P3": "Low"}


def api(method, path, body=None, retries=6):
    url = path if path.startswith("http") else SITE + path
    data = json.dumps(body).encode() if body is not None else None
    for attempt in range(retries):
        req = urllib.request.Request(url, data=data, method=method, headers={
            "Authorization": AUTH, "Accept": "application/json", "Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                raw = r.read()
                return json.loads(raw) if raw else {}
        except urllib.error.HTTPError as e:
            msg = e.read().decode(errors="replace")[:500]
            if e.code == 429 or e.code >= 500:
                wait = int(e.headers.get("Retry-After") or 5 * (attempt + 1))
                print(f"  {e.code}, retry in {wait}s", flush=True); time.sleep(wait); continue
            raise SystemExit(f"HTTP {e.code} {method} {path}: {msg}")
        except (urllib.error.URLError, TimeoutError, http.client.HTTPException, ConnectionError, OSError) as e:
            print(f"  network: {e}, retry", flush=True); time.sleep(5 * (attempt + 1))
    raise SystemExit(f"failed: {method} {path}")


def discover():
    me = api("GET", "/rest/api/3/myself")
    proj = api("GET", f"/rest/api/3/project/{PROJECT}")
    types = api("GET", f"/rest/api/3/issue/createmeta/{PROJECT}/issuetypes")
    fields = api("GET", "/rest/api/3/field")
    users = api("GET", f"/rest/api/3/user/assignable/search?project={PROJECT}&maxResults=200")
    sprints = api("GET", f"/rest/agile/1.0/board/{BOARD}/sprint?state=active,future")
    pri = api("GET", "/rest/api/3/priority/search")
    return dict(me=me, proj=proj, types=types, fields=fields, users=users, sprints=sprints, pri=pri)


def adf(blocks):
    """blocks: list of ('p', text) | ('h', text) | ('link', text, url) | ('ul', [items])"""
    content = []
    for b in blocks:
        if b[0] == "h":
            content.append({"type": "heading", "attrs": {"level": 3}, "content": [{"type": "text", "text": b[1]}]})
        elif b[0] == "p":
            content.append({"type": "paragraph", "content": [{"type": "text", "text": b[1]}]})
        elif b[0] == "ul":
            content.append({"type": "bulletList", "content": [
                {"type": "listItem", "content": [{"type": "paragraph", "content": (
                    [{"type": "text", "text": it[0], "marks": [{"type": "link", "attrs": {"href": it[1]}}]}]
                    if isinstance(it, tuple) else [{"type": "text", "text": it}])}]} for it in b[1]]})
    return {"type": "doc", "version": 1, "content": content}


def short(desc, n=200):
    d = re.sub(r"\s+", " ", desc.replace("`", "")).strip()
    return d if len(d) <= n else d[:n].rsplit(" ", 1)[0].rstrip(",;:(") + " …"


def in_scope(num):
    """SPECKIT_FEATURES limits the sync to a range like 012-021 (default: every feature)."""
    rng = os.environ.get("SPECKIT_FEATURES")
    if not rng:
        return True
    lo, _, hi = rng.partition("-")
    return int(lo) <= int(num) <= int(hi or lo)


def load_tasks():
    owners = {}
    for csv_name in ("sprint1-assignments.csv", "next-tasks.csv"):
        path = os.path.join(ROOT, "docs/planning", csv_name)
        if os.path.exists(path):
            owners.update({(r["feature"][:3], r["task"]): r for r in csv.DictReader(open(path, encoding="utf-8"))})
    feats = []
    for d in sorted(glob.glob(os.path.join(ROOT, "specs/0*/"))):
        name = os.path.basename(d.rstrip("/"))
        if not in_scope(name[:3]):
            continue
        spec = open(d + "spec.md", encoding="utf-8").read()
        title = re.search(r"^# Feature Specification: (.+)$", spec, re.M).group(1)
        prio = {m[1]: m[2] for m in re.finditer(r"### User Story (\d+) - .*?\(Priority: (P\d)\)", spec)}
        phase, tasks = "", []
        for line in open(d + "tasks.md", encoding="utf-8"):
            if line.startswith("## Phase"):
                phase = line[3:].strip()
            m = re.match(r"- \[ \] (T\d{3,}) (\[P\] )?(?:\[US(\d+)\] )?\[(front|back|devops|ai|design)\] (.*)", line)
            if m:
                tid, par, us, dom, desc = m.groups()
                o = owners.get((name[:3], tid), {"owner": "", "size": "M", "design_gate": ""})
                p = prio.get(us, "P2") if us else ("P3" if "Polish" in phase else "P1")
                tasks.append(dict(id=tid, us=us, dom=dom, desc=desc.strip(), phase=phase, prio=p, par=bool(par),
                                  owner=o["owner"], size=o["size"], gate=o["design_gate"] == "yes"))
        feats.append(dict(num=name[:3], name=name, title=title, tasks=tasks))
    return feats


def gh_numbers():
    out = subprocess.run(["gh", "issue", "list", "--repo", GH_REPO, "--state", "all", "--limit", "2000",
                          "--json", "number,title,state"], capture_output=True, text=True, check=True).stdout
    nums = {}
    for i in sorted(json.loads(out), key=lambda x: x["number"]):
        m = re.match(r"\[(\d{3})\] (T\d{3,}):", i["title"])
        if m and i["state"] == "OPEN":
            nums.setdefault((m[1], m[2]), i["number"])
    return nums


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "discover"
    dry = "--dry-run" in sys.argv
    limit = int(sys.argv[sys.argv.index("--limit") + 1]) if "--limit" in sys.argv else None
    info = discover()
    tnames = {t["name"]: t["id"] for t in info["types"].get("issueTypes", info["types"].get("values", []))}
    sp_field = next((f["id"] for f in info["fields"] if f["name"] in ("Story point estimate", "Story Points")), None)
    sprint = next((s for s in info["sprints"].get("values", []) if s["state"] == "active"), None) or \
             next(iter(info["sprints"].get("values", [])), None)
    prios = {p["name"]: p["id"] for p in info["pri"].get("values", [])}
    users = {u["displayName"].lower(): u["accountId"] for u in info["users"]}
    if mode == "discover":
        print("me:", info["me"].get("displayName"), "| project:", info["proj"]["name"], info["proj"].get("style"))
        print("issue types:", list(tnames))
        print("story points field:", sp_field, "| priorities:", list(prios))
        print("sprint:", sprint and (sprint["id"], sprint["name"], sprint["state"]))
        print("assignable users:", [u["displayName"] for u in info["users"]])
        return

    feats = load_tasks()
    ghn = gh_numbers()
    state = json.load(open(MAP_PATH)) if os.path.exists(MAP_PATH) else {}
    # Rebuild state from Jira itself (source of truth) and remove duplicates.
    found, token = {}, None
    while True:
        q = {"jql": f"project = {PROJECT} AND labels = speckit ORDER BY key ASC", "fields": ["summary", "issuetype"], "maxResults": 100}
        if token: q["nextPageToken"] = token
        page = api("POST", "/rest/api/3/search/jql", q)
        for iss in page.get("issues", []):
            summ = iss["fields"]["summary"]; key = iss["key"]
            m = re.match(r"\[(\d{3})\] (T\d{3,}):", summ)
            k = f"{m[1]}/{m[2]}" if m else (f"epic:{summ[:3]}" if iss["fields"]["issuetype"]["name"] == "Epic" else None)
            if k: found.setdefault(k, []).append(key)
        token = page.get("nextPageToken")
        if not token or page.get("isLast"): break
    def knum(x): return int(x.split("-")[1])
    dupes = 0
    for k, keys_ in found.items():
        keys_.sort(key=knum)
        state[k] = keys_[0]
        for extra in keys_[1:]:
            dupes += 1
            print(f"duplicate {extra} of {keys_[0]} ({k})", flush=True)
            if not dry:
                api("DELETE", f"/rest/api/3/issue/{extra}")
    for k in list(state):
        if k not in found:
            del state[k]
    if not dry:
        json.dump(state, open(MAP_PATH, "w"), indent=1)
    print(f"in Jira: {len(found)} (dupes removed: {dupes})", flush=True)
    # match owners -> Jira accounts by first name / full name
    import difflib
    def account(owner):
        o = owner.lower().split()
        if not o:
            return None
        best, score = None, 0.0
        for dn, aid in users.items():
            d = dn.split()
            if " ".join(d) == " ".join(o):
                return aid
            # surname must match (fuzzy: Rastegar ~ Rastgar); first names may be shortened (Mohammad Amin ~ amin)
            sur = difflib.SequenceMatcher(None, o[-1], d[-1]).ratio()
            first_ok = d[0] in o[:-1]
            sc = sur + (0.2 if first_ok else 0)
            if sur >= 0.8 and sc > score:
                best, score = aid, sc
        return best
    missing_people = sorted({t["owner"] for f in feats for t in f["tasks"] if t["owner"] and not account(t["owner"])})
    epic_type = tnames.get("Epic"); task_type = tnames.get("Task") or tnames.get("Story")
    print(f"types epic={epic_type} task={task_type} points={sp_field} sprint={sprint and sprint['name']}")
    print("owners without a Jira account (left unassigned):", missing_people or "none")
    created = updated = 0

    # epics
    for f in feats:
        k = f"epic:{f['num']}"
        summary = f"{f['num']} {f['name'][4:]} — {f['title']}"
        if k not in state:
            if dry:
                print("would create epic", summary); continue
            fields = {"project": {"key": PROJECT}, "issuetype": {"id": epic_type}, "summary": summary[:250],
                      "labels": [f"feature-{f['num']}", "speckit"],
                      "description": adf([("p", f"Spec-kit feature {f['name']}."),
                                          ("ul", [("spec.md", f"{BLOB}/specs/{f['name']}/spec.md"),
                                                  ("tasks.md", f"{BLOB}/specs/{f['name']}/tasks.md"),
                                                  ("plan.md", f"{BLOB}/specs/{f['name']}/plan.md")])])}
            state[k] = api("POST", "/rest/api/3/issue", {"fields": fields})["key"]
            json.dump(state, open(MAP_PATH, "w"), indent=1); created += 1
            print("epic", state[k], summary, flush=True)

    # tasks (bulk create, 50 per call)
    batch, keys = [], []
    def flush():
        nonlocal created
        if not batch:
            return
        res = api("POST", "/rest/api/3/issue/bulk", {"issueUpdates": batch})
        for kk, iss in zip(keys, res.get("issues", [])):
            state[kk] = iss["key"]
        for err in res.get("errors", []):
            print("  error:", json.dumps(err)[:300])
        json.dump(state, open(MAP_PATH, "w"), indent=1)
        created += len(res.get("issues", [])); print(f"  created {created}", flush=True)
        batch.clear(); keys.clear(); time.sleep(1)

    n = 0
    for f in feats:
        for t in f["tasks"]:
            k = f"{f['num']}/{t['id']}"
            gh = ghn.get((f["num"], t["id"]))
            summary = f"[{f['num']}] {t['id']}: {short(t['desc'], 200)}"[:250]
            labels = [t["dom"], f"feature-{f['num']}", t["prio"], "speckit"] + (["blocked-design"] if t["gate"] else [])
            desc = adf([
                ("p", f"Task {t['id']} · domain [{t['dom']}] · {t['prio']}" + (f" · US{t['us']}" if t["us"] else "") + (" · parallel [P]" if t["par"] else "") + f" · owner: {t['owner'] or 'unassigned'} · size {t['size']}"),
                ("p", f"Phase: {t['phase']}"),
                ("h", "Task"), ("p", t["desc"].replace("`", "")),
                ("h", "Links"),
                ("ul", ([("GitHub issue #%d" % gh, f"https://github.com/{GH_REPO}/issues/{gh}")] if gh else []) +
                       [("tasks.md", f"{BLOB}/specs/{f['name']}/tasks.md"), ("spec.md", f"{BLOB}/specs/{f['name']}/spec.md"),
                        ("contracts", f"{BLOB}/specs/{f['name']}/contracts/README.md")]),
                ("h", "Definition of done"),
                ("ul", ["Tests written first and failing, then passing (Constitution Art. VI)",
                        "make verify green; contracts unchanged or updated through the plan",
                        "Synthetic data only; PR mentions the Jira key and closes the GitHub issue"]),
            ])
            fields = {"project": {"key": PROJECT}, "issuetype": {"id": task_type}, "summary": summary,
                      "labels": labels, "description": desc, "parent": {"key": state.get(f"epic:{f['num']}")}}
            if t["prio"] in PRIORITY and PRIORITY[t["prio"]] in prios:
                fields["priority"] = {"id": prios[PRIORITY[t["prio"]]]}
            if sp_field:
                fields[sp_field] = POINTS.get(t["size"], 2)
            acc = account(t["owner"])
            if acc:
                fields["assignee"] = {"accountId": acc}
            if k in state:
                if not dry and "--update" in sys.argv:
                    api("PUT", f"/rest/api/3/issue/{state[k]}", {"fields": {x: fields[x] for x in fields if x not in ("project", "issuetype", "parent")}})
                    updated += 1
                continue
            if dry:
                n += 1; continue
            batch.append({"fields": fields}); keys.append(k); n += 1
            if len(batch) == 50:
                flush()
            if limit and n >= limit:
                break
        if limit and n >= limit:
            break
    if not dry:
        flush()
    print(f"would create {n}" if dry else f"created {created}, updated {updated}")

    # sprint membership
    if sprint and not dry and "--sprint" in sys.argv:
        ks = [v for kk, v in state.items() if not kk.startswith("epic:")]
        for i in range(0, len(ks), 50):
            api("POST", f"/rest/agile/1.0/sprint/{sprint['id']}/issue", {"issues": ks[i:i + 50]})
        print(f"added {len(ks)} issues to sprint {sprint['name']}")


if __name__ == "__main__":
    main()
