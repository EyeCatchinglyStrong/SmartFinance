# Quickstart & Validation: Ledger (008)

```bash
make mobile-test                         # queries, filters matrix, split editor, manual entry, search mapping, goldens
make mobile-e2e TEST=ledger              # patrol: browse/filter, split, delete/undo/trash, manual entry, NL search
```

1. `scripts/dev/seed-ledger.dart 2000` (debug) → S04 perf overlay: first page < 300 ms, no jank (SC-001).
2. Filter matrix test `test/features/ledger/filter_matrix_test.dart` → 40/40 (SC-002).
3. S05: split 480,000 → 320,000 + 160,000; try 300,000 + 160,000 → save disabled (SC-003).
4. Delete → undo; delete → trash → restore; FakeClock +31 d → purged.
5. S06: cash expense timed by 3 teammates (SC-004); transfer → pair linked, totals unchanged.
6. NL search with the stack running: 007 golden queries → expected rows (SC-005); airplane mode → local fallback; mitmproxy shows only the query (SC-006).
