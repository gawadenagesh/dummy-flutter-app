# Voice Bot — Implementation Document

Status: implemented and running locally.
Scope: voice-driven capture for the Policy Design screen — Flutter client (`flutter-app`) + FastAPI backend (`voice-bot-api`, sibling project at `../voice-bot-api`).

> This document covers the **Policy Design** screen (`/policy-design`) only.
> The app also has a separate Policy Form screen that uses the same
> underlying voice-capture classes; it's intentionally out of scope here.

## 1. Overview

The Policy Design screen is a modernized, full-width recreation of a legacy
multi-product plan-design form: policyholder, insured person, up to 5
products (main contract + riders), contract details, riders/payment
options, and an existing-contract check.

Its voice bot lets a user speak those details instead of typing them. The
screen records audio, sends it to a local FastAPI backend for transcription,
sends the transcript to the same backend for structured-field extraction
via an LLM, and auto-fills the form with the result for the user to review
and save.

No proprietary cloud AI APIs are used: speech-to-text runs locally via
`openai-whisper`, and extraction runs against a local Ollama model
(`llama3.2` by default). This keeps personal data off third-party services.

## 2. Architecture

```mermaid
flowchart LR
    subgraph Client["Flutter app (flutter-app)"]
        P[PolicyDesignPage] --> B[AudioRecorderService]
        P --> C[WhisperTranscriptionService]
        P --> D[PolicyExtractionService<br/>+ design-specific prompt]
        P --> DR[DesignRepository / SQLite]
    end

    subgraph Backend["voice-bot-api (FastAPI)"]
        F["POST /api/v1/transcribe"] --> G[SttService / Whisper]
        H["POST /api/v1/chat"] --> I[ChatService]
        J["GET /health"]
    end

    I -->|HTTP| K[Ollama /api/chat]

    C -->|multipart audio_file| F
    D -->|JSON message| H
    F -.traced as span.-> L[Langfuse Cloud]
    I -.traced as generation.-> L
```

- **Flutter app**: records audio, calls the backend, applies extracted
  fields to the form, persists the final plan locally in SQLite. No AI
  logic lives in the client.
- **voice-bot-api**: a thin FastAPI service that owns the two model
  integrations (Whisper, Ollama) behind a stable HTTP contract, so the
  client never talks to Whisper or Ollama directly. The endpoints are
  domain-agnostic — the backend has no knowledge of the Policy Design
  screen's field schema, only the prompt text it's sent.
- **Ollama**: runs separately (not managed by this service) and must be
  reachable at `VOICE_BOT_OLLAMA_BASE_URL`.
- **Langfuse Cloud**: optional tracing sink; the app behaves identically
  with no keys configured (the SDK no-ops).

## 3. UI reference

![Policy Design screen — plan tabs, voice capture card, Policyholder and Insured Person Details cards](images/policy-design-top.png)

![Policy Design screen — Contract Details, Riders & Payment Options, Existing Contract Check, totals bar, and action buttons](images/policy-design-bottom.png)

Full-width card layout: a voice capture card (mic button, status text,
playback, transcript), followed by Policyholder, Insured Person Details,
Products, Contract Details, Riders & Payment Options, and Existing Contract
Check cards, a totals bar, and the action buttons.

## 4. End-to-end flow

1. User taps the mic button → `AudioRecorderService.start()` begins
   recording to WAV (native: temp file via `record`; web: blob URL).
2. User taps stop → `AudioRecorderService.stop()` returns the clip as
   `Uint8List` and the UI offers playback, re-record, or transcribe.
3. User taps "Transcribe" → `WhisperTranscriptionService.transcribe()` POSTs
   the WAV bytes as multipart form data to `POST /api/v1/transcribe`.
