import 'dart:async';

import 'package:cleanvoice_ai/core/constants/app_constants.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final cleanVoiceBridgeProvider = Provider<CleanVoiceBridge>(
  (ref) => const CleanVoiceBridge(),
);

enum NativeEventType {
  idle,
  listening,
  amplitude,
  processing,
  transcript,
  injected,
  error,
  focusChanged,
}

@immutable
class NativeEvent {
  const NativeEvent({
    required this.type,
    this.value,
    this.message,
    this.rawTranscript,
    this.cleanedTranscript,
  });

  factory NativeEvent.fromMap(Map<dynamic, dynamic> map) {
    final rawType = map['type'] as String? ?? 'idle';
    return NativeEvent(
      type: NativeEventType.values.firstWhere(
        (type) => type.name == rawType,
        orElse: () => NativeEventType.error,
      ),
      value: (map['value'] as num?)?.toDouble(),
      message: map['message'] as String?,
      rawTranscript: map['rawTranscript'] as String?,
      cleanedTranscript: map['cleanedTranscript'] as String?,
    );
  }

  final NativeEventType type;
  final double? value;
  final String? message;
  final String? rawTranscript;
  final String? cleanedTranscript;
}

@immutable
class NativeCapabilities {
  const NativeCapabilities({
    required this.isAndroid,
    required this.whisperAvailable,
    required this.liteRtAvailable,
    required this.androidSdk,
  });

  const NativeCapabilities.unavailable()
      : isAndroid = false,
        whisperAvailable = false,
        liteRtAvailable = false,
        androidSdk = 0;

  factory NativeCapabilities.fromMap(Map<dynamic, dynamic> map) {
    return NativeCapabilities(
      isAndroid: map['isAndroid'] as bool? ?? false,
      whisperAvailable: map['whisperAvailable'] as bool? ?? false,
      liteRtAvailable: map['liteRtAvailable'] as bool? ?? false,
      androidSdk: map['androidSdk'] as int? ?? 0,
    );
  }

  final bool isAndroid;
  final bool whisperAvailable;
  final bool liteRtAvailable;
  final int androidSdk;
}

class CleanVoiceBridge {
  const CleanVoiceBridge();

  static const _methods = MethodChannel(AppConstants.methodChannel);
  static const _events = EventChannel(AppConstants.eventChannel);

  Stream<NativeEvent> get events => _events
      .receiveBroadcastStream()
      .where((event) => event is Map)
      .map((event) => NativeEvent.fromMap(event as Map<dynamic, dynamic>));

  Future<NativeCapabilities> capabilities() async {
    try {
      final result = await _methods.invokeMapMethod<dynamic, dynamic>(
        'getCapabilities',
      );
      return result == null
          ? const NativeCapabilities.unavailable()
          : NativeCapabilities.fromMap(result);
    } on MissingPluginException {
      return const NativeCapabilities.unavailable();
    }
  }

  Future<String?> modelRoot() => _invoke<String>('getModelRoot');
  Future<Map<dynamic, dynamic>> dictationStats() async =>
      await _methods.invokeMapMethod('getDictationStats') ?? {};
  Future<void> resetStats() => _invoke<void>('resetDictationStats');
  Future<Map<dynamic, dynamic>> checkUpdates({bool force = false}) async =>
      await _methods.invokeMapMethod('checkUpdates', {'force': force}) ?? {};
  Future<Map<dynamic, dynamic>> downloadUpdate() async =>
      await _methods.invokeMapMethod('downloadUpdate') ?? {};
  Future<void> installUpdate() => _invoke<void>('installUpdate');

  Future<bool> isAccessibilityEnabled() async =>
      await _invoke<bool>('isAccessibilityEnabled') ?? false;

  Future<bool> hasOverlayPermission() async =>
      await _invoke<bool>('hasOverlayPermission') ?? false;

  Future<bool> hasMicrophonePermission() async =>
      await _invoke<bool>('hasMicrophonePermission') ?? false;

  Future<void> openAccessibilitySettings() =>
      _invoke<void>('openAccessibilitySettings');

  Future<void> requestOverlayPermission() =>
      _invoke<void>('requestOverlayPermission');

  Future<bool> requestMicrophonePermission() async =>
      await _invoke<bool>('requestMicrophonePermission') ?? false;

  Future<void> setBubbleEnabled(bool enabled) =>
      _invoke<void>('setBubbleEnabled', {'enabled': enabled});

  Future<void> updateConfiguration({
    bool? autoInsert,
    bool? haptics,
    bool? bubbleEnabled,
    String? language,
    String? backend,
    String? speechModel,
  }) =>
      _invoke<void>('updateConfiguration', {
        if (autoInsert != null) 'autoInsert': autoInsert,
        if (haptics != null) 'haptics': haptics,
        if (bubbleEnabled != null) 'bubbleEnabled': bubbleEnabled,
        if (language != null) 'language': language,
        if (backend != null) 'backend': backend,
        if (speechModel != null) 'speechModel': speechModel,
      });

  Future<void> startRecording({String speechModel = 'Auto'}) =>
      _invoke<void>('startRecording', {'speechModel': speechModel});

  Future<String> stopRecording() async =>
      await _invoke<String>('stopRecording') ?? '';

  Future<void> finishRecording() => _invoke<void>('finishRecording');

  Future<void> cancelRecording() => _invoke<void>('cancelRecording');

  Future<String> transcribeFile(
    String audioPath, {
    String language = 'auto',
    String speechModel = 'Auto',
  }) async =>
      await _invoke<String>('transcribeFile', {
        'audioPath': audioPath,
        'language': language,
        'speechModel': speechModel,
      }) ??
      '';

  Future<String> cleanTranscript(String transcript) async =>
      await _invoke<String>('cleanTranscript', {'transcript': transcript}) ??
      transcript;

  Future<bool> injectText(String text) async =>
      await _invoke<bool>('injectText', {'text': text}) ?? false;

  Future<T?> _invoke<T>(
    String method, [
    Map<String, Object?>? arguments,
  ]) async {
    try {
      return await _methods.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      if (kDebugMode) {
        debugPrint('Native method unavailable: $method');
      }
      return null;
    }
  }
}
