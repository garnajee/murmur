import 'package:cleanvoice_ai/core/i18n.dart';
import 'package:cleanvoice_ai/core/theme/app_colors.dart';
import 'package:cleanvoice_ai/features/models/application/model_manager_controller.dart';
import 'package:cleanvoice_ai/features/models/domain/model_definition.dart';
import 'package:cleanvoice_ai/features/models/presentation/tiny_model_picker.dart';
import 'package:cleanvoice_ai/shared/presentation/widgets/content_scaffold.dart';
import 'package:cleanvoice_ai/shared/presentation/widgets/screen_header.dart';
import 'package:cleanvoice_ai/shared/presentation/widgets/section_title.dart';
import 'package:cleanvoice_ai/shared/presentation/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ModelManagerScreen extends ConsumerWidget {
  const ModelManagerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(modelManagerProvider);
    final controller = ref.read(modelManagerProvider.notifier);

    ref.listen<ModelManagerState>(modelManagerProvider, (previous, next) {
      if (next.message != null && next.message != previous?.message) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: MurmurText(next.message!)));
      }
      if (next.error != null && next.error != previous?.error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: MurmurText(next.error!),
          ),
        );
      }
    });

    return ContentScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScreenHeader(
            title: 'Models',
            subtitle: 'Private, local, and under your control',
            trailing: IconButton(
              tooltip: 'Refresh models',
              onPressed: state.loading ? null : controller.refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ),
          const SizedBox(height: 25),
          const TinyModelPicker(),
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.18),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.storage_rounded,
                  color: AppColors.primaryLight,
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MurmurText(
                        'Stored in private app storage',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 3),
                      MurmurText(
                        'Files are available only to Murmur and are never uploaded.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const SectionTitle(
            title: 'Local models',
            caption: 'TinyASR first, then Whisper. Gemma is optional.',
          ),
          const SizedBox(height: 12),
          if (state.loading && state.requiredModels.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(36),
                child: CircularProgressIndicator(),
              ),
            )
          else
            for (final definition in ModelCatalog.builtInModels
                .where((m) => m.kind != ModelKind.tinyasr)) ...[
              _ModelCard(
                definition: definition,
                installed: state.requiredModels[definition.id],
                progress: state.downloads[definition.id],
                disabled: state.actionInProgress,
                onDownload: () => controller.download(definition),
                onVerify: () => controller.verify(definition),
                onDelete: () async {
                  final model = state.requiredModels[definition.id];
                  if (model != null &&
                      await _confirmDelete(context, model.name)) {
                    await controller.delete(model);
                  }
                },
              ),
              const SizedBox(height: 12),
            ],
          const SizedBox(height: 28),
          SectionTitle(
            title: 'Custom models',
            caption:
                'Import official TinyASR packs or files compatible with an installed runtime.',
            action: TextButton.icon(
              onPressed: state.actionInProgress ? null : controller.importModel,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const MurmurText('Import'),
            ),
          ),
          const SizedBox(height: 12),
          if (state.customModels.isEmpty)
            _EmptyCustomModels(onImport: controller.importModel)
          else
            for (final model in state.customModels) ...[
              _CustomModelCard(
                model: model,
                onDelete: () async {
                  if (await _confirmDelete(context, model.name)) {
                    await controller.delete(model);
                  }
                },
              ),
              const SizedBox(height: 10),
            ],
          const SizedBox(height: 18),
          MurmurText(
            'Compatibility is checked by format and file integrity. A custom model must still match the selected runtime and architecture.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _ModelCard extends StatelessWidget {
  const _ModelCard({
    required this.definition,
    required this.installed,
    required this.progress,
    required this.disabled,
    required this.onDownload,
    required this.onVerify,
    required this.onDelete,
  });

  final ModelDefinition definition;
  final InstalledModel? installed;
  final ModelDownloadProgress? progress;
  final bool disabled;
  final VoidCallback onDownload;
  final VoidCallback onVerify;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ready = installed?.isReady ?? false;
    final invalid = installed?.state == ModelInstallState.invalid;
    final color = definition.kind == ModelKind.whisper
        ? AppColors.primaryLight
        : AppColors.success;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    definition.kind == ModelKind.whisper
                        ? Icons.hearing_rounded
                        : Icons.auto_awesome_rounded,
                    color: color,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MurmurText(
                        definition.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      MurmurText(
                        definition.subtitle,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (ready)
                  const StatusBadge(
                    label: 'Verified',
                    color: AppColors.success,
                    icon: Icons.verified_rounded,
                  )
                else if (invalid)
                  const StatusBadge(
                    label: 'Unverified',
                    color: AppColors.warning,
                  )
                else
                  const StatusBadge(
                    label: 'Not installed',
                    color: AppColors.textMuted,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _Meta(
                  icon: Icons.storage_rounded,
                  label: _formatBytes(definition.expectedBytes),
                ),
                const SizedBox(width: 16),
                _Meta(
                  icon: Icons.memory_outlined,
                  label: definition.ramRecommendation,
                ),
              ],
            ),
            if (progress != null) ...[
              const SizedBox(height: 17),
              Row(
                children: [
                  Expanded(
                    child: LinearProgressIndicator(
                      value: progress!.fraction,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(99),
                      backgroundColor: AppColors.surfaceHighest,
                    ),
                  ),
                  const SizedBox(width: 12),
                  MurmurText(
                    '${(progress!.fraction * 100).toStringAsFixed(0)}%',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 5),
              MurmurText(
                '${_formatBytes(progress!.receivedBytes)} of ${_formatBytes(progress!.totalBytes)}',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: AppColors.textMuted),
              ),
            ] else ...[
              const SizedBox(height: 17),
              Row(
                children: [
                  if (!ready && !invalid)
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: disabled ? null : onDownload,
                        icon: const Icon(Icons.download_rounded, size: 19),
                        label: const MurmurText('Download & verify'),
                      ),
                    )
                  else if (invalid)
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: disabled ? null : onVerify,
                        icon: const Icon(Icons.verified_outlined, size: 19),
                        label: const MurmurText('Verify file'),
                      ),
                    )
                  else
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: disabled ? null : onVerify,
                        icon: const Icon(Icons.shield_outlined, size: 19),
                        label: const MurmurText('Verify again'),
                      ),
                    ),
                  if (installed != null && installed!.bytes > 0) ...[
                    const SizedBox(width: 10),
                    IconButton.outlined(
                      tooltip: 'Delete model',
                      onPressed: disabled ? null : onDelete,
                      color: AppColors.error,
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ],
                ],
              ),
            ],
            const SizedBox(height: 12),
            MurmurText(
              'SHA-256  ${definition.sha256.substring(0, 12)}…${definition.sha256.substring(56)}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                    fontFamily: 'monospace',
                    fontSize: 11,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.textMuted),
          const SizedBox(width: 5),
          Flexible(
            child:
                MurmurText(label, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}

class _CustomModelCard extends StatelessWidget {
  const _CustomModelCard({required this.model, required this.onDelete});

  final InstalledModel model;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.view_in_ar_outlined,
            color: AppColors.primaryLight,
          ),
        ),
        title: MurmurText(
          model.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: MurmurText('${_formatBytes(model.bytes)} · SHA-256 saved'),
        trailing: IconButton(
          tooltip: 'Delete model',
          onPressed: onDelete,
          icon: const Icon(
            Icons.delete_outline_rounded,
            color: AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _EmptyCustomModels extends StatelessWidget {
  const _EmptyCustomModels({required this.onImport});

  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.add_to_drive_outlined,
            size: 31,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 10),
          MurmurText(
            'No custom models',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          MurmurText(
            'Bring a compatible local model file.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onImport,
            icon: const Icon(Icons.file_open_outlined, size: 18),
            label: const MurmurText('Choose file'),
          ),
        ],
      ),
    );
  }
}

Future<bool> _confirmDelete(BuildContext context, String name) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const MurmurText('Delete model?'),
          content: MurmurText(
            '$name will be removed from this device. You can download or import it again later.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const MurmurText('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () => Navigator.pop(context, true),
              child: const MurmurText('Delete'),
            ),
          ],
        ),
      ) ??
      false;
}

String _formatBytes(int bytes) {
  if (bytes >= 1000000000) {
    return '${(bytes / 1000000000).toStringAsFixed(2)} GB';
  }
  if (bytes >= 1000000) return '${(bytes / 1000000).toStringAsFixed(1)} MB';
  if (bytes >= 1000) return '${(bytes / 1000).toStringAsFixed(1)} KB';
  return '$bytes B';
}
