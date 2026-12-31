import 'package:cleanvoice_ai/core/database/app_database.dart';
import 'package:cleanvoice_ai/core/i18n.dart';
import 'package:cleanvoice_ai/core/theme/app_colors.dart';
import 'package:cleanvoice_ai/features/home/presentation/local_status_cards.dart';
import 'package:cleanvoice_ai/features/models/application/model_manager_controller.dart';
import 'package:cleanvoice_ai/features/permissions/application/setup_controller.dart';
import 'package:cleanvoice_ai/features/playground/application/playground_controller.dart';
import 'package:cleanvoice_ai/features/playground/presentation/widgets/voice_orb.dart';
import 'package:cleanvoice_ai/features/settings/application/settings_controller.dart';
import 'package:cleanvoice_ai/shared/presentation/widgets/content_scaffold.dart';
import 'package:cleanvoice_ai/shared/presentation/widgets/screen_header.dart';
import 'package:cleanvoice_ai/shared/presentation/widgets/section_title.dart';
import 'package:cleanvoice_ai/shared/presentation/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(setupProvider.notifier).refresh();
      ref.read(modelManagerProvider.notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final setup = ref.watch(setupProvider);
    final models = ref.watch(modelManagerProvider);
    final recent = ref.watch(recentTranscriptionsProvider);
    final speechReady =
        models.isSpeechModelReady(ref.watch(settingsProvider).speechModel);
    final ready = setup.permissionsReady && speechReady;

    return ContentScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScreenHeader(
            title: 'Murmur',
            subtitle: 'Private voice typing, on device',
            trailing: StatusBadge(
              label: ready ? 'Ready' : 'Setup needed',
              color: ready ? AppColors.success : AppColors.warning,
              icon: ready ? Icons.check_rounded : Icons.priority_high_rounded,
            ),
          ),
          const SizedBox(height: 28),
          _VoiceHero(ready: ready),
          const SizedBox(height: 16),
          const LocalStatsCard(),
          const AppUpdateCard(),
          const SizedBox(height: 28),
          const SectionTitle(
            title: 'System check',
            caption: 'Everything Murmur needs to work globally',
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                _CheckRow(
                  icon: Icons.accessibility_new_rounded,
                  label: 'Text field access',
                  value:
                      setup.accessibilityEnabled ? 'Enabled' : 'Action needed',
                  ready: setup.accessibilityEnabled,
                  onTap: setup.accessibilityEnabled
                      ? null
                      : ref.read(setupProvider.notifier).requestAccessibility,
                ),
                const Divider(),
                _CheckRow(
                  icon: Icons.bubble_chart_outlined,
                  label: 'Floating bubble',
                  value: setup.overlayGranted ? 'Enabled' : 'Action needed',
                  ready: setup.overlayGranted,
                  onTap: setup.overlayGranted
                      ? null
                      : ref.read(setupProvider.notifier).requestOverlay,
                ),
                const Divider(),
                _CheckRow(
                  icon: Icons.memory_rounded,
                  label: 'Offline models',
                  value: speechReady ? 'Speech model ready' : 'Download needed',
                  ready: speechReady,
                  onTap: speechReady ? null : () => context.go('/models'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          SectionTitle(
            title: 'Recent tests',
            caption: 'Stored only on this device',
            action: TextButton(
              onPressed: () => context.go('/playground'),
              child: const MurmurText('Open playground'),
            ),
          ),
          const SizedBox(height: 12),
          recent.when(
            data: (items) => items.isEmpty
                ? const _EmptyHistory()
                : Card(
                    child: Column(
                      children: [
                        for (var index = 0;
                            index < items.take(3).length;
                            index++) ...[
                          _HistoryRow(item: items[index]),
                          if (index < items.take(3).length - 1) const Divider(),
                        ],
                      ],
                    ),
                  ),
            loading: () => const SizedBox(
              height: 78,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, __) => const _EmptyHistory(),
          ),
          const SizedBox(height: 28),
          const SectionTitle(title: 'How it works'),
          const SizedBox(height: 12),
          const _PipelineCard(),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.shield_outlined,
                      color: AppColors.success,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MurmurText(
                          'Private by architecture',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 5),
                        MurmurText(
                          'Audio and transcripts stay on this device. There are no cloud APIs, accounts, or analytics.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          const Icon(Icons.history_rounded, color: AppColors.textMuted),
          const SizedBox(width: 12),
          MurmurText(
            'Your playground tests will appear here.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.item});

  final Transcription item;

  @override
  Widget build(BuildContext context) {
    final removed = item.rawText != item.cleanedText;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: (removed ? AppColors.success : AppColors.primary)
                  .withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              removed ? Icons.auto_fix_high_rounded : Icons.check_rounded,
              size: 18,
              color: removed ? AppColors.success : AppColors.primaryLight,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MurmurText(
                  item.cleanedText,
                  translate: false,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                MurmurText(
                  removed ? 'Fillers removed' : 'No change needed',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VoiceHero extends StatelessWidget {
  const _VoiceHero({required this.ready});

  final bool ready;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A1630), AppColors.surface, Color(0xFF111719)],
        ),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.24)),
      ),
      child: Column(
        children: [
          VoiceOrb(
            phase: RecordingPhase.idle,
            amplitude: 0,
            size: 148,
            onTap: () => context.go('/playground'),
          ),
          const SizedBox(height: 8),
          MurmurText(
            ready
                ? 'Tap the bubble and start speaking'
                : 'Complete setup to begin',
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 7),
          MurmurText(
            ready
                ? 'It appears automatically beside any editable field.'
                : 'Permissions and both local models are required.',
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          FilledButton.tonalIcon(
            onPressed: () => context.go(ready ? '/playground' : '/models'),
            icon: Icon(ready ? Icons.mic_rounded : Icons.build_outlined),
            label: MurmurText(ready ? 'Open playground' : 'Finish setup'),
          ),
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.ready,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool ready;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
        child: Row(
          children: [
            Icon(icon, color: AppColors.textSecondary, size: 21),
            const SizedBox(width: 13),
            Expanded(
              child: MurmurText(
                label,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            MurmurText(
              value,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: ready ? AppColors.success : AppColors.warning,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 7),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
                size: 19,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PipelineCard extends StatelessWidget {
  const _PipelineCard();

  @override
  Widget build(BuildContext context) {
    const steps = [
      (Icons.mic_none_rounded, 'Speech'),
      (Icons.hearing_rounded, 'Whisper'),
      (Icons.auto_awesome_rounded, 'Strict clean'),
      (Icons.text_fields_rounded, 'Insert'),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
        child: Row(
          children: [
            for (var index = 0; index < steps.length; index++) ...[
              Expanded(
                child: Column(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color:
                            (index == 2 ? AppColors.success : AppColors.primary)
                                .withValues(alpha: 0.11),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        steps[index].$1,
                        size: 20,
                        color: index == 2
                            ? AppColors.success
                            : AppColors.primaryLight,
                      ),
                    ),
                    const SizedBox(height: 8),
                    MurmurText(
                      steps[index].$2,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              if (index < steps.length - 1)
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.textMuted,
                  size: 15,
                ),
            ],
          ],
        ),
      ),
    );
  }
}
