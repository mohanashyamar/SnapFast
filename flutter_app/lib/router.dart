import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:motor/motor.dart';

import 'features/challenges_page.dart';
import 'features/companion_screen.dart';
import 'features/circles_page.dart';
import 'features/coach_page.dart';
import 'features/measures_page.dart';
import 'features/recipes_page.dart';
import 'features/report_page.dart';
import 'features/drinks_page.dart';
import 'features/journal_screen.dart';
import 'features/learn_pages.dart';
import 'features/pebbles_page.dart';
import 'features/privacy_page.dart';
import 'features/body_later.dart';
import 'features/fasting_calendar_page.dart';
import 'features/health_share_page.dart';
import 'features/home_controls_page.dart';
import 'features/reflection_pages.dart';
import 'features/me_pages.dart';
import 'features/me_screen.dart';
import 'features/widget_confirm_page.dart';
import 'features/onboarding_screen.dart';
import 'features/progress_screen.dart';
import 'features/shell.dart';
import 'features/snap_screen.dart';
import 'features/timer_screen.dart';
import 'features/today_screen.dart';
import 'domain/route_gate.dart';
import 'state/providers.dart';
import 'theme/snap_motion.dart';
import 'widgets/snap_guard.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _SettingsRefresh(ref);
  ref.onDispose(refresh.dispose);
  final router = GoRouter(
    refreshListenable: refresh,
    initialLocation: ref.read(settingsProvider).onboarded ? '/today' : '/onboarding',
    errorBuilder: (context, state) {
      RouteLog.missing(state.uri.path);
      return const SnapErrorFallback(note: RouteGate.missing);
    },
    redirect: (context, state) {
      final onboarded = ref.read(settingsProvider).onboarded;
      final loc = state.uri.path.isEmpty ? state.matchedLocation : state.uri.path;
      return RouteGate.redirect(onboarded: onboarded, location: loc);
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
                GoRoute(path: 'account', pageBuilder: (context, state) => _slide(state, const AccountPage())),
                GoRoute(path: 'pro', pageBuilder: (context, state) => _slide(state, const ProPage())),
                GoRoute(path: 'fasting', pageBuilder: (context, state) => _slide(state, const FastingSettingsPage())),
                GoRoute(path: 'calendar', pageBuilder: (context, state) => _slide(state, const FastingCalendarPage())),
                GoRoute(path: 'body', pageBuilder: (context, state) => _slide(state, const BodyLaterPage())),
                GoRoute(path: 'food', pageBuilder: (context, state) => _slide(state, const FoodPage())),
                GoRoute(path: 'appearance', pageBuilder: (context, state) => _slide(state, const AppearancePage())),
                GoRoute(path: 'reminders', pageBuilder: (context, state) => _slide(state, const RemindersPage())),
                GoRoute(path: 'home', pageBuilder: (context, state) => _slide(state, const HomeControlsPage())),
                GoRoute(
                  path: 'home-confirm',
                  pageBuilder: (context, state) => _slide(state, WidgetConfirmPage(action: state.uri.queryParameters['action'] ?? 'start')),
                ),
                GoRoute(path: 'gentle', pageBuilder: (context, state) => _slide(state, const GentlePage())),
                GoRoute(path: 'devices', pageBuilder: (context, state) => _slide(state, const DevicesPage())),
                GoRoute(path: 'health-share', pageBuilder: (context, state) => _slide(state, const HealthSharePage())),
                GoRoute(path: 'credits', pageBuilder: (context, state) => _slide(state, const CreditsPage())),
                GoRoute(path: 'privacy', pageBuilder: (context, state) => _slide(state, const PrivacyPage())),
                GoRoute(path: 'lessons', pageBuilder: (context, state) => _slide(state, const LessonsPage())),
                GoRoute(path: 'program', pageBuilder: (context, state) => _slide(state, const ProgramPage())),
                GoRoute(path: 'drinks', pageBuilder: (context, state) => _slide(state, const DrinksPage())),
                GoRoute(path: 'coach', pageBuilder: (context, state) => _slide(state, const CoachPage())),
                GoRoute(path: 'recipes', pageBuilder: (context, state) => _slide(state, const RecipesPage())),
                GoRoute(path: 'measures', pageBuilder: (context, state) => _slide(state, const MeasuresPage())),
                GoRoute(path: 'report', pageBuilder: (context, state) => _slide(state, const ReportPage())),
                GoRoute(path: 'circles', pageBuilder: (context, state) => _slide(state, const CirclesPage())),
                GoRoute(path: 'challenges', pageBuilder: (context, state) => _slide(state, const ChallengesPage())),
                GoRoute(path: 'pebbles', pageBuilder: (context, state) => _slide(state, const PebblesPage())),
                GoRoute(
                  path: 'reflection',
                  pageBuilder: (context, state) => _slide(state, const ReflectionPage()),
                  routes: [
                    GoRoute(
                      path: 'write',
                      pageBuilder: (context, state) => _slide(state, ReflectionWritePage(weekKey: state.uri.queryParameters['week'])),
                    ),
                  ],
                ),
              ],
            ),
          ]),
        ],
      ),
      GoRoute(path: '/timer', builder: (context, state) => const TimerScreen()),
      GoRoute(path: '/companion', builder: (context, state) => const CompanionScreen()),
      GoRoute(path: '/snap', pageBuilder: (context, state) => _fade(state, const SnapScreen())),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

Duration get _motion => Platform.environment['FLUTTER_TEST'] == 'true' ? Duration.zero : SnapMotion.medium;

CustomTransitionPage<void> _slide(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: _motion,
    reverseTransitionDuration: _motion,
    child: child,
    transitionsBuilder: (context, animation, secondary, child) {
      if (SnapMotion.reduced(context) || _motion == Duration.zero) return child;
      final curved = CurvedAnimation(parent: animation, curve: MotionCurve(motion: Motion.smoothSpring(duration: _motion, snapToEnd: true)));
      final offset = Tween<Offset>(begin: const Offset(0.12, 0), end: Offset.zero).animate(curved);
      return SlideTransition(position: offset, child: FadeTransition(opacity: curved, child: child));
    },
  );
}

CustomTransitionPage<void> _fade(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: _motion,
    reverseTransitionDuration: _motion,
    child: child,
    transitionsBuilder: (context, animation, secondary, child) {
      if (SnapMotion.reduced(context) || _motion == Duration.zero) return child;
      return FadeTransition(opacity: CurvedAnimation(parent: animation, curve: MotionCurve(motion: Motion.smoothSpring(duration: _motion, snapToEnd: true))), child: child);
    },
  );
}

class _SettingsRefresh extends ChangeNotifier {
  _SettingsRefresh(Ref ref) {
    ref.listen(settingsProvider, (previous, next) => notifyListeners());
  }
}
