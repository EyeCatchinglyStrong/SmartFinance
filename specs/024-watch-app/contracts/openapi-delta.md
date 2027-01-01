# Contract proposal: 024 Watch App

`services/core/api/openapi.yaml` is sealed (INV-10). This file says what the watch uses from it as it is, and proposes two additions. Neither is made yet: the back-end lane and the product owner decide.

## 1. Used as it is

| Call | What for |
|---|---|
| `POST /v1/devices/challenge`, `POST /v1/devices/register` | The watch becomes a device of its own. It sends its Ed25519 public key as base64url SPKI DER and a signature over the characters of the nonce |
| `GET /v1/auth/captcha` | ALTCHA challenge, solved on the watch |
| `POST /v1/auth/otp/send`, `POST /v1/auth/otp/verify` | The code by SMS, and the user session. The second answer also carries the masked number for the settings |
| `POST /v1/auth/token/refresh` | New tokens. The old renewal token must not be used again |
| `POST /v1/auth/logout` | End of the session |
| `GET /v1/dashboard/summary?month=yyyymm` | The month. 404 means that the server has no spending data of this user |

`GET /v1/dashboard/summary` is in the contract but `core-api` does not serve it yet (TD-009, 016/T024).

## 2. Needed for the first version: a platform value

```yaml
RegisterDeviceRequest:
  properties:
    platform: {type: string, enum: [android, watchos]}   # was: [android]
```

- It adds a value to a request. Existing clients are not affected.
- In `core-api`: `validateRegister` in `usecase/devices/register.go` accepts only `android`, and the table has `CHECK (platform IN ('android'))` (`000002_core_identity.up.sql`), so it also takes a migration.
- The alternative is to register the watch as `android`. That needs no change, and it would make the list of devices wrong.

## 3. For later: what is left of the budget

```yaml
DashboardSummary:
  properties:
    budgets:
      type: array
      description: The limits that apply in this month (012). Absent if the server does not know them.
      items: {$ref: '#/components/schemas/DashboardBudget'}

DashboardBudget:
  type: object
  required: [category_id, limit_minor, spent_minor]
  properties:
    category_id: {type: string}
    limit_minor: {$ref: '#/components/schemas/MinorUnits'}
    spent_minor: {$ref: '#/components/schemas/MinorUnits'}
```

- It is a new optional field in a response. Existing clients are not affected.
- The server computes `spent_minor` by the rule of 012 (subtree of the category, no transfers, nothing deleted), so that a client needs no transactions for it. Without this field the watch would have to pull the whole ledger to find the budgets in it.
