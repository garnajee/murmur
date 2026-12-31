# Murmur 0.4.1

## Installation notice

This release introduces the Android package **`dev.murmur.ai`** and a dedicated official signing key, separate from the package and development key used by 0.4.0.

Android installs it as a separate app, so you can keep the previous installation while saving any needed text. Models, history, settings and counters are not transferred automatically. Install `Murmur.apk`, grant permissions and download your models in the new app. Remove the old app only when ready: uninstalling deletes its private data. Future official releases will keep the new package and signing key and support updates in place.

## Changes

- Renamed the Android package, Kotlin namespace, native JNI entry points and platform channels to `dev.murmur.ai`.
- Configured the dedicated release keystore and all required GitHub Actions signing secrets.
- Added package and certificate verification before publishing, preventing releases with an unexpected identity or signing key.
- Fixed Android SDK setup by removing the obsolete `tools` package from CI installation.
- Updated certificate checking for current Android build-tools signer labels while retaining the pinned SHA-256 certificate.
- Fixed release automation to use version-specific English notes from the repository.
- Updated the app version and documented the one-time signing migration.

The repository is now public, allowing in-app update checks and APK downloads without a GitHub token. Speech recognition, text processing and statistics remain local to the device.
