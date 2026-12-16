import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../data/db.dart';
import '../domain/day.dart';
import '../domain/fasting.dart';
import '../domain/lessons.dart';
import '../domain/starter_program.dart';
import '../domain/surface_copy.dart';
import '../platform/haptics.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import 'me_pages.dart';

class LessonReader extends StatelessWidget {
  const LessonReader({super.key, required this.lesson, required this.gentle, required this.faith});

  final Lesson lesson;
  final bool gentle;
  final bool faith;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s4, SnapSpace.s6),
      children: [
        Icon(FLucideIcons.bookOpen, size: SnapIcon.header, color: SnapPalette.of(context).fasting),
        const SizedBox(height: SnapSpace.s3),
        Text(lesson.title, style: SnapType.stageTitle.copyWith(color: colors.text)),
        const SizedBox(height: SnapSpace.s3),
        Text(LessonBook.text(lesson, gentle: gentle, faith: faith), style: SnapType.body.copyWith(color: colors.text)),
        const SizedBox(height: SnapSpace.s4),
        HairlineCard(
          padding: const EdgeInsets.all(SnapSpace.s3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(FLucideIcons.shield, size: SnapIcon.row, color: colors.label),
              const SizedBox(width: SnapSpace.s3),
              Expanded(child: Text(LessonBook.disclaimer, style: SnapType.caption.copyWith(color: colors.label))),
            ],
          ),
        ),
      ],
    );
  }
}

class LessonsPage extends ConsumerStatefulWidget {
  const LessonsPage({super.key, this.source});

  /// Override in tests. Production reads the bundled asset.
  final Future<String> Function()? source;

  @override
  ConsumerState<LessonsPage> createState() => _LessonsPageState();
}

class _LessonsPageState extends ConsumerState<LessonsPage> {
  List<Lesson> _lessons = const [];
  var _loading = true;
  var _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(LessonsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) unawaited(_load());
  }

  Future<void> _load() async {
    if (mounted) setState(() { _loading = true; _failed = false; });
    try {
      final raw = await (widget.source ?? _bundled)();
      final parsed = LessonBook.parse(raw);
      if (!mounted) return;
      setState(() { _lessons = parsed; _loading = false; });
    } catch (_) {
      if (!mounted) return;
      setState(() { _failed = true; _loading = false; _lessons = const []; });
    }
  }

  static Future<String> _bundled() => rootBundle.loadString('assets/lessons.json');

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final colors = SnapColors.of(context);
    final now = DateTime.now();
    final start = settings.lessonsStartMs > 0 ? DateTime.fromMillisecondsSinceEpoch(settings.lessonsStartMs) : null;
    final open = LessonBook.unlocked(start: start, now: now, total: _lessons.length);
    return MePage(
      title: SurfaceCopy.lessonsTitle,
      children: [
        Text(SurfaceCopy.lessonsIntro, style: SnapType.body.copyWith(color: colors.label)),
        const SizedBox(height: SnapSpace.s2),
        Text(LessonBook.disclaimer, style: SnapType.caption.copyWith(color: colors.label)),
        const SizedBox(height: SnapSpace.s4),
        if (_loading) const LessonStatus(icon: FLucideIcons.hourglass, message: SurfaceCopy.lessonsLoading),
        if (_failed)
          LessonStatus(
            icon: FLucideIcons.circleAlert,
            message: SurfaceCopy.lessonsFailed,
            actionKey: const Key('lessons-retry'),
            action: SurfaceCopy.lessonsRetry,
            onAction: () => unawaited(_load()),
          ),
        if (!_loading && !_failed && _lessons.isEmpty) const LessonStatus(icon: FLucideIcons.bookOpen, message: SurfaceCopy.lessonsEmpty),
        for (var i = 0; i < _lessons.length; i++)
          LessonTile(
            index: i,
            lesson: _lessons[i],
            unlocked: i < open,
            onOpen: i < open
                ? () async {
                    await HapticsService.play(context, SnapHaptic.selection, enabled: settings.haptics);
                    if (settings.lessonsStartMs == 0) {
                      await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(lessonsStartMs: DateTime(now.year, now.month, now.day).millisecondsSinceEpoch));
                    }
                    if (!context.mounted) return;
                    await showSnapSheet<void>(
                      context: context,
                      title: SurfaceCopy.lessonSheet,
                      expand: true,
                      child: LessonReader(lesson: _lessons[i], gentle: settings.gentle, faith: settings.faith),
                    );
                  }
                : null,
          ),
      ],
    );
  }
}

class LessonStatus extends StatelessWidget {
  const LessonStatus({super.key, required this.icon, required this.message, this.action, this.actionKey, this.onAction});

