import 'package:cleanvoice_ai/core/storage/local_preferences.dart';
import 'package:cleanvoice_ai/features/home/presentation/home_screen.dart';
import 'package:cleanvoice_ai/features/models/presentation/model_manager_screen.dart';
import 'package:cleanvoice_ai/features/onboarding/presentation/onboarding_screen.dart';
import 'package:cleanvoice_ai/features/playground/presentation/playground_screen.dart';
import 'package:cleanvoice_ai/features/settings/presentation/settings_screen.dart';
import 'package:cleanvoice_ai/shared/presentation/app_shell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final preferences = ref.watch(localPreferencesProvider);

  return GoRouter(
    initialLocation:
        preferences.get<bool>(PreferenceKeys.onboardingComplete, false)
            ? '/home'
            : '/onboarding',
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/playground',
                builder: (_, __) => const PlaygroundScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/models',
                builder: (_, __) => const ModelManagerScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (_, __) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
