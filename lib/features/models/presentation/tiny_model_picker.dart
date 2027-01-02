import 'package:cleanvoice_ai/core/i18n.dart';
import 'package:cleanvoice_ai/features/models/application/model_manager_controller.dart';
import 'package:cleanvoice_ai/features/models/domain/model_definition.dart';
import 'package:cleanvoice_ai/features/settings/application/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const languageNames = {
  'fr': 'Français',
  'en': 'English',
  'de': 'Deutsch',
  'es': 'Español',
  'it': 'Italiano',
  'pt': 'Português',
  'ar': 'العربية',
  'zh': '中文',
  'ja': '日本語',
  'ko': '한국어',
  'ru': 'Русский',
  'uk': 'Українська',
  'pl': 'Polski',
  'nl': 'Nederlands',
  'tr': 'Türkçe',
  'hi': 'हिन्दी',
  'vi': 'Tiếng Việt',
  'el': 'Ελληνικά',
  'sv': 'Svenska',
  'fa': 'فارسی',
  'id': 'Bahasa Indonesia',
  'he': 'עברית',
  'cs': 'Čeština',
  'ro': 'Română',
  'th': 'ไทย',
  'ta': 'தமிழ்',
  'bn': 'বাংলা',
};

class TinyModelPicker extends ConsumerStatefulWidget {
  const TinyModelPicker({super.key});

  @override
  ConsumerState<TinyModelPicker> createState() => _TinyModelPickerState();
}

class _TinyModelPickerState extends ConsumerState<TinyModelPicker> {
  String? _downloadChoice;

  @override
  Widget build(BuildContext context) {
    final models = ref.watch(modelManagerProvider);
    final selected = ref.watch(settingsProvider).speechModel;
    final device =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    final options = <({String code, ModelDefinition pack})>[
      for (final pack in ModelCatalog.tinyPacks)
        for (final code in pack.languages) (code: code, pack: pack),
    ]..sort((a, b) {
        if (a.code == device && b.code != device) return -1;
        if (b.code == device && a.code != device) return 1;
        final order = (languageNames[a.code] ?? a.code)
            .compareTo(languageNames[b.code] ?? b.code);
        return order != 0 ? order : a.pack.fileName.compareTo(b.pack.fileName);
      });
    String key(({String code, ModelDefinition pack}) o) =>
        'tinyasr:${o.pack.fileName}:${o.code}';
    if (options.isEmpty) return const SizedBox.shrink();
    final current = options.firstWhere(
      (o) => key(o) == _downloadChoice,
      orElse: () => options.firstWhere(
        (o) => selected.contains(o.pack.fileName),
        orElse: () => options.first,
      ),
    );
    final busy = models.downloads.isNotEmpty || models.actionInProgress;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const MurmurText(
              'TinyASR · Recommended',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const MurmurText(
              'Choose a language pack to download before recording.',
            ),
            DropdownButton<String>(
              key: const Key('tiny-language-download'),
              isExpanded: true,
              value: key(current),
              items: [
                for (final option in options)
                  DropdownMenuItem(
                    value: key(option),
                    child: MurmurText(
                      '${languageNames[option.code] ?? option.code.toUpperCase()}${option.code == device ? ' ★' : ''} · ${option.pack.fileName.replaceAll('.tzf.gz', '')}',
                    ),
                  ),
              ],
              onChanged: busy
                  ? null
                  : (value) => setState(() => _downloadChoice = value),
            ),
            const MurmurText(
              '★ Device language. TinyLID detects only languages in the active pack.',
            ),
            if (busy) const LinearProgressIndicator(),
            if (models.isSpeechModelReady(key(current)))
              FilledButton(
                onPressed: busy
                    ? null
                    : () => ref
                        .read(settingsProvider.notifier)
                        .setSpeechModel(current.pack.tinyAsrPreference),
                child: const MurmurText('Use this pack with auto-detect'),
              )
            else
              FilledButton.icon(
                key: const Key('tiny-download-pack'),
                icon: const Icon(Icons.download),
                label: MurmurText(
                  'Download · ${(current.pack.expectedBytes / 1000000).round()} MB + Silero VAD / TinyLID',
                ),
                onPressed: busy
                    ? null
                    : () async {
                        await ref
                            .read(modelManagerProvider.notifier)
                            .downloadTiny(current.pack);
                        if (!mounted) return;
                        if (ref.read(modelManagerProvider).isSpeechModelReady(
                              current.pack.tinyAsrPreference,
                            )) {
                          await ref
                              .read(settingsProvider.notifier)
                              .setSpeechModel(current.pack.tinyAsrPreference);
                        }
                      },
              ),
            const SizedBox(height: 12),
            const MurmurText('TinyASR companions'),
            for (final companion in [
              ModelCatalog.tinyAsrVad,
              ModelCatalog.tinyLid,
            ])
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(companion.fileName),
                subtitle: MurmurText(
                  companion == ModelCatalog.tinyLid
                      ? 'TinyLID identifies the spoken language in the selected pack.'
                      : 'Silero VAD detects speech and filters silence before language detection.',
                ),
                trailing: Icon(
                  models.requiredModels[companion.id]?.isReady == true
                      ? Icons.check_circle
                      : Icons.download_outlined,
                ),
              ),
            const MurmurText('Shared by all TinyASR packs. Download once.'),
            if (!models.tinyDependenciesReady)
              TextButton(
                onPressed: busy
                    ? null
                    : () => ref
                        .read(modelManagerProvider.notifier)
                        .downloadTinyDependencies(),
                child: const MurmurText('Download missing companions'),
              ),
            if (models.installedTinyPacks.isNotEmpty) ...[
              const SizedBox(height: 12),
              const MurmurText('Downloaded language packs'),
              for (final pack in models.installedTinyPacks)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    pack.languages
                        .map(
                          (code) => languageNames[code] ?? code.toUpperCase(),
                        )
                        .join(' / '),
                  ),
                  subtitle: Text(pack.fileName),
                  leading: Icon(
                    selected.contains(pack.fileName)
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                  ),
                  onTap: busy || !models.tinyDependenciesReady
                      ? null
                      : () => ref
                          .read(settingsProvider.notifier)
                          .setSpeechModel(pack.tinyAsrPreference),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: tr('Delete'),
                    onPressed: busy
                        ? null
                        : () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const MurmurText(
                                  'Delete this language pack?',
                                ),
                                content: Text(pack.fileName),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, false),
                                    child: const MurmurText('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, true),
                                    child: const MurmurText('Delete'),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed == true && mounted) {
                              final installed = ref
                                  .read(modelManagerProvider)
                                  .requiredModels[pack.id];
                              if (installed != null) {
                                await ref
                                    .read(modelManagerProvider.notifier)
                                    .delete(installed);
                              }
                            }
                          },
                  ),
                ),
            ],
            TextButton.icon(
              icon: const Icon(Icons.refresh),
              label: const MurmurText('Refresh from Hugging Face'),
              onPressed: busy
                  ? null
                  : () =>
                      ref.read(modelManagerProvider.notifier).queryCatalog(),
            ),
            if (models.error != null) MurmurText(models.error!),
          ],
        ),
      ),
    );
  }
}
