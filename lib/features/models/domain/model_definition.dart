import 'package:flutter/foundation.dart';

enum ModelKind { whisper, gemma, custom, tinyasr }

enum ModelInstallState { missing, downloading, installed, invalid, error }

@immutable
class ModelDefinition {
  const ModelDefinition({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.kind,
    required this.fileName,
    required this.downloadUri,
    required this.expectedBytes,
    required this.sha256,
    required this.ramRecommendation,
  });

  final String id;
  final String name;
  final String subtitle;
  final ModelKind kind;
  final String fileName;
  final Uri downloadUri;
  final int expectedBytes;
  final String sha256;
  final String ramRecommendation;

  String get directoryName => kind.name;

  bool get isTinyAsrPack =>
      kind == ModelKind.tinyasr && fileName.endsWith('.tzf.gz');

  String get tinyAsrPreference => 'tinyasr:$fileName:auto';

  List<String> get languages => fileName.endsWith('.tzf.gz')
      ? fileName
          .replaceAll('.tzf.gz', '')
          .split('-')
          .where((c) => RegExp(r'^[a-z]{2,3}$').hasMatch(c))
          .toList()
      : const [];
}

abstract final class ModelCatalog {
  static List<ModelDefinition> tinyPacks = [tinyAsrFrench];
  static final tinyLid = ModelDefinition(
    id: 'tinyasr-lid',
    name: 'TinyLID · Auto-detect',
    subtitle: 'Détection locale de la langue · Local language detection',
    kind: ModelKind.tinyasr,
    fileName: 'tinylid.bin.gz',
    downloadUri: Uri.parse(
      'https://huggingface.co/TelegramMessenger/TinyASR/resolve/0b8ad96c026b90e3d47e20fa2b3d7b0c87a68239/models/tinylid.bin.gz',
    ),
    expectedBytes: 3877996,
    sha256: '40237963d6012b31ac8a62a3efe887f0a1a1a07ed6dd99bf0b3e48b739029876',
    ramRecommendation: '4 Mo · Auto-detect',
  );
  static final tinyAsrFrench = ModelDefinition(
    id: 'tinyasr-fr-de',
    name: 'TinyASR Français / Deutsch',
    subtitle: 'Reconnaissance locale compacte · langue French ou German',
    kind: ModelKind.tinyasr,
    fileName: 'fr-de.tzf.gz',
    downloadUri: Uri.parse(
      'https://huggingface.co/TelegramMessenger/TinyASR/resolve/0b8ad96c026b90e3d47e20fa2b3d7b0c87a68239/models/fr-de.tzf.gz',
    ),
    expectedBytes: 32274593,
    sha256: 'bad824503ae2250abab9004e36e863746e540209e01200a2294314e185a6b226',
    ramRecommendation: 'Modèle officiel INT4 · environ 100 Mo de RAM moteur',
  );
  static final tinyAsrVad = ModelDefinition(
    id: 'tinyasr-vad',
    name: 'TinyASR · détection vocale Silero',
    subtitle: 'Complément nécessaire à TinyASR',
    kind: ModelKind.tinyasr,
    fileName: 'silero_vad.onnx.gz',
    downloadUri: Uri.parse(
      'https://huggingface.co/TelegramMessenger/TinyASR/resolve/0b8ad96c026b90e3d47e20fa2b3d7b0c87a68239/models/silero_vad.onnx.gz',
    ),
    expectedBytes: 1936861,
    sha256: '4f4fd094f7d05a852d037c5c190c91fd2c0b87047f4f788da63ad7322e7fbc13',
    ramRecommendation: '2 Mo à télécharger',
  );
  static final whisperSmall = ModelDefinition(
    id: 'whisper-small',
    name: 'Whisper Small · Fast',
    subtitle: 'Fast local dictation · less accurate for difficult speech',
    kind: ModelKind.whisper,
    fileName: 'ggml-small.bin',
    downloadUri: Uri.parse(
      'https://huggingface.co/ggerganov/whisper.cpp/resolve/main/'
      'ggml-small.bin?download=true',
    ),
    expectedBytes: 487601967,
    sha256: '1be3a9b2063867b937e64e2ec7483364a79917e157fa98c5d94b5c1fffea987b',
    ramRecommendation: 'Recommended for quick dictation',
  );

  static final whisperLargeV3Turbo = ModelDefinition(
    id: 'whisper-large-v3-turbo',
    name: 'Whisper Large V3 Turbo',
    subtitle: 'High-accuracy multilingual speech recognition',
    kind: ModelKind.whisper,
    fileName: 'ggml-large-v3-turbo.bin',
    downloadUri: Uri.parse(
      'https://huggingface.co/ggerganov/whisper.cpp/resolve/main/'
      'ggml-large-v3-turbo.bin?download=true',
    ),
    expectedBytes: 1624555275,
    sha256: '1fc70f774d38eb169993ac391eea357ef47c88757ef72ee5943879b7e8e2bc69',
    ramRecommendation: '4 GB RAM minimum',
  );

  static final gemmaE4B = ModelDefinition(
    id: 'gemma-4-e4b-it',
    name: 'Gemma 4 E4B IT',
    subtitle: 'Strict on-device disfluency removal with LiteRT-LM',
    kind: ModelKind.gemma,
    fileName: 'gemma-4-E4B-it.litertlm',
    downloadUri: Uri.parse(
      'https://huggingface.co/litert-community/'
      'gemma-4-E4B-it-litert-lm/resolve/main/'
      'gemma-4-E4B-it.litertlm?download=true',
    ),
    expectedBytes: 3659530240,
    sha256: '0b2a8980ce155fd97673d8e820b4d29d9c7d99b8fa6806f425d969b145bd52e0',
    ramRecommendation: '8 GB RAM recommended',
  );

  static List<ModelDefinition> get builtInModels => [
        ...tinyPacks,
        tinyAsrVad,
        tinyLid,
        whisperSmall,
        whisperLargeV3Turbo,
        gemmaE4B,
      ];
}

@immutable
class InstalledModel {
  const InstalledModel({
    required this.id,
    required this.name,
    required this.path,
    required this.kind,
    required this.bytes,
    required this.state,
    this.sha256,
    this.error,
  });

  final String id;
  final String name;
  final String path;
  final ModelKind kind;
  final int bytes;
  final ModelInstallState state;
  final String? sha256;
  final String? error;

  bool get isReady => state == ModelInstallState.installed;
}

@immutable
class ModelDownloadProgress {
  const ModelDownloadProgress({
    required this.modelId,
    required this.receivedBytes,
    required this.totalBytes,
  });

  final String modelId;
  final int receivedBytes;
  final int totalBytes;

  double get fraction =>
      totalBytes <= 0 ? 0 : (receivedBytes / totalBytes).clamp(0.0, 1.0);
}
