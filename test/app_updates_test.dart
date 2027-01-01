import 'package:cleanvoice_ai/core/i18n.dart';
import 'package:cleanvoice_ai/core/native/cleanvoice_bridge.dart';
import 'package:cleanvoice_ai/core/storage/local_preferences.dart';
import 'package:cleanvoice_ai/features/home/presentation/local_status_cards.dart';
import 'package:cleanvoice_ai/features/home/presentation/update_error_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Preferences implements LocalPreferences {
  @override
  T get<T>(String key, T fallback) => fallback;
  @override
  Future<void> set<T>(String key, T value) async {}
}

class _UpdateBridge extends CleanVoiceBridge {
  Map<dynamic, dynamic> status = {
    'available': true,
    'version': 'v0.4.3',
    'downloaded': true,
    'stale': false,
  };
  Object? failure;
  Object? downloadFailure;
  int downloads = 0;
  bool? forced;

  @override
  Future<Map<dynamic, dynamic>> checkUpdates({bool force = false}) async {
    forced = force;
    if (failure != null) throw failure!;
    return status;
  }

  @override
  Future<Map<dynamic, dynamic>> downloadUpdate() async {
    downloads++;
    if (downloadFailure != null) throw downloadFailure!;
    return {...status, 'downloaded': true};
  }
}

Widget _card(_UpdateBridge bridge) => ProviderScope(
      overrides: [
        cleanVoiceBridgeProvider.overrideWithValue(bridge),
        localPreferencesProvider.overrideWithValue(_Preferences()),
      ],
      child: const MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: AppUpdateCard())),
      ),
    );

void main() {
  test('network and verification errors have different localized explanations',
      () {
    final dns = appUpdateErrorMessage(PlatformException(code: 'update_dns'));
    final verification = appUpdateErrorMessage(
      PlatformException(code: 'update_verification'),
    );
    expect(dns, contains('DNS'));
    expect(verification, contains('verified'));
    expect(verification, isNot(contains('connect')));
    expect(tr(dns, french: true), contains('introuvable'));
    expect(tr(verification, french: true), contains('refusée'));
    expect(
      appUpdateErrorMessage(
        PlatformException(code: 'update_http', details: {'httpStatus': 403}),
      ),
      contains('refused'),
    );
  });

  testWidgets('a failed refresh preserves an already downloaded update', (
    tester,
  ) async {
    final bridge = _UpdateBridge();
    await tester.pumpWidget(_card(bridge));
    await tester.pumpAndSettle();
    expect(find.text('Install update'), findsOneWidget);

    bridge.failure = PlatformException(code: 'update_dns');
    await tester.tap(find.text('Check for updates'));
    await tester.pumpAndSettle();
    expect(bridge.forced, true);
    expect(find.text('Install update'), findsOneWidget);
    expect(find.textContaining('DNS'), findsOneWidget);
    expect(find.text('Open official releases'), findsOneWidget);

    bridge.failure = null;
    await tester.tap(find.text('Check for updates'));
    await tester.pumpAndSettle();
    expect(find.textContaining('DNS'), findsNothing);
    expect(find.text('Open official releases'), findsNothing);
  });

  testWidgets(
      'cached release remains visible without automatic retry downloads', (
    tester,
  ) async {
    final bridge = _UpdateBridge();
    bridge.status = {
      ...bridge.status,
      'downloaded': false,
      'stale': true,
      'warningCode': 'update_timeout',
    };
    await tester.pumpWidget(_card(bridge));
    await tester.pumpAndSettle();
    expect(bridge.downloads, 0);
    expect(find.text('Download update'), findsOneWidget);
    expect(find.textContaining('last successful'), findsOneWidget);
  });

  testWidgets(
      'automatic download does not mislabel verification as connectivity', (
    tester,
  ) async {
    final bridge = _UpdateBridge();
    bridge.status = {...bridge.status, 'downloaded': false};
    bridge.downloadFailure = PlatformException(code: 'update_verification');
    await tester.pumpWidget(_card(bridge));
    await tester.pumpAndSettle();
    expect(bridge.downloads, 1);
    expect(
      find.text('The update could not be verified. Installation was refused.'),
      findsOneWidget,
    );
    expect(find.text('Download update'), findsOneWidget);
  });
}
