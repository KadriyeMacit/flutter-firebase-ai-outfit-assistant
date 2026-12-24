# Outfit Assistant: Flutter + Firebase AI Logic + Genkit + Hybrid Inference

A Flutter demo app that shows three ways to build production-ready generative AI features:

1. **Firebase AI Logic**: call Gemini straight from the app, protected by App Check.
2. **Genkit (Dart)**: run an AI flow with tools on your own server and call it from the app with shared, type-safe schemas.
3. **Hybrid inference**: run a prompt on the device's own model (Gemini Nano on Android, Apple Foundation Models on iOS) and fall back to the cloud when needed.

It was built for the DevFest İstanbul talk *"Building Production GenAI Apps: Firebase AI Logic, Genkit & Hybrid Inference"*.

<p align="center">
  <img src="docs/screenshots/outfit-erzurum.png" width="260" alt="Outfit tab: a snowy-day outfit for Erzurum with a catalog suggestion">
  &nbsp;&nbsp;
  <img src="docs/screenshots/outfit-antalya.png" width="260" alt="Outfit tab: a sunny-day outfit for Antalya">
</p>

## What the app does

The app has three tabs. Each one is a separate demo.

| Tab | Demo | What happens | Main code |
| --- | --- | --- | --- |
| **Label** | Firebase AI Logic | Pick or take a photo of a clothing item. Two Gemini calls run in parallel: one returns **structured output** (type, color, tags) that is added to your wardrobe, the other **streams** a short styling description. | [`app/lib/ai/clothing_labeler.dart`](app/lib/ai/clothing_labeler.dart) |
| **Outfit** | Genkit | Enter an event and a city. The app calls `suggestOutfitFlow` on the Genkit server. The model checks the weather with the `getWeather` tool, picks pieces from your wardrobe and, if something is missing, finds it with `searchCatalog`. | [`server/bin/main.dart`](server/bin/main.dart), [`server/lib/tools.dart`](server/lib/tools.dart) |
| **Caption** | Hybrid inference | Write a social media caption for an outfit. Choose where it runs: *Device first*, *Device only*, *Cloud first* or *Cloud only*. The result shows whether it ran on the device or in the cloud, and how long it took. | [`app/lib/hybrid/hybrid_router.dart`](app/lib/hybrid/hybrid_router.dart) |

The app bar always shows the model that is currently in use.

## Architecture

```mermaid
flowchart LR
  subgraph App["Flutter app (app/)"]
    Label["Label tab"]
    Outfit["Outfit tab"]
    Caption["Caption tab"]
    Router["HybridRouter"]
  end

  subgraph Native["Platform channel: outfit_assistant/on_device"]
    Android["Android: Firebase AI Logic hybrid SDK + Gemini Nano"]
    IOS["iOS: Apple Foundation Models"]
  end

  Firebase["Firebase AI Logic (Gemini Developer API) + App Check + Remote Config"]
  Server["Genkit server (server/): suggestOutfitFlow, getWeather, searchCatalog"]
  Gemini["Gemini API"]

  Label -->|"structured output + streaming"| Firebase
  Outfit -->|"typed HTTP call (shared/ schemas)"| Server
  Server --> Gemini
  Caption --> Router
  Router -->|"on device"| Native
  Router -->|"cloud"| Firebase
```

