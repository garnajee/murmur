import 'dart:io';
import 'dart:typed_data';

import 'package:cleanvoice_ai/core/native/cleanvoice_bridge.dart';
import 'package:cleanvoice_ai/features/models/data/model_repository.dart';
import 'package:cleanvoice_ai/features/models/domain/model_definition.dart';
import 'package:flutter_test/flutter_test.dart';

class _Bridge extends CleanVoiceBridge {
  _Bridge(this.root);
  final String root;
  @override
  Future<String?> modelRoot() async => root;
}

void main() {
  late Directory root;
  late ModelRepository repository;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('cleanvoice-import-');
    repository = ModelRepository(_Bridge(root.path));
  });
  tearDown(() => root.delete(recursive: true));

  test('imports a runtime Stream<Uint8List> without IOSink consumer cast',
      () async {
    final chunks = [Uint8List.fromList(List.generate(2048, (i) => i % 256))];
    final result = await repository.importModelStream(
      fileName: 'test.gguf',
      bytes: Stream<Uint8List>.fromIterable(chunks),
    );
    expect(await File(result.path).readAsBytes(), chunks.single);
    expect(result.isReady, isTrue);
    expect(result.sha256, hasLength(64));
  });

  test('interrupted import leaves no partial or installed model', () async {
    Stream<Uint8List> broken() async* {
      yield Uint8List(2048);
      throw const FileSystemException('disconnected');
    }

    await expectLater(
      repository.importModelStream(fileName: 'test.gguf', bytes: broken()),
      throwsA(isA<FileSystemException>()),
    );
    expect(await File('${root.path}/custom/test.gguf.part').exists(), isFalse);
    expect(await File('${root.path}/custom/test.gguf').exists(), isFalse);
  });

  test('rejects mislabeled TinyASR archives with a bad checksum', () async {
    await expectLater(
      repository.importModelStream(
        fileName: 'fr-de.tzf.gz',
        bytes: Stream.value(Uint8List(2048)),
      ),
      throwsA(isA<ModelVerificationException>()),
    );
    expect(await File('${root.path}/tinyasr/fr-de.tzf.gz').exists(), isFalse);
  });

  test('explains why the TinyASR GGUF cannot run in the native engine',
      () async {
    await expectLater(
      repository.importModelStream(
        fileName: 'tinyasr-fr-de-q4_0.gguf',
        bytes: const Stream.empty(),
      ),
      throwsA(isA<FormatException>()),
    );
  });

  test('TinyASR requires both recognizer and VAD', () {
    expect(ModelCatalog.tinyAsrFrench.kind, ModelKind.tinyasr);
    expect(ModelCatalog.tinyAsrVad.kind, ModelKind.tinyasr);
  });
}
