import 'dart:async';
import 'dart:math' as math;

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
    return _tone(context, FScaffold(
      header: FHeader.nested(
        title: const Text('This week'),
        prefixes: [
          FHeaderAction(
            icon: const Icon(FLucideIcons.chevronLeft, size: SnapIcon.header, semanticLabel: 'Back'),
            onPress: () => _leave(context),
          ),
        ],
      ),
      child: _PaletteWash(child: ListView(
        physics: SnapScroll.physics,
        padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s4, SnapInsets.bottom),
        children: [
          if (due)
            _VividCard(
              key: const Key('reflection-offer'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const MicroLabel('Optional'),
                            const SizedBox(height: SnapSpace.s1),
                            Text('A look back', style: SnapType.stageTitle.copyWith(fontSize: 32, color: colors.text)),
                            const SizedBox(height: SnapSpace.s2),
                            Text(
                              '$evening is a quiet time to notice the week. You can skip it.',
                              style: SnapType.body.copyWith(color: colors.text),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: SnapSpace.s3),
                      const _CalmSky(),
                    ],
                  ),
                  const SizedBox(height: SnapSpace.s3),
                  _QuietButton(key: const Key('reflection-open'), label: 'Look back', onPress: () => _open(context, clock)),
                ],
              ),
            )
          else if (saved)
            _VividCard(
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
            _VividCard(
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
          const SizedBox(height: SnapSpace.s3),
          _VividCard(
            key: const Key('reflection-summary'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MicroLabel('The week'),
                const SizedBox(height: SnapSpace.s2),
                WeekGlanceView(glance: glance, gentle: gentle, keyPrefix: 'hub'),
              ],
            ),
          ),
          const SizedBox(height: SnapSpace.s3),
          _VividCard(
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
      )),
    ));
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
    return _tone(context, FScaffold(
      header: FHeader.nested(
        title: const Text('Look back'),
        prefixes: [
          FHeaderAction(
            icon: const Icon(FLucideIcons.chevronLeft, size: SnapIcon.header, semanticLabel: 'Back'),
            onPress: () => _leave(context),
          ),
        ],
      ),
      child: _PaletteWash(child: ListView(
        physics: SnapScroll.physics,
        padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s4, SnapInsets.bottom),
        children: [
          Text(
            'A few quiet questions. Pick what fits. A line is optional.',
            style: SnapType.body.copyWith(color: colors.text),
          ),
          const SizedBox(height: SnapSpace.s4),
          _VividRecess(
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
      )),
    ));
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

/// A full-width action painted from the active palette, not the sage theme primary.
class _QuietButton extends StatefulWidget {
  const _QuietButton({super.key, required this.label, required this.onPress});

  final String label;
  final VoidCallback? onPress;

  @override
  State<_QuietButton> createState() => _QuietButtonState();
}

class _QuietButtonState extends State<_QuietButton> {
  var _held = false;

  void _set(bool held) {
    if (widget.onPress == null || SnapMotion.reduced(context) || _held == held) return;
    setState(() => _held = held);
  }

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final colors = SnapColors.of(context);
    final enabled = widget.onPress != null;
    return LayoutBuilder(
      builder: (context, constraints) {
        final raw = constraints.maxWidth;
        final max = !raw.isFinite ? 280.0 : (raw - 32).clamp(48.0, raw).toDouble();
        return SnapPress(
          enabled: enabled,
          child: Listener(
            onPointerDown: (_) => _set(true),
            onPointerUp: (_) => _set(false),
            onPointerCancel: (_) => _set(false),
            child: AnimatedContainer(
              duration: SnapMotion.span(context, SnapMotion.short),
              curve: SnapMotion.enter,
              decoration: BoxDecoration(
                color: enabled ? palette.fasting : palette.fasting.withValues(alpha: colors.dark ? 0.28 : 0.16),
                borderRadius: BorderRadius.circular(_held ? 28 : 16),
                boxShadow: [
                  BoxShadow(
                    color: palette.fasting.withValues(alpha: enabled ? 0.36 : 0.14),
                    blurRadius: _held ? 10 : 18,
                  ),
                ],
              ),
              child: GestureDetector(
                onTap: widget.onPress,
                behavior: HitTestBehavior.opaque,
                child: Semantics(
                  button: true,
                  enabled: enabled,
                  label: widget.label,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: max),
                          child: Text(
                            widget.label,
                            textAlign: TextAlign.center,
                            style: SnapType.body.copyWith(
                              color: enabled ? palette.ink : colors.label,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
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
    final lines = {for (final line in glance.lines(gentle: gentle)) line.id: line};
    final dots = glance.dots.length == 7 ? glance.dots : List<WeekDot>.filled(7, WeekDot.open);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DayStrip(dots: dots),
        const SizedBox(height: SnapSpace.s3),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _GlanceTile(line: lines['kept']!, icon: FLucideIcons.sun, keyPrefix: keyPrefix, gentle: gentle),
            const SizedBox(width: SnapSpace.s2),
            _GlanceTile(line: lines['rest']!, icon: FLucideIcons.moon, keyPrefix: keyPrefix, gentle: gentle),
          ],
        ),
        const SizedBox(height: SnapSpace.s2),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _GlanceTile(line: lines['plans']!, icon: FLucideIcons.timer, keyPrefix: keyPrefix, gentle: gentle),
            const SizedBox(width: SnapSpace.s2),
            _GlanceTile(line: lines['meals']!, icon: FLucideIcons.utensils, keyPrefix: keyPrefix, gentle: gentle),
          ],
        ),
        const SizedBox(height: SnapSpace.s2),
        _WaterRow(line: lines['water']!, keyPrefix: keyPrefix, gentle: gentle),
      ],
    );
  }
}

class _DayStrip extends StatelessWidget {
  const _DayStrip({required this.dots});

  final List<WeekDot> dots;

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _names = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final colors = SnapColors.of(context);
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Semantics(
              label: '${_names[i]}, ${_word(dots[i])}',
              child: Column(
                children: [
                  Text(_letters[i], style: SnapType.caption.copyWith(color: colors.label)),
                  const SizedBox(height: SnapSpace.s1),
                  _DayDot(key: Key('week-dot-${i + 1}'), state: dots[i], palette: palette),
                ],
              ),
            ),
          ),
      ],
    );
  }

  static String _word(WeekDot state) => switch (state) {
        WeekDot.kept => 'kept',
        WeekDot.rest => 'rest',
        WeekDot.open => 'open',
      };
}

