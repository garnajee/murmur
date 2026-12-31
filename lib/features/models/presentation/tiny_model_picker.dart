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

class TinyModelPicker extends ConsumerWidget {
  const TinyModelPicker({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
        return (languageNames[a.code] ?? a.code)
            .compareTo(languageNames[b.code] ?? b.code);
      });
    String key(({String code, ModelDefinition pack}) o) =>
        'tinyasr:${o.pack.fileName}:${o.code}';
    if (options.isEmpty) return const SizedBox.shrink();
    final current = options.firstWhere(
      (o) => key(o) == selected,
      orElse: () => options.first,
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
              'Fast, compact and local. Choose your language.',
            ),
            DropdownButton<String>(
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
                  : (value) async {
                      if (value != null) {
                        await ref
                            .read(settingsProvider.notifier)
                            .setSpeechModel(value);
                        await ref
                            .read(settingsProvider.notifier)
                            .setLanguage('Auto-detect');
                      }
                    },
            ),
            const MurmurText(
              '★ Device language · Auto-detect works within the downloaded pack.',
            ),
            if (busy) const LinearProgressIndicator(),
            if (models.isSpeechModelReady(key(current)))
              FilledButton(
                onPressed: busy
                    ? null
                    : () => ref
                        .read(settingsProvider.notifier)
                        .setSpeechModel(key(current)),
                child: const MurmurText('Use this model'),
              )
            else
              FilledButton.icon(
                icon: const Icon(Icons.download),
                label: MurmurText(
                  'Download · ${(current.pack.expectedBytes / 1000000).round()} MB + VAD / Auto-detect',
                ),
                onPressed: busy
                    ? null
                    : () async {
                        await ref
                            .read(settingsProvider.notifier)
                            .setSpeechModel(key(current));
                        await ref
                            .read(settingsProvider.notifier)
                            .setLanguage('Auto-detect');
                        await ref
                            .read(modelManagerProvider.notifier)
                            .downloadTiny(current.pack);
                      },
              ),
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
