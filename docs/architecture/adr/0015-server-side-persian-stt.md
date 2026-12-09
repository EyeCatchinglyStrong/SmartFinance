# ADR-0015: Server-side Persian speech-to-text, and an LLM that picks the transaction

- **Status:** Proposed
- **Date:** 2026-12-08
- **Deciders:** Product owner (Roham), AI pair
- **Supersedes / Superseded by:** —

## Context

Feature 022 lets the user say a short Persian phrase and have an **existing** transaction
labelled: «۱۲۰ اسنپ», or «دیروز یه چیزی حدود صد و بیست هزار تومان اسنپ شدم، همون رو بزن اسنپ».
Nothing is created.

Two questions had to be answered: where speech becomes text, and who decides which
transaction the phrase means.

An earlier draft of this ADR chose on-device recognition (Android `SpeechRecognizer` in
offline mode) because audio cannot be scrubbed before it is sent, where a transcript can.
The product owner rejected that trade: the point of the feature is the comfort of saying a
loose sentence to an assistant that already knows your spending and having it do the right
thing. On-device Persian recognition is not good enough for that, and the matching cannot
be deterministic if the user is never required to name an exact amount.

Measurements on this project's own gateway (AvalAI, 2026-12-08), transcribing Persian
test audio, decided the model choice:

| model | «... اسنپ گرفتم» | «... قبض اینترنت شاتل ...» |
|---|---|---|
| `gpt-4o-transcribe` | merchant lost (`اسب`) | fell out of Persian entirely |
| `whisper-1` | merchant lost (`اصمب`) | `شاطل` |
| `groq.whisper-large-v3` | merchant lost (`اسام`) | `شاطل` |
| `groq.whisper-large-v3` **with the merchant dictionary as the `prompt`** | **`اسنپ`** | **`شاتل`** |

Brand names are where Persian recognition fails, and brand names are exactly what a label
needs. Passing the merchant dictionary as recognition vocabulary recovers them. The same
run showed `gpt-4o-transcribe` abandoning Persian on one clip despite `language=fa`, so it
is not the default.

## Decision

1. **Speech to text runs in `services/ai`**, against the OpenAI-compatible audio
   transcription endpoint already configured for the LLM gateway (AvalAI). Default model
   `groq.whisper-large-v3`, fallback `whisper-1`, `language=fa`.
2. **The merchant dictionary is sent as recognition vocabulary** (the `prompt` field),
   capped by the provider's token budget, drawn from the same seed that feeds cascade
   levels L2 and L3. The dictionary already lives in the AI service; no new store.
3. **The device sends audio to `core-api`, never to the AI service** (INV-4). `core-api`
   forwards it over gRPC. There is no mobile→AI path.
4. **The device sends candidate transactions, scrubbed** — at most 25 rows of
   `{row_id, amount_minor, currency, occurred_at, direction, merchant_display, category_id,
   label_source}`. No raw SMS body, no account or card number, no IBAN, no counterparty
   person name. The AI service holds none of it: candidates live for the length of the
   request and are not logged or stored (INV-1, INV-3).
5. **An LLM chooses the row and the label**, given the transcript and those candidates.
   It is told it may answer "none" and may answer "ambiguous" with more than one row. A
   deterministic matcher (amount tolerance, recency, label state) runs first and is the
   answer when the LLM is unavailable, over budget, or returns nothing usable.
6. **Nothing is written without a confirmation.** The response is a proposal. A row the
   user labelled themselves is flagged, and replacing it takes a second confirmation.
   Provenance is recorded per INV-6: `{level, model_id, prompt_version,
   calibrated_confidence}`, with the STT model id alongside the resolver's.

## Alternatives considered

| Option | Pros | Cons |
|--------|------|------|
| **A. Server STT + LLM resolver (chosen)** | Persian accuracy good enough to be usable. Loose phrasing works: no exact amount, no row named. Vocabulary biasing fixes brand names. One place to improve for every client. | Audio leaves the device. Needs network and a paid gateway. Candidate rows cross the boundary, scrubbed. Latency is a round trip plus a model call. |
| **B. On-device STT, deterministic matcher** | Audio never leaves. Works offline. No per-use cost. | Persian offline recognition is poor and often absent; the mic would be disabled on many phones. Cannot interpret a loose sentence. Was the earlier decision; rejected by the product owner. |
| **C. Server STT, deterministic matcher only** | No candidate rows leave the device. | Still needs an amount close to the real one and a merchant word that survived recognition. Gives up the feature's point. |
| **D. Self-hosted `faster-whisper` in `services/ai`** | Audio reaches no third party. No per-use cost. | A multi-gigabyte model and a GPU for acceptable latency; on CPU it is far too slow for a sprint demo. Kept as the migration target if the privacy posture tightens. |

## Consequences

- `INV-1` is narrowed, deliberately and with the product owner's decision on record: raw
  **SMS text** still never leaves the device. Voice audio does, and so do scrubbed
  candidate rows. The scrubber (INV-2) runs on the transcript before it reaches a prompt,
  and on the candidate merchant text.
- A new REST endpoint and a new gRPC service are needed (INV-10, contract-first).
- The feature needs network. Offline, the app falls back to the on-device deterministic
  matcher over a typed phrase, which is already built and tested.
- Cost per use is one transcription plus one small completion. The LLM gateway's daily
  token budget and circuit breaker apply unchanged.
- The vocabulary prompt leaks nothing: it is the public merchant dictionary, identical
  for every user.

## Revisit when

Persian on-device recognition becomes dependable on mid-range Android, a self-hosted
`faster-whisper` deployment gets a GPU, or the privacy posture tightens to forbid audio
egress. Option D is then the migration, and the contract does not change.
