import 'package:cleanvoice_ai/core/native/cleanvoice_bridge.dart';
import 'package:cleanvoice_ai/core/storage/local_preferences.dart';
import 'package:cleanvoice_ai/features/models/application/model_manager_controller.dart';
import 'package:cleanvoice_ai/features/models/data/model_repository.dart';
import 'package:cleanvoice_ai/features/models/domain/model_definition.dart';
import 'package:cleanvoice_ai/features/models/presentation/tiny_model_picker.dart';
import 'package:cleanvoice_ai/features/settings/application/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final _english = ModelDefinition(
  id: 'tinyasr-en-es-it-pt',
  name: 'English pack',
  subtitle: '',
  kind: ModelKind.tinyasr,
  fileName: 'en-es-it-pt.tzf.gz',
  downloadUri: Uri.parse('https://example.test/en-es-it-pt.tzf.gz'),
  expectedBytes: 123,
  sha256: 'a' * 64,
  ramRecommendation: '',
);

class _Preferences implements LocalPreferences {
  final values = <String, Object>{
    PreferenceKeys.speechModel: 'Fast',
    PreferenceKeys.preferredLanguage: 'English',
  };
  @override
  T get<T>(String key, T fallback) => values[key] as T? ?? fallback;
  @override
  Future<void> set<T>(String key, T value) async =>
      values[key] = value as Object;
}

class _Bridge extends CleanVoiceBridge {
  @override
  Future<void> updateConfiguration({
    bool? autoInsert,
    bool? haptics,
    bool? bubbleEnabled,
    String? language,
    String? backend,
    String? speechModel,
  }) async {}
}

class _Repository extends ModelRepository {
  _Repository() : super(const CleanVoiceBridge());
  final requested = <String>[];
  final installed = <String>{};
  bool fail = false;
  @override
  Stream<ModelDownloadProgress> download(ModelDefinition model) async* {
    requested.add(model.id);
    if (fail) throw StateError('Offline');
    installed.add(model.id);
    yield ModelDownloadProgress(
      modelId: model.id,
      receivedBytes: model.expectedBytes,
      totalBytes: model.expectedBytes,
    );
  }

  @override
  Future<InstalledModel> status(ModelDefinition model) async => InstalledModel(
        id: model.id,
        name: model.name,
        path: '/models/${model.fileName}',
        kind: model.kind,
        bytes: model.expectedBytes,
        state: installed.contains(model.id)
            ? ModelInstallState.installed
            : ModelInstallState.missing,
      );
  @override
  Future<List<InstalledModel>> scanCustomModels() async => [];
}

void main() {
  late List<ModelDefinition> previous;
  setUp(() {
    previous = ModelCatalog.tinyPacks;
    ModelCatalog.tinyPacks = [ModelCatalog.tinyAsrFrench, _english];
  });
  tearDown(() => ModelCatalog.tinyPacks = previous);

  Future<void> showPicker(
    WidgetTester tester,
    _Repository repository,
    SettingsController settings,
    ModelManagerController models,
  ) async {
    await models.refresh();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith((ref) => settings),
          modelManagerProvider.overrideWith((ref) => models),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: TinyModelPicker()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a download choice never activates an uninstalled pack',
      (tester) async {
    final repository = _Repository();
    final models = ModelManagerController(repository);
    final settings = SettingsController(_Preferences(), _Bridge());
    await showPicker(tester, repository, settings, models);
    final dropdown = tester.widget<DropdownButton<String>>(
      find.byKey(const Key('tiny-language-download')),
    );
    dropdown.onChanged!('tinyasr:en-es-it-pt.tzf.gz:en');
    await tester.pumpAndSettle();
    expect(settings.state.speechModel, 'Fast');
    expect(repository.requested, isEmpty);
    await tester.ensureVisible(find.byKey(const Key('tiny-download-pack')));
    await tester.tap(find.byKey(const Key('tiny-download-pack')));
    await tester.pumpAndSettle();
    expect(
      repository.requested,
      [_english.id, ModelCatalog.tinyAsrVad.id, ModelCatalog.tinyLid.id],
    );
    expect(settings.state.speechModel, _english.tinyAsrPreference);
    expect(settings.state.language, 'Auto-detect');
  });

  testWidgets('failed download preserves the previous model and language',
      (tester) async {
    final repository = _Repository()..fail = true;
    final models = ModelManagerController(repository);
    final settings = SettingsController(_Preferences(), _Bridge());
    await showPicker(tester, repository, settings, models);
    await tester.ensureVisible(find.byKey(const Key('tiny-download-pack')));
    await tester.tap(find.byKey(const Key('tiny-download-pack')));
    await tester.pumpAndSettle();
    expect(settings.state.speechModel, 'Fast');
    expect(settings.state.language, 'English');
    expect(repository.requested, hasLength(1));
  });
}
