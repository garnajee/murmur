# Murmur 0.4.1

## Installation notice

This release introduces a dedicated official signing key, separate from the local development key used by 0.4.0. Android cannot install this APK over an app signed with the previous key.

Save any text you need, uninstall the previous app, and install `Murmur.apk` from this release. Uninstalling deletes local models, history, settings and counters; download your models again after installation. Future official releases will keep this new signing key and support updates in place.

## Changes

- Configured the dedicated release keystore and all required GitHub Actions signing secrets.
- Added certificate verification before publishing, preventing releases signed with an unexpected key.
- Fixed Android SDK setup by removing the obsolete `tools` package from CI installation.
- Fixed release automation to use version-specific English notes from the repository.
- Updated the app version and documented the one-time signing migration.

The repository is now public, allowing in-app update checks and APK downloads without a GitHub token. Speech recognition, text processing and statistics remain local to the device.
