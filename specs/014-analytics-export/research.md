# Research: Analytics & Export (014)

- **R1 Periods**: `Period.week|month|season|year(anchor)` built on 004 `JalaliPeriod`; week starts Saturday (Iranian convention). Swipe moves anchor ±1 period; `anchor ≤ today`.
- **R2 Aggregates**: reuse 011's spend predicate as a shared drift fragment `spendWhere()`, so S02, S10 (012), and S13 can't drift apart. Buckets via `GROUP BY` on a precomputed bucket index (`(occurred_at - start) / bucket_len`) for fixed-length buckets; Jalali months bucketed by a CASE over month boundaries.
- **R3 Percent**: largest remainder over basis points (sum 10000), shared with 011's donut helper.
- **R4 XLSX**: `excel` package; `sheet.isRTL = true`; integer cells via `IntCellValue`; |x| ≥ 2^53 → `TextCellValue` + note column. Formula escape in `cell_escape.dart` (OWASP CSV injection guidance).
- **R5 PDF**: `pdf` package with `pw.Font.ttf(Vazirmatn)`, `textDirection: rtl`; chart drawn with `pw.CustomPaint` primitives; golden by rasterizing page 1 with `printing.raster` in tests.
- **R6 Backup**: one CSV per table (RFC 4180, UTF-8 with BOM for Excel), `backup.json` `{schema_version, exported_at, app_version, tables:{…}}`; generated from drift row classes with an explicit allow-list of tables (deny by default, so new tables like `raw_messages` never leak).
- **R7 Isolate + temp files**: `Isolate.run` with a DB path + key passed via the 003 background-isolate opener; files in `getTemporaryDirectory()/exports/`; cleanup on start and with a 10-minute timer.
