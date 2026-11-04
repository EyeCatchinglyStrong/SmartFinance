# Internal gRPC contracts

Source of truth for service-to-service APIs (ADR-0012). Code is generated from these
files; never hand-edit generated code.

| Package | Server | Clients |
|---------|--------|---------|
| `smartfinance.ai.v1` | AI service (`services/ai`) | core (`services/core`) |

## Compatibility rules (within `v1`)

- Only **additive** changes: new fields, new messages, new RPCs, new enum values.
- Never change a field's number or type, and never reuse a number. Delete a field by
  marking it `reserved`.
- Every enum's zero value is `*_UNSPECIFIED`, and servers must treat it as "unknown",
  never as a real value.
- A breaking change means a new package (`smartfinance.ai.v2`) served side by side
  until all clients move.

CI enforces this with `buf lint` and `buf breaking --against` the main branch.

## Generating code

- Python (AI service): `make proto` in `services/ai`. Generated code goes to
  `services/ai/src/smartfinance/` and is committed. CI checks it is up to date.
- Go (core): `buf generate` with the core team's `buf.gen.yaml`. `go_package` is set
  in each file.
