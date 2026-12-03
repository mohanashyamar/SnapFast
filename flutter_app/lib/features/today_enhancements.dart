import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../data/settings.dart';
import '../domain/fasting.dart';
import '../platform/haptics.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import '../widgets/enhanced_buttons.dart';

/// Quick fast presets for starting a fast
class QuickFastPresets extends ConsumerWidget {
  const QuickFastPresets({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final status = FastingEngine.status(settings.fasting, DateTime.now());

    if (!status.fastingOff && !status.inEatingWindow) {
      return const SizedBox.shrink();
    }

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
              EnhancedPillButton(
                label: '16 hours',
                onPress: () => _startFast(ref, context, 16, settings),
                leadingIcon: const IconData(0xe8b5, fontFamily: 'MaterialIcons'),
              ),
              EnhancedPillButton(
                label: '18 hours',
                onPress: () => _startFast(ref, context, 18, settings),
                leadingIcon: const IconData(0xe8b5, fontFamily: 'MaterialIcons'),
              ),
              EnhancedPillButton(
                label: '20 hours',
                onPress: () => _startFast(ref, context, 20, settings),
                leadingIcon: const IconData(0xe8b5, fontFamily: 'MaterialIcons'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _startFast(WidgetRef ref, BuildContext context, int hours, Settings settings) {
    HapticsService.play(context, SnapHaptic.medium, enabled: settings.haptics);
    final now = DateTime.now().millisecondsSinceEpoch;
    ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: now));
  }
}

/// Editable fast end time
class EditableFastTime extends ConsumerStatefulWidget {
  const EditableFastTime({super.key, required this.targetMs, required this.label});

  final int targetMs;
  final String label;

  @override
  ConsumerState<EditableFastTime> createState() => _EditableFastTimeState();
}

class _EditableFastTimeState extends ConsumerState<EditableFastTime> {
  var _editing = false;

  @override
  Widget build(BuildContext context) {
    final target = DateTime.fromMillisecondsSinceEpoch(widget.targetMs);
    final timeStr = '${target.hour.toString().padLeft(2, '0')}:${target.minute.toString().padLeft(2, '0')}';

    return HairlineCard(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(widget.label, style: SnapType.body),
          if (_editing)
            EnhancedActionButton(
              label: 'Adjust',
              onPress: () => setState(() => _editing = false),
              variant: .outline,
            )
          else
            TapTarget(
              onTap: () => setState(() => _editing = true),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    timeStr,
                    style: SnapType.figures(SnapType.body).copyWith(
                      color: SnapPalette.of(context).fasting,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    const IconData(0xe3c9, fontFamily: 'MaterialIcons'),
                    size: 16,
                    color: SnapColors.of(context).label,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Hydration progress summary
class HydrationProgress extends ConsumerWidget {
  const HydrationProgress({super.key, required this.drunk, required this.target});

  final int drunk;
  final int target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gentle = ref.watch(settingsProvider.select((s) => s.gentle));
    
    if (target == 0) return const SizedBox.shrink();

    final progress = (drunk / target).clamp(0.0, 1.0);
    final remaining = (target - drunk).clamp(0, target);

    return HairlineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Hydration', style: SnapType.body),
              if (!gentle)
                Text(
                  '${(progress * 100).round()}%',
                  style: SnapType.figures(SnapType.body).copyWith(
                    color: progress >= 1.0
                        ? SnapTokens.fasting
                        : SnapColors.of(context).label,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 8,
            decoration: BoxDecoration(
              color: SnapColors.of(context).recess,
              borderRadius: BorderRadius.circular(4),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress,
              child: Container(
                decoration: BoxDecoration(
                  color: progress >= 1.0
                      ? SnapTokens.fasting
                      : SnapPalette.of(context).fasting.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
          if (remaining > 0 && !gentle) ...[
            const SizedBox(height: 6),
            Text(
              '$remaining ml to go',
              style: SnapType.caption.copyWith(
                color: SnapColors.of(context).label,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
