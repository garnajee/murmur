# Privacy design

CleanVoice AI is local-first by construction.

## Data that stays local

- Microphone audio is written to the application cache as PCM WAV.
- Whisper transcription executes in the application process through JNI.
- Cleaning executes in the application process; Auto mode is deterministic and explicit CPU/GPU modes run Gemma through LiteRT-LM.
- Raw and cleaned playground transcripts are stored in the local Drift database.
- Preferences are stored in a local Hive box and mirrored into private Android preferences where the background service needs them.
- Model binaries and their checksums live in private app storage.

The application does not contain an account system, analytics SDK, advertising SDK, crash-reporting SDK, remote inference client, or transcript upload endpoint. Android cloud backup is disabled.

## Network access

The model manager makes outbound HTTPS requests only after the user taps a model download action. It contacts the two model repositories displayed in the UI. The Settings source-code row opens an external browser only after the user taps it.

Transcription, cleaning, and text insertion do not require or initiate a network request. Once both models are present, Android network access can be removed from the app in system settings without affecting dictation.

## Accessibility scope

The accessibility service reads the active editable node only to identify the insertion target and its current selection. It does not enumerate, persist, transmit, or analyze surrounding screen content. The service does not request key-event filtering.

## Retention

Temporary recordings are stored under the application cache and are eligible for Android cleanup. Playground transcript history remains until application data is cleared or the app is uninstalled. Model files remain until deleted in the Models screen or application data is removed.