4. Backend runs Whisper synchronously in a thread pool (so the FastAPI event
   loop isn't blocked), auto-detects language (English or Japanese), and
   returns `{text, language, latency_ms}`.
5. Flutter takes the transcript and calls
   `PolicyExtractionService.extractFields()`, which POSTs
   `{"message": "<design extraction instructions> + transcript"}` to
   `POST /api/v1/chat`. The instructions ask for exactly these fields:
   contractor name/furigana/type (Individual or Corporate)/employer,
   insured name/furigana/gender/date of birth, occupation code, product
   name/type/insurance period/payment period/insured amount, and contract
   date.
6. Backend forwards the prompt to Ollama's `/api/chat`, strips the raw LLM
   reply, and returns `{reply, model, latency_ms}`.
7. Flutter extracts the first `{...}` JSON object out of `reply`, parses it,
   and fills the matching form controllers — the policyholder and insured
   fields, and product row 1 (the main contract) only. Unmatched/missing
   keys leave the existing field value untouched.
8. User reviews the auto-filled form, corrects anything wrong, and saves —
   this write goes straight to local SQLite via `DesignRepository`, with no
   further backend involvement.

State machine for the capture UI (`_VoiceStatus` in `policy_design_page.dart`):
`idle → recording → recorded → transcribing → extracting → done`, with an
`error` state reachable from any step.

Persistence: a saved plan is written via `DesignRepository` to a
`design_records` SQLite table (`design_records.db`); its product rows are
stored as a JSON-encoded column (`products_json`) rather than a normalized
child table, since there's no need to query into individual products
outside the app.

**Demo-only actions.** The legacy screen this recreates has several buttons
backed by systems this project doesn't have (a rating engine, a duplicate-
policy checker, document printing, a multi-step application wizard). Rather
than wiring them to silently do nothing, each shows an explicit "not
available in this demo" message:

| Button | Behavior |
|---|---|
| Calculate Premium | **Does** run a calculation — a flat demo rate (1.5% main contract / 0.8% rider on insured amount), explicitly labeled "Demo rates — not an actual quote." |
| Check Existing Contract | Always reports 0 matches; there's no policy database to check against. |
| Occupation Code → Search | Snackbar: lookup not available in this demo. |
| + Add Plan | Snackbar: multiple proposal plans aren't supported in this demo yet (only Plan 1 is implemented). |
| Print Design Document | Snackbar: not available in this demo. |
| Next | Snackbar: application flow isn't implemented in this demo. |
| Save Design | **Does** persist the plan via `DesignRepository` — this is the one action with no backend missing, so it's fully functional. |

## 5. Backend API reference (`voice-bot-api`)

Base URL (local dev): `http://localhost:8000`. All business endpoints are
under `/api/v1`.

### 5.1 `GET /health`

Liveness/readiness probe. Returns whether the Whisper model has finished
loading (it loads once at startup via the FastAPI `lifespan` hook).

Response `200`:
```json
{ "status": "ok", "whisper_loaded": true }
```

### 5.2 `POST /api/v1/transcribe`

Transcribes an audio clip to text.

**Request**: `multipart/form-data`, single field:

| Field        | Type | Notes                                   |
|--------------|------|------------------------------------------|
| `audio_file` | file | Any format ffmpeg can decode (WAV used by the client) |

**Validation** (enforced before Whisper runs):
- Empty upload → `400 { "detail": "Uploaded audio file is empty" }`
- Larger than `VOICE_BOT_MAX_UPLOAD_BYTES` (default 25 MB) → `413`
- Whisper model still loading → `503 { "detail": "Whisper model is still loading" }`

**Response** `200`:
```json
{ "text": "My name is Jane Doe...", "language": "en", "latency_ms": 1342 }
```
`language` is restricted to `en` / `ja` (the two languages this app
supports) by `SttService._detect_language`, which runs Whisper's language
detector on the mel spectrogram and picks the higher-probability of just
those two, rather than trusting Whisper's full language set.

**Failure**: Whisper exceptions are caught and surfaced as
`502 { "detail": "Whisper transcription failed: <reason>" }`.

### 5.3 `POST /api/v1/chat`

Generic chat passthrough to a local Ollama model; used by the client for
structured extraction, but the endpoint itself is domain-agnostic.

**Request** (`application/json`):
```json
{ "message": "string, 1-4000 chars", "model": "optional override, default llama3.2" }
```
Validated by a Pydantic `ChatRequest` (`min_length=1, max_length=4000` on
`message`) — FastAPI returns a standard `422` for violations.

