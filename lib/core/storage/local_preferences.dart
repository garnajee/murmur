import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

final localPreferencesProvider = Provider<LocalPreferences>(
  (ref) => throw StateError('LocalPreferences must be initialized in main().'),
);

class PreferenceKeys {
  static const onboardingComplete = 'onboarding_complete';
  static const hasSeenWelcome = 'has_seen_welcome';
  static const autoInsert = 'auto_insert';
  static const haptics = 'haptics';
  static const bubbleEnabled = 'bubble_enabled';
  static const preferredLanguage = 'preferred_language';
  static const explicitSpeechLanguage = 'explicit_speech_language_v1';
  static const inferenceBackend = 'inference_backend';
  static const speechModel = 'speech_model';
}

class LocalPreferences {
  const LocalPreferences._(this._box);

  final Box<dynamic> _box;

  static Future<LocalPreferences> open() async {
    await Hive.initFlutter();
    final box = await Hive.openBox<dynamic>('cleanvoice_preferences');
    return LocalPreferences._(box);
  }

  T get<T>(String key, T fallback) =>
      _box.get(key, defaultValue: fallback) as T;

  Future<void> set<T>(String key, T value) => _box.put(key, value);
}
