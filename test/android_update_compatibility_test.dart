import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Murmur Android release identity and storage', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    final runtime = File(
      'android/app/src/main/kotlin/dev/murmur/ai/platform/'
      'NativeRuntime.kt',
    ).readAsStringSync();
    final repository = File(
      'lib/features/models/data/model_repository.dart',
    ).readAsStringSync();
    final catalog = File(
      'lib/features/models/domain/model_definition.dart',
    ).readAsStringSync();

    test('the update has a greater Android version code', () {
      final match = RegExp(
        r'^version:\s+([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)$',
        multiLine: true,
      ).firstMatch(pubspec);

      expect(match, isNotNull);
      // 0.4.1 establishes the new Murmur identity; later releases must advance it.
      expect(int.parse(match!.group(2)!), greaterThan(6));
      expect(gradle, contains('versionCode = flutter.versionCode'));
      expect(gradle, contains('versionName = flutter.versionName'));
    });

    test('official releases use the stable Murmur application identity', () {
      expect(
        gradle,
        contains('applicationId = "dev.murmur.ai"'),
      );
      expect(gradle, contains('namespace = "dev.murmur.ai"'));
    });

    test('Kotlin external methods resolve to matching JNI entry points', () {
      for (final (engine, bridge) in [
        ('WhisperEngine', 'whisper_bridge.cpp'),
        ('TinyAsrEngine', 'tinyasr_bridge.cpp'),
      ]) {
        final kotlin = File(
          'android/app/src/main/kotlin/dev/murmur/ai/inference/$engine.kt',
        ).readAsStringSync();
        final native = File(
          'android/app/src/main/cpp/$bridge',
        ).readAsStringSync();
        final package = RegExp(r'^package (\S+)').firstMatch(kotlin)!.group(1)!;
        final methods = RegExp(r'external fun (\w+)').allMatches(kotlin);
        expect(methods, isNotEmpty);
        for (final method in methods) {
          final symbol = 'Java_${package.replaceAll('.', '_')}'
              '_${engine}_${method.group(1)}(';
          expect(
            native,
            contains(symbol),
            reason: 'Missing JNI symbol $symbol',
          );
        }
      }
    });

    test('canonical model storage remains under private filesDir/models', () {
      expect(runtime, contains('File(appContext.filesDir, "models")'));
      expect(
        repository,
        contains('final nativePath = await _bridge.modelRoot()'),
      );
      expect(repository, contains(': Directory(nativePath)'));
    });

    test('canonical model filenames and checksums remain compatible', () {
      expect(runtime, contains('WHISPER_FILE = "ggml-large-v3-turbo.bin"'));
      expect(runtime, contains('GEMMA_FILE = "gemma-4-E4B-it.litertlm"'));
      expect(catalog, contains("fileName: 'ggml-large-v3-turbo.bin'"));
      expect(catalog, contains("fileName: 'gemma-4-E4B-it.litertlm'"));
      expect(
        catalog,
        contains(
          "sha256: '1fc70f774d38eb169993ac391eea357ef47c88757ef72ee5943879b7e8e2bc69'",
        ),
      );
      expect(
        catalog,
        contains(
          "sha256: '0b2a8980ce155fd97673d8e820b4d29d9c7d99b8fa6806f425d969b145bd52e0'",
        ),
      );
      expect(catalog, contains('expectedBytes: 1624555275'));
      expect(catalog, contains('expectedBytes: 3659530240'));
      expect(repository, contains("File('\${file.path}.sha256')"));
    });
  });
}
