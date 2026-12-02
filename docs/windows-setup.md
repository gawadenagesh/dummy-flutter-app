# Windows Setup — Flutter App + voice-bot-spring Gateway

Reproduces the local dev stack this project currently runs on macOS: the
Flutter app (`flutter-app`) talking to the Spring Boot gateway
(`voice-bot-spring`, sibling repo) for chat (`provider=openai`, via an
OpenAI-compatible endpoint on Bedrock) and speech-to-text
(`provider=transcribe`, Amazon Transcribe streaming).

## 1. Architecture

```
Flutter app (Chrome/Edge, flutter-app)
   │  POST /api/v1/chat    {message, provider:"openai"}
   │  POST /api/v1/transcribe?provider=transcribe  (raw 16-bit PCM, mono, 16kHz)
   ▼
voice-bot-spring (Spring Boot, :8080)
   ├─ provider=openai      → OpenAI-compatible Chat Completions endpoint (OPENAI_BASE_URL)
   ├─ provider=bedrock     → Amazon Bedrock Converse API
   ├─ provider=ollama      → local Ollama (:11434)            [optional, not used by default]
   ├─ provider=transcribe  → Amazon Transcribe streaming API
   └─ provider=whisper     → voice-bot-api (FastAPI, :8000)    [optional sidecar]
```

Only **voice-bot-spring** is required to reproduce the current default setup
(`openai` chat + `transcribe` STT). `voice-bot-api` and `Ollama` are optional
— only needed if you also want the `whisper`/`ollama` providers.

Swagger UI for the gateway: `http://localhost:8080/swagger-ui/index.html`
(OpenAPI JSON: `http://localhost:8080/v3/api-docs`).

## 2. Repository layout expected

Clone/copy these as sibling folders (matches the macOS dev layout; nothing
hardcodes this path, but the defaults below assume it):

```
ai-projects/
├── flutter-app/        (this repo)
├── voice-bot-spring/   (Spring Boot gateway — required)
└── voice-bot-api/      (FastAPI Whisper sidecar — optional, only for provider=whisper)
```

## 3. Required software

| Component | Requirement | Needed for |
|---|---|---|
| Git for Windows | any recent version | cloning the repos |
| Flutter SDK | stable channel, Dart SDK `^3.13.7` (run `flutter --version` to check) | the client app |
| Chrome or Edge | any recent version | running the app as Flutter **web** (see §6 — this project has no native Windows desktop target yet) |
| JDK 21 | Eclipse Temurin 21 or Microsoft Build of OpenJDK 21 | `voice-bot-spring` |
| Apache Maven | 3.9+ (no `mvnw` wrapper is checked in — install Maven directly) | building/running `voice-bot-spring` |
| AWS credentials | see §4.2 | `provider=openai` (Bedrock-backed) and `provider=transcribe` |
| Python 3.11+ | only if using `provider=whisper` | `voice-bot-api` |
| FFmpeg | only if using `provider=whisper` (Whisper shells out to it) | `voice-bot-api` |
| Ollama for Windows | only if using `provider=ollama` | local LLM chat |

Install via `winget` (PowerShell, run as the signed-in user — no admin needed
for most of these):

```powershell
winget install Git.Git
winget install EclipseAdoptium.Temurin.21.JDK
winget install Apache.Maven
winget install Gyan.FFmpeg        # only if you need provider=whisper
winget install Python.Python.3.12  # only if you need provider=whisper
```

Flutter SDK: follow https://docs.flutter.dev/get-started/install/windows
(download + add `flutter\bin` to `PATH`), then run `flutter doctor` and
resolve anything it flags.

## 4. `voice-bot-spring` (the gateway) — required

### 4.1 Build

```powershell
cd ai-projects\voice-bot-spring
mvn -q compile
```

### 4.2 Configure credentials

AWS credentials are **never** read from `application.yml` — only from the
AWS SDK's standard credential chain (env vars shown below, `%USERPROFILE%\.aws\credentials`,
SSO, or an instance/task role). Set these as **user environment variables**
(PowerShell, current session) or via `setx` (persists across sessions):

```powershell
# Bedrock-backed OpenAI-compatible chat (provider=openai) — required for the default setup
$env:OPENAI_BASE_URL = "<your Bedrock OpenAI-compatible endpoint URL>"
$env:OPENAI_API_KEY  = "<your API key for that endpoint>"

# Amazon Transcribe streaming (provider=transcribe) — needs real AWS credentials;
# a Bedrock bearer token alone does NOT authenticate Transcribe calls
$env:AWS_ACCESS_KEY_ID     = "<...>"
$env:AWS_SECRET_ACCESS_KEY = "<...>"
# $env:AWS_SESSION_TOKEN   = "<...>"   # only if using temporary/SSO credentials

# Optional: native Bedrock Converse API (provider=bedrock) — not used by default
# $env:AWS_BEARER_TOKEN_BEDROCK = "<...>"
```

Never commit these values or put them in `application.yml`.