class _DayDot extends StatelessWidget {
  const _DayDot({super.key, required this.state, required this.palette});

  final WeekDot state;
  final SnapPalette palette;

  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      WeekDot.kept => palette.fasting,
      // Sand's meal stop is teal. A rest day stays in the sand tone.
      WeekDot.rest => palette.id == 'sand' ? palette.fasting : palette.meal,
      WeekDot.open => SnapTokens.pause,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: state == WeekDot.kept ? color : color.withValues(alpha: state == WeekDot.rest ? 0.4 : 0.16),
        border: Border.all(color: color, width: state == WeekDot.open ? 1.5 : 2),
      ),
      child: const SizedBox(width: 22, height: 22),
    );
  }
}

class _GlanceTile extends StatelessWidget {
  const _GlanceTile({required this.line, required this.icon, required this.keyPrefix, required this.gentle});

  final GlanceLine line;
  final IconData icon;
  final String keyPrefix;
  final bool gentle;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final ink = line.quiet ? SnapTokens.pause : colors.text;
    final figure = gentle ? SnapType.body.copyWith(fontWeight: FontWeight.w600) : SnapType.displayTimer.copyWith(fontSize: 28, height: 1.05);
    return Expanded(
      child: Semantics(
        label: '${line.label}, ${line.value}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: SnapIcon.row, color: line.quiet ? SnapTokens.pause : palette.fasting),
            const SizedBox(height: SnapSpace.s1),
            Text(line.value, key: Key('$keyPrefix-glance-${line.id}'), style: figure.copyWith(color: ink)),
            Text(line.label, style: SnapType.caption.copyWith(color: colors.label)),
          ],
        ),
      ),
    );
  }
}

class _WaterRow extends StatelessWidget {
  const _WaterRow({required this.line, required this.keyPrefix, required this.gentle});

