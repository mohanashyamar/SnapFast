import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../domain/day.dart';
import '../domain/prayer.dart';
import '../domain/rhythm_plan.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import '../widgets/live_clock.dart';

/// Preferred window and a rest day, from Today or Fasting settings.
class RhythmPlanCard extends ConsumerWidget {
  const RhythmPlanCard({super.key, this.showShift = true});

  /// Hour steps. Faith keeps the window on suhoor and iftar, so the steps stay hidden there.
  final bool showShift;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final now = LiveClock.read(context);
    final faith = settings.faith;
    final gentle = settings.gentle;
    final city = City.byId(settings.cityId);
    final todaySun = faith ? PrayerCalc.day(now, city) : null;
    final tomorrowSun = faith ? PrayerCalc.day(DayKey.shift(now, 1), city) : null;
    final resting = RhythmPlan.isRest(settings.restDays, now);
    final line = RhythmPlan.preview(
      input: settings.fasting,
      now: now,
      restDay: resting,
      gentle: gentle || settings.restMode,
      faith: faith,
      todaySun: todaySun,
      tomorrowSun: tomorrowSun,
    );
    return HairlineCard(
      soft: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MicroLabel(faith ? 'The window' : 'Rhythm'),
          const SizedBox(height: SnapSpace.s2),
          Text(line, key: const Key('rhythm-preview'), style: SnapType.body),
          const SizedBox(height: SnapSpace.s3),
          _PlanActions(
            showShift: showShift && !faith && !settings.restMode,
            resting: resting,
            restLabel: RhythmPlan.restLabel(on: resting, gentle: gentle, faith: faith),
            onEarlier: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(eatingStartMinute: RhythmPlan.shiftStart(s.eatingStartMinute, -1))),
            onLater: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(eatingStartMinute: RhythmPlan.shiftStart(s.eatingStartMinute, 1))),
            onRest: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(restDays: RhythmPlan.toggle(s.restDays, now))),
          ),
        ],
      ),
    );
  }
}

/// Full-width actions so a narrow phone never lays the labels on one overflowing row.
class _PlanActions extends StatelessWidget {
  const _PlanActions({
    required this.showShift,
    required this.resting,
    required this.restLabel,
    required this.onEarlier,
    required this.onLater,
    required this.onRest,
  });

  final bool showShift;
  final bool resting;
  final String restLabel;
  final VoidCallback onEarlier;
  final VoidCallback onLater;
  final VoidCallback onRest;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showShift) ...[
          _action(key: const Key('rhythm-earlier'), label: 'Open earlier', onPress: onEarlier),
          const SizedBox(height: SnapSpace.s2),
          _action(key: const Key('rhythm-later'), label: 'Open later', onPress: onLater),
          const SizedBox(height: SnapSpace.s2),
        ],
        _action(key: const Key('rhythm-rest'), label: restLabel, onPress: onRest, primary: resting),
      ],
    );
  }

  Widget _action({required Key key, required String label, required VoidCallback onPress, bool primary = false}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final raw = constraints.maxWidth;
        final max = !raw.isFinite ? 240.0 : (raw - 56 >= 48 ? raw - 56 : raw);
        return FButton(
          key: key,
          variant: primary ? .primary : .outline,
          mainAxisSize: .max,
          onPress: onPress,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: max),
            child: Text(label, textAlign: TextAlign.center, maxLines: 2),
          ),
        );
      },
    );
  }
}
