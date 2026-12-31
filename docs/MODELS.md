# Model management

## Storage

On Android, the platform channel returns the private `filesDir/models` directory. The manager creates:

```text
models/
├── whisper/
│   ├── ggml-small.bin
│   └── ggml-large-v3-turbo.bin
├── gemma/
│   └── gemma-4-E4B-it.litertlm
└── custom/
```

Every verified file has an adjacent `.sha256` sidecar. In-progress downloads end in `.part`; runtimes never inspect them.

## Built-in artifacts

The multilingual Whisper Small and Large V3 Turbo files come from `ggerganov/whisper.cpp` on Hugging Face. The optional Gemma file comes from `litert-community/gemma-4-E4B-it-litert-lm`. `ModelCatalog.builtInModels` pins each download URL, exact byte count, and SHA-256 digest. The application streams downloads directly to private storage, verifies size, hashes the complete file, and only then performs an atomic rename to its runtime filename. See the [artifact table](../README.md#models) for sizes and checksums.

Model weights are not part of the source tree or APK. Downloads require an explicit user action; changing a runtime preference does not download a model. Audio and transcripts never use the network.

## Runtime selection

Only one verified Whisper model is required to start. Onboarding recommends multilingual Small (`ModelCatalog.whisperSmall`: `ggml-small.bin`, 487,601,967 bytes, approximately 488 MB). The **Speech model** preference controls both Playground and floating-bubble dictation:

| Preference | Selection |
| --- | --- |
| Auto | Verified Small first; otherwise verified Large V3 Turbo |
| Fast | Small only; reports a missing-model error if unavailable |
| Accurate | Large V3 Turbo only; reports a missing-model error if unavailable |

Small favors speed and lower memory use; Turbo favors recognition accuracy. An existing verified Turbo installation remains usable in Auto without downloading Small. French is the default spoken language; choose another language or automatic detection explicitly when appropriate.

The separate **Cleaner backend** preference defaults to Auto, which performs deterministic local filler removal without Gemma. CPU/GPU cleaner modes use the optional 3.66 GB Gemma model. Whisper selection does not change cleaning rules.

## Import

The picker accepts `.bin`, `.ggml`, `.gguf`, `.task`, and `.litertlm`. Imported files are copied into `models/custom` and hashed. Format acceptance is not a promise that every architecture can run in both built-in engines. The current pipeline selects only the canonical built-in files above; custom runtime selection is intentionally kept separate until architecture-specific metadata validation is implemented.

## Deletion

Deletion removes the model, its digest sidecar, and any matching partial download. Built-in files can always be downloaded again. Android uninstallation removes the entire private directory.

## In-place application updates

The canonical models live in Android's private `filesDir/models` directory.
Installing a newer APK over the existing application preserves this directory,
provided that the APK keeps the package ID `dev.murmur.ai` and is
signed with the same signing key. The update must also retain the canonical
subdirectories and filenames shown above.

Do not uninstall the application or clear its storage before installing an
update: either action removes the downloaded weights. For a local debug update,
build with the same Android debug keystore and use `adb install -r` (or open the
new APK normally and choose Update). A build signed by a different key cannot be
installed over the existing application.

Version 0.4.1 changes both the package and official signing key. Android installs
it separately from 0.4.0; models and other private data are not transferred.
Download models in the new app and keep the old installation until any needed
text has been saved. Removing the old app deletes its private model directory.

`test/android_update_compatibility_test.dart` locks the package identity,
private model root, canonical filenames, checksums, and monotonically increasing
version code used by this release.

## Updating catalog entries

Obtain file metadata from the publisher’s repository API, validate the digest independently, update `ModelCatalog`, and add or update `test/model_catalog_test.dart`. Do not use an unpinned `latest` artifact for a model file.
