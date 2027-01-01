# Murmur 0.4.2

- Fixed placeholder text such as "Message" or "email" being copied into a dictated field. On Android 13 and later, dictation now uses the active editor connection to insert text at the cursor without rebuilding the field from its accessibility label.
- Made legacy accessibility insertion conservative: visible hints are excluded, existing text is preserved, and ambiguous fields without a trustworthy selection are rejected instead of appending a possible placeholder. Meaningful words matching a field label are not filtered from dictation.
- Centred the entire microphone icon, including its stand, inside the floating circle in both idle and processing states.
- Added regression coverage for message/email hints, real text matching a hint, empty editors and invalid selections.

Install over the official 0.4.1 release: the Android package and release signing key are unchanged. Keep the existing installation to preserve models, settings and history. No additional permission or keyboard selection is required.

Validation: 48 Flutter tests and 40 Android JVM tests passed, with no static-analysis or Android lint errors. End-to-end verification on the Samsung S21 Ultra and S25 remains pending; no physical device or configured emulator was available during development.
