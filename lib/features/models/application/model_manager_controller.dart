import 'dart:async';

import 'package:cleanvoice_ai/features/models/data/model_repository.dart';
import 'package:cleanvoice_ai/features/models/domain/model_definition.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@immutable
class ModelManagerState {
  const ModelManagerState({
    this.requiredModels = const {},
    this.customModels = const [],
    this.downloads = const {},
    this.loading = true,
    this.actionInProgress = false,
    this.message,
    this.error,
  });

  final Map<String, InstalledModel> requiredModels;
  final List<InstalledModel> customModels;
  final Map<String, ModelDownloadProgress> downloads;
  final bool loading;
  final bool actionInProgress;
  final String? message;
  final String? error;

  bool get fastReady =>
      requiredModels[ModelCatalog.whisperSmall.id]?.isReady ?? false;
  bool get accurateReady =>
      requiredModels[ModelCatalog.whisperLargeV3Turbo.id]?.isReady ?? false;
  bool get allRequiredReady =>
      fastReady ||
      accurateReady ||
      ModelCatalog.tinyPacks.any(
        (pack) =>
            (requiredModels[pack.id]?.isReady ?? false) &&
            (requiredModels[ModelCatalog.tinyAsrVad.id]?.isReady ?? false) &&
            (requiredModels[ModelCatalog.tinyLid.id]?.isReady ?? false),
      );
  bool get tinyReady =>
      (requiredModels[ModelCatalog.tinyAsrFrench.id]?.isReady ?? false) &&
      (requiredModels[ModelCatalog.tinyAsrVad.id]?.isReady ?? false) &&
      (requiredModels[ModelCatalog.tinyLid.id]?.isReady ?? false);

  bool get tinyDependenciesReady =>
      (requiredModels[ModelCatalog.tinyAsrVad.id]?.isReady ?? false) &&
      (requiredModels[ModelCatalog.tinyLid.id]?.isReady ?? false);

  List<ModelDefinition> get installedTinyPacks => ModelCatalog.tinyPacks
      .where((pack) => requiredModels[pack.id]?.isReady ?? false)
      .toList();

  bool isSpeechModelReady(String preference) {
    if (preference.startsWith('tinyasr:')) {
      final file = preference.split(':')[1];
      return (requiredModels['tinyasr-${file.replaceAll('.tzf.gz', '')}']
                  ?.isReady ??
              false) &&
          (requiredModels[ModelCatalog.tinyAsrVad.id]?.isReady ?? false) &&
          (requiredModels[ModelCatalog.tinyLid.id]?.isReady ?? false);
    }
    return switch (preference) {
      'TinyASR' => tinyReady,
      'Fast' => fastReady,
      'Accurate' => accurateReady,
      'Auto' => allRequiredReady,
      _ => false,
    };
  }

  ModelManagerState copyWith({
    Map<String, InstalledModel>? requiredModels,
    List<InstalledModel>? customModels,
    Map<String, ModelDownloadProgress>? downloads,
    bool? loading,
    bool? actionInProgress,
    String? message,
    String? error,
    bool clearFeedback = false,
  }) {
    return ModelManagerState(
      requiredModels: requiredModels ?? this.requiredModels,
      customModels: customModels ?? this.customModels,
      downloads: downloads ?? this.downloads,
      loading: loading ?? this.loading,
      actionInProgress: actionInProgress ?? this.actionInProgress,
      message: clearFeedback ? null : message ?? this.message,
      error: clearFeedback ? null : error ?? this.error,
    );
  }
}

final modelManagerProvider =
    StateNotifierProvider<ModelManagerController, ModelManagerState>((ref) {
  return ModelManagerController(ref.watch(modelRepositoryProvider))..refresh();
});

class ModelManagerController extends StateNotifier<ModelManagerState> {
  ModelManagerController(this._repository) : super(const ModelManagerState());

  final ModelRepository _repository;

