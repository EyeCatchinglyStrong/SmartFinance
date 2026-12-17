# Drift Device Schema Snapshots

This directory stores serialized Drift schema snapshots for `AppDatabase` (`apps/mobile/lib/data/local/app_database.dart`) used by `drift_dev` to generate migration verification helpers in `apps/mobile/test/generated_migrations/`.

## Historical Preservation Policy

- **`drift_schema_v1.json` is a frozen historical input.** Do **not** overwrite or regenerate it from the current codebase. Every future schema bump (`v2`, `v3`, ...) relies on preserving earlier snapshots intact so `SchemaVerifier` / `GeneratedHelper` can test step-by-step upgrades from historical versions.

## Provenance

### `drift_schema_v1.json`
- **Source revision:** `55f3c3c554f7dcd544ecb2b0cd8946e72776e44d` (`55f3c3c`, `Apply current Jalali date and merchant filters in ledger smart search (008/T016)`)
- **Schema state:** `AppDatabase.schemaVersion == 1` (15 Drift-managed tables), immediately prior to commit `5ce10cb53c4bcd3d5a3cbb4d93c5aaabe8ff0202` (`5ce10cb`, `Add SQLite ledger search index and v2 migration (008/T005)`), which bumped `schemaVersion` to `2` and introduced the FTS5 ledger search index (`fts.dart`).
- **Recovery procedure:** Extracted from a detached temporary git worktree at `55f3c3c554f7dcd544ecb2b0cd8946e72776e44d`:
  ```sh
  git worktree add --detach /tmp/sf-v1-tmp 55f3c3c554f7dcd544ecb2b0cd8946e72776e44d
  (cd /tmp/sf-v1-tmp/apps/mobile && flutter pub get && dart run drift_dev schema dump lib/data/local/app_database.dart <repo>/apps/mobile/drift_schemas/drift_schema_v1.json)
  git worktree remove --force /tmp/sf-v1-tmp
  ```

### `drift_schema_v2.json`
- **Source:** Current `apps/mobile/lib/data/local/app_database.dart` (`schemaVersion == 2`).
- **Note:** Because the v2 FTS5 virtual table and triggers are created via custom SQL in `createLedgerSearchIndex` (`apps/mobile/lib/data/local/fts.dart`), `drift_schema_v2.json` captures the 15 Drift-managed tables at schema version 2.

## Regenerating Current Snapshot & Verifier Helpers

From the repository root:

```sh
make mobile-drift-schema
```

Or directly from `apps/mobile`:

```sh
dart run drift_dev schema dump lib/data/local/app_database.dart drift_schemas/drift_schema_v2.json
dart run drift_dev schema generate drift_schemas test/generated_migrations
```

This updates `drift_schema_v2.json` and regenerates `apps/mobile/test/generated_migrations/{schema,schema_v1,schema_v2}.dart` while leaving `drift_schema_v1.json` untouched.

To verify there is no tracked or untracked drift across generated files (including `drift_schemas/` and `test/generated_migrations/`), run:

```sh
make check-generated
```
