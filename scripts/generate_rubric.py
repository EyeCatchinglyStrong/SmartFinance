import csv

csv_path = '/home/emmwhy/Downloads/SWE Course Project - Master Metrics & Track Rubric  - Software Engineering Course Project - Master Metrics & Track Rubric.csv'

with open(csv_path, mode='r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    rows = list(reader)

def get_tag(cat, metric):
    c = cat.lower()
    m = metric.lower()
    # Design tag is strictly UI/UX & Visuals
    if 'ui/ux product design' in c or 'figma' in m or 'visual system' in m:
        return '[design]'
    # AI tag
    if 'ai' in c or 'rag' in m or 'semantic search' in m or 'embeddings' in m:
        return '[ai]'
    # DevOps tag
    if 'devops' in c or 'infrastructure' in c or 'docker' in m or 'vps' in m or 'ci/cd' in m or 'kubernetes' in m or 'prometheus' in m or 'loki' in m or 'backup' in m or 'nginx' in m or 'firewall' in m or 'k8s' in m:
        return '[devops]'
    # Frontend tag
    if 'frontend' in m or 'frontend' in c or 'seo' in c or 'component unit' in m or 'analytics' in c or 'e2e' in m or 'user journey' in m or 'funnel' in m:
        return '[front]'
    # Backend tag covers core logic, DB, architecture, APIs, git workflow, and security
    return '[back]'

content = '''# SmartFinance: Master Grading & Track Rubric Scorecard

| | |
|---|---|
| **Document** | Course Grading & Compliance Tracker |
| **System** | SmartFinance |
| **Source** | `SWE Course Project - Master Metrics & Track Rubric.csv` |
| **Status** | Active Living Document |
| **Target Score** | 100% Mandatory Core + Tracks 1, 2, and 3 Bonus Points |

---

## 1. Executive Summary & Strategy

This document is the authoritative compliance scorecard tracking every deliverable required by the Software Engineering Course Evaluation Rubric.

### Committed Tracks:
1. **Mandatory Core (35 Metrics - 156 Points)**: Baseline requirements for all project facets (Design, Backend, Frontend, DevOps, Security, Testing, Architecture).
2. **Track 1: Cloud Infrastructure & Resilience (8 Metrics - 42 Points)**: Kubernetes, Prometheus/Grafana, automated backups, Loki centralized logging, multi-stage Dockerfiles.
3. **Track 2: High-Performance Backend & Distributed Systems (15 Metrics - 80 Points)**: RabbitMQ asynchronous messaging, transactional outbox, clean architecture & design patterns, load testing & benchmarks, NFRs, rate limiting.
4. **Track 3: Applied AI & Search Engineering (4 Metrics - 29 Points)**: RAG integration, semantic vector search with pgvector, hybrid classification cascade.

---

'''

tracks = {}
for r in rows:
    t = r['Track / Tier'].strip()
    tracks.setdefault(t, []).append(r)

for t, items in tracks.items():
    total_pts = sum(int(x['Points']) for x in items if x['Points'].isdigit())
    content += f'## {t} ({len(items)} Items · Total {total_pts} Points)\n\n'
    content += '| Metric Name | Category | Pts | Domain Tag | Definition of Done (Acceptance Criteria) | Status | Verification Artifact |\n'
    content += '|---|---|:---:|:---:|---|:---:|---|\n'
    for item in items:
        m = item['Metric Name'].strip()
        cat = item['Category'].strip()
        pts = item['Points'].strip()
        dod = item['Definition of Done (Acceptance Criteria)'].strip().replace('\n', '<br/>').replace('|', '/')
        tag = get_tag(cat, m)
        content += f'| **{m}** | {cat} | {pts} | `{tag}` | {dod} | Planned | — |\n'
    content += '\n---\n\n'

with open('docs/grading-rubric.md', 'w', encoding='utf-8') as out:
    out.write(content)

print('Generated docs/grading-rubric.md successfully!')
