import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../data/db.dart';
import '../domain/fasting.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';
import '../widgets/fast_ring.dart';

class TimerScreen extends ConsumerWidget {
  const TimerScreen({super.key, this.now});

  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final clock = now ?? DateTime.now();
    final status = FastingEngine.status(settings.fasting, clock);
    final elapsed = FastingEngine.elapsedHours(status, clock);
    final stage = FastingEngine.stageAt(elapsed);
    final center = settings.hideNumbers
        ? (status.inEatingWindow ? 'Eating' : 'Fasting')
        : (status.nextChange == null ? '—' : FastingEngine.clock(status.nextChange!.difference(clock)));

    return FScaffold(
      header: FHeader.nested(
        title: const Text('Timer'),
        prefixes: [
          FHeaderAction(icon: const Icon(FLucideIcons.chevronLeft), onPress: () => context.pop()),
        ],
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Center(
            child: FastRing(
              progress: status.inEatingWindow ? 0 : status.progress,
              elapsedHours: elapsed,
              goalHours: status.targetHours,
              color: SnapTokens.fasting,
              center: center,
              subtitle: settings.hideNumbers ? (status.inEatingWindow ? 'Eating window' : 'Fasting') : stage.label,
            ),
          ),
          const SizedBox(height: 8),
          Text(FastingEngine.stageNote, style: const TextStyle(color: SnapTokens.label, fontSize: 12, height: 1.4)),
          const SizedBox(height: 16),
          const Text('Protocol', style: TextStyle(fontSize: 12, color: SnapTokens.label)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final protocol in Protocol.all)
                FButton(
                  variant: settings.protocolId == protocol.id ? .primary : .outline,
                  onPress: FastingEngine.protocolAllowed(protocol, gentleSupport: settings.gentleSupport)
                      ? () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(protocolId: protocol.id))
                      : null,
                  child: Text(protocol.label),
                ),
            ],
          ),
          if (settings.protocolId == 'custom') ...[
            const SizedBox(height: 8),
            Text('Custom ${settings.gentleSupport ? settings.customFastHours.clamp(12, 14) : settings.customFastHours.clamp(12, 23)} h fast'),
            Row(
              children: [
                FButton(
                  variant: .outline,
                  onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(customFastHours: (s.customFastHours - 1).clamp(12, s.gentleSupport ? 14 : 23))),
                  child: const Text('−'),
                ),
                FButton(
                  variant: .outline,
                  onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(customFastHours: (s.customFastHours + 1).clamp(12, s.gentleSupport ? 14 : 23))),
                  child: const Text('+'),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          for (final item in Stage.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                settings.hideNumbers ? item.label : '${item.label}  ${item.fromHours}h',
                style: TextStyle(color: stage == item ? SnapTokens.fasting : SnapTokens.label, fontSize: 15),
              ),
            ),
          const SizedBox(height: 16),
          if (settings.pregnant)
            const Text('Fasting targets are off while pregnancy mode is on.')
          else if (status.manualFast)
            FButton(
              variant: .outline,
              onPress: () async {
                final db = ref.read(dbProvider);
                await db.insertFast(FastRowsCompanion.insert(
                  startMs: settings.activeFastStartMs,
                  endMs: Value(clock.millisecondsSinceEpoch),
                  targetHours: status.targetHours,
                  protocolId: settings.protocolId,
                ));
                await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: 0));
              },
              child: const Text('End fast'),
            )
          else
            FButton(
              onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: clock.millisecondsSinceEpoch)),
              child: const Text('Start fast'),
            ),
        ],
      ),
    );
  }
}
