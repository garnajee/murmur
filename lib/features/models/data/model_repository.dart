import 'dart:async';
import 'dart:io';

import 'package:cleanvoice_ai/core/native/cleanvoice_bridge.dart';
import 'package:cleanvoice_ai/features/models/domain/model_definition.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

final modelRepositoryProvider = Provider<ModelRepository>((ref) {
  return ModelRepository(ref.watch(cleanVoiceBridgeProvider));
});

class ModelVerificationException implements Exception {
  const ModelVerificationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ModelRepository {
  ModelRepository(this._bridge, {http.Client? client})
      : _client = client ?? http.Client();

  final CleanVoiceBridge _bridge;
  final http.Client _client;

  Future<Directory> ensureModelRoot() async {
    final nativePath = await _bridge.modelRoot();
    final root = nativePath == null || nativePath.isEmpty
        ? Directory(
            path.join((await getApplicationSupportDirectory()).path, 'models'),
          )
        : Directory(nativePath);

    await root.create(recursive: true);
    for (final folder in ModelKind.values.map((kind) => kind.name)) {
      await Directory(path.join(root.path, folder)).create(recursive: true);
    }
    return root;
  }

  Future<InstalledModel> status(ModelDefinition definition) async {
    final root = await ensureModelRoot();
    final file = File(
      path.join(root.path, definition.directoryName, definition.fileName),
    );
    if (!await file.exists()) {
      return InstalledModel(
        id: definition.id,
        name: definition.name,
        path: file.path,
        kind: definition.kind,
        bytes: 0,
        state: ModelInstallState.missing,
      );
    }

    final bytes = await file.length();
    final sidecar = File('${file.path}.sha256');
    final cachedHash = await sidecar.exists()
        ? (await sidecar.readAsString()).trim().toLowerCase()
        : null;
    final valid = bytes == definition.expectedBytes &&
        cachedHash == definition.sha256.toLowerCase();

    return InstalledModel(
      id: definition.id,
      name: definition.name,
      path: file.path,
      kind: definition.kind,
      bytes: bytes,
      state: valid ? ModelInstallState.installed : ModelInstallState.invalid,
      sha256: cachedHash,
      error: valid ? null : 'Size or checksum has not been verified.',
    );
  }

  Future<List<InstalledModel>> scanCustomModels() async {
    final root = await ensureModelRoot();
    final customDirectory = Directory(path.join(root.path, 'custom'));
    final files = await customDirectory
        .list()
        .where((entry) => entry is File && _isCompatibleExtension(entry.path))
        .cast<File>()
        .toList();

    return Future.wait(
      files.map((file) async {
        final bytes = await file.length();
        final digestFile = File('${file.path}.sha256');
        return InstalledModel(
          id: 'custom:${path.basename(file.path)}',
          name: path.basename(file.path),
          path: file.path,
          kind: ModelKind.custom,
          bytes: bytes,
          state: bytes > 1024
              ? ModelInstallState.installed
              : ModelInstallState.invalid,
          sha256: await digestFile.exists()
              ? (await digestFile.readAsString()).trim()
              : null,
          error: bytes > 1024 ? null : 'The file is too small to be a model.',
        );
      }),
    );
  }

  Stream<ModelDownloadProgress> download(ModelDefinition definition) async* {
    final root = await ensureModelRoot();
    final destination = File(
      path.join(root.path, definition.directoryName, definition.fileName),
    );
    final partial = File('${destination.path}.part');
    await partial.parent.create(recursive: true);

    final request = http.Request('GET', definition.downloadUri);
    final response = await _client.send(request);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'Model download failed with HTTP ${response.statusCode}.',
        uri: definition.downloadUri,
      );
    }

