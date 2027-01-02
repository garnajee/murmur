import 'package:cleanvoice_ai/core/i18n.dart';
import 'package:cleanvoice_ai/features/models/application/model_manager_controller.dart';
import 'package:cleanvoice_ai/features/models/domain/model_definition.dart';
import 'package:cleanvoice_ai/features/settings/application/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SpeechModelSelector extends ConsumerWidget {
  const SpeechModelSelector({this.enabled = true, super.key});

  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final choice =
        ref.watch(settingsProvider.select((value) => value.speechModel));
    final models = ref.watch(modelManagerProvider);
    final fast = choice == 'Fast' || (choice == 'Auto' && models.fastReady);
    final tiny = choice == 'TinyASR' || choice.startsWith('tinyasr:');
    final ready = models.isSpeechModelReady(choice);
    final chosenPack = ModelCatalog.tinyPacks
        .where(
          (pack) => choice.contains(pack.fileName),
        )
        .firstOrNull;
    final download = tiny
        ? ModelCatalog.tinyPacks.firstWhere(
            (m) => choice.contains(m.fileName),
            orElse: () => ModelCatalog.tinyAsrFrench,
          )
        : choice == 'Accurate'
            ? ModelCatalog.whisperLargeV3Turbo
            : ModelCatalog.whisperSmall;
    final needsDownload = choice == 'Auto'
        ? !ready
        : tiny
            ? !models.isSpeechModelReady(choice)
            : choice == 'Accurate'
                ? !models.accurateReady
                : !models.fastReady;
    final progress = models.downloads[download.id];
    final choosePack =
        (choice == 'Auto' && !ready) || (tiny && chosenPack == null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InputDecorator(
          decoration: InputDecoration(labelText: tr('Speech model')),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: choice,
              isExpanded: true,
              items: [
                if (choice.startsWith('tinyasr:') &&
                    !models.installedTinyPacks
                        .any((pack) => pack.tinyAsrPreference == choice))
                  DropdownMenuItem(
                    value: choice,
                    child: MurmurText(
                      'TinyASR · ${chosenPack?.languages.join(' / ') ?? choice.split(':')[1]} · Auto',
                    ),
                  ),
                for (final pack in models.installedTinyPacks)
                  DropdownMenuItem(
                    value: pack.tinyAsrPreference,
                    child: Text(
                      'TinyASR · ${pack.languages.map((code) => code.toUpperCase()).join(' / ')} · Auto',
                    ),
                  ),
                if (choice == 'TinyASR')
                  const DropdownMenuItem(
                    value: 'TinyASR',
                    child: MurmurText('TinyASR · Français / Deutsch'),
                  ),
                DropdownMenuItem(
                  value: 'Auto',
                  child: MurmurText('Auto · prefer fast'),
                ),
                DropdownMenuItem(
                  value: 'Fast',
                  child: MurmurText('Fast · Whisper Small'),
                ),
                DropdownMenuItem(
                  value: 'Accurate',
                  child: MurmurText('Accurate · Whisper Turbo'),
                ),
              ],
              onChanged: enabled
                  ? (value) {
                      if (value != null) {
                        ref
                            .read(settingsProvider.notifier)
                            .setSpeechModel(value);
                      }
                    }
                  : null,
            ),
          ),
        ),
        const SizedBox(height: 8),
        MurmurText(
          models.loading
              ? 'Checking local models…'
              : ready
                  ? choice == 'Auto'
                      ? 'Auto prefers an installed TinyASR pack, then Whisper.'
                      : tiny
                          ? 'TinyASR local · Auto-detect. Choose more languages in Models.'
                          : fast
                              ? 'Uses Small locally. Faster, but less accurate for difficult speech.'
                              : 'Uses Turbo locally. More accurate, but slower.'
                  : 'Download or verify the selected speech model before recording.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (needsDownload) ...[
          const SizedBox(height: 8),
          if (progress != null)
            LinearProgressIndicator(value: progress.fraction)
          else
            TextButton.icon(
              onPressed: !enabled || models.loading
                  ? null
                  : () async {
                      if (choosePack) {
                        context.go('/models');
                        return;
                      }
                      final controller =
                          ref.read(modelManagerProvider.notifier);
                      if (tiny) {
                        await controller.downloadTiny(download);
                      } else {
                        await controller.download(download);
                      }
                    },
              icon: const Icon(Icons.download_rounded),
              label: MurmurText(
                choosePack
                    ? 'Choose a language pack in Models'
                    : tiny
                        ? 'Download TinyASR + VAD / Auto-detect'
                        : choice == 'Accurate'
                            ? 'Download Turbo (1.62 GB)'
                            : 'Download fast model (488 MB)',
              ),
            ),
        ],
        if (models.error != null)
          MurmurText(
            models.error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    );
  }
}
