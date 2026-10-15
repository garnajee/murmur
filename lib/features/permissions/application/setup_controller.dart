import 'package:cleanvoice_ai/core/native/cleanvoice_bridge.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@immutable
class SetupState {
  const SetupState({
    this.accessibilityEnabled = false,
    this.overlayGranted = false,
    this.microphoneGranted = false,
    this.loading = true,
    this.error,
  });

  final bool accessibilityEnabled;
  final bool overlayGranted;
  final bool microphoneGranted;
  final bool loading;
  final String? error;

  bool get permissionsReady =>
      accessibilityEnabled && overlayGranted && microphoneGranted;

  SetupState copyWith({
    bool? accessibilityEnabled,
    bool? overlayGranted,
    bool? microphoneGranted,
    bool? loading,
    String? error,
  }) {
    return SetupState(
      accessibilityEnabled: accessibilityEnabled ?? this.accessibilityEnabled,
      overlayGranted: overlayGranted ?? this.overlayGranted,
      microphoneGranted: microphoneGranted ?? this.microphoneGranted,
      loading: loading ?? this.loading,
      error: error,
    );
  }
}

final setupProvider = StateNotifierProvider<SetupController, SetupState>((ref) {
  return SetupController(ref.watch(cleanVoiceBridgeProvider))..refresh();
});

class SetupController extends StateNotifier<SetupState> {
  SetupController(this._bridge) : super(const SetupState());

  final CleanVoiceBridge _bridge;

  Future<void> refresh() async {
    state = state.copyWith(loading: true);
    try {
      final results = await Future.wait<bool>([
        _bridge.isAccessibilityEnabled(),
        _bridge.hasOverlayPermission(),
        _bridge.hasMicrophonePermission(),
      ]);
      state = SetupState(
        accessibilityEnabled: results[0],
        overlayGranted: results[1],
        microphoneGranted: results[2],
        loading: false,
      );
    } catch (error) {
      state = state.copyWith(loading: false, error: error.toString());
    }
  }

  Future<void> requestAccessibility() async {
    await _bridge.openAccessibilitySettings();
  }

  Future<void> requestOverlay() async {
    await _bridge.requestOverlayPermission();
  }

  Future<void> requestMicrophone() async {
    await _bridge.requestMicrophonePermission();
    await refresh();
  }
}
