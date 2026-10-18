# ADR-0006: Parser templates as signed, versioned data

- **Status:** Proposed
- **Date:** 2026-10-18
- **Deciders:** Frontend, Backend, AI leads
- **Supersedes / Superseded by:** —

## Context

Bank SMS format drift is the top technical risk (FS §9.1: likelihood high). If parsing rules are compiled into the app, every format change needs a Play/APK release and user update, which takes days to weeks while coverage collapses. The admin role in FS §5 explicitly "manages parser templates".

## Decision

Templates are **data**: a YAML/JSON bundle with a pattern (named groups), field normalizers, a transaction type, and **fixtures**.
- Patterns are limited to an **RE2-compatible subset**: no backreferences, no lookaround, bounded quantifiers. Go (validation) and Dart (execution) then agree, and ReDoS is impossible.
- Bundles are versioned monotonically, **signed with Ed25519**, delta-distributed via `GET /v1/catalog/templates?since=`, and verified on device before use.
- Publishing is an admin action in two steps: proposal (by a human or the AI inducer) → review with fixtures passing → publish. CI runs all fixtures on every change.

## Alternatives considered

| Option | Pros | Cons |
|--------|------|------|
| **A. Signed data bundles (chosen)** | Hours-to-fix instead of weeks. Admin-manageable. Testable via fixtures. | Must design a restricted pattern language. Bundle signing key to protect. |
| B. Parsers in code (Dart) | Full language power | Release needed per format change. Can't use the induction pipeline. |
| C. Server-side parsing | Instant updates | Raw SMS would have to leave the device. Violates ADR-0002. |
| D. Remote code (scripts) downloaded | Max flexibility | Security nightmare. Store-policy violation. |

## Consequences

**Positive**
- Meets QA-2. Also makes the AI template-induction pipeline possible.
- The device telemetry counter `parser_unparsed_total{bank,bundle_version}` shows the impact of each version.

**Negative / accepted trade-offs**
- Some exotic formats may need features outside the restricted subset. We handle them with field post-processors (a whitelisted set of normalizers), never arbitrary code.
- Key management for the signing key (stored as a sealed secret, rotation procedure documented).

## Revisit when

- More than ~10 % of templates need post-processors. Then extend the DSL deliberately.
