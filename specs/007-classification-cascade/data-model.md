# Data Model: 007

Tables per [`docs/architecture/data-model.md`](../../docs/architecture/data-model.md); this feature adds `transactions.alternatives_json` (documented there). Redis (core): `classify:job:{id}` (status, device_id, results; 72 h), `idem:{device}:{key}` (24 h), `quota:classify:{device}:{yyyymmdd}`. Redis (ai): `llm:budget:{yyyymmdd}` (micro-USD), singleflight is in-process.

Prediction application rules (device): `confirmed`/`manual` never overwritten; confidence ≥ `t_auto` → `auto`; else `needs_review` with alternatives; `level=none` → stays `needs_review`, no category.

Vote promotion (ai): per `merchant_key`, count distinct `contributor_hmac` by `to_category_id`; promote when distinct ≥ 5 and top share ≥ 0.8; record promotion in `merchants` (`source=promoted`) and bump `dictionary_versions`.
