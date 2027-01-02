import 'dart:async';

import 'package:cleanvoice_ai/core/native/cleanvoice_bridge.dart';
import 'package:cleanvoice_ai/features/models/application/model_manager_controller.dart';
import 'package:cleanvoice_ai/features/models/data/model_repository.dart';
import 'package:cleanvoice_ai/features/models/domain/model_definition.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('speech model readiness', () {
    test(
        'TinyASR needs a pack, Silero VAD and TinyLID independently of Whisper',
        () {
      final onlyPack = _stateWith([_model(ModelCatalog.tinyAsrFrench)]);
      expect(onlyPack.isSpeechModelReady('TinyASR'), isFalse);
      final complete = _stateWith([
        _model(ModelCatalog.tinyAsrFrench),
        _model(ModelCatalog.tinyAsrVad),
        _model(ModelCatalog.tinyLid),
      ]);
      expect(complete.isSpeechModelReady('TinyASR'), isTrue);
      expect(complete.isSpeechModelReady('Fast'), isFalse);
      expect(complete.isSpeechModelReady('Accurate'), isFalse);
    });
    test('a pack and VAD without TinyLID do not enable automatic recording',
        () {
      final state = _stateWith([
        _model(ModelCatalog.tinyAsrFrench),
        _model(ModelCatalog.tinyAsrVad),
      ]);
      expect(
        state.isSpeechModelReady(ModelCatalog.tinyAsrFrench.tinyAsrPreference),
        isFalse,
      );
    });
    test('no installed speech model supports no preference', () {
      const state = ModelManagerState();

      expect(state.isSpeechModelReady('Auto'), isFalse);
      expect(state.isSpeechModelReady('Fast'), isFalse);
      expect(state.isSpeechModelReady('Accurate'), isFalse);
    });

    test('Small supports Auto and Fast, but not Accurate', () {
      final state = _stateWith([_model(ModelCatalog.whisperSmall)]);

      expect(state.isSpeechModelReady('Auto'), isTrue);
      expect(state.isSpeechModelReady('Fast'), isTrue);
      expect(state.isSpeechModelReady('Accurate'), isFalse);
    });

    test('existing Turbo supports Auto and Accurate, but not Fast', () {
      final state = _stateWith([_model(ModelCatalog.whisperLargeV3Turbo)]);

      expect(state.isSpeechModelReady('Auto'), isTrue);
      expect(state.isSpeechModelReady('Fast'), isFalse);
      expect(state.isSpeechModelReady('Accurate'), isTrue);
    });

    test('both verified models support all preferences', () {
      final state = _stateWith([
        _model(ModelCatalog.whisperSmall),
        _model(ModelCatalog.whisperLargeV3Turbo),
      ]);

      expect(state.isSpeechModelReady('Auto'), isTrue);
      expect(state.isSpeechModelReady('Fast'), isTrue);
      expect(state.isSpeechModelReady('Accurate'), isTrue);
    });

    for (final installState in ModelInstallState.values.where(
      (state) => state != ModelInstallState.installed,
    )) {
      test('$installState models do not enable recording', () {
        final state = _stateWith([
          _model(ModelCatalog.whisperSmall, state: installState),
          _model(ModelCatalog.whisperLargeV3Turbo, state: installState),
          _model(ModelCatalog.gemmaE4B),
        ]);

        expect(state.isSpeechModelReady('Auto'), isFalse);
        expect(state.isSpeechModelReady('Fast'), isFalse);
        expect(state.isSpeechModelReady('Accurate'), isFalse);
      });
    }

    test('invalid Small does not hide a verified Turbo in Auto', () {
      final state = _stateWith([
        _model(ModelCatalog.whisperSmall, state: ModelInstallState.invalid),
        _model(ModelCatalog.whisperLargeV3Turbo),
      ]);

      expect(state.isSpeechModelReady('Auto'), isTrue);
      expect(state.isSpeechModelReady('Fast'), isFalse);
      expect(state.isSpeechModelReady('Accurate'), isTrue);
    });
  });

  group('download lifecycle', () {
    late _ControlledModelRepository repository;
    late ModelManagerController controller;
    late List<Future<void>> pending;

    setUp(() {
      repository = _ControlledModelRepository();
      controller = ModelManagerController(repository);
      pending = [];
    });

    tearDown(() async {
      await repository.close();
      await Future.wait(pending);
      controller.dispose();
    });

    test('reserves download immediately before the first HTTP chunk', () async {
      final definition = ModelCatalog.whisperSmall;
      final downloading = controller.download(definition);
      pending.add(downloading);

      final progress = controller.state.downloads[definition.id];
      expect(progress, isNotNull);
      expect(progress!.modelId, definition.id);
      expect(progress.receivedBytes, 0);
      expect(progress.totalBytes, definition.expectedBytes);
      expect(progress.fraction, 0);

      await repository.finish(0);
      await downloading;
      expect(controller.state.downloads, isEmpty);
      expect(controller.state.isSpeechModelReady('Fast'), isTrue);
    });

    test('repeated taps before any chunk start only one request', () async {
      final definition = ModelCatalog.whisperSmall;
      final downloading = controller.download(definition);
      pending.add(downloading);
      var duplicateCompleted = false;
      final duplicate = controller.download(definition).then((_) {
        duplicateCompleted = true;
      });
      pending.add(duplicate);
      await Future<void>.delayed(Duration.zero);

      expect(repository.requests, hasLength(1));
      expect(duplicateCompleted, isTrue);
      expect(controller.state.downloads[definition.id]!.receivedBytes, 0);

      repository.requests.single.stream.add(
        ModelDownloadProgress(
          modelId: definition.id,
          receivedBytes: 1024,
          totalBytes: definition.expectedBytes,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(controller.state.downloads[definition.id]!.receivedBytes, 1024);

      await repository.finish(0);
      await downloading;
      expect(controller.state.downloads, isEmpty);
      expect(controller.state.isSpeechModelReady('Fast'), isTrue);
      expect(controller.state.error, isNull);
    });

    test('failure before the first chunk clears the reservation for retry',
        () async {
      final definition = ModelCatalog.whisperSmall;
      final failed = controller.download(definition);
      pending.add(failed);
      repository.requests.single.stream.addError(StateError('Offline'));
      await failed;

      expect(controller.state.downloads, isEmpty);
      expect(controller.state.error, contains('Offline'));
      expect(controller.state.isSpeechModelReady('Fast'), isFalse);

      final retry = controller.download(definition);
      pending.add(retry);
      expect(repository.requests, hasLength(2));
      expect(controller.state.downloads[definition.id]!.receivedBytes, 0);
      expect(controller.state.error, isNull);

      await repository.finish(1);
      await retry;
      expect(controller.state.downloads, isEmpty);
      expect(controller.state.isSpeechModelReady('Fast'), isTrue);
    });

    test('a selected pack downloads only itself and its two shared companions',
        () async {
      final downloading = controller.downloadTiny(ModelCatalog.tinyAsrFrench);
      pending.add(downloading);
      for (var index = 0; index < 3; index++) {
        await repository.finish(index);
        await Future<void>.delayed(Duration.zero);
      }
      await downloading;
      expect(repository.requests.map((request) => request.definition.id), [
        ModelCatalog.tinyAsrFrench.id,
        ModelCatalog.tinyAsrVad.id,
        ModelCatalog.tinyLid.id,
      ]);
      expect(
        controller.state
            .isSpeechModelReady(ModelCatalog.tinyAsrFrench.tinyAsrPreference),
        isTrue,
      );
      await controller.downloadTiny(ModelCatalog.tinyAsrFrench);
      expect(repository.requests, hasLength(3));
    });

    test('a failed pack download does not fetch another pack or companions',
        () async {
      final downloading = controller.downloadTiny(ModelCatalog.tinyAsrFrench);
      pending.add(downloading);
      repository.requests.single.stream.addError(StateError('Offline'));
      await downloading;
      expect(repository.requests, hasLength(1));
      expect(controller.state.error, contains('Offline'));
    });
  });
}

ModelManagerState _stateWith(List<InstalledModel> models) => ModelManagerState(
      requiredModels: {for (final model in models) model.id: model},
      loading: false,
    );

InstalledModel _model(
  ModelDefinition definition, {
  ModelInstallState state = ModelInstallState.installed,
}) =>
    InstalledModel(
      id: definition.id,
      name: definition.name,
      path: '/models/${definition.directoryName}/${definition.fileName}',
      kind: definition.kind,
      bytes: state == ModelInstallState.missing ? 0 : definition.expectedBytes,
      state: state,
    );

class _DownloadRequest {
  _DownloadRequest(this.definition);

  final ModelDefinition definition;
  final stream = StreamController<ModelDownloadProgress>();
}

class _ControlledModelRepository extends ModelRepository {
  _ControlledModelRepository() : super(const CleanVoiceBridge());

  final requests = <_DownloadRequest>[];
  final installed = <String>{};

  @override
  Stream<ModelDownloadProgress> download(ModelDefinition definition) {
    final request = _DownloadRequest(definition);
    requests.add(request);
    return request.stream.stream;
  }

  @override
  Future<InstalledModel> status(ModelDefinition definition) async => _model(
        definition,
        state: installed.contains(definition.id)
            ? ModelInstallState.installed
            : ModelInstallState.missing,
      );

  @override
  Future<List<InstalledModel>> scanCustomModels() async => [];

  Future<void> finish(int index) async {
    installed.add(requests[index].definition.id);
    await requests[index].stream.close();
  }

  Future<void> close() async {
    for (final request in requests) {
      await request.stream.close();
    }
  }
}
