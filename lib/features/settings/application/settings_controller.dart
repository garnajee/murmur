import 'package:cleanvoice_ai/core/native/cleanvoice_bridge.dart';
import 'package:cleanvoice_ai/core/storage/local_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@immutable
class SettingsState {
  const SettingsState({
    this.autoInsert = true,
    this.haptics = true,
    this.bubbleEnabled = true,
    this.language = 'Auto-detect',
    this.backend = 'Auto',
    this.speechModel = 'Auto',
  });

  final bool autoInsert;
  final bool haptics;
  final bool bubbleEnabled;
  final String language;
  final String backend;
  final String speechModel;

  SettingsState copyWith({
    bool? autoInsert,
    bool? haptics,
    bool? bubbleEnabled,
    String? language,
    String? backend,
    String? speechModel,
  }) {
    return SettingsState(
      autoInsert: autoInsert ?? this.autoInsert,
      haptics: haptics ?? this.haptics,
      bubbleEnabled: bubbleEnabled ?? this.bubbleEnabled,
      language: language ?? this.language,
      backend: backend ?? this.backend,
      speechModel: speechModel ?? this.speechModel,
    );
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsController, SettingsState>((ref) {
  return SettingsController(
    ref.watch(localPreferencesProvider),
    ref.watch(cleanVoiceBridgeProvider),
  );
});

class SettingsController extends StateNotifier<SettingsState> {
  SettingsController(this._preferences, this._bridge)
      : super(
          SettingsState(
            autoInsert: _preferences.get<bool>(PreferenceKeys.autoInsert, true),
            haptics: _preferences.get<bool>(PreferenceKeys.haptics, true),
            bubbleEnabled: _preferences.get<bool>(
              PreferenceKeys.bubbleEnabled,
              true,
            ),
            language: _initialLanguage(_preferences),
            backend: _preferences.get<String>(
              PreferenceKeys.inferenceBackend,
              'Auto',
            ),
            speechModel:
                _preferences.get<String>(PreferenceKeys.speechModel, 'Auto'),
          ),
        );

  final LocalPreferences _preferences;
  final CleanVoiceBridge _bridge;

  Future<void> synchronizeNative() async {
    await _preferences.set(PreferenceKeys.preferredLanguage, state.language);
    await _preferences.set(PreferenceKeys.explicitSpeechLanguage, true);
    await _bridge.updateConfiguration(
      autoInsert: state.autoInsert,
      haptics: state.haptics,
      bubbleEnabled: state.bubbleEnabled,
      language: state.language,
      backend: state.backend,
      speechModel: state.speechModel,
    );
  }

  static String _initialLanguage(LocalPreferences preferences) {
    final saved = preferences.get<String>(
      PreferenceKeys.preferredLanguage,
      'Auto-detect',
    );
    // Migrate the old automatic default for this French dictation workflow.
    // Explicit choices, including later selection of Auto-detect, are kept.
    return !preferences.get<bool>(
              PreferenceKeys.explicitSpeechLanguage,
              false,
            ) &&
            saved == 'Auto-detect'
        ? 'French'
        : saved;
  }

  Future<void> setAutoInsert(bool value) async {
    state = state.copyWith(autoInsert: value);
    await _preferences.set(PreferenceKeys.autoInsert, value);
    await _bridge.updateConfiguration(autoInsert: value);
  }

  Future<void> setHaptics(bool value) async {
    state = state.copyWith(haptics: value);
    await _preferences.set(PreferenceKeys.haptics, value);
    await _bridge.updateConfiguration(haptics: value);
  }

  Future<void> setBubbleEnabled(bool value) async {
    state = state.copyWith(bubbleEnabled: value);
    await _preferences.set(PreferenceKeys.bubbleEnabled, value);
    await _bridge.updateConfiguration(bubbleEnabled: value);
  }

  Future<void> setLanguage(String value) async {
    state = state.copyWith(language: value);
    await _preferences.set(PreferenceKeys.preferredLanguage, value);
    await _preferences.set(PreferenceKeys.explicitSpeechLanguage, true);
    await _bridge.updateConfiguration(language: value);
  }

  Future<void> setBackend(String value) async {
    state = state.copyWith(backend: value);
    await _preferences.set(PreferenceKeys.inferenceBackend, value);
    await _bridge.updateConfiguration(backend: value);
  }

  Future<void> setSpeechModel(String value) async {
    state = state.copyWith(speechModel: value);
    await _preferences.set(PreferenceKeys.speechModel, value);
    await _bridge.updateConfiguration(speechModel: value);
  }
}
