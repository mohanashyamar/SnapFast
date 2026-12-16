import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../data/db.dart';
import '../data/settings.dart';
import '../domain/fasting.dart';
import '../domain/pebbles.dart';
import '../domain/rhythm_plan.dart';
import '../domain/week_reflection.dart';
import '../platform/haptics.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/snap_motion.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';

/// One row on Me. The rest of the feature lives on its own route.
class ReflectionEntry extends StatelessWidget {
  const ReflectionEntry({super.key});

  @override
  Widget build(BuildContext context) {
    return SnapNavRow(
      key: const Key('reflection-entry'),
      icon: FLucideIcons.bookOpen,
      title: 'Weekly reflection',
      subtitle: 'An optional look back',
      onTap: () {
        final router = GoRouter.maybeOf(context);
        if (router == null) return;
        router.go('/me/reflection');
      },
    );
  }
}

class ReflectionPage extends ConsumerWidget {
  const ReflectionPage({super.key, this.now});

  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final clock = now ?? DateTime.now();
    final gentle = settings.hideNumbers;
    final raw = settings.reflection;
    final glance = _glance(ref, settings, clock);
    final due = WeekReflectionBook.offer(now: clock, raw: raw);
    final saved = WeekReflectionBook.hasWeek(raw, WeekReflectionBook.weekKeyFor(clock));
    final evening = WeekReflectionBook.eveningName(WeekReflectionBook.weekdayOf(raw));
    final past = WeekReflectionBook.entries(raw);
    final colors = SnapColors.of(context);
    return FScaffold(
      header: FHeader.nested(
        title: const Text('This week'),
        prefixes: [
          FHeaderAction(
            icon: const Icon(FLucideIcons.chevronLeft, size: SnapIcon.header, semanticLabel: 'Back'),
            onPress: () => _leave(context),
          ),
        ],
      ),
      child: ListView(
        physics: SnapScroll.physics,
        padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s4, SnapInsets.bottom),
        children: [
          if (due)
            HairlineCard(
              key: const Key('reflection-offer'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const MicroLabel('Optional'),
                  const SizedBox(height: SnapSpace.s2),
                  Text('A look back', style: SnapType.sectionTitle.copyWith(color: colors.text)),
                  const SizedBox(height: SnapSpace.s2),
                  Text(
                    '$evening is a quiet time to notice the week. You can skip it. Nothing is marked against you.',
                    style: SnapType.body.copyWith(color: colors.text),
                  ),
                  const SizedBox(height: SnapSpace.s4),
                  _QuietButton(key: const Key('reflection-open'), label: 'Look back', onPress: () => _open(context, clock)),
                ],
              ),
            )
          else if (saved)
            HairlineCard(
              key: const Key('reflection-saved'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Saved on this phone.', style: SnapType.body.copyWith(color: colors.text)),
                  const SizedBox(height: SnapSpace.s2),
                  Text('It can stay here.', style: SnapType.caption.copyWith(color: colors.label)),
                  const SizedBox(height: SnapSpace.s4),
                  _QuietButton(key: const Key('reflection-open'), label: 'Revise this week', onPress: () => _open(context, clock)),
                ],
              ),
            )
          else
            HairlineCard(
              key: const Key('reflection-anytime'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'The usual time is $evening. Looking now is fine, and skipping is fine.',
                    style: SnapType.body.copyWith(color: colors.text),
                  ),
                  const SizedBox(height: SnapSpace.s4),
                  _QuietButton(key: const Key('reflection-open'), label: 'Look back', onPress: () => _open(context, clock)),
                ],
              ),
            ),
          const SizedBox(height: SnapSpace.s4),
          HairlineCard(
            key: const Key('reflection-summary'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MicroLabel('The week'),
                const SizedBox(height: SnapSpace.s2),
                Text(
                  glance.span < 7 ? 'These are the days so far.' : 'The days of this week.',
                  style: SnapType.caption.copyWith(color: colors.label),
                ),
                const SizedBox(height: SnapSpace.s3),
                WeekGlanceView(glance: glance, gentle: gentle, keyPrefix: 'hub'),
              ],
            ),
          ),
          const SizedBox(height: SnapSpace.s4),
          HairlineCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MicroLabel('Usual evening'),
                const SizedBox(height: SnapSpace.s2),
                Text(
                  'The offer shows on this evening. Any day is fine.',
                  style: SnapType.body.copyWith(color: colors.text),
                ),
                const SizedBox(height: SnapSpace.s3),
                for (var day = DateTime.monday; day <= DateTime.sunday; day++)
                  _DayChoice(
                    key: Key('reflection-day-$day'),
                    label: _dayName(day),
                    selected: WeekReflectionBook.weekdayOf(raw) == day,
                    onPress: () {
                      unawaited(SnapHaptics.selection(context, enabled: settings.haptics));
                      unawaited(ref.read(settingsProvider.notifier).patch(
                            (current) => current.copyWith(reflection: WeekReflectionBook.setWeekday(current.reflection, day)),
                          ));
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: SnapSpace.s4),
          const MicroLabel('Past looks'),
          const SizedBox(height: SnapSpace.s2),
          if (past.isEmpty)
            Text(
              'No look-back yet. It can wait.',
              key: const Key('reflection-history-empty'),
              style: SnapType.body.copyWith(color: colors.label),
            )
          else
            for (final entry in past) ...[
              _PastLook(entry: entry, now: clock, gentle: gentle),
              const SizedBox(height: SnapSpace.s3),
            ],
        ],
      ),
    );
  }

  void _open(BuildContext context, DateTime clock) {
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    router.push('/me/reflection/write?week=${WeekReflectionBook.weekKeyFor(clock)}');
  }
}

