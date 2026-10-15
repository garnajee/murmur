# Architecture

CleanVoice AI separates product UI, state, storage, Android capabilities, and inference so that the privacy and no-rewrite guarantees can be tested independently.

## Flutter layer

- `core/` owns GoRouter navigation, Material 3 theming, the method/event channel bridge, Hive preferences, and the Drift database.
- `features/` follows a feature-first layout. Riverpod `StateNotifier` controllers expose immutable view state to screens.
- `shared/` contains visual primitives that have no feature knowledge.
- `ModelRepository` is the only component that writes model files. It creates the fixed `models/whisper`, `models/gemma`, and `models/custom` storage tree.
- `TranscriptionPipeline` invokes native inference and applies the Dart safety guard before exposing cleaned output.

## Android layer

```text
MainActivity / CleanVoiceAccessibilityService
                  ↓
             NativeRuntime
        ┌─────────┼─────────┐
        ↓         ↓         ↓
  PcmRecorder  Whisper   GemmaCleaner
               JNI       LiteRT-LM
        ↓         ↓         ↓
      WAV      GGML      .litertlm
```

`MainActivity` handles Flutter method calls and permission intents. `EventSinkHub` publishes amplitude and lifecycle events back to Flutter when the app is visible.

`CleanVoiceAccessibilityService` inspects `node.isEditable`, snapshots the active target, and controls `BubbleOverlayManager`. It replaces the current selection with cleaned text through `ACTION_SET_TEXT`, then restores the cursor with `ACTION_SET_SELECTION`.

`DictationService` is a microphone foreground service used when the overlay is tapped while another app is foregrounded. It keeps capture compliant with modern Android background execution rules.

`PcmRecorder` records mono PCM16 at 16 kHz into a standards-compliant WAV file. `WhisperModels` selects the verified local speech model: **Auto** prefers multilingual Small and otherwise uses Large V3 Turbo, **Fast** requires Small, and **Accurate** requires Turbo. Selection checks file size and the digest sidecar created by full download verification; it does not hash gigabytes or start a download on the recording path.

`WhisperEngine` reads the samples and calls the C++ bridge. The C++ layer keeps one model context alive between requests, avoiding a reload for each dictation while the selected model stays the same. `NativeRuntime` preloads the selected model on an IO coroutine after recording starts, overlapping model loading with speech without delaying microphone shutdown. Language and speech-model preferences are captured when recording begins. French is the default language; explicit language selection avoids automatic-detection work and recognition ambiguity for short clips. The decoder transcribes without translation.

`GemmaCleaner` uses the strict deterministic result immediately when the cleaner backend is **Auto**. This is the normal low-latency path because the guard permits no other output. When **CPU** or **GPU** is selected explicitly, it keeps a LiteRT-LM engine alive and opens a short-lived Gemma conversation for each transcript using the fixed system instruction, temperature `0.0`, top-p `0.1`, and top-k `1`.

Speech-model and cleaner-backend preferences are independent. Small plus the Auto cleaner requires only the 488 MB Small download; Gemma is optional. All capture, decoding, cleaning, and delivery run locally. Desktop measurements and the physical Android acceptance checklist are recorded in [dictation validation](DICTATION_VALIDATION.md).

## No-rewrite defense in depth

1. `StrictFillerGuard` computes the only permitted deterministic output.
2. Auto mode returns that result immediately without loading the 4B model.
3. In explicit CPU/GPU mode, Gemma receives a narrowly scoped system instruction and constrained deterministic sampling.
4. Gemma output is accepted only if it is byte-for-byte equal to the input or the permitted result.
5. Dart applies the same invariant before showing or storing playground output.

Meaningful repetitions such as “I think I think” are never collapsed.

## Persistence

Hive stores small user preferences. Drift stores playground raw/clean pairs in `cleanvoice.sqlite`. Model binaries live in Android private app storage and have adjacent `.sha256` sidecars written only after successful validation. Temporary downloads use a `.part` suffix and are never selected by a runtime.
