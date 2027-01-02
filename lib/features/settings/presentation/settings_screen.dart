import 'package:cleanvoice_ai/core/constants/app_constants.dart';
import 'package:cleanvoice_ai/core/i18n.dart';
import 'package:cleanvoice_ai/core/theme/app_colors.dart';
import 'package:cleanvoice_ai/features/models/presentation/speech_model_selector.dart';
import 'package:cleanvoice_ai/features/permissions/application/setup_controller.dart';
import 'package:cleanvoice_ai/features/settings/application/settings_controller.dart';
import 'package:cleanvoice_ai/shared/presentation/widgets/content_scaffold.dart';
import 'package:cleanvoice_ai/shared/presentation/widgets/screen_header.dart';
import 'package:cleanvoice_ai/shared/presentation/widgets/section_title.dart';
import 'package:cleanvoice_ai/shared/presentation/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    final setup = ref.watch(setupProvider);

    return ContentScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ScreenHeader(
            title: 'Settings',
            subtitle: 'Fine-tune your private voice workflow',
          ),
          const SizedBox(height: 27),
          const SectionTitle(title: 'Voice typing'),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                _SwitchRow(
                  icon: Icons.bubble_chart_outlined,
                  title: 'Floating bubble',
                  subtitle: 'Show beside editable text fields',
                  value: settings.bubbleEnabled,
                  onChanged: controller.setBubbleEnabled,
                ),
                const Divider(),
                _SwitchRow(
                  icon: Icons.input_rounded,
                  title: 'Insert automatically',
                  subtitle: 'Place cleaned text into the active field',
                  value: settings.autoInsert,
                  onChanged: controller.setAutoInsert,
                ),
                const Divider(),
                _SwitchRow(
                  icon: Icons.vibration_rounded,
                  title: 'Haptic feedback',
                  subtitle: 'Confirm start, stop, and insertion',
                  value: settings.haptics,
                  onChanged: controller.setHaptics,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Card(
            child: Column(
              children: [
                _SelectRow(
                  icon: Icons.language_rounded,
                  title: 'Speech language',
                  value: settings.language,
                  values: const [
                    'Auto-detect',
                    'English',
                    'French',
                    'Spanish',
                    'German',
                    'Italian',
                  ],
                  onChanged: controller.setLanguage,
                ),
                const Divider(),
                _SelectRow(
                  icon: Icons.memory_rounded,
                  title: 'Cleaner backend',
                  subtitle: 'Auto is the fastest strict mode',
                  value: settings.backend,
                  values: const ['Auto', 'CPU', 'GPU'],
                  onChanged: controller.setBackend,
                ),
                const Divider(),
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: SpeechModelSelector(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const SectionTitle(
            title: 'Android access',
            caption: 'Managed by system settings',
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                _PermissionRow(
                  icon: Icons.mic_none_rounded,
                  title: 'Microphone',
                  enabled: setup.microphoneGranted,
                  onTap: ref.read(setupProvider.notifier).requestMicrophone,
                ),
                const Divider(),
                _PermissionRow(
                  icon: Icons.accessibility_new_rounded,
                  title: 'Accessibility service',
                  enabled: setup.accessibilityEnabled,
                  onTap: ref.read(setupProvider.notifier).requestAccessibility,
                ),
                const Divider(),
                _PermissionRow(
                  icon: Icons.layers_outlined,
                  title: 'Display over apps',
                  enabled: setup.overlayGranted,
                  onTap: ref.read(setupProvider.notifier).requestOverlay,
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const SectionTitle(title: 'Cleaning policy'),
          const SizedBox(height: 12),
          Card(
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(
                horizontal: 17,
                vertical: 5,
              ),
              childrenPadding: const EdgeInsets.fromLTRB(17, 0, 17, 17),
              leading: const Icon(
                Icons.rule_rounded,
                color: AppColors.primaryLight,
              ),
              title: const MurmurText('Strict system prompt'),
              subtitle: const MurmurText('Temperature 0.0 · Top P 0.1'),
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.outline),
                  ),
                  child: MurmurText(
                    AppConstants.cleanerSystemPrompt.trim(),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontFamily: 'monospace',
                          height: 1.55,
                        ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const SectionTitle(title: 'Privacy & project'),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                const _InfoRow(
                  icon: Icons.cloud_off_outlined,
                  title: 'Network usage',
                  value: 'Models only',
                ),
                const Divider(),
                const _InfoRow(
                  icon: Icons.analytics_outlined,
                  title: 'Analytics',
                  value: 'None',
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(
                    Icons.code_rounded,
                    color: AppColors.textSecondary,
                  ),
                  title: const MurmurText('Source code'),
                  trailing: const Icon(
                    Icons.open_in_new_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                  onTap: () => launchUrl(
                    Uri.parse('https://github.com/garnajee/murmur'),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(
                    Icons.article_outlined,
                    color: AppColors.textSecondary,
                  ),
                  title: const MurmurText('Licenses'),
                  subtitle: const MurmurText('Apache License 2.0'),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'Murmur',
                    applicationVersion: '0.4.4',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: MurmurText(
              'Murmur 0.4.4',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      secondary: Icon(icon, color: AppColors.textSecondary),
      title: MurmurText(title),
      subtitle: MurmurText(subtitle),
      value: value,
      onChanged: onChanged,
    );
  }
}

class _SelectRow extends StatelessWidget {
  const _SelectRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.values,
    required this.onChanged,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String value;
  final List<String> values;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.textSecondary),
      title: MurmurText(title),
      subtitle: subtitle == null ? null : MurmurText(subtitle!),
      trailing: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          borderRadius: BorderRadius.circular(14),
          items: values
              .map(
                (item) =>
                    DropdownMenuItem(value: item, child: MurmurText(item)),
              )
              .toList(),
          onChanged: (next) {
            if (next != null) onChanged(next);
          },
        ),
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.icon,
    required this.title,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.textSecondary),
      title: MurmurText(title),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusBadge(
            label: enabled ? 'Enabled' : 'Disabled',
            color: enabled ? AppColors.success : AppColors.warning,
          ),
          const SizedBox(width: 5),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
      onTap: onTap,
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.textSecondary),
      title: MurmurText(title),
      trailing:
          MurmurText(value, style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}
