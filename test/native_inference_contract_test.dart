import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('native inference regression contracts', () {
    final whisperBridge = File(
      'android/app/src/main/cpp/whisper_options.h',
    ).readAsStringSync();
    final gemmaCleaner = File(
      'android/app/src/main/kotlin/dev/cleanvoice/cleanvoice_ai/inference/'
      'GemmaCleaner.kt',
    ).readAsStringSync();
    final playground = File(
      'lib/features/playground/application/playground_controller.dart',
    ).readAsStringSync();

    test('automatic language detection continues into transcription', () {
      expect(whisperBridge, contains('params.language = language.c_str();'));
      expect(whisperBridge, contains('params.detect_language = false;'));
      expect(
        whisperBridge,
        isNot(contains('params.detect_language = language == "auto";')),
      );
    });

    test('interactive Whisper decoding cannot trigger costly retries', () {
      expect(whisperBridge, contains('params.temperature_inc = 0.0f;'));
      expect(whisperBridge, contains('params.greedy.best_of = 1;'));
    });

    test('short dictations use an adaptive local audio context', () {
      expect(
        whisperBridge,
        contains('dictation_audio_context(int sample_count)'),
      );
      expect(whisperBridge, contains('params.audio_ctx ='));
      expect(whisperBridge, contains('return std::clamp(rounded, 768, 1500);'));
      final nativeBridge = File(
        'android/app/src/main/cpp/whisper_bridge.cpp',
      ).readAsStringSync();
      expect(
        nativeBridge,
        contains(
          'dictation_params(language, static_cast<int>(pcm.size()))',
        ),
      );
    });

    test('Auto cleaning is fast while explicit backends retain Gemma', () {
      expect(
        gemmaCleaner,
        contains('backendName.equals("Auto", ignoreCase = true)'),
      );
      expect(
        gemmaCleaner,
        contains('StrictFillerGuard.cleanDeterministically(transcript)'),
      );
      expect(gemmaCleaner, contains('Backend.CPU()'));
      expect(gemmaCleaner, contains('Backend.GPU()'));
      expect(gemmaCleaner, contains('activeEngine.createConversation(config)'));
      expect(gemmaCleaner, contains('engine = null'));
      expect(gemmaCleaner, contains('created.close()'));
    });

    test('the Playground forwards the selected language', () {
      expect(playground, contains('ref.read(settingsProvider).language'));
      expect(playground, contains('language: _recordingLanguage'));
    });
  });
}