  final IconData icon;
  final String message;
  final String? action;
  final Key? actionKey;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return HairlineCard(
      padding: const EdgeInsets.all(SnapSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: SnapIcon.header, color: SnapPalette.of(context).fasting),
          const SizedBox(height: SnapSpace.s3),
          Text(message, style: SnapType.body.copyWith(color: colors.text)),
          if (action != null && onAction != null) ...[
            const SizedBox(height: SnapSpace.s3),
            SnapButton(key: actionKey, label: action!, variant: .outline, onPress: onAction),
          ],
        ],
      ),
    );
  }
}

class LessonTile extends StatelessWidget {
  const LessonTile({super.key, required this.index, required this.lesson, required this.unlocked, required this.onOpen});

  final int index;
  final Lesson lesson;
  final bool unlocked;
  final Future<void> Function()? onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final caption = unlocked ? SurfaceCopy.lessonsOpen : SurfaceCopy.lessonsLater;
    return Padding(
      padding: const EdgeInsets.only(bottom: SnapSpace.s2),
      child: Semantics(
        button: unlocked,
        enabled: unlocked,
        label: '${lesson.title}. $caption',
        excludeSemantics: true,
        child: TapTarget(
          key: Key('lesson-$index'),
          onTap: onOpen == null ? null : () => unawaited(onOpen!()),
          child: HairlineCard(
            padding: const EdgeInsets.all(SnapSpace.s3),
            child: Row(
              children: [
                Icon(unlocked ? FLucideIcons.bookOpen : FLucideIcons.lock, size: SnapIcon.row, color: unlocked ? SnapPalette.of(context).fasting : colors.label),
                const SizedBox(width: SnapSpace.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(lesson.title, style: SnapType.body.copyWith(color: colors.text)),
                      Text(caption, style: SnapType.caption.copyWith(color: colors.label)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ProgramPage extends ConsumerWidget {
  const ProgramPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final fasts = ref.watch(fastsProvider);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = settings.programStartMs > 0 ? DateTime.fromMillisecondsSinceEpoch(settings.programStartMs) : today;
    final day = settings.programOn
        ? StarterProgram.dayIndex(start: start, now: now, paused: settings.programPaused, holdDay: settings.programHoldDay)
        : 0;
    final goal = FastingEngine.fastHours(settings.fasting);
    final hours = StarterProgram.hours(day: day, goalHours: goal, ease: settings.programEase);
    final logged = <int>{
      for (final row in fasts.value ?? const <FastRow>[])
        () {
          final at = DateTime.fromMillisecondsSinceEpoch(row.startMs);
          return at.year * 10000 + at.month * 100 + at.day;
        }(),
    };
    final colors = SnapColors.of(context);
    final line = settings.programOn
        ? StarterProgram.line(hours: hours, goal: goal, gentle: settings.gentle, faith: settings.faith)
        : SurfaceCopy.programOff;
    return MePage(
      title: SurfaceCopy.programTitle,
      children: [
        HairlineCard(
          padding: const EdgeInsets.all(SnapSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(FLucideIcons.calendar, size: SnapIcon.row, color: SnapPalette.of(context).fasting),
                  const SizedBox(width: SnapSpace.s3),
                  Expanded(child: Text(settings.programOn ? line : SurfaceCopy.programEmpty, style: SnapType.body.copyWith(color: colors.text))),
                ],
              ),
              if (settings.programOn) ...[
                const SizedBox(height: SnapSpace.s2),
                Text(StarterProgram.tip(day, gentle: settings.gentle, faith: settings.faith), style: SnapType.caption.copyWith(color: colors.label)),
                if (settings.programPaused) ...[
                  const SizedBox(height: SnapSpace.s2),
                  Text(SurfaceCopy.programHeld, style: SnapType.caption.copyWith(color: SnapTokens.pause)),
                ],
              ],
            ],
          ),
        ),
        const SizedBox(height: SnapSpace.s3),
        if (fasts.isLoading) Text(SurfaceCopy.programLoading, style: SnapType.caption.copyWith(color: colors.label)),
        if (fasts.hasError) Text(SurfaceCopy.programFailed, style: SnapType.caption.copyWith(color: colors.label)),
        if (settings.programOn && !fasts.isLoading)
          Wrap(
            spacing: SnapSpace.s1,
            runSpacing: SnapSpace.s1,
            children: [
              for (var i = 0; i < StarterProgram.length; i++)
                ProgramDayMark(
                  index: i,
                  mark: _mark(context, i: i, start: DateTime(start.year, start.month, start.day), logged: logged, today: today, current: day, paused: settings.programPaused, gentle: settings.gentle),
                  onTap: () => _openDay(context, ref, i: i, goal: goal, current: day),
                ),
            ],
          ),
        const SizedBox(height: SnapSpace.s4),
        SnapButton(
          key: const Key('program-toggle'),
          label: settings.programOn ? SurfaceCopy.programLeave : SurfaceCopy.programStart,
          onPress: () {
            unawaited(HapticsService.play(context, SnapHaptic.confirm, enabled: settings.haptics));
            unawaited(ref.read(settingsProvider.notifier).patch((s) => s.copyWith(
                  programOn: !s.programOn,
                  programStartMs: s.programStartMs == 0 ? today.millisecondsSinceEpoch : s.programStartMs,
                )));
          },
        ),
        if (settings.programOn) ...[
          const SizedBox(height: SnapSpace.s2),
          SnapButton(
            key: const Key('program-ease'),
            label: SurfaceCopy.programEase,
            variant: .outline,
            onPress: () {
              unawaited(HapticsService.play(context, SnapHaptic.light, enabled: settings.haptics));
              unawaited(ref.read(settingsProvider.notifier).patch((s) => s.copyWith(programEase: s.programEase == 0 ? 1 : 0)));
            },
          ),
          const SizedBox(height: SnapSpace.s2),
          if (!settings.programPaused)
            SnapButton(
              key: const Key('program-hold'),
              label: SurfaceCopy.programHold,
              variant: .outline,
              onPress: () {
                unawaited(HapticsService.play(context, SnapHaptic.light, enabled: settings.haptics));
                unawaited(ref.read(settingsProvider.notifier).patch((s) => s.copyWith(programPaused: true, programHoldDay: day)));
              },
            ),
          if (settings.programPaused)
            SnapButton(
              key: const Key('program-resume'),
              label: SurfaceCopy.programResume,
              variant: .outline,
              onPress: () {
                unawaited(HapticsService.play(context, SnapHaptic.confirm, enabled: settings.haptics));
                final restart = DayKey.shift(today, -settings.programHoldDay);
                unawaited(ref.read(settingsProvider.notifier).patch((s) => s.copyWith(programPaused: false, programStartMs: restart.millisecondsSinceEpoch)));
              },
            ),
        ],
        const SizedBox(height: SnapSpace.s2),
        SnapButton(key: const Key('program-timer'), label: SurfaceCopy.programTimer, variant: .ghost, onPress: () => context.go('/timer')),
        const SizedBox(height: SnapSpace.s2),
        SnapButton(key: const Key('program-lesson'), label: SurfaceCopy.programLesson, variant: .ghost, onPress: () => context.go('/me/lessons')),
      ],
    );
  }

  ProgramMark _mark(
    BuildContext context, {
    required int i,
    required DateTime start,
    required Set<int> logged,
    required DateTime today,
    required int current,
    required bool paused,
    required bool gentle,
  }) {
    final at = DayKey.shift(DateTime(start.year, start.month, start.day), i);
    final stamp = at.year * 10000 + at.month * 100 + at.day;
    final past = at.isBefore(today) && !paused;
    final missed = StarterProgram.missed(past: past, logged: logged.contains(stamp));
    final colors = SnapColors.of(context);
    final accent = SnapPalette.of(context).fasting;
    final filled = missed || i == current || logged.contains(stamp);
    final tone = missed ? SnapTokens.pause : (filled ? accent : colors.hairline);
    final String label;
    if (gentle) {
      label = i == current ? SurfaceCopy.programToday : (missed ? SurfaceCopy.programQuiet : SurfaceCopy.programAhead);
    } else if (missed) {
      label = SurfaceCopy.programDayMissed(i + 1);
    } else {
      label = SurfaceCopy.programDay(i + 1);
    }
    return ProgramMark(tone: tone, filled: filled, label: label);
  }

  Future<void> _openDay(BuildContext context, WidgetRef ref, {required int i, required int goal, required int current}) async {
    final settings = ref.read(settingsProvider);
    await HapticsService.play(context, SnapHaptic.selection, enabled: settings.haptics);
    if (!context.mounted) return;
    final ease = i == current ? settings.programEase : 0;
    final hours = StarterProgram.hours(day: i, goalHours: goal, ease: ease);
    await showSnapSheet<void>(
      context: context,
      title: SurfaceCopy.programDaySheet,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(StarterProgram.line(hours: hours, goal: goal, gentle: settings.gentle, faith: settings.faith), style: SnapType.body.copyWith(color: SnapColors.of(context).text)),
          const SizedBox(height: SnapSpace.s2),
          Text(StarterProgram.tip(i, gentle: settings.gentle, faith: settings.faith), style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
        ],
      ),
    );
  }
}

class ProgramMark {
  const ProgramMark({required this.tone, required this.filled, required this.label});

  final Color tone;
  final bool filled;
  final String label;
}

class ProgramDayMark extends StatelessWidget {
  const ProgramDayMark({super.key, required this.index, required this.mark, required this.onTap});

  final int index;
  final ProgramMark mark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Semantics(
      button: true,
      label: mark.label,
      excludeSemantics: true,
      child: TapTarget(
        key: Key('program-day-$index'),
        onTap: onTap,
        child: Center(
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: mark.filled ? mark.tone : colors.card,
              shape: BoxShape.circle,
              border: Border.all(color: mark.tone),
            ),
          ),
        ),
      ),
    );
  }
}
