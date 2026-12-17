import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../config.dart';
import '../domain/challenges.dart';
import '../domain/circles.dart';
import '../domain/coach.dart';
import '../domain/measures.dart';
import '../domain/progress_report.dart';
import '../domain/recipes.dart';
import '../domain/cuisine.dart';
import '../domain/surface_copy.dart';
import '../domain/fasting.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import 'me_hub.dart';
import 'reflection_pages.dart';
import 'me_pages.dart';

class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final hub = ref.watch(meHubProvider);
    final protocol = Protocol.of(settings.protocolId).label;
    final calm = settings.hideScores;
    return ListenableBuilder(
      listenable: hub,
      builder: (context, _) => FScaffold(
        header: const FHeader(title: Text('Me')),
        child: PageWash(child: ListView(
          physics: SnapScroll.physics,
          scrollCacheExtent: const ScrollCacheExtent.pixels(700),
          padding: EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s1, SnapSpace.s4, SnapInsets.scrollBottom(context)),
          children: [
            MeNotice(hub.notice),
            HairlineCard(
              padding: const EdgeInsets.symmetric(horizontal: SnapSpace.s4, vertical: SnapSpace.s3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    calm ? 'SnapFast · a quiet rhythm' : 'SnapFast · $protocol · ${meClock(settings.fasting.eatingStartMinute)}',
                    style: calm ? SnapType.body : SnapType.figures(SnapType.sectionTitle),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    settings.gentle || settings.faith
                        ? 'A quiet plan. The window is a rhythm, not a score.'
                        : 'Water goal ${settings.waterTarget} ml. The fast follows the window.',
                    style: SnapType.caption.copyWith(color: SnapColors.of(context).label),
                  ),
                ],
              ),
            ),
            const SizedBox(height: SnapSpace.s8),
            const MicroLabel('Account', key: Key('me-account')),
            SnapNavRow(
              icon: FLucideIcons.user,
              title: 'Account & Backup',
              subtitle: 'Sign in, backup, and photo analysis',
              onTap: () => context.go('/me/account'),
            ),
            SnapNavRow(
              icon: FLucideIcons.sparkles,
              title: 'SnapFast Pro',
              subtitle: settings.premium ? 'Pro is on' : 'Monthly and yearly plans',
              onTap: () => context.go('/me/pro'),
            ),
            const SizedBox(height: SnapSpace.s8),
            const MicroLabel('Body', key: Key('me-body')),
            SnapNavRow(
              icon: FLucideIcons.timer,
              title: 'Fasting & Eating Window',
              subtitle: calm ? 'Window and rest days' : '$protocol · window at ${meClock(settings.fasting.eatingStartMinute)}',
              onTap: () => context.go('/me/fasting'),
            ),
            SnapNavRow(
              icon: FLucideIcons.utensils,
              title: 'Food & Cuisines',
              subtitle: settings.cuisineId.isEmpty ? 'All cuisines' : (CuisineDb.labels[settings.cuisineId] ?? 'All cuisines'),
              onTap: () => context.go('/me/food'),
            ),
            SnapNavRow(
              icon: FLucideIcons.bell,
              title: 'Reminders',
              subtitle: settings.remindersOn ? 'Window reminders on' : 'Reminders off',
              onTap: () => context.go('/me/reminders'),
            ),
            SnapNavRow(
              icon: FLucideIcons.house,
              title: 'Home & reminders',
              subtitle: 'Widget, notes, and quiet hours',
              onTap: () => context.go('/me/home'),
            ),
            SnapNavRow(
              icon: FLucideIcons.shield,
              title: 'Gentle & Safety',
              subtitle: settings.gentle ? 'Gentle mode on' : 'Standard mode',
              onTap: () => context.go('/me/gentle'),
            ),
            SnapNavRow(
              icon: FLucideIcons.watch,
              title: 'Health & Wear OS',
              subtitle: settings.healthSync ? 'Health connected' : hub.wear.label,
              onTap: () => context.go('/me/devices'),
            ),
            SnapNavRow(
              icon: FLucideIcons.calendar,
              title: 'Fasting calendar',
              subtitle: settings.observances.isEmpty ? 'Off until you choose a pattern' : 'Patterns you chose',
              onTap: () => context.go('/me/calendar'),
            ),
            SnapNavRow(
              icon: FLucideIcons.pencil,
              title: 'Body details',
              subtitle: settings.hasBody ? 'A guide is saved' : 'Nothing stored yet',
              onTap: () => context.go('/me/body'),
            ),
            SnapNavRow(
              icon: FLucideIcons.cupSoda,
              title: SurfaceCopy.drinksTitle,
              subtitle: SurfaceCopy.drinksBreak,
              onTap: () => context.go('/me/drinks'),
            ),
            SnapNavRow(
              icon: FLucideIcons.ruler,
              title: MeasureCopy.title,
              subtitle: MeasureCopy.hub,
              onTap: () => context.go('/me/measures'),
            ),
            const SizedBox(height: SnapSpace.s8),
            const MicroLabel('Extras', key: Key('me-extras')),
            SnapNavRow(
              icon: FLucideIcons.messageCircle,
              title: CoachCopy.title,
              subtitle: settings.premium ? CoachCopy.hubOn : CoachCopy.hubOff,
              onTap: () => context.go('/me/coach'),
            ),
            SnapNavRow(
              icon: FLucideIcons.bookOpen,
              title: SurfaceCopy.lessonsTitle,
              subtitle: 'A short read, one a day',
              onTap: () => context.go('/me/lessons'),
            ),
            SnapNavRow(
              icon: FLucideIcons.calendar,
              title: SurfaceCopy.programTitle,
              subtitle: settings.programOn ? 'The guided days are on' : 'An optional two week walk',
              onTap: () => context.go('/me/program'),
            ),
            SnapNavRow(
              icon: FLucideIcons.palette,
              title: 'Appearance',
              subtitle: '${switch (settings.theme) { 'light' => 'Light', 'system' => 'System', _ => 'Dark' }} · ${SnapPalettes.resolve(settings.palette, dark: true).label}',
              onTap: () => context.go('/me/appearance'),
            ),
            SnapNavRow(
              icon: FLucideIcons.soup,
              title: RecipeCopy.title,
              subtitle: RecipeCopy.hub,
              onTap: () => context.go('/me/recipes'),
            ),
            SnapNavRow(
              icon: FLucideIcons.fileText,
              title: ReportCopy.title,
              subtitle: ReportCopy.hub,
              onTap: () => context.go('/me/report'),
            ),
            SnapNavRow(
              icon: FLucideIcons.users,
              title: CircleCopy.title,
              subtitle: CircleCopy.hub,
              onTap: () => context.go('/me/circles'),
            ),
            SnapNavRow(
              icon: FLucideIcons.footprints,
              title: ChallengeCopy.title,
              subtitle: ChallengeCopy.hub,
              onTap: () => context.go('/me/challenges'),
            ),
            SnapNavRow(
              icon: FLucideIcons.sparkles,
              title: 'Pebbles',
              subtitle: settings.hideScores ? 'Quiet stones. They stay.' : 'Stones for steady days. They stay.',
              onTap: () => context.go('/me/pebbles'),
            ),
            const ReflectionEntry(),
            SnapNavRow(
              icon: FLucideIcons.lock,
              title: SurfaceCopy.privacyTitle,
              subtitle: 'What stays, and what can leave',
              onTap: () => context.go('/me/privacy'),
            ),
            SnapNavRow(
              icon: FLucideIcons.info,
              title: 'About & Credits',
              subtitle: '${AppRelease.name} · open-source licenses',
              onTap: () => context.go('/me/credits'),
            ),
          ],
        )),
      ),
    );
  }
}
