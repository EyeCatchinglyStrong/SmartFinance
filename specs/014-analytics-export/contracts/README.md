# Contracts: Analytics & Export (014)

No REST/gRPC changes. Internal:

| Interface | Consumers |
|---|---|
| `analyticsProvider(Period)` → `PeriodAnalytics{income, expense, savingsBp?, topCategories[], trend[]}` | S13 |
| `spendWhere()` shared SQL fragment | 011 S02, 012 S10, 014 S13 |
| `BackupExporter.exportJson()` / `exportZip()` | S13, S15 (017) |
| `XlsxExporter.export(Period)`, `PdfReportExporter.export(Period)` | S13 |
| Route `/reports` | c15 app menu |
| `backup.json` schema v1 (see data-model) | future import |
