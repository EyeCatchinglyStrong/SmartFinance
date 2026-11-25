# Quickstart & Validation: Analytics & Export (014)

```bash
make mobile-test        # period matrix, largest remainder, escaping, exporter content tests, goldens
make mobile-e2e TEST=reports
```
1. Seed synthetic Mehr → S13 matches `s13_analytics_reports.png`; switch chips → figures match the matrix.
2. Export XLSX → open in LibreOffice; amount column sum equals S13 expense total.
3. Export PDF → Persian RTL, fonts embedded (`pdffonts` shows Vazirmatn).
4. Backup ZIP → scan for synthetic raw SMS strings and 16-digit numbers → 0 hits.

## Measured
(SC-004)
