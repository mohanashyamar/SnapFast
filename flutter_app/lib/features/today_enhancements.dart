import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/settings.dart';
import '../domain/fasting.dart';
import '../platform/haptics.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import '../widgets/enhanced_buttons.dart';

/// One-tap manual fasts for the standard tone. Gentle and faith stay on the window they already chose.
class QuickFastPresets extends ConsumerWidget {
  const QuickFastPresets({super.key, this.now});

  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    if (settings.faith || settings.gentle || settings.gentleSupport || settings.pregnant) {
      return const SizedBox.shrink();
    }
    final clock = now ?? DateTime.now();
    final status = FastingEngine.status(settings.fasting, clock);
    if (status.manualFast) return const SizedBox.shrink();

    return HairlineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const MicroLabel('Quick fast'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final hours in const [16, 18, 20])
                EnhancedPillButton(
                  label: '$hours hours',
                  onPress: () => _start(ref, context, hours, settings, clock),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _start(WidgetRef ref, BuildContext context, int hours, Settings settings, DateTime clock) {
    unawaited(HapticsService.play(context, SnapHaptic.medium, enabled: settings.haptics));
    final protocol = switch (hours) {
      16 => '16:8',
      18 => '18:6',
      _ => 'custom',
    };
    ref.read(settingsProvider.notifier).patch((s) => s.copyWith(
          protocolId: protocol,
          customFastHours: hours,
          activeFastStartMs: clock.millisecondsSinceEpoch,
        ));
  }
}

/// Shifts a running fast's start, which moves the projected end with it.
class FastTimeAdjust extends ConsumerWidget {
  const FastTimeAdjust({super.key, this.now});

  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final clock = now ?? DateTime.now();
    final status = FastingEngine.status(settings.fasting, clock);
    if (!status.manualFast || settings.activeFastStartMs <= 0) return const SizedBox.shrink();
    final start = DateTime.fromMillisecondsSinceEpoch(settings.activeFastStartMs);
    final end = status.nextChange;
    final calm = settings.hideScores;
    return HairlineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(calm ? 'The fast is underway.' : 'Started ${_hm(start)}', style: calm ? SnapType.body : SnapType.figures(SnapType.body)),
          if (!calm && end != null) ...[
            const SizedBox(height: 4),
            Text(
              'Ends around ${_hm(end)}',
              style: SnapType.figures(SnapType.caption.copyWith(color: SnapColors.of(context).label)),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              EnhancedPillButton(
                label: calm ? 'A little earlier' : '−15 m',
                semanticLabel: calm ? 'Move the start a little earlier' : 'Move the start 15 minutes earlier',
                onPress: () => _shift(ref, context, settings, clock, -15),
              ),
              EnhancedPillButton(
                label: calm ? 'A little later' : '+15 m',
                semanticLabel: calm ? 'Move the start a little later' : 'Move the start 15 minutes later',
                onPress: () => _shift(ref, context, settings, clock, 15),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _shift(WidgetRef ref, BuildContext context, Settings settings, DateTime clock, int minutes) {
    unawaited(HapticsService.play(context, SnapHaptic.light, enabled: settings.haptics));
    final latest = clock.millisecondsSinceEpoch;
    final earliest = latest - const Duration(hours: 36).inMilliseconds;
    final next = (settings.activeFastStartMs + minutes * 60000).clamp(earliest, latest);
    ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: next));
  }

  static String _hm(DateTime time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
}

/// Quiet hydration bar. Numbers stay hidden in Gentle mode.
class HydrationProgress extends ConsumerWidget {
  const HydrationProgress({super.key, required this.drunk, required this.target});

  final int drunk;
  final int target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final calm = ref.watch(settingsProvider.select((s) => s.hideScores || s.restMode));
    if (target <= 0) return const SizedBox.shrink();
    final progress = (drunk / target).clamp(0.0, 1.0);
    final remaining = (target - drunk).clamp(0, target);
    final met = drunk >= target;
    return Semantics(
      label: calm ? (met ? 'Hydration goal met' : 'Hydration in progress') : 'Hydration, $drunk of $target milliliters',
      child: HairlineCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Expanded(child: Text('Hydration', style: SnapType.body)),
                if (!calm)
                  Text(
                    '${(progress * 100).round()}%',
                    style: SnapType.figures(SnapType.body).copyWith(
                      color: met ? SnapTokens.fasting : SnapColors.of(context).label,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              height: 8,
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: SnapColors.of(context).recess,
                borderRadius: BorderRadius.circular(4),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final motion = HapticsService.motionAllowed(context);
                  return AnimatedContainer(
                    duration: motion ? const Duration(milliseconds: 450) : Duration.zero,
                    curve: Curves.easeOutCubic,
                    width: constraints.maxWidth * progress,
                    height: 8,
                    decoration: BoxDecoration(
                      color: met ? SnapTokens.fasting : SnapPalette.of(context).fasting.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                },
              ),
            ),
            if (remaining > 0 && !calm) ...[
              const SizedBox(height: 6),
              Text(
                '$remaining ml to go',
                style: SnapType.caption.copyWith(color: SnapColors.of(context).label),
              ),
            ],
            if (met) ...[
              const SizedBox(height: 6),
              Text('Water goal met', style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
            ],
          ],
        ),
      ),
    );
  }
}
