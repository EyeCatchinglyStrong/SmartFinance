# Implementation Plan: Analytics, Reports & Data Export

**Branch**: `014-analytics-export` (`sprint3/feat/app-analytics`, from `main`) | **Date**: 2026-11-15 | **Spec**: [spec.md](spec.md)

## Summary

Flutter-only. `analyticsProvider(period)` over SQL aggregates (reusing 011's spend predicate), S13 page, and three exporters (XLSX via `excel`, PDF via `pdf` with embedded Vazirmatn, CSV/JSON ZIP via `archive`) running in isolates, with SAF save (`file_picker`/`saf` plugin) or share (`share_plus`). Decisions in [research.md](research.md).

## Technical Context

Dart/Flutter, drift, Riverpod, `excel`, `pdf`, `archive`, `share_plus` · Testing: unit (period buckets, largest remainder, escaping), golden (S13 + PDF raster), file-content tests, LibreOffice smoke in CI · Performance: backup < 10 s at 20k txns · Constraints: INV-1, INV-3, INV-7.

## Constitution Check

| Rule | Status | Evidence |
|---|---|---|
| Art. I | PASS | `[front]`, `[design]`, one `[devops]` CI smoke task |
| Art. II §2 | PASS | No contract change |
| Art. VII | PASS w/ gate | S13 approved; c15, c17, PDF template pending |
| INV-1/7 | PASS | `raw_messages` excluded; integer cells, text above 2^53 |

## Project Structure

```text
apps/mobile/lib/features/reports/{reports_page.dart,analytics_provider.dart,period.dart,trend_buckets.dart}
apps/mobile/lib/features/export/{xlsx_exporter.dart,pdf_report_exporter.dart,backup_exporter.dart,cell_escape.dart,export_runner.dart,export_sheet.dart}
apps/mobile/assets/fonts/Vazirmatn-*.ttf (already bundled by 004)
docs/design-system/screens/{c17_export_states,c18_pdf_report}.{html,png}
```

## Complexity Tracking

None.