**Response** `200`:
```json
{ "reply": "...", "model": "llama3.2", "latency_ms": 383 }
```

**Failure**: Ollama unreachable or non-200, or a response missing
`message.content`, → `502 { "detail": "..." }`.

### 5.4 Error shape

All handled errors use FastAPI's default `{ "detail": "<message>" }` body
with the status codes above (`400`, `413`, `422`, `502`, `503`). There is no
custom error envelope.

## 6. Backend internals

- **`app/main.py`** — app factory, CORS (`allow_origins` from config,
  wide open by default for local dev), router registration, and a
  `lifespan` hook that loads Whisper once at startup and flushes Langfuse on
  shutdown.
- **`app/services/stt_service.py`** — owns the Whisper model lifecycle
  (`load()`/`is_ready()`), writes uploaded bytes to a `NamedTemporaryFile`
  (Whisper needs a file path, not bytes), detects language, transcribes, and
  wraps the call in a Langfuse span (`whisper-transcribe`) recording input
  size, output text/language, and latency.
- **`app/services/chat_service.py`** — calls Ollama's `/api/chat` with
  `stream: false` via `httpx.AsyncClient`, wraps the call in a Langfuse
  generation (`ollama-chat`) recording the model, input/output, and
  Ollama's own `prompt_eval_count`/`eval_count` as token usage.
- **`app/core/config.py`** — `pydantic-settings` `Settings`, env-prefixed
  `VOICE_BOT_`, loaded from `.env`. Langfuse keys are deliberately **not**
  prefixed, since the Langfuse SDK reads its own env var names directly.
- **`app/core/logging.py`** — structured JSON logs to stdout (timestamp,
  level, logger, message, plus an `extra_fields` dict for
  latency/error/model metadata per request).
- **`app/core/tracing.py`** — a module-level Langfuse client singleton
  (`tracer`); safe no-op when `LANGFUSE_PUBLIC_KEY`/`LANGFUSE_SECRET_KEY`
  are unset.

## 7. Configuration

Backend (`voice-bot-api/.env`, see `.env.example`):

| Variable | Default | Purpose |
|---|---|---|
| `VOICE_BOT_WHISPER_MODEL_SIZE` | `base` | Whisper model size (speed/accuracy trade-off) |
| `VOICE_BOT_WHISPER_DEVICE` | `cpu` | `cpu` or `cuda` |
| `VOICE_BOT_OLLAMA_BASE_URL` | `http://localhost:11434` | Ollama server |
| `VOICE_BOT_OLLAMA_MODEL` | `llama3.2` | Default chat model |
| `VOICE_BOT_OLLAMA_TIMEOUT_SECONDS` | `60` | Per-request timeout to Ollama |
| `VOICE_BOT_MAX_UPLOAD_BYTES` | `26214400` (25 MB) | Max audio upload size |
| `VOICE_BOT_LOG_LEVEL` | `INFO` | Log level |
| `LANGFUSE_PUBLIC_KEY` / `LANGFUSE_SECRET_KEY` / `LANGFUSE_BASE_URL` | unset | Optional tracing |

Client (`flutter-app`):
- `WhisperTranscriptionService(endpoint: ...)` — defaults to
  `http://localhost:8000/api/v1/transcribe`.
- `PolicyExtractionService(baseUrl: ..., model: ..., instructions: ...)` —
  defaults to `http://localhost:8000`; the Policy Design screen passes its
  own `instructions` prompt (the field schema in Section 4, step 5) instead
  of the class's default.

Neither service currently reads these from a build-time config file —
they're constructor defaults overridable by the caller. For anything beyond
local dev, inject the backend host per-environment (e.g. via `--dart-define`)
rather than hardcoding `localhost`.

## 8. Error handling & resilience

- Both Flutter services wrap network failures in typed exceptions
  (`TranscriptionException`, `ExtractionException`) that carry the reachable
  cause ("Could not reach the voice-bot-api server at ...") rather than a
  raw `SocketException`, and the form surfaces these directly as the voice
  status error message.
