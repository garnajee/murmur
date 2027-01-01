# Android integration

## Permissions

- `RECORD_AUDIO` captures speech.
- `BIND_ACCESSIBILITY_SERVICE` protects the text-field service binding.
- `SYSTEM_ALERT_WINDOW` displays the draggable bubble above other apps.
- `FOREGROUND_SERVICE` and `FOREGROUND_SERVICE_MICROPHONE` keep an overlay-started recording compliant with Android background limits.
- `INTERNET` and `ACCESS_NETWORK_STATE` are used only for user-initiated model downloads.

Android backup is disabled and cleartext traffic is blocked in the application manifest.

## Accessibility behavior

The service subscribes to focus, selection, and window events. It shows the overlay only while a node with `isEditable == true` is focused. The node is refreshed immediately before insertion; if it is stale, the active input focus is resolved again.

On Android 13 and later, the service requests the accessibility input-method API
and commits dictation directly through the active editor connection. This
inserts at the cursor or replaces the selection without copying accessibility
labels or placeholder text into the editor. The connection must belong to the
focused target application's package. The Android keyboard stays unchanged.

Older Android versions and editors without that connection use `ACTION_SET_TEXT`
with a verified selection. An explicitly visible hint is treated as an empty
field. If the accessible text is ambiguous or its selection is unavailable,
insertion fails rather than append a possible placeholder or overwrite real
content. Words such as "Message" or "email" are never removed by a word filter.

Password fields and applications that intentionally block accessibility text actions may reject insertion. Some custom-rendered editors do not expose editable accessibility nodes and therefore do not show the bubble.

## Overlay states

- Idle: dark circle and microphone mark
- Listening: purple circle with a 60 FPS RMS-driven radial spectrum
- Processing: rotating purple progress arc
- Error: red bubble, returning to idle after 1.8 seconds

The outer overlay window is 112dp so animation has room; the central circle is
60dp in diameter. The complete microphone outline, including its stand, is
centred in the circle in both idle and processing states.

## Troubleshooting

If the bubble does not appear, confirm that both Accessibility and Display over other apps remain enabled, then refocus the field. If recording fails, re-grant microphone access and ensure another app is not holding exclusive capture. If inference fails, use the Models screen to verify both files and confirm the device has sufficient free memory.

