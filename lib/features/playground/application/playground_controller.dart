import 'dart:async';

import 'package:cleanvoice_ai/core/database/app_database.dart';
import 'package:cleanvoice_ai/core/native/cleanvoice_bridge.dart';
import 'package:cleanvoice_ai/features/cleaning/application/transcription_pipeline.dart';
import 'package:cleanvoice_ai/features/settings/application/settings_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum RecordingPhase { idle, listening, processing, complete, error }

@immutable
class PlaygroundState {
  const PlaygroundState({
    this.phase = RecordingPhase.idle,
    this.elapsed = Duration.zero,
    this.amplitude = 0,
    this.rawTranscript = '',
    this.cleanedTranscript = '',
    this.processingTime,
    this.error,
  });

  final RecordingPhase phase;
  final Duration elapsed;
  final double amplitude;
  final String rawTranscript;
  final String cleanedTranscript;
  final Duration? processingTime;
  final String? error;

  PlaygroundState copyWith({
    RecordingPhase? phase,
    Duration? elapsed,
    double? amplitude,
    String? rawTranscript,
    String? cleanedTranscript,
    Duration? processingTime,
    String? error,
  }) {
    return PlaygroundState(
      phase: phase ?? this.phase,
      elapsed: elapsed ?? this.elapsed,
      amplitude: amplitude ?? this.amplitude,
      rawTranscript: rawTranscript ?? this.rawTranscript,
      cleanedTranscript: cleanedTranscript ?? this.cleanedTranscript,
      processingTime: processingTime ?? this.processingTime,
      error: error,
    );
  }
}

final playgroundProvider =
    StateNotifierProvider.autoDispose<PlaygroundController, PlaygroundState>(
        (ref) {
  return PlaygroundController(
    ref.watch(cleanVoiceBridgeProvider),
    ref.watch(transcriptionPipelineProvider),
    ref.watch(appDatabaseProvider),
    () => ref.read(settingsProvider).language,
    speechModel: () => ref.read(settingsProvider).speechModel,
  );
});

class PlaygroundController extends StateNotifier<PlaygroundState> {
  PlaygroundController(
    this._bridge,
    this._pipeline,
    this._database,
    this._language, {
    String Function()? speechModel,
  })  : _speechModel = speechModel,
        super(const PlaygroundState()) {
    _eventSubscription = _bridge.events.listen(_handleNativeEvent);
  }

  final CleanVoiceBridge _bridge;
  final TranscriptionPipeline _pipeline;
  final AppDatabase _database;
  final String Function() _language;
  final String Function()? _speechModel;
  String _recordingSpeechModel = 'Auto';
  String _recordingLanguage = 'Auto-detect';
  Future<void>? _starting;
  StreamSubscription<NativeEvent>? _eventSubscription;
  Timer? _timer;

  Future<void> toggleRecording() async {
    if (state.phase == RecordingPhase.listening) {
      await stop();
    } else if (state.phase != RecordingPhase.processing) {
      await start();
    }
  }

  Future<void> start() async {
    if (state.phase == RecordingPhase.listening ||
        state.phase == RecordingPhase.processing) {
      return;
    }
    _recordingLanguage = _language();
    _recordingSpeechModel = _speechModel?.call() ?? 'Auto';
    state = const PlaygroundState(phase: RecordingPhase.listening);
    try {
      _starting = _bridge.startRecording(speechModel: _recordingSpeechModel);
      await _starting;
      if (!mounted || state.phase != RecordingPhase.listening) return;
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        state = state.copyWith(
          elapsed: state.elapsed + const Duration(seconds: 1),
        );
      });
    } catch (error) {
      if (!mounted) return;
      state = state.copyWith(
        phase: RecordingPhase.error,
        error: error.toString(),
      );
    }
  }

  Future<void> stop() async {
    if (state.phase != RecordingPhase.listening) return;
    _timer?.cancel();
    state = state.copyWith(phase: RecordingPhase.processing, amplitude: 0);
    final benchmark = Stopwatch()..start();
    var released = false;
    try {
      await _starting;
      final audioPath = await _bridge.stopRecording();
      if (audioPath.isEmpty) {
        throw StateError(
          'No recording was returned by the Android audio service.',
        );
      }
      final result = await _pipeline.processAudio(
        audioPath,
        language: _recordingLanguage,
        speechModel: _recordingSpeechModel,
      );
      await _bridge.finishRecording();
      released = true;
      benchmark.stop();
      if (result.raw.trim().isEmpty) {
        throw StateError(
          'No speech detected. Check the microphone and speech language.',
        );
      }
      await _database.saveTranscription(
        raw: result.raw,
        cleaned: result.cleaned,
      );
      if (!mounted) return;
      state = state.copyWith(
        phase: RecordingPhase.complete,
        rawTranscript: result.raw,
        cleanedTranscript: result.cleaned,
        processingTime: benchmark.elapsed,
      );
    } catch (error) {
      if (!mounted) return;
      state = state.copyWith(
        phase: RecordingPhase.error,
        error: error.toString(),
      );
    } finally {
      if (!released) await _bridge.finishRecording();
    }
  }

  Future<void> runExample() async {
    if (state.phase == RecordingPhase.listening ||
        state.phase == RecordingPhase.processing) {
      return;
    }
    state = state.copyWith(phase: RecordingPhase.processing, error: null);
    final benchmark = Stopwatch()..start();
    const sample =
        'euh bonjour je voudrais savoir euh si vous êtes ouverts demain';
    final result = await _pipeline.clean(sample);
    await _database.saveTranscription(
      raw: result.raw,
      cleaned: result.cleaned,
      source: 'example',
    );
    if (!mounted) return;
    benchmark.stop();
    state = state.copyWith(
      phase: RecordingPhase.complete,
      rawTranscript: result.raw,
      cleanedTranscript: result.cleaned,
      processingTime: benchmark.elapsed,
    );
  }

  void reset() {
    if (state.phase == RecordingPhase.listening ||
        state.phase == RecordingPhase.processing) {
      return;
    }
    _timer?.cancel();
    state = const PlaygroundState();
  }

  void _handleNativeEvent(NativeEvent event) {
    if (!mounted) return;
    switch (event.type) {
      case NativeEventType.amplitude:
        if (state.phase != RecordingPhase.listening) return;
        state = state.copyWith(amplitude: event.value?.clamp(0, 1) ?? 0);
      case NativeEventType.error:
      case NativeEventType.transcript:
        // Global dictation must not replace the Playground's own result or
        // disable its stop button. Method responses own this session's state.
        break;
      case NativeEventType.idle:
      case NativeEventType.listening:
      case NativeEventType.processing:
      case NativeEventType.injected:
      case NativeEventType.focusChanged:
        break;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _eventSubscription?.cancel();
    if (state.phase == RecordingPhase.listening) {
      unawaited(_bridge.cancelRecording());
    }
    super.dispose();
  }
}
