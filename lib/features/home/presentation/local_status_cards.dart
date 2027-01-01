import 'dart:async';

import 'package:cleanvoice_ai/core/i18n.dart';
import 'package:cleanvoice_ai/core/native/cleanvoice_bridge.dart';
import 'package:cleanvoice_ai/core/storage/local_preferences.dart';
import 'package:cleanvoice_ai/features/home/presentation/update_error_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

class LocalStatsCard extends ConsumerStatefulWidget {
  const LocalStatsCard({super.key});
  @override
  ConsumerState<LocalStatsCard> createState() => _LocalStatsCardState();
}

class _LocalStatsCardState extends ConsumerState<LocalStatsCard>
    with WidgetsBindingObserver {
  Map<dynamic, dynamic> stats = {};
  Timer? timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(refresh());
    timer = Timer.periodic(const Duration(seconds: 5), (_) => refresh());
  }

  Future<void> refresh() async {
    try {
      final s = await ref.read(cleanVoiceBridgeProvider).dictationStats();
      if (mounted) setState(() => stats = s);
    } catch (_) {}
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) refresh();
  }

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const MurmurText(
                'Local statistics',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  MurmurText('${stats['words'] ?? 0} words'),
                  MurmurText(
                    '${((stats['wpm'] ?? 0) as num).toStringAsFixed(1)} words/min',
                  ),
                ],
              ),
              const MurmurText(
                'Average over recording duration. Audio and counters never leave this device.',
              ),
              TextButton(
                onPressed: () async {
                  final yes = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const MurmurText('Reset statistics?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(c, false),
                          child: const MurmurText('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: const MurmurText('Reset'),
                        ),
                      ],
                    ),
                  );
                  if (yes == true) {
                    await ref.read(cleanVoiceBridgeProvider).resetStats();
                    await refresh();
                  }
                },
                child: const MurmurText('Reset statistics'),
              ),
            ],
          ),
        ),
      );
}

class AppUpdateCard extends ConsumerStatefulWidget {
  const AppUpdateCard({super.key});
  @override
  ConsumerState<AppUpdateCard> createState() => _AppUpdateCardState();
}

class _AppUpdateCardState extends ConsumerState<AppUpdateCard>
    with WidgetsBindingObserver {
  Map<dynamic, dynamic> info = {};
  bool busy = false;
  String? error;
  bool get autoDownload => ref
      .read(localPreferencesProvider)
      .get<bool>('auto_download_updates', true);
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) check();
  }

  Future<void> check({bool force = false}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      var status =
          await ref.read(cleanVoiceBridgeProvider).checkUpdates(force: force);
      if (mounted) {
        setState(() {
          info = status;
          error = appUpdateWarning(status);
        });
      }
      if (status['available'] == true &&
          status['downloaded'] != true &&
          autoDownload &&
          status['stale'] != true) {
        status = await ref.read(cleanVoiceBridgeProvider).downloadUpdate();
      }
      if (mounted) {
        setState(() {
          info = status;
          error = appUpdateWarning(status);
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = appUpdateErrorMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    info['available'] == true
                        ? Icons.new_releases
                        : Icons.system_update,
                  ),
                  const SizedBox(width: 8),
                  const MurmurText(
                    'Murmur updates',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              if (info['available'] == true)
                MurmurText('Update available: ${info['version']}'),
              if (busy) const LinearProgressIndicator(),
              if (info['downloaded'] == true)
                FilledButton(
                  onPressed: busy
                      ? null
                      : () async {
                          try {
                            await ref
                                .read(cleanVoiceBridgeProvider)
                                .installUpdate();
                          } catch (e) {
                            if (mounted) {
                              setState(() => error = appUpdateErrorMessage(e));
                            }
                          }
                        },
                  child: const MurmurText('Install update'),
                ),
              if (info['available'] == true &&
                  info['downloaded'] != true &&
                  !busy)
                TextButton(
                  onPressed: () async {
                    setState(() {
                      busy = true;
                      error = null;
                    });
                    try {
                      final s = await ref
                          .read(cleanVoiceBridgeProvider)
                          .downloadUpdate();
                      if (mounted) {
                        setState(() {
                          info = s;
                          error = appUpdateWarning(s);
                        });
                      }
                    } catch (e) {
                      if (mounted) {
                        setState(() => error = appUpdateErrorMessage(e));
                      }
                    } finally {
                      if (mounted) setState(() => busy = false);
                    }
                  },
                  child: const MurmurText('Download update'),
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const MurmurText('Automatically download updates'),
                value: autoDownload,
                onChanged: (v) async {
                  await ref
                      .read(localPreferencesProvider)
                      .set('auto_download_updates', v);
                  if (mounted) setState(() {});
                },
              ),
              const MurmurText(
                'Official GitHub releases only. Android asks you to confirm installation.',
              ),
              TextButton(
                onPressed: busy ? null : () => check(force: true),
                child: const MurmurText('Check for updates'),
              ),
              if (info['stale'] == true)
                const MurmurText(
                  'Showing the last successful update check. Retry to refresh.',
                ),
              if (error != null) ...[
                MurmurText(error!),
                TextButton(
                  onPressed: () => launchUrl(
                    Uri.parse(
                      'https://github.com/garnajee/murmur/releases/latest',
                    ),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: const MurmurText('Open official releases'),
                ),
              ],
            ],
          ),
        ),
      );
}
