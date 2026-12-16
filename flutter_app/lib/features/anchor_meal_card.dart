import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/settings.dart';
import '../domain/anchor_window.dart';
import '../platform/haptics.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';

/// One meal that stays put. The eating window wraps around it.
class AnchorMealCard extends ConsumerWidget {
  const AnchorMealCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final gentle = settings.hideNumbers;
    final colors = SnapColors.of(context);
    final selected = settings.anchorMeal;
    final shifted = settings.anchorShiftDay == AnchorWindow.dayKey(DateTime.now()) && settings.anchorShiftMinutes != 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Which meal should stay put?', style: SnapType.body),
        const SizedBox(height: SnapSpace.s2),
        Text(
          'Family dinner, a shift meal, anything that cannot move. The window wraps around it.',
          style: SnapType.caption.copyWith(color: colors.label),
        ),
        const SizedBox(height: SnapSpace.s3),
        Wrap(
          spacing: SnapSpace.s2,
          runSpacing: SnapSpace.s2,
          children: [
            for (final meal in AnchorWindow.meals)
              PillButton(
                key: Key('anchor-$meal'),
                label: AnchorWindow.name(meal, gentle: gentle),
                selected: selected == meal,
                onPress: () => _choose(context, ref, settings, meal),
              ),
            PillButton(
              key: const Key('anchor-clear'),
              label: 'No fixed meal',
              selected: selected.isEmpty,
              onPress: () => _clear(context, ref),
            ),
          ],
        ),
        if (selected.isNotEmpty) ...[
          const SizedBox(height: SnapSpace.s3),
          Text(
            AnchorWindow.line(meal: selected, minute: settings.anchorMinute, gentle: gentle),
            key: const Key('anchor-line'),
            style: gentle ? SnapType.body : SnapType.figures(SnapType.body),
          ),
          const SizedBox(height: SnapSpace.s2),
          Wrap(
            spacing: SnapSpace.s2,
            runSpacing: SnapSpace.s2,
            children: [
              SnapButton(
                key: const Key('anchor-earlier'),
                variant: .outline,
                label: 'Earlier',
                onPress: () => _nudge(context, ref, settings, -1),
              ),
              SnapButton(
                key: const Key('anchor-later'),
                variant: .outline,
                label: 'Later',
                onPress: () => _nudge(context, ref, settings, 1),
              ),
              SnapButton(
                key: const Key('anchor-shift-today'),
                variant: .outline,
                label: shifted ? 'Usual window' : 'Shift today',
                onPress: () => _shift(context, ref, settings, shifted),
              ),
            ],
          ),
          if (shifted) ...[
            const SizedBox(height: SnapSpace.s2),
            Text(
              'The window moves for today. Tomorrow it wraps the same meal.',
              style: SnapType.caption.copyWith(color: colors.label),
            ),
          ],
        ],
      ],
    );
  }

  void _choose(BuildContext context, WidgetRef ref, Settings settings, String meal) {
    unawaited(SnapHaptics.selection(context, enabled: settings.haptics));
    final minute = settings.anchorMeal == meal ? settings.anchorMinute : AnchorWindow.defaultMinute(meal);
    unawaited(ref.read(settingsProvider.notifier).patch((s) => s.copyWith(
          anchorMeal: meal,
          anchorMinute: minute,
          anchorShiftMinutes: 0,
          anchorShiftDay: 0,
        )));
  }

  void _clear(BuildContext context, WidgetRef ref) {
    unawaited(SnapHaptics.selection(context, enabled: ref.read(settingsProvider).haptics));
    unawaited(ref.read(settingsProvider.notifier).patch((s) => s.copyWith(anchorMeal: '', anchorShiftMinutes: 0, anchorShiftDay: 0)));
  }

  void _nudge(BuildContext context, WidgetRef ref, Settings settings, int steps) {
    unawaited(SnapHaptics.selection(context, enabled: settings.haptics));
    unawaited(ref.read(settingsProvider.notifier).patch((s) => s.copyWith(
          anchorMinute: AnchorWindow.nudge(s.anchorMinute, steps),
          anchorShiftMinutes: 0,
          anchorShiftDay: 0,
        )));
  }

  void _shift(BuildContext context, WidgetRef ref, Settings settings, bool shifted) {
    unawaited(SnapHaptics.selection(context, enabled: settings.haptics));
    if (shifted) {
      unawaited(ref.read(settingsProvider.notifier).patch((s) => s.copyWith(anchorShiftMinutes: 0, anchorShiftDay: 0)));
      return;
    }
    final today = AnchorWindow.dayKey(DateTime.now());
    unawaited(ref.read(settingsProvider.notifier).patch((s) => s.copyWith(anchorShiftMinutes: 60, anchorShiftDay: today)));
  }
}

/// Body details and the fasting calendar, asked where the window is set.
class WindowLaterLinks extends StatelessWidget {
  const WindowLaterLinks({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('The rest can wait', style: SnapType.body.copyWith(color: colors.text)),
        const SizedBox(height: SnapSpace.s2),
        Text(
          'A calendar of fasting patterns, and body details for a calorie guide, live here when you want them.',
          style: SnapType.caption.copyWith(color: colors.label),
        ),
        const SizedBox(height: SnapSpace.s3),
        SnapButton(
          key: const Key('open-calendar'),
          variant: .outline,
          label: 'Fasting calendar',
          onPress: () => context.go('/me/calendar'),
        ),
        const SizedBox(height: SnapSpace.s2),
        SnapButton(
          key: const Key('open-body'),
          variant: .outline,
          label: 'Body details',
          onPress: () => context.go('/me/body'),
        ),
      ],
    );
  }
}
