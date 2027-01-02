import 'package:cleanvoice_ai/core/native/cleanvoice_bridge.dart';
import 'package:cleanvoice_ai/core/storage/local_preferences.dart';
import 'package:cleanvoice_ai/features/settings/application/settings_controller.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryPreferences implements LocalPreferences {
  final values = <String, Object>{};

  @override
  T get<T>(String key, T fallback) => values[key] as T? ?? fallback;

  @override
  Future<void> set<T>(String key, T value) async {
    values[key] = value as Object;
  }
}

class ConfigurationBridge extends CleanVoiceBridge {
  String? selectedLanguage;
  bool? vibration;
  bool? insertion;
  String? selectedSpeechModel;

  @override
  Future<void> updateConfiguration({
    bool? autoInsert,
    bool? haptics,
    bool? bubbleEnabled,
    String? language,
    String? backend,
    String? speechModel,
  }) async {
    selectedLanguage = language;
    vibration = haptics;
    insertion = autoInsert;
    selectedSpeechModel = speechModel;
  }
}

void main() {
  test('keeps automatic language detection as the initial default', () async {
    final preferences = MemoryPreferences();
    preferences.values.addAll({
      PreferenceKeys.preferredLanguage: 'Auto-detect',
      PreferenceKeys.haptics: false,
      PreferenceKeys.autoInsert: false,
    });
    final bridge = ConfigurationBridge();
    final settings = SettingsController(preferences, bridge);
    await settings.synchronizeNative();
    expect(settings.state.language, 'Auto-detect');
    expect(bridge.selectedLanguage, 'Auto-detect');
    expect(bridge.vibration, isFalse);
    expect(bridge.insertion, isFalse);
    expect(bridge.selectedSpeechModel, 'Auto');
    await settings.setSpeechModel('Fast');
    expect(bridge.selectedSpeechModel, 'Fast');

    await settings.setLanguage('Auto-detect');
    settings.dispose();
    final restarted = SettingsController(preferences, bridge);
    expect(restarted.state.language, 'Auto-detect');
    expect(restarted.state.speechModel, 'Fast');
    restarted.dispose();
  });

  test('keeps an explicitly selected language', () {
    final preferences = MemoryPreferences();
    preferences.values[PreferenceKeys.preferredLanguage] = 'Spanish';
    final settings = SettingsController(preferences, ConfigurationBridge());
    expect(settings.state.language, 'Spanish');
    settings.dispose();
  });

  test('migrates an old TinyASR choice to auto-detect in that same pack',
      () async {
    final preferences = MemoryPreferences();
    preferences.values.addAll({
      PreferenceKeys.speechModel: 'tinyasr:fr-de.tzf.gz:fr',
      PreferenceKeys.preferredLanguage: 'French',
    });
    final bridge = ConfigurationBridge();
    final settings = SettingsController(preferences, bridge);
    await settings.synchronizeNative();
    expect(settings.state.speechModel, 'tinyasr:fr-de.tzf.gz:auto');
    expect(bridge.selectedSpeechModel, 'tinyasr:fr-de.tzf.gz:auto');
    expect(bridge.selectedLanguage, 'Auto-detect');
    await settings.setLanguage('German');
    settings.dispose();
    final restarted = SettingsController(preferences, bridge);
    expect(restarted.state.language, 'German');
    restarted.dispose();
  });

  test('choosing another TinyASR pack resets the spoken language to auto',
      () async {
    final preferences = MemoryPreferences();
    preferences.values[PreferenceKeys.preferredLanguage] = 'French';
    final bridge = ConfigurationBridge();
    final settings = SettingsController(preferences, bridge);
    await settings.setSpeechModel('tinyasr:en-es-it-pt.tzf.gz:en');
    expect(settings.state.speechModel, 'tinyasr:en-es-it-pt.tzf.gz:auto');
    expect(settings.state.language, 'Auto-detect');
    expect(bridge.selectedLanguage, 'Auto-detect');
    settings.dispose();
  });
}
