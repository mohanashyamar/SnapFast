import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../data/settings.dart';
import '../domain/challenges.dart';
import '../domain/day.dart';
import '../domain/circles.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';

class ChallengesPage extends ConsumerStatefulWidget {
  const ChallengesPage({super.key, this.now});

  final DateTime? now;

  @override
  ConsumerState<ChallengesPage> createState() => _ChallengesPageState();
}

class _ChallengesPageState extends ConsumerState<ChallengesPage> {
  String _kind = ChallengeKind.water;
  int _days = 7;

  DateTime get _now => widget.now ?? DateTime.now();

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final gentle = settings.gentle;
    final plan = GentleChallenge.decode(settings.challengePlan);
    return FScaffold(
      header: FHeader.nested(
        title: const Text(ChallengeCopy.title),
        prefixes: [FHeaderAction(icon: const Icon(FLucideIcons.chevronLeft, size: SnapIcon.header, semanticLabel: 'Back'), onPress: () => context.pop())],
      ),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              physics: SnapScroll.physics,
              scrollCacheExtent: const ScrollCacheExtent.pixels(700),
              padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s4, SnapSpace.s4),
              children: [
                Text(ChallengeCopy.lead, style: SnapType.body.copyWith(color: SnapColors.of(context).text)),
                const SizedBox(height: 12),
                if (plan == null) ...[
                  Text(ChallengeCopy.empty, style: SnapType.body.copyWith(color: SnapColors.of(context).label)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final kind in [ChallengeKind.water, ChallengeKind.walk])
                        PillButton(
                          key: Key('challenge-$kind'),
                          label: ChallengeCopy.kindLabel(kind),
                          selected: _kind == kind,
                          onPress: () => setState(() => _kind = kind),
                        ),
                      for (final days in GentleChallenge.lengths)
                        PillButton(
                          key: Key('challenge-len-$days'),
                          label: ChallengeCopy.lengthLabel(days, gentle: gentle),
                          selected: _days == days,
                          onPress: () => setState(() => _days = days),
                        ),
                    ],
                  ),
                ] else ...[
                  Text(plan.tone(gentle: gentle), key: const Key('challenge-tone'), style: SnapType.body),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < plan.days; i++) _day(context, plan, i),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(ChallengeCopy.circle, style: SnapType.body),
                  const SizedBox(height: 4),
                  Text(ChallengeCopy.circleNote, style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
                  const SizedBox(height: 8),
                  FSwitch(
                    key: const Key('challenge-circle'),
                    value: plan.withCircle,
                    semanticsLabel: ChallengeCopy.circle,
                    onChange: (value) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(challengePlan: plan.copyWith(withCircle: value).encode())),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(SnapSpace.s4, 0, SnapSpace.s4, SnapSpace.s5),
            child: SnapButton(
              key: const Key('challenge-mark'),
              label: plan == null ? ChallengeCopy.begin : ChallengeCopy.mark,
              onPress: () => _press(settings, plan),
            ),
          ),
        ],
      ),
    );
  }

  Widget _day(BuildContext context, GentleChallenge plan, int index) {
    final day = DayKey.shiftDate(plan.startDay, index);
    final mark = plan.markFor(day, _now);
    final color = switch (mark) {
      ChallengeMark.marked => SnapPalette.of(context).fasting,
      ChallengeMark.pause => SnapTokens.pause,
      ChallengeMark.ahead => SnapColors.of(context).hairline,
    };
    final label = switch (mark) {
      ChallengeMark.marked => ChallengeCopy.marked,
      ChallengeMark.pause => ChallengeCopy.pause,
      ChallengeMark.ahead => ChallengeCopy.open,
    };
    return Semantics(
      key: Key('challenge-day-$index'),
      button: true,
      label: label,
      child: TapTarget(
        onTap: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(challengePlan: plan.mark(day).encode())),
        child: DecoratedBox(
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: const SizedBox(width: 28, height: 28),
        ),
      ),
    );
  }

  Future<void> _press(Settings settings, GentleChallenge? plan) async {
    final next = plan == null ? GentleChallenge.begin(kind: _kind, days: _days, start: _now) : plan.mark(_now);
    await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(challengePlan: next.encode()));
    if (next.withCircle && settings.circleShare != CircleShare.off) {
      await ref.read(circleStoreProvider).publish(CirclePulse.publish(share: settings.circleShare, status: CircleStatus.finished));
    }
  }
}
