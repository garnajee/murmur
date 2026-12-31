# TinyASR Android

CleanVoice 0.3.0 adds the original Telegram TinyASR INT4 runtime, compiled
from Rust and called through JNI. All audio inference runs on the device.
The original format is `.tzf.gz` (not `.fzf`). The GGUF conversion requires
audio.cpp and is not supported by this engine or by whisper.cpp.

## Use

1. Select **TinyASR · Français / Deutsch** in the speech model selector.
2. Tap **Télécharger TinyASR + VAD**. Alternatively import the official
   `fr-de.tzf.gz` and `silero_vad.onnx.gz` from Models. Both files are required.
3. Select **French** or **German** in Settings. This pack does not perform
   automatic language detection. Start and stop dictation as usual.

Downloads and imports verify exact size and SHA-256 against the pinned
Hugging Face revision `0b8ad96c026b90e3d47e20fa2b3d7b0c87a68239`.
Archives are expanded once in private app storage with decompression limits.
The recognizer uses 16 kHz mono float PCM, two threads and beam width four.
The existing text cleanup pipeline follows recognition; this is not a
guarantee that the acoustic model preserves every hesitation.

## Build

Run `sh scripts/build-tinyasr-android.sh` before `flutter build apk`.
Install the three Android Rust std targets listed in that script. For Homebrew
Rust with bundled rust-src, use `TINYASR_BUILD_STD=1 sh scripts/build-tinyasr-android.sh`.
The script writes static libraries to ignored `build/` directories, not Git.

Vendored source: https://github.com/dkaraush/tinyasr at
`c2e03f26442ab2e4b9e14c3919a85eede2f86d84`, Apache-2.0; license in
`android/app/src/main/cpp/tinyasr/LICENSE`. Source and model revisions differ.

## Validation (2026-12-31)

The host C API smoke test (`test/native/tinyasr_smoke.cpp`) loaded the
downloaded French archive and Silero VAD and transcribed a synthetic 4.5 s
French sentence as “Bonjour, je voudrais réserver une table pour demain
soir à 19 heures.” Decoding took 0.071 s on the development Mac, excluding
model loading. This is not a phone latency measurement.

Flutter regression tests reproduce a FilePicker-style `Stream<Uint8List>`
import, interrupted transfer cleanup, checksum rejection, and readiness
requiring both TinyASR files. Android unit tests and lint also pass.
No physical device or Android emulator was connected for on-device validation.
