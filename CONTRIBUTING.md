# Contributing to CleanVoice AI

Thank you for helping build private, dependable voice typing.

## Core invariant

Every cleaning change must preserve all non-filler words, their order, meaning, and style. Do not add grammar correction, paraphrasing, summarization, translation, tone adjustment, or semantic deduplication to the cleaning path.

Any new allowed disfluency must include tests showing both safe removals and similar-looking words that must remain unchanged.

## Development setup

1. Install Flutter 3.47.2 or a compatible stable release and Android Studio.
2. Accept Android SDK licenses and install SDK 36, NDK 28.2, and CMake 3.22.1.
3. Run `flutter pub get`.
4. Run `dart run build_runner build` after changing a Drift table.
5. Run the checks below before opening a pull request.

```bash
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
```

## Project conventions

- Keep feature-specific domain, data, application, and presentation code together.
- Keep native Android capabilities behind `CleanVoiceBridge` and documented platform-channel methods.
- Keep network behavior limited to explicit model downloads and user-opened links.
- Never add telemetry or analytics as a default dependency.
- Never commit model weights, recordings, signing keys, or local Android configuration.
- Use SHA-256 plus an exact expected byte count for every built-in downloadable model.
- Preserve the checked-in generated Drift file when the schema changes.

## Native changes

The Android application includes a foreground microphone service, an accessibility service, an overlay window, LiteRT-LM, and a JNI wrapper around pinned `whisper.cpp` v1.8.2. Native changes should be tested on at least one physical ARM64 device. Include the device, Android version, recording length, model backend, latency, and peak memory in the pull request.

Do not update the vendored `whisper.cpp` tree manually. Update it as a single upstream version bump, retain upstream license files, and verify both `arm64-v8a` and `x86_64` CMake builds.

## Pull requests

Keep pull requests focused. Describe the user-visible behavior, privacy impact, tests performed, and any model/runtime compatibility changes. Screenshots are useful for presentation changes; raw and cleaned transcript pairs are required for cleaning behavior changes.

