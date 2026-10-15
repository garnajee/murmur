# Dictation regression checks

## Automated checks

Run `flutter analyze`, `flutter test`, `cd android && ./gradlew :app:testDebugUnitTest`, and `flutter build apk --debug`.

Tests cover stopping during startup, duplicate stop taps, isolation from overlay events, French cleanup without translation, empty recordings, preference migration, and clipboard notification versus automatic insertion. The complete orb hit area is tested with Flutter gestures.

## Offline native speech test (macOS)

This test uses synthetic speech, the actual vendored Whisper engine, and the same decoding parameters as Android. Model files and generated audio stay outside the repository. Download the official model specified in `docs/MODELS.md` and verify its SHA-256 before running.

```sh
say -v Thomas -r 155 -o /tmp/cleanvoice-french-test.wav \
  --file-format WAVE --data-format LEI16@16000 \
  'Bonjour, je voudrais réserver une table pour demain soir à dix-neuf heures.'
cmake -S test/native -B /tmp/cleanvoice-native-smoke -DCMAKE_BUILD_TYPE=Release
cmake --build /tmp/cleanvoice-native-smoke -j 6
/tmp/cleanvoice-native-smoke/whisper_smoke /path/to/ggml-small.bin \
  /tmp/cleanvoice-french-test.wav
```

The executable checks the French sentence in explicit French and automatic language modes. Desktop timing is not a phone benchmark.

On 2026-10-14, Turbo F16 returned “Bonjour, je voudrais réserver une table pour demain soir à 19h.” in both modes for the 4.49-second synthetic sample. CPU inference took 12.87 seconds with `fr` and 24.25 seconds with `auto` on the development Mac (six threads, model already loaded). Q5 returned the same sentence but took 13.12 / 29.40 seconds. A fixed shortened Turbo context produced repetitions and was rejected.

Small initially returned the same sentence in 2.22 seconds (`fr`) / 4.41 seconds (`auto`), without decoder retries. On 2026-10-15, an adaptive context that contains the complete recording, 1.28 seconds of trailing context, a 768-token accuracy floor, and a 30-second ceiling reduced this to 0.93 / 1.71 seconds. Its download checksum was independently verified against the publisher metadata. Base was faster but failed all three additional phrases below, including a dropped meaningful repetition; it is not shipped as the fast model.

Run the broader synthetic corpus with:

```sh
sh test/native/run-french-smoke.sh /tmp/cleanvoice-native-smoke/whisper_smoke \
  /path/to/ggml-small.bin
```

Small preserved the expected words in all three full-sentence samples with both French and automatic language selection. The additional one-word “Bonjour” sample also passed after applying Android's padding for captures shorter than one second. Comparisons normalize punctuation/case only (hyphens count as spaces); they reject dropped words and repeated sentences.

| Sample | Voice | French CPU time | Auto CPU time |
| --- | --- | ---: | ---: |
| Je ne veux pas annuler le rendez-vous. Je veux simplement changer l'heure. | Thomas | 1.01 s | 1.83 s |
| Le dossier est dans le bureau. Peux-tu fermer la fenêtre ? | Thomas | 0.97 s | 1.85 s |
| Je pense, je pense que nous pouvons commencer demain matin. | Amélie | 1.10 s | 1.76 s |

This limited synthetic corpus is evidence for local French operation, not a general accuracy guarantee or an Android speed measurement. Fast mode remains selectable alongside Turbo for difficult speech.

## Physical Android acceptance checks

Install over the existing app with `adb install -r build/app/outputs/flutter-apk/app-debug.apk`; do not uninstall or clear app storage.

1. Download Small, select French, Fast speech and Auto cleaning. Record a French sentence, stop both from the orb edge and the explicit Stop button, and verify the microphone indicator goes away before inference completes. Repeat with a rapid start/stop and double stop.
2. Verify RAW contains the spoken French sentence and CLEAN changes only allowed fillers such as `euh`. Check silence and a very short tap produce a useful error, not invented English text.
3. In another app, focus a text field and dictate through the bubble. With insertion enabled, verify insertion at the cursor and replacement of a selection, without a clipboard confirmation.
4. Disable insertion. Verify the field stays unchanged, paste the result, and check the clipboard confirmation. Repeat with notifications denied: a transient confirmation should appear. Android's required microphone foreground notification is separate from the result notification.
5. Enable then disable haptics; check start, stop, and successful delivery in both modes.
6. Repeat in airplane mode with models installed. Test two consecutive dictations, then navigate away during capture and reopen the app.
7. Record device/Android version, speech duration, time to microphone shutdown, cold/warm transcription time, cleaner backend, and peak memory.

### Recorded device evidence

On 2026-10-15, a physical Samsung Galaxy S25 (`SM_S931B`) verified immediate explicit stopping, release of the active 16 kHz `VOICE_RECOGNITION` audio session, and French RAW/CLEAN output for “Bonjour, je voudrais réserver une table pour demain soir à 19h.” Small F16 completed the unoptimized warm path in 8.7 seconds. Ambient sound now returns “Aucune parole détectée” instead of the former `...` placeholder.

Small Q5_1 was rejected after remaining CPU-bound beyond 35 seconds at roughly six cores on the same phone. Small F16 was restored and cryptographically reverified. A 256-token adaptive floor finished in 1.4 seconds but degraded the real acoustic phrase and was rejected. The final 768-token floor returned the exact French RAW/CLEAN text and processed a 15.34-second capture in 3.5 seconds (3.347 seconds in Whisper, six threads, 896-token context), over twice as fast as the previous full-context path.

With accessibility explicitly authorized, the global bubble inserted the exact French sentence into Samsung Settings. The service correctly ignored the field's visible “Que recherchez-vous ?” hint. Automatic mode produced no result notification; manual mode left the field unchanged, posted notification `2402`, and copied the exact sentence, confirmed by pasting it into the field. Android logged accepted 35 ms start/stop pulses and a 55 ms completion pulse. Cursor, selection-replacement, and visible-hint behavior are also covered by Android unit tests.
