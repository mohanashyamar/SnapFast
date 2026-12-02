import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'features/journal_screen.dart';
import 'features/me_pages.dart';
import 'features/me_screen.dart';
import 'features/onboarding_screen.dart';
import 'features/progress_screen.dart';
import 'features/shell.dart';
import 'features/snap_screen.dart';
import 'features/timer_screen.dart';
import 'features/today_screen.dart';
import 'state/providers.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _SettingsRefresh(ref);
  ref.onDispose(refresh.dispose);
  final router = GoRouter(
    refreshListenable: refresh,
    initialLocation: ref.read(settingsProvider).onboarded ? '/today' : '/onboarding',
    redirect: (context, state) {
      final onboarded = ref.read(settingsProvider).onboarded;
      final loc = state.matchedLocation;
      final goingHome = loc == '/today' || loc == '/journal' || loc == '/progress' || loc == '/me' || loc.startsWith('/me/') || loc == '/timer' || loc == '/snap';
      if (!onboarded && loc != '/onboarding') return '/onboarding';
      if (onboarded && loc == '/onboarding') return '/today';
      if (onboarded && !goingHome && loc != '/onboarding') return '/today';
      return null;
    },
    routes: [
      GoRoute(path: '/onboarding', builder: (context, state) => const OnboardingScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/today', builder: (context, state) => const TodayScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/journal', builder: (context, state) => const JournalScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/progress', builder: (context, state) => const ProgressScreen())]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/me',
              builder: (context, state) => const MeScreen(),
              routes: [
                GoRoute(path: 'account', builder: (context, state) => const AccountPage()),
                GoRoute(path: 'pro', builder: (context, state) => const ProPage()),
                GoRoute(path: 'fasting', builder: (context, state) => const FastingSettingsPage()),
                GoRoute(path: 'food', builder: (context, state) => const FoodPage()),
                GoRoute(path: 'appearance', builder: (context, state) => const AppearancePage()),
                GoRoute(path: 'reminders', builder: (context, state) => const RemindersPage()),
                GoRoute(path: 'gentle', builder: (context, state) => const GentlePage()),
                GoRoute(path: 'devices', builder: (context, state) => const DevicesPage()),
                GoRoute(path: 'credits', builder: (context, state) => const CreditsPage()),
              ],
            ),
          ]),
        ],
      ),
      GoRoute(path: '/timer', builder: (context, state) => const TimerScreen()),
      GoRoute(path: '/snap', builder: (context, state) => const SnapScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class _SettingsRefresh extends ChangeNotifier {
  _SettingsRefresh(Ref ref) {
    ref.listen(settingsProvider, (previous, next) => notifyListeners());
  }
}
