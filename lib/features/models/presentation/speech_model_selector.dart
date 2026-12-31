import 'package:cleanvoice_ai/features/models/application/model_manager_controller.dart';
import 'package:cleanvoice_ai/features/models/domain/model_definition.dart';
import 'package:cleanvoice_ai/features/settings/application/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SpeechModelSelector extends ConsumerWidget {
  const SpeechModelSelector({this.enabled = true, super.key});

  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final choice =
        ref.watch(settingsProvider.select((value) => value.speechModel));
    final models = ref.watch(modelManagerProvider);
    final fast = choice == 'Fast' || (choice == 'Auto' && models.fastReady);
    final tiny = choice == 'TinyASR';
    final ready = tiny
        ? models.tinyReady
        : fast
            ? models.fastReady
            : models.accurateReady;
    final download = tiny
        ? ModelCatalog.tinyAsrFrench
        : choice == 'Accurate'
            ? ModelCatalog.whisperLargeV3Turbo
            : ModelCatalog.whisperSmall;
    final needsDownload = tiny
        ? !models.tinyReady
        : choice == 'Accurate'
            ? !models.accurateReady
            : !models.fastReady;
    final progress = models.downloads[download.id];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InputDecorator(
          decoration: const InputDecoration(labelText: 'Speech model'),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: choice,
              isExpanded: true,
              items: const [
                DropdownMenuItem(
                  value: 'TinyASR',
                  child: Text('TinyASR · Français / Deutsch'),
                ),
                DropdownMenuItem(
                  value: 'Auto',
                  child: Text('Auto · prefer fast'),
                ),
                DropdownMenuItem(
                  value: 'Fast',
                  child: Text('Fast · Whisper Small'),
                ),
                DropdownMenuItem(
                  value: 'Accurate',
                  child: Text('Accurate · Whisper Turbo'),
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
        Text(
          models.loading
              ? 'Checking local models…'
              : ready
                  ? tiny
                      ? 'TinyASR local. Sélectionnez French ou German dans les réglages.'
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
                      final controller =
                          ref.read(modelManagerProvider.notifier);
                      await controller.download(download);
                      if (tiny) {
                        await controller.download(ModelCatalog.tinyAsrVad);
                      }
                    },
              icon: const Icon(Icons.download_rounded),
              label: Text(
                tiny
                    ? 'Télécharger TinyASR + VAD (34 Mo)'
                    : choice == 'Accurate'
                        ? 'Download Turbo (1.62 GB)'
                        : 'Download fast model (488 MB)',
              ),
            ),
        ],
        if (models.error != null)
          Text(
            models.error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    );
  }
}