- The **app never holds a Gemini API key.** Calls from the app go through Firebase AI Logic, which checks the App Check token. The Genkit server keeps its own `GEMINI_API_KEY` on the server.
- **Model names live in Remote Config** (`model_name`, `light_model_name`). You can switch models from the console without releasing a new app version.
- **`shared/` holds the types the app and the server both use** (`ClothingItem`, `StyleRequest`, `Outfit`), generated with [schemantic](https://pub.dev/packages/schemantic). The request and response stay in sync on both sides, so there is no hand-written JSON mapping.

## Project structure

```
.
├── app/                     Flutter app (Android + iOS)
│   ├── lib/
│   │   ├── ai/              Firebase AI Logic: model provider, clothing labeler
│   │   ├── genkit/          Typed client for the Genkit flow
│   │   ├── hybrid/          Hybrid router + platform channel
│   │   ├── screens/         Label, Outfit and Caption tabs
│   │   └── main.dart        Firebase, App Check, theme, navigation
│   ├── android/.../MainActivity.kt   Android on-device channel (Gemini Nano)
│   ├── ios/Runner/OnDeviceChannel.swift   iOS on-device channel (Foundation Models)
│   └── test/                Hybrid routing tests (no device needed)
├── server/                  Dart Genkit server: flow + tools
├── shared/                  Schemas shared by the app and the server
├── scripts/try_my_key.sh    Live demo: the API key alone is not enough
└── setup.sh                 Fetches dependencies and generates the schema code
```

## Requirements

- Flutter **3.50+** (Dart **3.14+**)
- A Firebase project (the free Spark plan is enough to start)
- [FlutterFire CLI](https://firebase.google.com/docs/flutter/setup) (`dart pub global activate flutterfire_cli`)
- A Gemini API key from [Google AI Studio](https://aistudio.google.com/apikey), for the Genkit server
- Optional: the [Genkit CLI](https://genkit.dev) for the Developer UI (traces)
- For on-device inference (only needed for the Caption tab's device modes):
  - **Android:** a device that supports Gemini Nano. Emulators usually report the model as unavailable.
  - **iOS:** iOS 26+ with Apple Intelligence turned on. The iOS Simulator uses the Mac's model, so it works when Apple Intelligence is on for the Mac.

## Getting started

### 1. Clone and install

```bash
git clone https://github.com/KadriyeMacit/flutter-firebase-ai-outfit-assistant.git
cd flutter-firebase-ai-outfit-assistant
./setup.sh
```

`setup.sh` runs `pub get` in all three packages and generates the schema code (`*.g.dart`) with `build_runner`.

### 2. Firebase setup

The Firebase configuration files are **not** in this repository. Connect the app to your own project:

```bash
cd app
flutterfire configure      # creates lib/firebase_options.dart and the platform config files
```

Then, in the [Firebase console](https://console.firebase.google.com):

1. **AI Logic:** open *AI Services > AI Logic* and enable the **Gemini Developer API**.
2. **App Check:** register the apps (Play Integrity for Android, App Attest for iOS).
   - In debug builds the app uses the **debug provider**. Run the app once and find the debug token in the device logs:
     - iOS: a line that contains `App Check debug token`. It appears in the Xcode console, not in the `flutter run` output.
     - Android: `Enter this debug secret into the allow list`, in Logcat.
   - Add that token under *App Check > Apps > Manage debug tokens*.
   - Each simulator, emulator and device has its own token. Until you add a device's token, AI Logic calls from it fail with **403**.
   - Turn on enforcement for AI Logic when you are ready.
3. **Remote Config (optional):** add `model_name` and `light_model_name` to override the defaults in [`model_provider.dart`](app/lib/ai/model_provider.dart) (`gemini-4-hydrogen` and `gemini-3.5-flash-lite`).

### 3. Run the Genkit server

```bash
cd server
export GEMINI_API_KEY=...       # your AI Studio key
dart run bin/main.dart          # listens on http://localhost:8080
```

Tip: keep the key in a file that git ignores, such as `.gemini_key` in the repo root, and read it when you start the server:
`GEMINI_API_KEY="$(cat ../.gemini_key)" dart run bin/main.dart`

To watch traces and tool calls in the Genkit Developer UI:

```bash
genkit start -- dart run bin/main.dart
```

Quick test:

```bash
curl -X POST http://localhost:8080/suggestOutfitFlow \
  -H 'Content-Type: application/json' \
  -d '{"data":{"event":"Wedding tomorrow evening","city":"Istanbul","wardrobe":["emerald green midi satin dress","beige heeled shoes"]}}'
```

`getWeather` returns fixed demo data for 12 Turkish cities: Istanbul, Ankara, Izmir, Antalya, Bursa, Eskişehir, Trabzon, Erzurum, Adana, Konya, Gaziantep and Muğla. Fixed data means a bad conference network can't break the demo. For any other city it returns "weather unknown".

### 4. Run the app

The app needs the Genkit server address only for the Outfit tab:

| Where the app runs | Command |
| --- | --- |
| Android emulator | `flutter run` (the default `http://10.0.2.2:8080` is the host machine) |
| iOS Simulator | `flutter run --dart-define=GENKIT_URL=http://localhost:8080` |
| Real device on the same Wi-Fi | `flutter run --dart-define=GENKIT_URL=http://<your-computer-ip>:8080` |

Plain-HTTP access to the local server is already allowed for development: `usesCleartextTraffic` on Android and `NSAllowsLocalNetworking` on iOS.

## How hybrid inference works

Flutter's `firebase_ai` plugin has no hybrid mode yet. Instead, the app routes each request itself in [`HybridRouter`](app/lib/hybrid/hybrid_router.dart) and reaches the on-device model through a platform channel (`outfit_assistant/on_device`). Both platforms implement the same three methods: `status`, `download` and `generate`.

| Mode | Behavior |
| --- | --- |
| Device first | Runs on the device if the model is available and the prompt is short enough; otherwise, or on error, falls back to the cloud. |
| Device only | Runs only on the device. Shows a clear error if no on-device model is available. |
| Cloud first | Runs in the cloud; if that fails (for example, offline), falls back to the device. |
| Cloud only | Runs only in the cloud (`light_model_name`). |

**Android** ([`MainActivity.kt`](app/android/app/src/main/kotlin/com/kadriyemacit/kombin_asistani/MainActivity.kt)) uses the Firebase AI Logic hybrid SDK (`firebase-ai-ondevice`, experimental) with Gemini Nano. The app can start the model download itself: when the status is *Downloadable*, the Caption tab shows a **Download** button.

**iOS** ([`OnDeviceChannel.swift`](app/ios/Runner/OnDeviceChannel.swift)) uses Apple's **Foundation Models** framework directly. Firebase iOS SDK 13 removed its interim hybrid API (`HybridModel`). Its replacement, `GeminiLanguageModel`, needs Xcode 27 and iOS 27, so this project calls Foundation Models itself and does the cloud fallback in Dart. That keeps the behavior the same on both platforms.
- iOS downloads the model by itself once Apple Intelligence is on. While that is happening, the status shows *Downloading*.
- The framework is weak-linked, so the app still runs on iOS 15–25. There the status is simply *Unavailable*.

The routing rules are covered by unit tests with a fake channel, so they run without a device:

```bash
cd app && flutter test
```

> The first on-device call warms up the model and is slow. On an M1 Mac's iOS Simulator it took about 28 seconds; later calls took about 10 seconds. Generate once before you demo.

## Security notes

- **Firebase API keys are not secrets, but they are not enough on their own.** App Check makes sure a request comes from your real app. [`scripts/try_my_key.sh`](scripts/try_my_key.sh) shows this live: it calls AI Logic with the app's API key but without an App Check token, and with enforcement on, the request is rejected.
- **The Gemini API key stays on the server.** The app never sees it.
- **Server authorization is a demo.** If the `DEMO_KEY` environment variable is set, the server only checks a shared `x-demo-key` header. Run the app with `--dart-define=DEMO_KEY=...` so it sends that header. The app also sends its App Check token in `X-Firebase-AppCheck`, but the server **does not verify it yet**. In production, verify the App Check token (and Firebase Auth, if you use it) in [`demoAuth`](server/bin/main.dart).
- **Kept out of this repository:** the Firebase config files, Genkit trace data and `.gemini_key`. See [`.gitignore`](.gitignore).

## Demo script

A suggested flow for presenting the app on stage:

1. **"Try to steal my key."** Run `./scripts/try_my_key.sh` and let the audience guess whether it works. Because there is no App Check token, it should be rejected. Rehearse first, and never show the real key on screen.
2. **Label (AI Logic).** With permission, photograph a volunteer's outfit, or use a photo from the gallery. Show the structured output chips and the streaming description arriving at the same time.
3. **Outfit (Genkit).** Ask the audience for an event and a city, then tap *Load sample wardrobe* and *Suggest outfit*. Open the trace in the Developer UI to show the `getWeather` and `searchCatalog` calls, and try a second city. Erzurum (snowy) and Antalya (sunny) give very different results.
4. **Caption (hybrid).** Before each run, let the audience guess: device or cloud?
   - Generate with *Device first*.
   - Turn on airplane mode and generate again.
   - Switch to *Cloud only* to show the error.

Record each demo beforehand as a backup in case the venue network fails.

## Troubleshooting

| Problem | Fix |
| --- | --- |
| Label tab fails with **403** | This device's App Check debug token isn't registered. Add the token from the logs in the Firebase console (see *Firebase setup*). |
| Outfit tab: *"The model did not return a schema-compliant response."* | The model sometimes returns output that doesn't match the `Outfit` schema, most often when it also calls `searchCatalog`. Try again. |
| Outfit tab can't connect | Check that the server is running and that `GENKIT_URL` points to it (see the table in *Run the app*). |
| Caption tab shows *Unavailable* | The device has no on-device model. *Device first* and *Cloud first* still work through the cloud. |
| Build errors about `*.g.dart` | Run `./setup.sh` again to regenerate the schema code. |

## Tested with

Flutter 3.50.4 / Dart 3.14.4, Xcode 26.6, iPhone 17 Pro Simulator (iOS 26.5).

| Package | Version |
| --- | --- |
| `firebase_ai` | 5.3.0 |
| `firebase_app_check` | 0.5.3 |
| `firebase_core` | 5.3.0 |
| `firebase_remote_config` | 7.2.0 |
| `genkit` | 1.0.3 |
| `material_ui` | 1.14.0 |
| Android `firebase-ai` | 18.3.0 |
| Android `firebase-ai-ondevice` | 16.0.0-beta09 |

## License

[Apache License 2.0](LICENSE)
