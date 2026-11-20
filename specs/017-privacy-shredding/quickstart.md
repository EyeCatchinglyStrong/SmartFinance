# Quickstart & Validation: Privacy & Shredding (017)

```bash
make core-test-integration TEST=account_deletion   # handlers, rollback, idempotency, user.deleted → AI votes gone
scripts/db/test_backup_shred.sh                     # dump → delete user → restore dump → 0 decryptable fields
make mobile-test && make mobile-e2e TEST=privacy
```
1. Seed synthetic raw SMS → S15 panels show «[حذف شد]» for name/balance/card.
2. Classify + crypto fetch → c23 log lists purposes and field names, no values.
3. Signed-in user with sync + space → M02 «حذف کامل» → 204, app at S01, empty DB.
4. Repeat with network off → relaunch → pending deletion retried and cleared.
