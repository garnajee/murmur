import 'package:cleanvoice_ai/app.dart';
import 'package:cleanvoice_ai/core/storage/local_preferences.dart';
import 'package:cleanvoice_ai/features/models/data/model_repository.dart';
import 'package:cleanvoice_ai/features/models/domain/model_definition.dart';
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
  try {
    await container.read(modelRepositoryProvider).loadCatalog();
  } catch (_) {/* Bundled French fallback. */}
  if (!preferences.get<bool>(PreferenceKeys.onboardingComplete, false)) {
    final device =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    final packs = ModelCatalog.tinyPacks;
    final pack = packs.firstWhere(
      (m) => m.languages.contains(device),
      orElse: () => packs.firstWhere(
        (m) => m.languages.contains('en'),
        orElse: () => packs.first,
      ),
    );
    final language =
        pack.languages.contains(device) ? device : pack.languages.first;
    await container
        .read(settingsProvider.notifier)
        .setSpeechModel('tinyasr:${pack.fileName}:$language');
    await container.read(settingsProvider.notifier).setLanguage('Auto-detect');
  }
  await container.read(settingsProvider.notifier).synchronizeNative();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const CleanVoiceApp(),
    ),
  );
}
