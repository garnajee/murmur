# Murmur

> Offline AI speech-to-text for Android with intelligent filler-word removal and direct text insertion.

Murmur is a Flutter application for private voice typing anywhere on Android. It records 16 kHz PCM audio, transcribes it locally with TinyASR or Whisper, removes only permitted hesitation sounds with a strict local cleaner, and inserts the result into the focused text field.

## Murmur 0.4

- TinyASR language picker with device-language recommendation and official Hugging Face catalog refresh; Whisper remains an alternative.
- Guided first launch: Android permissions, then a verified language pack plus Silero VAD and TinyLID.
- Real local auto-detection among the languages of the installed pack.
- French interface for French devices, English otherwise; recognized text is never translated.
- Offline word counters and weighted words/minute for both Playground and bubble dictation.
- Drag an idle bubble to the bottom × to dismiss it for the current text field.
- Signed GitHub release workflow and in-app update downloads with checksum/package/certificate checks. Android confirms installation; the downloaded APK is deleted after updating.

See [release and privacy details](docs/MURMUR_RELEASES.md), including signing secrets required by CI. The repository must be public for unauthenticated in-app updates.

No audio or transcript leaves the device. There are no cloud inference APIs, accounts, analytics, or telemetry.

## Features

- Fully offline recognition after a verified TinyASR pack and auxiliaries (or Whisper model) are downloaded
- Fast Whisper Small and higher-accuracy Large V3 Turbo transcription through a vendored `whisper.cpp` JNI runtime
- Automatic language detection by default, with explicit language selection available
- Instant deterministic cleaning by default, with optional Gemma 4 E4B inference through Google LiteRT-LM 0.16.1
- Strict post-generation guard that rejects rewriting or changed wording
- Draggable 64dp overlay bubble with idle, listening, processing, and error states
- Accessibility-based detection and cursor-aware `ACTION_SET_TEXT` insertion
- Download, SHA-256 verification, deletion, and local model import
- Playground showing raw and cleaned transcripts side by side
- Local settings with Hive and local transcript history with Drift
- Material 3 dark interface built with Riverpod and GoRouter

## How it works

```text
Focused Android text field
        ↓
Floating voice bubble
        ↓
16 kHz mono PCM recording
        ↓
Whisper Small or Large V3 Turbo (whisper.cpp)
        ↓
Raw transcript
        ├── Auto → strict deterministic cleaner
        └── CPU/GPU → Gemma 4 E4B → no-rewrite guard
                            ↓
                    Accepted clean text
        ↓
Accessibility ACTION_SET_TEXT at the current cursor
```

The cleaner may remove only standalone hesitation sounds such as `euh`, `uh`, `um`, `er`, and `hmm`. It does not summarize, paraphrase, translate, improve grammar, reorder words, or collapse repeated meaningful phrases.

The **Speech model** setting is separate from the cleaner backend. Initial setup recommends TinyASR for the device language; **Auto** prefers an installed verified TinyASR pack, then Small, then Turbo. **Fast** requires Small; **Accurate** requires Turbo. Model downloads are explicit user actions.

The default **Auto** cleaner backend takes the fast deterministic path. This is not a weaker fallback: the safety guard already accepts only the exact deterministic result, so running the 4B model cannot produce a different accepted output. Selecting **CPU** or **GPU** explicitly still runs the local Gemma/LiteRT engine for testing and compatibility.

```text
RAW    uh hello I wanted to ask uh if tomorrow you are open
CLEAN  hello I wanted to ask if tomorrow you are open
```

```text
RAW    I think I think we should go there
CLEAN  I think I think we should go there
```

## Device requirements

- Android 8.0 (API 26) or newer
- 64-bit ARM device for production use (`x86_64` is included for emulator testing)
- At least 8 GB RAM recommended when explicitly running Gemma on CPU or GPU
- About 488 MB of private app storage for Small, plus space for the application and recordings; optional Turbo uses 1.62 GB and Gemma uses 3.66 GB
- Microphone, Accessibility Service, and Display over other apps permissions

Onboarding recommends TinyASR for quick dictation. Existing verified Whisper installations continue to work. Gemma is optional with the default Auto cleaner.

On one 4.49-second synthetic French sample, explicit-French inference took 2.225 seconds with Small versus 12.87 seconds with Turbo on the development Mac CPU (six threads). Small also preserved negation, a question, and a meaningful repetition across three additional French phrases, taking 2.216–2.273 seconds per phrase. These are desktop observations, not Android latency guarantees; see [dictation validation](docs/DICTATION_VALIDATION.md) for methodology and outstanding device checks.

## Models