    final sink = partial.openWrite();
    var received = 0;
    try {
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        yield ModelDownloadProgress(
          modelId: definition.id,
          receivedBytes: received,
          totalBytes: response.contentLength ?? definition.expectedBytes,
        );
      }
      await sink.flush();
    } finally {
      await sink.close();
    }

    await _verifyFile(partial, definition);
    if (await destination.exists()) {
      await destination.delete();
    }
    await partial.rename(destination.path);
    await File('${destination.path}.sha256').writeAsString(definition.sha256);
  }

  Future<InstalledModel> verify(ModelDefinition definition) async {
    final root = await ensureModelRoot();
    final file = File(
      path.join(root.path, definition.directoryName, definition.fileName),
    );
    await _verifyFile(file, definition);
    await File('${file.path}.sha256').writeAsString(definition.sha256);
    return status(definition);
  }

  Future<InstalledModel> importModel(String sourcePath) async {
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw const FileSystemException('The selected model no longer exists.');
    }
    return importModelStream(
      fileName: path.basename(source.path),
      bytes: source.openRead(),
    );
  }

  Future<InstalledModel> importModelStream({
    required String fileName,
    required Stream<List<int>> bytes,
  }) async {
    final tinyDefinition = switch (path.basename(fileName).toLowerCase()) {
      'fr-de.tzf.gz' => ModelCatalog.tinyAsrFrench,
      'silero_vad.onnx.gz' => ModelCatalog.tinyAsrVad,
      _ => null,
    };
    if (fileName.toLowerCase().contains('tinyasr') &&
        fileName.endsWith('.gguf')) {
      throw const FormatException(
        'Ce GGUF nécessite audio.cpp. Importez le modèle officiel fr-de.tzf.gz, puis sélectionnez TinyASR Français.',
      );
    }
    if (tinyDefinition == null && !_isCompatibleExtension(fileName)) {
      throw const FormatException(
        'Supported model types: GGML/GGUF .bin, .ggml, .gguf, .task, and .litertlm.',
      );
    }

    final root = await ensureModelRoot();
    final safeName = tinyDefinition?.fileName ?? path.basename(fileName);
    final destination = File(
      path.join(
        root.path,
        tinyDefinition?.directoryName ?? 'custom',
        safeName,
      ),
    );
    final partial = File('${destination.path}.part');
    await partial.parent.create(recursive: true);
    try {
      // FilePicker may expose Stream<Uint8List>. pipe() performs a runtime
      // consumer cast against that narrower type; IOSink consumes List<int>.
      final sink = partial.openWrite();
      try {
        await for (final chunk in bytes) {
          sink.add(chunk);
          await sink.flush();
        }
      } finally {
        await sink.close();
      }
      if (tinyDefinition != null) await _verifyFile(partial, tinyDefinition);
    } catch (_) {
      if (await partial.exists()) {
        await partial.delete();
      }
      rethrow;
    }
    if (await partial.length() <= 1024) {
      await partial.delete();
      throw const FormatException(
        'The selected file is too small to be a model.',
      );
    }

    final hash = await _sha256(partial);
    if (await destination.exists()) {
      await destination.delete();
    }
    await partial.rename(destination.path);
    await File('${destination.path}.sha256').writeAsString(hash);
    return tinyDefinition == null
        ? _customStatus(destination)
        : status(tinyDefinition);
  }

  Future<void> delete(InstalledModel model) async {
    final file = File(model.path);
    if (await file.exists()) {
      await file.delete();
    }
    final digest = File('${model.path}.sha256');
    if (await digest.exists()) {
      await digest.delete();
    }
    final partial = File('${model.path}.part');
    if (await partial.exists()) {
      await partial.delete();
    }
    if (model.kind == ModelKind.tinyasr && model.path.endsWith('.gz')) {
      final expanded = File(model.path.substring(0, model.path.length - 3));
      if (await expanded.exists()) await expanded.delete();
    }
  }

  Future<void> _verifyFile(File file, ModelDefinition definition) async {
    if (!await file.exists()) {
      throw const ModelVerificationException('The model file is missing.');
    }
    final length = await file.length();
    if (length != definition.expectedBytes) {
      throw ModelVerificationException(
        'File size mismatch: expected ${definition.expectedBytes} bytes, got $length.',
      );
    }

    final digest = await _sha256(file);
    if (digest.toLowerCase() != definition.sha256.toLowerCase()) {
      throw const ModelVerificationException(
        'SHA-256 mismatch. The downloaded file may be incomplete or modified.',
      );
    }
  }

  Future<String> _sha256(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }

  Future<InstalledModel> _customStatus(File file) async {
    final digestFile = File('${file.path}.sha256');
    return InstalledModel(
      id: 'custom:${path.basename(file.path)}',
      name: path.basename(file.path),
      path: file.path,
      kind: ModelKind.custom,
      bytes: await file.length(),
      state: ModelInstallState.installed,
      sha256: await digestFile.exists()
          ? (await digestFile.readAsString()).trim()
          : await _sha256(file),
    );
  }

  bool _isCompatibleExtension(String filePath) {
    final extension = path.extension(filePath).toLowerCase();
    return {'.bin', '.ggml', '.gguf', '.task', '.litertlm'}.contains(extension);
  }
}
