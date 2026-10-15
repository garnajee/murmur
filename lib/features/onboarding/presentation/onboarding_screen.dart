import 'package:cleanvoice_ai/core/storage/local_preferences.dart';
import 'package:cleanvoice_ai/core/theme/app_colors.dart';
import 'package:cleanvoice_ai/features/models/application/model_manager_controller.dart';
import 'package:cleanvoice_ai/features/models/domain/model_definition.dart';
import 'package:cleanvoice_ai/features/permissions/application/setup_controller.dart';
import 'package:cleanvoice_ai/features/settings/application/settings_controller.dart';
import 'package:cleanvoice_ai/shared/presentation/widgets/brand_mark.dart';
import 'package:cleanvoice_ai/shared/presentation/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with WidgetsBindingObserver {
  final _pageController = PageController();
  var _page = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(setupProvider.notifier).refresh();
    }
  }

  Future<void> _continue() async {
    if (_page < 2) {
      await _pageController.nextPage(
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    await ref
        .read(localPreferencesProvider)
        .set(PreferenceKeys.onboardingComplete, true);
    if (mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final setup = ref.watch(setupProvider);
    final models = ref.watch(modelManagerProvider);
    final canFinish = setup.permissionsReady &&
        models.isSpeechModelReady(ref.watch(settingsProvider).speechModel);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
              child: Row(
                children: [
                  const BrandMark(size: 34),
                  const SizedBox(width: 11),
                  Text(
                    'CleanVoice AI',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () async {
                      await ref
                          .read(localPreferencesProvider)
                          .set(PreferenceKeys.onboardingComplete, true);
                      if (context.mounted) context.go('/home');
                    },
                    child: const Text('Set up later'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (value) => setState(() => _page = value),
                children: [
                  const _WelcomePage(),
                  _PermissionsPage(setup: setup),
                  _ModelsPage(state: models),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      3,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: index == _page ? 22 : 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          color: index == _page
                              ? AppColors.primary
                              : AppColors.outline,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _page == 2 && !canFinish ? null : _continue,
                      child: Text(
                        _page == 2 ? 'Start using CleanVoice' : 'Continue',
                      ),
                    ),
                  ),
                  if (_page == 2 && !canFinish) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Complete permissions and model downloads, or choose Set up later.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: AppColors.textMuted),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage();

  @override
  Widget build(BuildContext context) {
    return _OnboardingBody(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 132,
            height: 132,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.primary.withValues(alpha: 0.3),
                  AppColors.primary.withValues(alpha: 0),
                ],
              ),
            ),
            child: const Center(child: BrandMark(size: 72)),
          ),
          const SizedBox(height: 30),
          Text(
            'Your voice, without\nthe filler.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.displaySmall,
          ),
          const SizedBox(height: 16),
          Text(
            'Dictate into any Android text field. Speech is transcribed and cleaned entirely on your device.',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 28),
          const Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusBadge(
                label: '100% offline',
                color: AppColors.success,
                icon: Icons.offline_bolt_rounded,
              ),
              StatusBadge(
                label: 'No telemetry',
                color: AppColors.primaryLight,
                icon: Icons.visibility_off_outlined,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PermissionsPage extends ConsumerWidget {
  const _PermissionsPage({required this.setup});

  final SetupState setup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(setupProvider.notifier);
    return _OnboardingBody(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Three permissions.\nOne seamless flow.',
            style: Theme.of(context).textTheme.displaySmall,
          ),
          const SizedBox(height: 12),
          Text(
            'Each permission is used only for voice typing and can be disabled in Android settings.',
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 28),
          _PermissionTile(
            icon: Icons.mic_none_rounded,
            title: 'Microphone',
            description: 'Capture speech as local 16 kHz PCM audio.',
            granted: setup.microphoneGranted,
            onTap: controller.requestMicrophone,
          ),
          const SizedBox(height: 12),
          _PermissionTile(
            icon: Icons.accessibility_new_rounded,
            title: 'Accessibility',
            description: 'Detect editable fields and insert finished text.',
            granted: setup.accessibilityEnabled,
            onTap: controller.requestAccessibility,
          ),
          const SizedBox(height: 12),
          _PermissionTile(
            icon: Icons.bubble_chart_outlined,
            title: 'Display over apps',
            description: 'Show the 64dp voice bubble near your keyboard.',
            granted: setup.overlayGranted,
            onTap: controller.requestOverlay,
          ),
        ],
      ),
    );
  }
}

class _ModelsPage extends ConsumerWidget {
  const _ModelsPage({required this.state});

  final ModelManagerState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _OnboardingBody(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Download your\noffline intelligence.',
            style: Theme.of(context).textTheme.displaySmall,
          ),
          const SizedBox(height: 12),
          Text(
            'Start with the 488 MB fast model. Downloads are verified with SHA-256 before use. Turbo and Gemma are available later in Models.',
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 28),
          for (final definition in [ModelCatalog.whisperSmall]) ...[
            _SetupModelTile(
              definition: definition,
              installed: state.requiredModels[definition.id],
              progress: state.downloads[definition.id],
              onDownload: () =>
                  ref.read(modelManagerProvider.notifier).download(definition),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: 16,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Models stay in private app storage and never receive network access.',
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

class _OnboardingBody extends StatelessWidget {
  const _OnboardingBody({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 18),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, minHeight: 520),
          child: child,
        ),
      ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.description,
    required this.granted,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool granted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: granted ? null : onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: AppColors.primaryLight),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                granted
                    ? Icons.check_circle_rounded
                    : Icons.arrow_forward_ios_rounded,
                color: granted ? AppColors.success : AppColors.textMuted,
                size: granted ? 23 : 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SetupModelTile extends StatelessWidget {
  const _SetupModelTile({
    required this.definition,
    required this.installed,
    required this.progress,
    required this.onDownload,
  });

  final ModelDefinition definition;
  final InstalledModel? installed;
  final ModelDownloadProgress? progress;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final ready = installed?.isReady ?? false;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  definition.kind == ModelKind.whisper
                      ? Icons.hearing_rounded
                      : Icons.auto_awesome_rounded,
                  color: definition.kind == ModelKind.whisper
                      ? AppColors.primaryLight
                      : AppColors.success,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        definition.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatBytes(definition.expectedBytes),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (ready)
                  const StatusBadge(label: 'Ready', color: AppColors.success)
                else if (progress == null)
                  TextButton(
                    onPressed: onDownload,
                    child: const Text('Download'),
                  ),
              ],
            ),
            if (progress != null) ...[
              const SizedBox(height: 14),
              LinearProgressIndicator(
                value: progress!.fraction,
                minHeight: 5,
                borderRadius: BorderRadius.circular(99),
                backgroundColor: AppColors.surfaceHighest,
              ),
              const SizedBox(height: 7),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '${(progress!.fraction * 100).toStringAsFixed(0)}%',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _formatBytes(int bytes) {
  if (bytes >= 1000000000) {
    return '${(bytes / 1000000000).toStringAsFixed(2)} GB';
  }
  if (bytes >= 1000000) return '${(bytes / 1000000).toStringAsFixed(1)} MB';
  return '$bytes B';
}