- The backend never lets a raw Whisper/Ollama exception reach the client —
  both services catch and re-raise as a typed error (`TranscriptionError`,
  `ChatError`) that the route layer turns into a `502` with a readable
  `detail`.
- Upload size and emptiness are validated before any model work starts, so
  a bad request fails fast with `400`/`413` instead of wasting a Whisper run.
- `PolicyExtractionService._extractJsonObject` is defensive about LLM output
  that isn't pure JSON: it slices between the first `{` and last `}` before
  parsing, since local LLMs sometimes wrap JSON in prose or markdown fences.
- There are currently **no retries** on either side — a failed
  transcribe/extract call surfaces immediately and the user must re-record
  or re-submit. Given this is a single-shot, user-initiated action (not an
  autonomous agent loop), that's an intentional trade-off over adding
  bounded-retry complexity; revisit if this moves to a fully automated
  pipeline.
- The screen's non-voice actions follow the same "fail/limit visibly, never
  fake success" principle — see the demo-only actions table in Section 4.

## 9. Observability

- **Logging**: structured JSON to stdout on both transcribe and chat paths,
  including `latency_ms` and either `chars` (transcribe) or `model` (chat).
  Errors are logged with the failure reason before the `HTTPException` is
  raised.
- **Tracing**: Langfuse spans/generations per request, capturing latency,
  I/O, and (for chat) token usage — this is the only place usage/cost data
  is currently captured; there's no local metrics aggregation (Prometheus,
  etc.) yet.

## 10. Testing

Backend (`voice-bot-api/tests/`):
- `tests/unit/test_stt_service.py`, `tests/unit/test_chat_service.py` —
  service-level tests with the model calls mocked.
- `tests/integration/test_api.py` — exercises the FastAPI routes.
- Run: `.venv/bin/python -m pytest tests/ -v`.

Frontend (`flutter-app/test/policy_design_widget_test.dart`):
- Fills the Policy Design form, taps Calculate Premium and asserts the demo
  rate was applied (¥1,000,000 × 1.5% → ¥15,000 in both the row and the
  totals bar), then saves and asserts the record appears in Saved Designs.
- Run: `flutter test`.

This test doesn't exercise the actual voice path (recording → transcribe →
extract) end-to-end, since that requires a real microphone and a running
`voice-bot-api` + Ollama; it tests the surrounding form/persistence logic
with the repository substituted for an in-memory database. There are still
no unit tests for `AudioRecorderService`, `WhisperTranscriptionService`, or
`PolicyExtractionService` in isolation.

## 11. Deployment

```bash
docker build -t voice-bot-api .
docker run -p 8000:8000 --add-host=host.docker.internal:host-gateway \
  -e VOICE_BOT_OLLAMA_BASE_URL=http://host.docker.internal:11434 \
  voice-bot-api
```

The image installs `ffmpeg` (required by Whisper) and PyTorch's CPU wheel
index explicitly, since GPU wheels would bloat the image for a `cpu`-device
deployment. Ollama is **not** containerized here — it must be reachable from
the container via the host gateway.

## 12. Known gaps / follow-ups

- No authn/authz on any backend endpoint — acceptable for local-only dev,
  not for anything exposed beyond localhost.
- No retry/backoff on either client call.
- No automated RAG-style quality evaluation of extraction accuracy —
  correctness currently relies on the user visually reviewing the
  auto-filled form before saving (effectively human-in-the-loop approval,
  which is reasonable here since this feeds a form a human submits, not an
  autonomous action).
- Widget tests cover the save/persistence and demo-calculation paths, but
  not the voice capture path itself (no unit tests for
  `AudioRecorderService`/`WhisperTranscriptionService`/
  `PolicyExtractionService`), and not the LLM extraction accuracy.
- Only a single plan (Plan 1) is supported; the "+ Add Plan" button and
  multi-plan comparison from the legacy screen are explicitly unimplemented.
- Voice extraction only ever fills product row 1 (the main contract) — a
  transcript describing riders won't populate additional rows.
- CORS defaults to `["*"]` (`VOICE_BOT_CORS_ALLOW_ORIGINS`); tighten this to
  the actual client origin(s) before any non-local deployment.
