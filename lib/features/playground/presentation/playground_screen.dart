import 'package:cleanvoice_ai/core/i18n.dart';
import 'package:cleanvoice_ai/core/theme/app_colors.dart';
import 'package:cleanvoice_ai/features/models/presentation/speech_model_selector.dart';
import 'package:cleanvoice_ai/features/playground/application/playground_controller.dart';
import 'package:cleanvoice_ai/features/playground/presentation/widgets/voice_orb.dart';
import 'package:cleanvoice_ai/features/settings/application/settings_controller.dart';
import 'package:cleanvoice_ai/shared/presentation/widgets/content_scaffold.dart';
import 'package:cleanvoice_ai/shared/presentation/widgets/screen_header.dart';
import 'package:cleanvoice_ai/shared/presentation/widgets/section_title.dart';
import 'package:cleanvoice_ai/shared/presentation/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PlaygroundScreen extends ConsumerWidget {
  const PlaygroundScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playgroundProvider);
    final controller = ref.read(playgroundProvider.notifier);
    final cleanerBackend = ref.watch(
      settingsProvider.select((settings) => settings.backend),
    );
    final listening = state.phase == RecordingPhase.listening;
    final processing = state.phase == RecordingPhase.processing;

    return ContentScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ScreenHeader(
            title: 'Playground',
            subtitle: 'Hear exactly what Murmur changes',
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 22),
              child: Column(
                children: [
                  VoiceOrb(
                    phase: state.phase,
                    amplitude: state.amplitude,
                    onTap: processing ? null : controller.toggleRecording,
                  ),
                  const SizedBox(height: 2),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: MurmurText(
                      _phaseTitle(state),
                      key: ValueKey(state.phase),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(height: 5),
                  MurmurText(
                    listening
                        ? _formatDuration(state.elapsed)
                        : processing
                            ? cleanerBackend == 'Auto'
                                ? 'Whisper → instant strict cleaner'
                                : 'Whisper → Gemma → safety check'
                            : state.processingTime == null
                                ? 'Tap to record a short sample'
                                : 'Processed locally in '
                                    '${_formatProcessingTime(state.processingTime!)}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 18),
                  DropdownButton<String>(
                    value: ref.watch(settingsProvider).language,
                    items: const [
                      'Auto-detect',
                      'French',
                      'English',
                      'Spanish',
                      'German',
                      'Italian',
                    ]
                        .map(
                          (language) => DropdownMenuItem(
                            value: language,
                            child: MurmurText(language),
                          ),
                        )
                        .toList(),
                    onChanged: listening || processing
                        ? null
                        : (value) {
                            if (value != null) {
                              ref
                                  .read(settingsProvider.notifier)
                                  .setLanguage(value);
                            }
                          },
                  ),
                  if (listening)
                    FilledButton.icon(
                      onPressed: controller.stop,
                      icon: const Icon(Icons.stop_rounded),
                      label: const MurmurText('Stop recording'),
                    ),
                  const SizedBox(height: 12),
                  SpeechModelSelector(enabled: !listening && !processing),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: listening || processing
                            ? null
                            : controller.runExample,
                        icon: const Icon(Icons.science_outlined, size: 18),
                        label: const MurmurText('Try example'),
                      ),
                      if (state.phase == RecordingPhase.complete ||
                          state.phase == RecordingPhase.error) ...[
                        const SizedBox(width: 10),
                        IconButton.outlined(
                          tooltip: 'Reset',
                          onPressed: controller.reset,
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (state.error != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.24),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: AppColors.error,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MurmurText(
                      state.error!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 28),
          const SectionTitle(
            title: 'Transcript comparison',
            caption: 'Only allowed hesitation sounds may disappear',
          ),
          const SizedBox(height: 12),
          _TranscriptPanel(
            label: 'RAW',
            accent: AppColors.primaryLight,
            text: state.rawTranscript,
            placeholder: 'Your unedited Whisper transcript appears here.',
          ),
          const SizedBox(height: 12),
          _TranscriptPanel(
            label: 'CLEAN',
            accent: AppColors.success,
            text: state.cleanedTranscript,
            placeholder: 'The strictly cleaned transcript appears here.',
            trailing: state.cleanedTranscript.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Copy cleaned transcript',
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: state.cleanedTranscript),
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: MurmurText('Cleaned transcript copied'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                  ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                size: 16,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: MurmurText(
                  'A deterministic guard rejects any model output that changes non-filler wording.',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.textMuted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TranscriptPanel extends StatelessWidget {
  const _TranscriptPanel({
    required this.label,
    required this.accent,
    required this.text,
    required this.placeholder,
    this.trailing,
  });

  final String label;
  final Color accent;
  final String text;
  final String placeholder;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusBadge(label: label, color: accent),
                const Spacer(),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: MurmurText(
                text.isEmpty ? placeholder : text,
                translate: text.isEmpty,
                key: ValueKey(text),
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: text.isEmpty
                          ? AppColors.textMuted
                          : AppColors.textPrimary,
                      fontStyle:
                          text.isEmpty ? FontStyle.italic : FontStyle.normal,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _phaseTitle(PlaygroundState state) {
  return switch (state.phase) {
    RecordingPhase.idle => 'Ready when you are',
    RecordingPhase.listening => 'Listening…',
    RecordingPhase.processing => 'Processing locally…',
    RecordingPhase.complete => 'Done',
    RecordingPhase.error => 'Something went wrong',
  };
}

String _formatDuration(Duration duration) {
  final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

String _formatProcessingTime(Duration duration) {
  if (duration.inMilliseconds < 1000) {
    return '${duration.inMilliseconds} ms';
  }
  return '${(duration.inMilliseconds / 1000).toStringAsFixed(1)} s';
}
