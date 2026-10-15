import 'dart:async';

import 'package:cleanvoice_ai/core/database/app_database.dart';
import 'package:cleanvoice_ai/core/native/cleanvoice_bridge.dart';
import 'package:cleanvoice_ai/features/cleaning/application/transcription_pipeline.dart';
import 'package:cleanvoice_ai/features/playground/application/playground_controller.dart';
import 'package:flutter_test/flutter_test.dart';

class RecordingBridge extends CleanVoiceBridge {
  final nativeEvents = StreamController<NativeEvent>.broadcast(sync: true);
  final started = Completer<void>();
  int stops = 0;
  int finishes = 0;
  int cancels = 0;
  String? language;
  String? model;
  String transcript = 'euh Bonjour à tous.';
  Object? stopError;

  @override
  Stream<NativeEvent> get events => nativeEvents.stream;

  @override
  Future<void> startRecording({String speechModel = 'Auto'}) => started.future;

  @override
  Future<String> stopRecording() async {
    stops++;
    final error = stopError;
    if (error != null) throw error;
    return '/recording.wav';
  }

  @override
  Future<String> transcribeFile(
    String audioPath, {
    String language = 'auto',
    String speechModel = 'Auto',
  }) async {
    this.language = language;
    model = speechModel;
    return transcript;
  }

  @override
  Future<String> cleanTranscript(String transcript) async => 'Bonjour à tous.';

  @override
  Future<void> finishRecording() async {
    finishes++;
  }

  @override
  Future<void> cancelRecording() async {
    cancels++;
  }
}

class HistoryDatabase extends AppDatabase {
  final saved = <String>[];

  @override
  Future<int> saveTranscription({
    required String raw,
    required String cleaned,
    String source = 'playground',
  }) async {
    saved.add(raw);
    return saved.length;
  }
}

void main() {
  late RecordingBridge bridge;
  late HistoryDatabase database;
  late PlaygroundController controller;
  var language = 'French';

  setUp(() {
    bridge = RecordingBridge();
    database = HistoryDatabase();
    language = 'French';
    controller = PlaygroundController(
      bridge,
      TranscriptionPipeline(bridge),
      database,
      () => language,
    );
  });

  tearDown(() async {
    controller.dispose();
    await bridge.nativeEvents.close();
    await database.close();
  });

  test('stop during startup is queued once and uses the recorded language',
      () async {
    final starting = controller.start();
    final stopping = controller.stop();
    await controller.stop();
    expect(controller.state.phase, RecordingPhase.processing);
    expect(bridge.stops, 0);
    language = 'English';
    bridge.started.complete();
    await starting;
    await stopping;
    expect(bridge.stops, 1);
    expect(bridge.finishes, 1);
    expect(bridge.language, 'French');
    expect(bridge.model, 'Auto');
    expect(controller.state.phase, RecordingPhase.complete);
    expect(controller.state.rawTranscript, 'euh Bonjour à tous.');
    expect(controller.state.cleanedTranscript, 'Bonjour à tous.');
    expect(database.saved, ['euh Bonjour à tous.']);
  });

  test('global events cannot interrupt recording or substitute an example',
      () async {
    bridge.started.complete();
    await controller.start();
    bridge.nativeEvents.add(
      const NativeEvent(
        type: NativeEventType.error,
        message: 'Overlay error',
      ),
    );
    bridge.nativeEvents.add(
      const NativeEvent(
        type: NativeEventType.transcript,
        rawTranscript: 'English sample',
      ),
    );
    expect(controller.state.phase, RecordingPhase.listening);
    expect(controller.state.rawTranscript, isEmpty);
    await controller.stop();
    expect(controller.state.rawTranscript, 'euh Bonjour à tous.');
  });

  test('empty transcription releases the session without saving fake text',
      () async {
    bridge.transcript = '';
    bridge.started.complete();
    await controller.start();
    await controller.stop();
    expect(controller.state.phase, RecordingPhase.error);
    expect(controller.state.rawTranscript, isEmpty);
    expect(database.saved, isEmpty);
    expect(bridge.finishes, 1);
  });

  test('a failed start still permits retry', () async {
    final starting = controller.start();
    bridge.started.completeError(StateError('Microphone unavailable'));
    await starting;
    expect(controller.state.phase, RecordingPhase.error);
    expect(bridge.stops, 0);
  });

  test('a failed stop still asks native code to release the microphone',
      () async {
    bridge.stopError = StateError('Microphone stop failed');
    bridge.started.complete();
    await controller.start();
    await controller.stop();
    expect(controller.state.phase, RecordingPhase.error);
    expect(bridge.stops, 1);
    expect(bridge.finishes, 1);
  });

  test('leaving an active Playground cancels its microphone session', () async {
    final other = PlaygroundController(
      bridge,
      TranscriptionPipeline(bridge),
      database,
      () => 'French',
    );
    bridge.started.complete();
    await other.start();
    other.dispose();
    expect(bridge.cancels, 1);
  });
}
