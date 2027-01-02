# Murmur 0.4.4

- Choose the TinyASR language pack you want to download before dictating. The device language is suggested first; browsing the language dropdown does not change your active model.
- Activate the selected pack only after its download and verification succeed, together with the shared `tinylid.bin.gz` and `silero_vad.onnx.gz` companions. Existing companions are reused for additional packs.
- Enable spoken-language Auto-detect when selecting a TinyASR pack. TinyLID identifies the language only among those supported by the active pack, after Silero VAD detects speech. It does not switch between downloaded packs or download another language automatically.
- Keep older TinyASR installations on the same pack while migrating their old language preference to Auto-detect. Later explicit language choices remain saved across restarts.
- Show companion readiness and downloaded packs in Models, with explicit pack switching, deletion and a button to download missing companions. Reject incomplete companion files before starting native inference.

Install over 0.4.1 or later without uninstalling. The package and official signing key are unchanged, preserving downloaded models, settings and history. Recognition, language detection, speech detection and statistics remain local; only explicit model downloads/catalog refreshes and update checks use the network.

Validation: 59 Flutter tests and 58 Android JVM tests passed, including explicit pack selection, failed-download preservation, per-pack migration and companion readiness. Static analysis and Android lint passed. A host-native test with the real French/German pack identified French, transcribed a French sentence and rejected silence using TinyLID and Silero VAD. Installation and microphone behavior still require confirmation on a physical Android device.