Default regions in `src/main/resources/application.yml` are `ap-south-1` for
both Bedrock and Transcribe (`voice-bot.bedrock.region`,
`voice-bot.transcribe.region`) — override with
`$env:VOICEBOT_BEDROCK_REGION` / `$env:VOICEBOT_TRANSCRIBE_REGION` if your
AWS resources live elsewhere. The IAM principal behind the Transcribe
credentials needs `transcribe:StartStreamTranscription`; the Bedrock-facing
API key needs access to whatever model `voice-bot.openai.model` is set to.

### 4.3 Run

```powershell
mvn spring-boot:run
```

Starts on `http://localhost:8080`. Verify:

```powershell
curl http://localhost:8080/health
curl -X POST http://localhost:8080/api/v1/chat -H "Content-Type: application/json" -d '{\"message\":\"say hi\",\"provider\":\"openai\"}'
```

## 5. `voice-bot-api` + Ollama — optional (only for `whisper`/`ollama` providers)

Skip this whole section if you only need `openai` + `transcribe`.

```powershell
cd ai-projects\voice-bot-api
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
# .env (copy from .env.example) — defaults are fine for local dev
uvicorn app.main:app --port 8000
```

Whisper (`openai-whisper`) needs FFmpeg on `PATH` (see §3) and downloads the
model weights on first run (`VOICE_BOT_WHISPER_MODEL_SIZE=base` by default).
`VOICE_BOT_WHISPER_DEVICE=cpu` is the default and fine without a GPU.

For `provider=ollama`: install Ollama for Windows from https://ollama.com,
then `ollama pull llama3.2` (the default model `voice-bot.ollama.model`
expects).

## 6. `flutter-app` (the client)

This repo currently has platform scaffolding only for `macos` and `web`
(no `windows\` folder) — on Windows, run it as **Flutter web** in
Chrome/Edge rather than a native desktop build:

```powershell
cd ai-projects\flutter-app
flutter pub get
flutter run -d chrome
```

(If you specifically want a native Windows desktop build instead, run
`flutter create --platforms=windows .` first to add that scaffolding, then
`flutter run -d windows` — untested on this project as of this doc.)

The app's default backend endpoints already point at
`http://localhost:8080/...` (the gateway), with `provider: "openai"` for
chat and `provider: "transcribe"` for speech-to-text — see
`lib/policy_extraction_service.dart` and
`lib/whisper_transcription_service.dart`. No code changes are needed to
match the macOS setup; only the environment (gateway + credentials) needs
to exist.

Audio capture for `provider=transcribe` runs through the `record` package's
AudioWorklet in the browser, which resamples/remixes the mic input to
headerless 16-bit PCM mono at 16kHz directly — this is pure web-platform
code (`record_web`), so it behaves identically in Edge on Windows as in
Chrome on macOS; no Windows-specific audio setup is needed. The browser
will prompt for microphone permission on first use.

## 7. End-to-end verification

1. `voice-bot-spring` running on `:8080` with credentials from §4.2 set in
   the same shell/session before `mvn spring-boot:run`.
2. `flutter run -d chrome` from `flutter-app`, open Policy Design or Policy
   Form.
3. Tap the mic, speak (English or Japanese — language is auto-detected on
   both the `transcribe` and `whisper` paths), tap stop, tap Transcribe.
4. Confirm the transcript appears, then that field extraction
   (`provider=openai`) auto-fills the form.

## 8. Differences from the macOS dev setup

- **No macOS App Sandbox entitlements to worry about.** On macOS, the
  desktop build needed an explicit `com.apple.security.network.client`
  entitlement for outbound HTTP; Windows has no equivalent sandboxing for a
  plain `flutter run -d chrome`/web build, so this doesn't apply.
- **CORS** on the gateway (`voice-bot.cors-allow-origins: ["*"]` in
  `application.yml`) already allows any origin, so the browser running on
  Windows needs no extra configuration either.
- **Maven**: macOS dev used Homebrew's keg-only `openjdk@21` with
  `JAVA_HOME` set explicitly per-shell; on Windows, point `JAVA_HOME` at
  wherever Temurin/Microsoft OpenJDK 21 installs (typically
  `C:\Program Files\Eclipse Adoptium\jdk-21...` or similar) the same way.

## 9. Troubleshooting

- **`transcribe` provider returns garbled/near-empty text**: almost always
  an audio-format mismatch. It requires headerless raw 16-bit PCM mono at
  16kHz — not a WAV/MP3/container. The Flutter client already handles this
  correctly when `provider: 'transcribe'` is configured (it records with
  `AudioRecorderService.start(rawPcm16Mono: true)`); if you're testing with
  `curl`/Postman directly, make sure you're sending raw PCM, not a `.wav`
  file.
- **`transcribe` provider returns text in the wrong language / mojibake**:
  already fixed server-side — `TranscribeSttProvider` uses
  `identifyLanguage(true)` + `languageOptions("en-US,ja-JP")` rather than a
  fixed language code, so it auto-detects between English and Japanese like
  the `whisper` path does.
- **`401`/`403` from Bedrock or Transcribe**: check the specific credential
  each provider needs (§4.2) — a Bedrock bearer token does not authenticate
  Transcribe streaming calls, and vice versa.
- **Gateway can't reach `voice-bot-api` for `provider=whisper`**: confirm
  `voice-bot-api` is actually running on `:8000` (`voice-bot.stt.base-url`)
  and that FFmpeg is on `PATH` for that process.