The in-app model manager downloads the official artifacts directly from Hugging Face and verifies their byte counts and SHA-256 digests before marking them ready.

| Runtime | File | Size | SHA-256 |
| --- | --- | ---: | --- |
| Whisper Small (Fast) | `ggml-small.bin` | 487,601,967 bytes | `1be3a9b2063867b937e64e2ec7483364a79917e157fa98c5d94b5c1fffea987b` |
| Whisper Turbo (Accurate) | `ggml-large-v3-turbo.bin` | 1,624,555,275 bytes | `1fc70f774d38eb169993ac391eea357ef47c88757ef72ee5943879b7e8e2bc69` |
| Gemma (optional cleaner) | `gemma-4-E4B-it.litertlm` | 3,659,530,240 bytes | `0b2a8980ce155fd97673d8e820b4d29d9c7d99b8fa6806f425d969b145bd52e0` |

Supported imports are `.bin`, `.ggml`, `.gguf`, `.task`, and `.litertlm`. See [Model management](docs/MODELS.md) for compatibility and storage details.

## Build

The repository is verified with Flutter 3.47.2, Dart 3.13.2, Android SDK 36, NDK 28.2, and CMake 3.22.1.

```bash
flutter pub get
dart run build_runner build
flutter analyze
flutter test
sh scripts/build-tinyasr-android.sh
flutter build apk --debug
```

The `whisper.cpp` v1.8.2 source required by CMake is vendored under `android/app/src/main/cpp/whisper.cpp`. If that directory is intentionally removed, restore the pinned source with `scripts/bootstrap-whisper.sh`.

The debug APK is produced at `build/app/outputs/flutter-apk/app-debug.apk`. Model weights are not bundled in the APK.

To update an existing installation without downloading the models again,
install the new APK over the current app:

```bash
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

Keep the same signing key and do not uninstall the app or clear its storage. The package ID and private
`filesDir/models` layout are intentionally stable across updates; see [Model
management](docs/MODELS.md#in-place-application-updates).

Official releases from **0.4.1** use the package **`dev.murmur.ai`** and a
dedicated signing key. Moving from 0.4.0 creates a separate app; private data
is not transferred. Keep the old installation while saving needed text, grant
permissions and download models in the new app, then remove the old app when
ready. Later official releases can update in place. See
[signing and migration](docs/MURMUR_RELEASES.md).

## Android setup

1. Install the application on a physical Android device.
2. Open Murmur and grant microphone access.
3. Enable **Murmur text field access** in Android Accessibility settings.
4. Allow Murmur to display over other apps.
5. Choose the recommended TinyASR language pack and download its auxiliaries, or select Whisper in Models. Keep the cleaner backend on Auto unless testing Gemma.
6. Select the spoken language, focus an editable field in a supported application, and tap the bubble. Tap again to stop recording.

See [Android integration](docs/ANDROID.md) for service behavior and troubleshooting.

## Architecture

The Flutter code uses feature-first Clean Architecture and MVVM-style Riverpod controllers. Platform channels form a narrow boundary around Kotlin services, audio capture, `whisper.cpp`, LiteRT-LM, and accessibility insertion. See [Architecture](docs/ARCHITECTURE.md).

```text
lib/
├── core/          # routing, theme, native bridge, Drift, Hive
├── features/      # cleaning, home, models, onboarding, permissions, playground, settings
└── shared/        # reusable presentation components

android/app/src/main/
├── cpp/           # whisper.cpp and the JNI bridge
├── kotlin/        # accessibility, overlay, audio, inference, platform channels
└── res/           # service configuration and Android resources
```

## Privacy

Network access is limited to official model catalogs/downloads, enabled GitHub update checks/downloads, and external links. Recording, transcription, cleaning, history, statistics and insertion are local. Android backup is disabled. See [release and privacy details](docs/MURMUR_RELEASES.md).

## Roadmap

- [x] Android Flutter application shell
- [x] Floating overlay and global editable-field detection
- [x] Offline Whisper and Gemma native runtimes
- [x] Verified model manager and playground
- [ ] Broader device benchmark matrix
- [x] Selectable Fast (Small) and Accurate (Turbo) Whisper profiles
- [ ] Runtime selection for imported custom models
- [ ] Export/import model packs

## Contributing

Contributions are welcome. Start with [CONTRIBUTING.md](CONTRIBUTING.md), and preserve the project’s central invariant: cleaning may remove disfluencies but must never rewrite the speaker’s words.

## License

Murmur is licensed under the [Apache License 2.0](LICENSE). The vendored `whisper.cpp` source retains its own MIT license and notices; LiteRT-LM is consumed from Google Maven under its published license.
