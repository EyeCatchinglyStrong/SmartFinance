# Contracts: Shared Spaces (013)

| Contract | Authority | Status |
|---|---|---|
| `/v1/spaces*` (13 operations, tag `spaces`) | `services/core/api/openapi.yaml` (fragment: [openapi-spaces.yaml](openapi-spaces.yaml)) | sealed 2026-11-15 |
| Split allocation vectors | `testdata/split-allocation-vectors.json` (T003) | shared Go ↔ Dart |

Ports (Go): `SpaceRepository` (`Create`, `FindForMember`, `AddMember`, `AddExpense`, `Balances`, `Settlements…`), `SpaceKeyring.Encrypt/Decrypt(spaceID, aad, plaintext)`, `UserDeletionHandler` (017 registry).

Device: `spacesProvider`, `spaceDetailProvider(id)`, routes `/spaces`, `/spaces/:id`, `/spaces/:id/expense/new`, S05 action `shareToSpace(txnId)`.
