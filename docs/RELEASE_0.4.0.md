# Murmur 0.4.0

- Renamed the app to Murmur, retaining the Android package and the existing development certificate for this release.
- Added the official TinyASR language catalog, recommending the device language first, with Whisper alternatives.
- Added guided first-run setup for Android permissions and verified model downloads.
- Fixed TinyASR auto-detect with on-device TinyLID, among the languages supported by the installed pack.
- Added French UI for French device locales and English UI otherwise.
- Added resettable local word and words-per-minute counters; no statistics are uploaded.
- Added a bottom removal target when dragging the floating bubble, hiding it for the current text field.
- Added official GitHub update downloads with SHA-256 and signing checks, Android-confirmed installation, and APK cleanup after updating.
- Added APK release automation on version changes; README-only changes do not trigger builds.

Validation: 47 Flutter tests, 34 Android JVM tests, static analysis and Android lint passed. The native engine and TinyLID were tested with a local French speech sample. Installation and bubble-drag gestures still need validation on a physical Android device; none was connected during testing.

In-app updates require public GitHub releases. GitHub Actions requires the signing secrets documented in `docs/MURMUR_RELEASES.md`.

**Migration notice:** official releases starting with 0.4.1 use the new package `dev.murmur.ai` and a dedicated signing key. Android installs it as a separate app; private data is not transferred automatically. Keep this installation until you have saved any needed text, then remove it when ready. Uninstalling deletes its private data. Later official updates keep the new package and release key.