class ReflectionWritePage extends ConsumerStatefulWidget {
  const ReflectionWritePage({super.key, this.weekKey, this.now});

  final String? weekKey;
  final DateTime? now;

  @override
  ConsumerState<ReflectionWritePage> createState() => _ReflectionWritePageState();
}

class _ReflectionWritePageState extends ConsumerState<ReflectionWritePage> {
  final note = TextEditingController();
  late final String week;
  String good = '';
  String hard = '';
  String intention = '';

  @override
  void initState() {
    super.initState();
    final clock = widget.now ?? DateTime.now();
    week = widget.weekKey ?? WeekReflectionBook.weekKeyFor(clock);
    final existing = WeekReflectionBook.entries(ref.read(settingsProvider).reflection).where((entry) => entry.weekKey == week);
    if (existing.isNotEmpty) {
      final entry = existing.first;
      good = entry.good;
      hard = entry.hard;
      intention = entry.intention;
      note.text = entry.note;
    }
    note.addListener(_noteChanged);
  }

  void _noteChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    note.removeListener(_noteChanged);
    note.dispose();
    super.dispose();
  }

  bool get ready => good.isNotEmpty || hard.isNotEmpty || intention.isNotEmpty || note.text.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final clock = widget.now ?? DateTime.now();
    final gentle = settings.hideNumbers;
    final glance = _glance(ref, settings, clock);
    final colors = SnapColors.of(context);
    return FScaffold(
      header: FHeader.nested(
        title: const Text('Look back'),
        prefixes: [
          FHeaderAction(
            icon: const Icon(FLucideIcons.chevronLeft, size: SnapIcon.header, semanticLabel: 'Back'),
            onPress: () => _leave(context),
          ),
        ],
      ),
      child: ListView(
        physics: SnapScroll.physics,
        padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s4, SnapInsets.bottom),
        children: [
          Text(
            'A few quiet questions. Pick what fits. A line is optional.',
            style: SnapType.body.copyWith(color: colors.text),
          ),
          const SizedBox(height: SnapSpace.s4),
          RecessedBox(
            child: WeekGlanceView(glance: glance, gentle: gentle, keyPrefix: 'write'),
          ),
          const SizedBox(height: SnapSpace.s4),
          _Prompt(
            group: 'good',
            title: 'What felt good',
            chips: WeekReflectionBook.goodChips,
            selected: good,
            onPick: (label) => _pick(settings.haptics, () => good = good == label ? '' : label),
          ),
          const SizedBox(height: SnapSpace.s4),
          _Prompt(
            group: 'hard',
            title: 'What was hard',
            chips: WeekReflectionBook.hardChips,
            selected: hard,
            onPick: (label) => _pick(settings.haptics, () => hard = hard == label ? '' : label),
          ),
          const SizedBox(height: SnapSpace.s4),
          _Prompt(
            group: 'next',
            title: 'One small intention',
            chips: WeekReflectionBook.intentionChips,
            selected: intention,
            onPick: (label) => _pick(settings.haptics, () => intention = intention == label ? '' : label),
          ),
          const SizedBox(height: SnapSpace.s4),
          Text('Anything else, if you like', style: SnapType.body.copyWith(color: colors.text)),
          const SizedBox(height: SnapSpace.s2),
          FTextField(
            key: const Key('reflection-note'),
            control: .managed(controller: note),
            label: const Text('Note'),
            maxLines: 3,
          ),
          const SizedBox(height: SnapSpace.s2),
          Text('A short line is enough.', style: SnapType.caption.copyWith(color: colors.label)),
          const SizedBox(height: SnapSpace.s4),
          _QuietButton(
            key: const Key('reflection-save'),
            label: 'Save on this phone',
            onPress: ready ? _save : null,
          ),
        ],
      ),
    );
  }

  void _pick(bool haptics, VoidCallback change) {
    unawaited(SnapHaptics.selection(context, enabled: haptics));
    setState(change);
  }

  Future<void> _save() async {
    final entry = WeekReflection(
      weekKey: week,
      good: good,
      hard: hard,
      intention: intention,
      note: note.text,
    );
    await ref.read(settingsProvider.notifier).patch(
          (current) => current.copyWith(reflection: WeekReflectionBook.save(current.reflection, entry)),
        );
    await _keepReflectedPebble(ref);
    if (!mounted) return;
    await SnapHaptics.light(context, enabled: ref.read(settingsProvider).haptics);
    if (!mounted) return;
    _leave(context);
  }
}

