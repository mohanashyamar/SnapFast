import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../data/settings.dart';
import '../domain/anchor_window.dart';
import '../domain/fasting.dart';
import '../platform/haptics.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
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
        const SizedBox(height: SnapSpace.s4),
        WindowTimeline(
          start: settings.fasting.eatingStartMinute,
          eatMinutes: _eatMinutes(settings),
          pin: selected.isEmpty ? settings.eatingStartMinute : settings.anchorMinute,
          onPin: (minute) => _movePin(context, ref, settings, minute),
        ),
        if (selected.isNotEmpty) ...[
          const SizedBox(height: SnapSpace.s3),
          Text(
            AnchorWindow.line(meal: selected, minute: settings.anchorMinute, gentle: gentle),
            key: const Key('anchor-line'),
            style: gentle ? SnapType.body : SnapType.figures(SnapType.body),
          ),
        ],
        const SizedBox(height: SnapSpace.s3),
        Row(
          children: [
            _Step(
              key: selected.isEmpty ? const Key('window-earlier') : const Key('anchor-earlier'),
              icon: FLucideIcons.minus,
              label: 'Earlier',
              onTap: () => selected.isEmpty ? _slideWindow(context, ref, settings, -60) : _nudge(context, ref, settings, -1),
            ),
            const SizedBox(width: SnapSpace.s2),
            _Step(
              key: selected.isEmpty ? const Key('window-later') : const Key('anchor-later'),
              icon: FLucideIcons.plus,
              label: 'Later',
              onTap: () => selected.isEmpty ? _slideWindow(context, ref, settings, 60) : _nudge(context, ref, settings, 1),
            ),
            if (selected.isNotEmpty) ...[
              const SizedBox(width: SnapSpace.s2),
              Expanded(
                child: SnapButton(
                  key: const Key('anchor-shift-today'),
                  variant: .outline,
                  label: shifted ? 'Usual window' : 'Shift today',
                  onPress: () => _shift(context, ref, settings, shifted),
                ),
              ),
            ],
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
    );
  }

  int _eatMinutes(Settings settings) {
    final hours = FastingEngine.fastHours(settings.fasting);
    return (24 - hours) * 60;
  }

  void _movePin(BuildContext context, WidgetRef ref, Settings settings, int minute) {
    unawaited(SnapHaptics.selection(context, enabled: settings.haptics));
    if (settings.anchorMeal.isEmpty) {
      unawaited(ref.read(settingsProvider.notifier).patch((s) => s.copyWith(eatingStartMinute: minute)));
      return;
    }
    unawaited(ref.read(settingsProvider.notifier).patch((s) => s.copyWith(anchorMinute: minute, anchorShiftMinutes: 0, anchorShiftDay: 0)));
  }

  void _slideWindow(BuildContext context, WidgetRef ref, Settings settings, int delta) {
    unawaited(SnapHaptics.selection(context, enabled: settings.haptics));
    unawaited(ref.read(settingsProvider.notifier).patch((s) => s.copyWith(eatingStartMinute: AnchorWindow.mod(s.eatingStartMinute + delta))));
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

class _Step extends StatelessWidget {
  const _Step({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Semantics(
      button: true,
      label: label,
      child: TapTarget(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: colors.hairline),
            borderRadius: BorderRadius.circular(SnapRadius.pill),
          ),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(icon, size: SnapIcon.row, color: colors.text),
          ),
        ),
      ),
    );
  }
}

/// A day as one bar. Fasting and eating use the palette. The pin is the meal.
class WindowTimeline extends StatelessWidget {
  const WindowTimeline({super.key, required this.start, required this.eatMinutes, required this.pin, required this.onPin});

  final int start;
  final int eatMinutes;
  final int pin;
  final ValueChanged<int> onPin;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final colors = SnapColors.of(context);
    return Semantics(
      slider: true,
      label: 'Eating window',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return GestureDetector(
            key: const Key('window-timeline'),
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) => onPin(_minute(details.localPosition.dx, width)),
            onHorizontalDragUpdate: (details) => onPin(_minute(details.localPosition.dx, width)),
            child: SizedBox(
              height: 56,
              width: width,
              child: CustomPaint(
                painter: _TimelinePainter(
                  start: start,
                  eat: eatMinutes,
                  pin: pin,
                  fasting: palette.fasting,
                  meal: palette.meal,
                  ink: palette.ink,
                  card: colors.card,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  int _minute(double dx, double width) {
    if (width <= 0) return 0;
    final raw = dx.clamp(0, width) / width * 1440;
    return AnchorWindow.mod((raw / 30).round() * 30);
  }
}

class _TimelinePainter extends CustomPainter {
  _TimelinePainter({
    required this.start,
    required this.eat,
    required this.pin,
    required this.fasting,
    required this.meal,
    required this.ink,
    required this.card,
  });

  final int start;
  final int eat;
  final int pin;
  final Color fasting;
  final Color meal;
  final Color ink;
  final Color card;

  @override
  void paint(Canvas canvas, Size size) {
    final bar = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, (size.height - 16) / 2, size.width, 16),
      const Radius.circular(8),
    );
    canvas.drawRRect(bar, Paint()..color = fasting.withValues(alpha: 0.45));
    if (eat > 0 && eat < 1440) {
      final paint = Paint()..color = meal;
      final end = start + eat;
      if (end <= 1440) {
        canvas.drawRRect(_span(size, start, end), paint);
      } else {
        canvas.drawRRect(_span(size, start, 1440), paint);
        canvas.drawRRect(_span(size, 0, end - 1440), paint);
      }
    }
    final cx = (AnchorWindow.mod(pin) / 1440) * size.width;
    final center = Offset(cx.clamp(10, size.width - 10), size.height / 2);
    canvas.drawCircle(center, 11, Paint()..color = ink);
    canvas.drawCircle(center, 6, Paint()..color = card);
  }

  RRect _span(Size size, int from, int to) {
    final left = from / 1440 * size.width;
    final right = to / 1440 * size.width;
    return RRect.fromRectAndRadius(
      Rect.fromLTRB(left, (size.height - 16) / 2, right, (size.height + 16) / 2),
      const Radius.circular(8),
    );
  }

  @override
  bool shouldRepaint(_TimelinePainter oldDelegate) =>
      oldDelegate.start != start || oldDelegate.eat != eat || oldDelegate.pin != pin || oldDelegate.fasting != fasting || oldDelegate.meal != meal;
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
