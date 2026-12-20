# Digi Vincent – Flutter app (EE471 Mini Project 4)

An Android app where you talk to **Vincent van Gogh**, let him write a painting prompt,
paint it with Stable Diffusion and send the painting to a cloud backend to get its
resolution or a grayscale version.

## Submission (EE471 Mini Project 4)

| Part | Repository |
|---|---|
| Flutter app (this repo) | https://github.com/ozeryilmaz0/digi-vincent-flutter |
| Backend 1 – local chat + image generation (Flask, SmolLM2, Stable Diffusion) | https://github.com/ozeryilmaz0/backend-local |
| Backend 2 – cloud image service (Django, Docker, Azure VM, CI/CD, releases v1.0.0 / v1.1.0) | https://github.com/ozeryilmaz0/backend-cloud |

Videos (in [`videos/`](videos/), no narration):

| Video | Content |
|---|---|
| [MP4-demo.avi](videos/MP4-demo.avi) | App running on an Android emulator: voice input button, chat with Vincent, *Use as prompt*, painting, colorize → *Get resolution*, colorize → *Convert to grayscale*, Original/Grayscale toggle. The emulator has no real microphone, so the message is typed after the voice button is shown. |
| [MP4-docker-logs.avi](videos/MP4-docker-logs.avi) | backend-cloud releases and workflow runs, then `docker ps` and `docker logs` of the container on the Azure VM, including the `[resolution]` and `[grayscale]` requests made in the demo. |
| [MP4-code-explained.avi](videos/MP4-code-explained.avi) | 12-step code walkthrough: Backend 1 routes, Backend 2 views, Dockerfile, `release.config.js`, CI linting, CD deploy step, `speech_to_text`, http clients, colorize bottom sheet, AndroidManifest permissions. |

## Architecture

```
                       Wi-Fi LAN (http://<LAN_IP>:5000)
  ┌──────────────┐  ───────────────────────────────────►  Backend 1 – laptop (backend-local)
  │ Digi Vincent │      POST /api/chat                      SmolLM2-360M-Instruct (Vincent persona)
  │ Flutter app  │      POST /api/generate-image            Stable Diffusion Turbo (GPU)
  │  (Android)   │
  │ speech_to_text│     Internet (http://<VM_IP>:8000)
  └──────────────┘  ───────────────────────────────────►  Backend 2 – Azure VM, Docker (backend-cloud)
                        POST /get/resolution                Django + Pillow
                        POST /convert/grayscale
```

- [backend-local](https://github.com/ozeryilmaz0/backend-local) – Backend 1 (Flask, local AI models)
- [backend-cloud](https://github.com/ozeryilmaz0/backend-cloud) – Backend 2 (Django in Docker on Azure, CI/CD with semantic-release: v1.0.0, v1.1.0)

## Screen

| Area | What it does |
|---|---|
| Header | "Digi Vincent" (serif) + round sunflower logo; **gear icon** opens Settings |
| **Art Studio** | Image output box (animated "Vincent is painting…" while loading) · prompt input with a round **brush (Paint)** button · **colorize** button |
| colorize sheet | **Get resolution** → result card + snackbar · **Convert to grayscale** → shown in the image box, with an **Original / Grayscale** toggle |
| **Chat Studio** | Chat output box with `YOU:` / `VINCENT:` lines, auto-scroll, "VINCENT is typing…"; every Vincent reply has **Use as prompt** |
| Input bar | **Mic** (red + pulsing while listening, words appear live in the chat input) · chat input · **Send** |
| Settings | Backend 1 URL and Backend 2 URL (saved with `shared_preferences`) · **Test connection** checks both `/health` endpoints |

Voice input uses the on-device Android speech recognizer through
[`speech_to_text`](https://pub.dev/packages/speech_to_text) (English, `en_US`, partial results).
Timeouts: chat 60 s, image 180 s, cloud 30 s. Errors appear as readable snackbars.

## Code map

| File | Purpose |
|---|---|
| `lib/main.dart` | Loads saved URLs, wires the services, starts the app |
| `lib/screens/home_screen.dart` | The whole screen and its actions (send, paint, colorize, mic) |
| `lib/services/backend1_client.dart` | `http` calls to Backend 1 (`/api/chat`, `/api/generate-image`, `/api/health`) |
| `lib/services/backend2_client.dart` | Multipart `http` calls to Backend 2 (`/get/resolution`, `/convert/grayscale`, `/health/`) |
| `lib/services/speech_service.dart` | `speech_to_text` wrapper (live partial results) |
| `lib/services/settings_store.dart` | `shared_preferences` storage of the URLs |
| `lib/widgets/*` | Image box, chat box, mic button, colorize sheet, settings sheet |
| `android/app/src/main/AndroidManifest.xml` | `INTERNET`, `RECORD_AUDIO`, `usesCleartextTraffic="true"` (plain http), `RecognitionService` query |
| `test/widget_test.dart` | Widget tests with mocked backends and a fake speech recognizer |

## Build and run

Requirements: Flutter (stable), Android SDK, JDK 17.

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --release `
  --dart-define=BACKEND1_URL=http://<LAN_IP>:5000 `
  --dart-define=BACKEND2_URL=http://<VM_IP>:8000
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

The `--dart-define` values are only defaults; both URLs can be changed in the app's Settings.

### Connecting to the backends

1. Start Backend 1 on the laptop (`.\start_backend1.ps1` in backend-local); it prints the LAN IP.
2. Phone and laptop must be on the same Wi-Fi (campus networks like eduroam may block
   device-to-device traffic; a home router or the Windows Mobile hotspot works).
3. Backend 2 runs on the Azure VM at `http://<VM_IP>:8000` (deployed by the backend-cloud CD workflow).
4. Open **Settings → Test connection**: both lines should show ✅.