  final GlanceLine line;
  final String keyPrefix;
  final bool gentle;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final ink = line.quiet ? SnapTokens.pause : colors.text;
    return Semantics(
      label: '${line.label}, ${line.value}',
      child: Row(
        children: [
          Icon(FLucideIcons.droplet, size: SnapIcon.row, color: line.quiet ? SnapTokens.pause : palette.meal),
          const SizedBox(width: SnapSpace.s2),
          Text('Water', style: SnapType.caption.copyWith(color: colors.label)),
          const SizedBox(width: SnapSpace.s2),
          Flexible(
            child: Text(
              line.value,
              key: Key('$keyPrefix-glance-${line.id}'),
              style: (gentle ? SnapType.body : SnapType.figures(SnapType.value)).copyWith(color: ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// A short sunset arc and a moon, drawn from the active palette.
class _CalmSky extends StatelessWidget {
  const _CalmSky();

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    return SizedBox(
      width: 72,
      height: 64,
      child: CustomPaint(painter: _CalmSkyPainter(fasting: palette.fasting, meal: palette.meal)),
    );
  }
}

class _CalmSkyPainter extends CustomPainter {
  const _CalmSkyPainter({required this.fasting, required this.meal});

  final Color fasting;
  final Color meal;

  @override
  void paint(Canvas canvas, Size size) {
    final glow = Color.lerp(fasting, const Color(0xFFFFFFFF), 0.42)!;
    final arc = Rect.fromLTWH(-size.width * 0.1, size.height * 0.42, size.width * 1.2, size.height * 0.9);
    canvas.drawArc(
      arc,
      math.pi,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(colors: [meal.withValues(alpha: 0.25), fasting, glow]).createShader(arc),
    );
    canvas.drawCircle(Offset(size.width * 0.72, size.height * 0.32), 7, Paint()..color = glow.withValues(alpha: 0.95));
  }

  @override
  bool shouldRepaint(_CalmSkyPainter oldDelegate) => oldDelegate.fasting != fasting || oldDelegate.meal != meal;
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
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected ? palette.fasting.withValues(alpha: colors.dark ? 0.28 : 0.16) : const Color(0x00000000),
            borderRadius: BorderRadius.circular(SnapRadius.recess),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: SnapSpace.s1, horizontal: SnapSpace.s2),
            child: Row(
              children: [
                Expanded(child: Text(label, style: SnapType.body.copyWith(color: colors.text))),
                if (selected) Icon(FLucideIcons.check, size: SnapIcon.row, color: palette.fasting),
              ],
            ),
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
              _ToneChip(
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
      child: _VividRecess(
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

/// Forui controls on this route follow the active palette, not the sage primary.
Widget _tone(BuildContext context, Widget child) {
  final dark = SnapCanvas.darkOf(context);
  final palette = SnapPalette.of(context);
  final base = dark ? SnapThemes.dark : SnapThemes.light;
  return FTheme(
    data: FThemeData(
      touch: true,
      debugLabel: 'reflection-${palette.id}',
      colors: base.colors.copyWith(primary: palette.fasting, primaryForeground: palette.ink),
      typography: base.typography,
    ),
    child: child,
  );
}

Color _glow(Color fasting) => Color.lerp(fasting, const Color(0xFFFFFFFF), 0.42)!;

/// Card fill stays on the token. A palette wash, a coloured glow, and a three-stop edge sit on top.
class _VividCard extends StatelessWidget {
  const _VividCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final tint = palette.fasting.withValues(alpha: colors.dark ? 0.18 : 0.10);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(SnapRadius.card),
        boxShadow: [
          BoxShadow(color: palette.fasting.withValues(alpha: colors.dark ? 0.28 : 0.20), blurRadius: 28, spreadRadius: -6),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(SnapRadius.card),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 3,
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: LinearGradient(colors: [_glow(palette.fasting), palette.fasting, palette.meal])),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [tint, colors.card],
                ),
              ),
              child: Padding(padding: const EdgeInsets.all(SnapSpace.s3), child: child),
            ),
          ],
        ),
      ),
    );
  }
}

class _VividRecess extends StatelessWidget {
  const _VividRecess({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(SnapRadius.recess),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(palette.meal.withValues(alpha: colors.dark ? 0.24 : 0.18), colors.recess),
            Color.alphaBlend(palette.fasting.withValues(alpha: colors.dark ? 0.14 : 0.10), colors.recess),
          ],
        ),
      ),
      child: Padding(padding: const EdgeInsets.all(12), child: child),
    );
  }
}

class _ToneChip extends StatelessWidget {
  const _ToneChip({super.key, required this.label, required this.selected, required this.onPress});

  final String label;
  final bool selected;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final colors = SnapColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: TapTarget(
        onTap: onPress,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected ? palette.fasting : palette.fasting.withValues(alpha: colors.dark ? 0.28 : 0.18),
            borderRadius: BorderRadius.circular(SnapRadius.pill),
            border: Border.all(color: selected ? palette.fasting : palette.fasting.withValues(alpha: 0.55)),
            boxShadow: selected
                ? [BoxShadow(color: palette.fasting.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4))]
                : null,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Text(
              label,
              style: SnapType.label.copyWith(
                color: selected ? palette.ink : colors.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Two soft palette circles behind the page. Still when motion is reduced.
class _PaletteWash extends StatefulWidget {
  const _PaletteWash({required this.child});

  final Widget child;

  @override
  State<_PaletteWash> createState() => _PaletteWashState();
}

class _PaletteWashState extends State<_PaletteWash> with SingleTickerProviderStateMixin {
  AnimationController? _drift;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = SnapMotion.reduced(context);
    if (reduce) {
      _drift?.dispose();
      _drift = null;
      return;
    }
    _drift ??= AnimationController(vsync: this, duration: const Duration(seconds: 10))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _drift?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final drift = _drift;
    Widget paint(double t) => CustomPaint(
          painter: _WashPainter(fasting: palette.fasting, meal: palette.meal, t: t),
          child: const SizedBox.expand(),
        );
    return Stack(
      children: [
        Positioned.fill(child: IgnorePointer(child: drift == null ? paint(0.35) : AnimatedBuilder(animation: drift, builder: (context, _) => paint(drift.value)))),
        Positioned.fill(child: widget.child),
      ],
    );
  }
}

class _WashPainter extends CustomPainter {
  const _WashPainter({required this.fasting, required this.meal, required this.t});

  final Color fasting;
  final Color meal;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final a = Offset(size.width * (0.25 + 0.08 * t), size.height * 0.22);
    final b = Offset(size.width * (0.78 - 0.06 * t), size.height * 0.55);
    canvas.drawCircle(a, size.shortestSide * 0.55, Paint()..color = fasting.withValues(alpha: 0.22)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28));
    canvas.drawCircle(b, size.shortestSide * 0.42, Paint()..color = meal.withValues(alpha: 0.16)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 32));
  }

  @override
  bool shouldRepaint(_WashPainter oldDelegate) => oldDelegate.t != t || oldDelegate.fasting != fasting || oldDelegate.meal != meal;
}