  Future<void> queryCatalog() async {
    state = state.copyWith(actionInProgress: true, clearFeedback: true);
    try {
      await _repository.loadCatalog(online: true);
      await refresh();
    } catch (error) {
      state = state.copyWith(error: error.toString());
    } finally {
      state = state.copyWith(actionInProgress: false);
    }
  }

  Future<void> downloadTiny(ModelDefinition definition) async {
    if (!definition.isTinyAsrPack) {
      throw ArgumentError('Choose a TinyASR language pack first.');
    }
    for (final model in [
      definition,
      ModelCatalog.tinyAsrVad,
      ModelCatalog.tinyLid,
    ]) {
      if (!(state.requiredModels[model.id]?.isReady ?? false)) {
        await download(model);
        if (state.error != null) return;
      }
    }
  }

  Future<void> downloadTinyDependencies() async {
    for (final model in [ModelCatalog.tinyAsrVad, ModelCatalog.tinyLid]) {
      if (!(state.requiredModels[model.id]?.isReady ?? false)) {
        await download(model);
        if (state.error != null) return;
      }
    }
  }

  Future<void> refresh() async {
    state = state.copyWith(loading: true, clearFeedback: true);
    try {
      final statuses = await Future.wait(
        ModelCatalog.builtInModels.map(_repository.status),
      );
      final customModels = await _repository.scanCustomModels();
      state = state.copyWith(
        requiredModels: {for (final model in statuses) model.id: model},
        customModels: customModels,
        loading: false,
      );
    } catch (error) {
      state = state.copyWith(loading: false, error: error.toString());
    }
  }

  Future<void> download(ModelDefinition definition) async {
    if (state.downloads.containsKey(definition.id)) return;
    state = state.copyWith(
      clearFeedback: true,
      downloads: {
        ...state.downloads,
        definition.id: ModelDownloadProgress(
          modelId: definition.id,
          receivedBytes: 0,
          totalBytes: definition.expectedBytes,
        ),
      },
    );
    try {
      await for (final progress in _repository.download(definition)) {
        state = state.copyWith(
          downloads: {...state.downloads, definition.id: progress},
        );
      }
      final downloads = {...state.downloads}..remove(definition.id);
      state = state.copyWith(
        downloads: downloads,
        message: '${definition.name} is ready.',
      );
      await refresh();
    } catch (error) {
      final downloads = {...state.downloads}..remove(definition.id);
      state = state.copyWith(downloads: downloads, error: error.toString());
    }
  }

  Future<void> verify(ModelDefinition definition) async {
    state = state.copyWith(actionInProgress: true, clearFeedback: true);
    try {
      await _repository.verify(definition);
      state = state.copyWith(
        actionInProgress: false,
        message: '${definition.name} passed SHA-256 verification.',
      );
      await refresh();
    } catch (error) {
      state = state.copyWith(actionInProgress: false, error: error.toString());
    }
  }

  Future<void> importModel() async {
    state = state.copyWith(actionInProgress: true, clearFeedback: true);
    try {
      final result = await FilePicker.pickFile(
        dialogTitle: 'Import a local AI model',
        allowedExtensions: ['bin', 'ggml', 'gguf', 'task', 'litertlm', 'gz'],
        type: FileType.custom,
      );
      if (result == null) {
        state = state.copyWith(actionInProgress: false);
        return;
      }
      final imported = await _repository.importModelStream(
        fileName: result.name,
        bytes: result.readAsByteStream(),
      );
      state = state.copyWith(
        actionInProgress: false,
        message: '${imported.name} imported and checksummed.',
      );
      await refresh();
    } catch (error) {
      state = state.copyWith(actionInProgress: false, error: error.toString());
    }
  }

  Future<void> delete(InstalledModel model) async {
    state = state.copyWith(actionInProgress: true, clearFeedback: true);
    try {
      await _repository.delete(model);
      state = state.copyWith(
        actionInProgress: false,
        message: '${model.name} was deleted.',
      );
      await refresh();
    } catch (error) {
      state = state.copyWith(actionInProgress: false, error: error.toString());
    }
  }
}
