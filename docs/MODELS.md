# Model management

## Storage

On Android, the platform channel returns the private `filesDir/models` directory. The manager creates:

```text
models/
├── tinyasr/
│   ├── fr-de.tzf.gz
│   ├── silero_vad.onnx.gz
│   └── tinylid.bin.gz
├── whisper/
│   ├── ggml-small.bin
│   └── ggml-large-v3-turbo.bin
├── gemma/
│   └── gemma-4-E4B-it.litertlm
└── custom/
```

Every verified file has an adjacent `.sha256` sidecar. In-progress downloads end in `.part`; runtimes never inspect them.

## Built-in artifacts

TinyASR language packs, TinyLID and Silero VAD come from `TelegramMessenger/TinyASR` on Hugging Face. A bundled catalog supports first-run language choices; users can explicitly refresh it from the official repository. The multilingual Whisper Small and Large V3 Turbo files come from `ggerganov/whisper.cpp`. The optional Gemma file comes from `litert-community/gemma-4-E4B-it-litert-lm`. Catalog entries pin each download URL, exact byte count, and SHA-256 digest. The application streams downloads directly to private storage, verifies size, hashes the complete file, and only then performs an atomic rename to its runtime filename. See the [artifact table](../README.md#models) for sizes and checksums.

Model weights are not part of the source tree or APK. Downloads require an explicit user action; changing a runtime preference does not download a model. Audio and transcripts never use the network.

## Runtime selection

Onboarding recommends TinyASR, with the device language first. The user chooses a language to download; the selected pack is activated only after that pack and both companions are verified. TinyLID (`tinylid.bin.gz`) detects the language among those in the active pack, while Silero VAD (`silero_vad.onnx.gz`) detects speech and filters silence. Both files are shared across packs and downloaded only when missing. Auto-detect is enabled when selecting a pack; later manual language choices are preserved until another pack is selected.

The downloaded-pack list allows explicit switching and deletion. Language detection never chooses another pack or downloads a language automatically. One complete TinyASR installation or one verified Whisper model is sufficient. The **Speech model** preference controls both Playground and floating-bubble dictation:

| Preference | Selection |
| --- | --- |
| TinyASR pack | That exact verified pack plus Silero VAD and TinyLID |
| Auto | Installed verified TinyASR pack first (device-language preference), otherwise Small, then Large V3 Turbo |
| Fast | Small only; reports a missing-model error if unavailable |
| Accurate | Large V3 Turbo only; reports a missing-model error if unavailable |

Small favors speed and lower memory use; Turbo favors recognition accuracy. An existing verified Turbo installation remains usable in Auto without downloading Small. Spoken language defaults to Auto-detect; the interface locale does not force the transcription language. For TinyASR, languages outside the active pack require a different explicitly selected pack. The Auto model preference is an installed-file fallback, not language-based routing between packs.

The separate **Cleaner backend** preference defaults to Auto, which performs deterministic local filler removal without Gemma. CPU/GPU cleaner modes use the optional 3.66 GB Gemma model. Whisper selection does not change cleaning rules.

## Import

The picker accepts `.bin`, `.ggml`, `.gguf`, `.task`, `.litertlm` and `.gz`. Recognized official TinyASR `.tzf.gz` packs and their companions are verified against the catalog and installed at their canonical paths. Other imports go into `models/custom` and are hashed. Format acceptance does not guarantee runtime compatibility: TinyASR GGUF files cannot run in the bundled TinyASR engine. Custom runtime selection remains separate from the built-in pipeline.

## Deletion

Deletion removes the model, its digest sidecar, and any matching partial download. TinyASR deletion also removes the pack metadata and expanded runtime file; shared companions remain available for other packs. Built-in files can always be downloaded again. Android uninstallation removes the entire private directory.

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