/// A full-width action. Large touch size is 48 dp.
class _QuietButton extends StatelessWidget {
  const _QuietButton({super.key, required this.label, required this.onPress});

  final String label;
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final raw = constraints.maxWidth;
        final max = !raw.isFinite ? 280.0 : (raw - 32).clamp(48.0, raw).toDouble();
        return SnapPress(
          enabled: onPress != null,
          child: FButton(
            size: .lg,
            mainAxisSize: .max,
            onPress: onPress,
            semanticsLabel: label,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: max),
              child: Text(label, textAlign: TextAlign.center),
            ),
          ),
        );
      },
    );
  }
}

class WeekGlanceView extends StatelessWidget {
  const WeekGlanceView({super.key, required this.glance, required this.gentle, this.keyPrefix = 'glance'});

  final WeekGlance glance;
  final bool gentle;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final lines = glance.lines(gentle: gentle);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < lines.length; i++) ...[
          if (i > 0) const SizedBox(height: SnapSpace.s3),
          Semantics(
            label: '${lines[i].label}, ${lines[i].value}',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(lines[i].label, style: SnapType.caption.copyWith(color: colors.label)),
                const SizedBox(height: SnapSpace.s1),
                Text(
                  lines[i].value,
                  key: Key('$keyPrefix-glance-${lines[i].id}'),
                  style: (gentle ? SnapType.body : SnapType.figures(SnapType.value)).copyWith(
                    color: lines[i].quiet ? SnapTokens.pause : colors.text,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _DayChoice extends StatelessWidget {
  const _DayChoice({super.key, required this.label, required this.selected, required this.onPress});

  final String label;
  final bool selected;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: TapTarget(
        onTap: onPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: SnapSpace.s1),
          child: Row(
            children: [
              Expanded(child: Text(label, style: SnapType.body.copyWith(color: colors.text))),
              if (selected) Icon(FLucideIcons.check, size: SnapIcon.row, color: palette.fasting),
            ],
          ),
        ),
      ),
    );
  }
}

