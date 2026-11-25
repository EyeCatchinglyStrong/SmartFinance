---
name: tdd
description: Test-Driven Development (TDD) discipline for SmartFinance. Enforces writing failing unit/property tests before implementation, boundary testing, and green verification.
---

# Test-Driven Development (TDD) Playbook

When developing features, bug fixes, or domain logic in SmartFinance, follow strict Red-Green-Refactor discipline.

## 1. Core Rule: Tests Before Code
1. **Red First**:
   - Write unit, table-driven, or property tests against the domain interface or component specification.
   - Run the test suite and confirm it **fails** for the expected reason (e.g. missing function, failed assertion).
   - Never implement code before the test exists and fails.
2. **Green Next**:
   - Implement the minimum amount of clean code necessary to make the test pass.
   - Do not add speculative abstractions or unneeded helper logic.
3. **Refactor**:
   - Clean up code structure, eliminate duplication, ensure strict naming and architectural layers.
   - Re-run tests to verify they remain green.

## 2. Testing by Domain

### Go Core (`services/core/`)
- Use table-driven tests (`tests := []struct{ name string; input ...; want ... }{...}`).
- Use `pgregory.net/rapid` for property-based testing (e.g., commutativity, idempotency, money arithmetic).
- Test error wrapping with `errors.Is` and `errors.As`.
- Run race detection: `go test -v -race ./...`.

### Python AI Service (`services/ai/`)
- Use `pytest` with parameterized tests (`@pytest.mark.parametrize`).
- Mock network / gRPC IO; test deterministic pure functions with golden vector files.
- Test edge cases (e.g., zero tokens, extreme confidence, invalid Jalali dates, empty strings).

### Flutter Mobile (`apps/mobile/`)
- Unit test controllers and repository fakes.
- Golden tests for UI widgets with light and dark themes.
- Test state lifecycle transitions (loading, data, error, empty).

## 3. Boundary & Invariant Checks
Always test:
- Zero / negative / extreme amounts.
- Currency mismatch errors (e.g., adding IRR to USD).
- PII scrubbing on malformed or interleaved input (e.g., card numbers with dashes/spaces).
- Timeout / context cancellation behavior.
