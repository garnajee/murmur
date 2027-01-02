import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cleanvoice_ai/core/native/cleanvoice_bridge.dart';
import 'package:cleanvoice_ai/features/models/domain/model_definition.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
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

  Future<void> loadCatalog({bool online = false}) async {
    final root = await ensureModelRoot();
    final cache = File(path.join(root.path, 'tinyasr', 'catalog.json'));
    Map<String, dynamic>? saved;
    if (online) {
      final info = await _client
          .get(
            Uri.parse(
              'https://huggingface.co/api/models/TelegramMessenger/TinyASR',
            ),
          )
          .timeout(const Duration(seconds: 20));
      if (info.statusCode != 200) {
        throw const HttpException('TinyASR catalog unavailable');
      }
      final revision = (jsonDecode(info.body) as Map)['sha'] as String;
      if (!RegExp(r'^[a-f0-9]{40}$').hasMatch(revision)) {
        throw const FormatException('Invalid catalog revision');
      }
      final response = await _client
          .get(
            Uri.parse(
              'https://huggingface.co/api/models/TelegramMessenger/TinyASR/tree/$revision/models?expand=true',
            ),
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw const HttpException('TinyASR catalog unavailable');
      }
      saved = {'revision': revision, 'files': jsonDecode(response.body)};
      await cache.writeAsString(jsonEncode(saved));
    } else if (await cache.exists()) {
      saved = jsonDecode(await cache.readAsString()) as Map<String, dynamic>;
    } else {
      saved =
          jsonDecode(await rootBundle.loadString('assets/tinyasr-catalog.json'))
              as Map<String, dynamic>;
    }
    final revision = saved['revision'] as String;
    if (!RegExp(r'^[a-f0-9]{40}$').hasMatch(revision)) return;
    final packs = <ModelDefinition>[];
    for (final entry in saved['files'] as List) {
      final name = path.basename(entry['path'] as String);
      final hash = (entry['lfs'] as Map?)?['oid'];
      final size = entry['size'];
      if (!RegExp(r'^[a-zA-Z0-9-]+\.tzf\.gz$').hasMatch(name) ||
          hash is! String ||
          !RegExp(r'^[a-f0-9]{64}$').hasMatch(hash) ||
          size is! int ||
          size < 1024 ||
          size > 100000000) {
        continue;
      }
      packs.add(
        ModelDefinition(
          id: 'tinyasr-${name.replaceAll('.tzf.gz', '')}',
          name: 'TinyASR · ${name.replaceAll('.tzf.gz', '')}',
          subtitle: 'Recommandé · Recommended · Offline INT4',
          kind: ModelKind.tinyasr,
          fileName: name,
          downloadUri: Uri.parse(
            'https://huggingface.co/TelegramMessenger/TinyASR/resolve/$revision/models/$name',
          ),
          expectedBytes: size,
          sha256: hash,
          ramRecommendation: 'Local · ~100 Mo RAM',
        ),
      );
    }
    if (packs.isNotEmpty) ModelCatalog.tinyPacks = packs;
  }

  Future<void> _register(ModelDefinition definition, File file) async {
    if (!definition.fileName.endsWith('.tzf.gz')) return;
    await File('${file.path}.json').writeAsString(
      jsonEncode({
        'bytes': definition.expectedBytes,
        'sha256': definition.sha256,
        'languages': definition.languages,
      }),
    );
  }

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

    if (valid &&
        definition.isTinyAsrPack &&
        !await File('${file.path}.json').exists()) {
      await _register(definition, file);
    }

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
    await _register(definition, destination);
  }

  Future<InstalledModel> verify(ModelDefinition definition) async {
    final root = await ensureModelRoot();
    final file = File(
      path.join(root.path, definition.directoryName, definition.fileName),
    );
    await _verifyFile(file, definition);
    await File('${file.path}.sha256').writeAsString(definition.sha256);
    await _register(definition, file);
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
    ModelDefinition? tinyDefinition;
    for (final definition in ModelCatalog.builtInModels) {
      if (definition.kind == ModelKind.tinyasr &&
          definition.fileName == path.basename(fileName).toLowerCase()) {
        tinyDefinition = definition;
      }
    }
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
    if (tinyDefinition != null) await _register(tinyDefinition, destination);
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
      final metadata = File('${model.path}.json');
      if (await metadata.exists()) await metadata.delete();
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