class _Prompt extends StatelessWidget {
  const _Prompt({required this.group, required this.title, required this.chips, required this.selected, required this.onPick});

  final String group;
  final String title;
  final List<String> chips;
  final String selected;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: SnapType.sectionTitle.copyWith(color: colors.text)),
        const SizedBox(height: SnapSpace.s3),
        Wrap(
          spacing: SnapSpace.s2,
          runSpacing: SnapSpace.s2,
          children: [
            for (final chip in chips)
              PillButton(
                key: Key('chip-$group-$chip'),
                label: chip,
                selected: selected == chip,
                onPress: () => onPick(chip),
              ),
          ],
        ),
      ],
    );
  }
}

class _PastLook extends StatelessWidget {
  const _PastLook({required this.entry, required this.now, required this.gentle});

  final WeekReflection entry;
  final DateTime now;
  final bool gentle;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final lines = <String>[
      if (entry.good.isNotEmpty) 'Felt good · ${entry.good}',
      if (entry.hard.isNotEmpty) 'Hard · ${entry.hard}',
      if (entry.intention.isNotEmpty) 'Next · ${entry.intention}',
      if (entry.note.isNotEmpty) entry.note,
    ];
    return Semantics(
      label: WeekReflectionBook.listTitle(entry, now: now, gentle: gentle),
      child: RecessedBox(
        key: Key('reflection-past-${entry.weekKey}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              WeekReflectionBook.listTitle(entry, now: now, gentle: gentle),
              style: gentle ? SnapType.body.copyWith(color: colors.text) : SnapType.figures(SnapType.body.copyWith(color: colors.text)),
            ),
            for (final line in lines) ...[
              const SizedBox(height: SnapSpace.s1),
              Text(line, style: SnapType.caption.copyWith(color: colors.label)),
            ],
          ],
        ),
      ),
    );
  }
}

WeekGlance _glance(WidgetRef ref, Settings settings, DateTime clock) {
  final meals = ref.watch(mealsProvider).value ?? const <MealRow>[];
  final fasts = ref.watch(fastsProvider).value ?? const <FastRow>[];
  final water = ref.watch(waterProvider).value ?? const <WaterRow>[];
  return WeekGlance.compute(
    clock: clock,
    meals: [
      for (final meal in meals) MealStamp(timestampMs: meal.timestamp, calories: meal.calories, withinWindow: meal.withinWindow),
    ],
    fasts: [for (final fast in fasts) (startMs: fast.startMs, endMs: fast.endMs, targetHours: fast.targetHours)],
    water: [for (final drop in water) (timestamp: drop.timestamp, ml: drop.ml)],
    fasting: settings.fasting,
    hideCalorieMiss: settings.hideNumbers,
    restDays: RhythmPlan.dates(settings.restDays),
    repairedDays: settings.repairedDays,
    waterTarget: settings.waterTarget,
  );
}

String _dayName(int weekday) {
  const names = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  return names[weekday.clamp(1, 7) - 1];
}

Future<void> _keepReflectedPebble(WidgetRef ref) async {
  final settings = ref.read(settingsProvider);
  if (settings.faith || !WeekReflectionBook.earned(settings.reflection)) return;
  final db = ref.read(dbProvider);
  final owned = (await db.allMilestones()).map((row) => row.id).toSet();
  const facts = PebbleFacts(
    hadFast: false,
    meals: 0,
    steadyTotal: 0,
    goodThisWeek: 0,
    waterGoalDays: 0,
    rested: false,
    cameBack: false,
    plansKept: 0,
    reflected: true,
    stretchDone: false,
    cheered: false,
  );
  if (!PebbleBook.newlyEarned(faith: false, facts: facts, already: owned).contains('reflected')) return;
  final at = DateTime.now().millisecondsSinceEpoch;
  await db.unlockMilestone('reflected', at);
  PebbleSession.offer(const ['reflected']);
}

void _leave(BuildContext context) {
  final router = GoRouter.maybeOf(context);
  if (router != null && router.canPop()) {
    router.pop();
    return;
  }
  final navigator = Navigator.maybeOf(context);
  if (navigator != null && navigator.canPop()) navigator.pop();
}
