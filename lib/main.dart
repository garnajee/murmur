import 'package:cleanvoice_ai/app.dart';
import 'package:cleanvoice_ai/core/storage/local_preferences.dart';
import 'package:cleanvoice_ai/features/settings/application/settings_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['Inter'], license);
  });
  final preferences = await LocalPreferences.open();
  final container = ProviderContainer(
    overrides: [localPreferencesProvider.overrideWithValue(preferences)],
  );
  await container.read(settingsProvider.notifier).synchronizeNative();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const CleanVoiceApp(),
    ),
  );
}
