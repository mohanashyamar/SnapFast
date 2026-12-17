import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../data/db.dart';
import '../domain/fasting.dart';
import '../domain/rhythm.dart';
import '../domain/watch_link.dart';
import '../platform/watch_bridge.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/check_in_banner.dart';
import '../widgets/chrome.dart';
import '../widgets/fast_ring.dart';
import '../widgets/live_clock.dart';

String _timerPlan(Protocol protocol) => switch (protocol.id) {
      '12:12' => 'Balanced',
      '14:10' => 'Shorter',
      '16:8' => 'Steady',
      '18:6' => 'Longer',
      'OMAD' => 'One meal',
      '5:2' => 'Two easy days',
      'custom' => 'Your plan',
      _ => 'A plan',
    };

class TimerScreen extends ConsumerWidget {
  const TimerScreen({super.key, this.now});

  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LiveClock(now: now, child: const _TimerBody());
  }
}

class _TimerBody extends ConsumerWidget {
  const _TimerBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider.select((s) => (protocolId: s.protocolId, gentleSupport: s.gentleSupport, customFastHours: s.customFastHours, gentle: s.gentle, faith: s.faith)));
    final fasts = ref.watch(fastsProvider).value ?? const <FastRow>[];

    return FScaffold(
      header: FHeader.nested(
        title: const Text('Timer'),
        prefixes: [
          FHeaderAction(icon: const Icon(FLucideIcons.chevronLeft, semanticLabel: 'Back'), onPress: () => context.pop()),
        ],
      ),
      child: PageWash(child: ListView(
        physics: SnapScroll.physics,
        scrollCacheExtent: const ScrollCacheExtent.pixels(700),
        padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s1, SnapSpace.s4, SnapSpace.s8),
        children: [
          const CheckInBanner(),
          const SizedBox(height: SnapSpace.s3),
          SnapButton(key: const Key('companion-open-timer'), label: 'Ask the companion', onPress: () => context.push('/companion')),
          const SizedBox(height: SnapSpace.s3),
          const _WatchSync(),
          const SizedBox(height: SnapSpace.s6),
          const _TimerLive(),
          const SizedBox(height: SnapSpace.s8),
          const MicroLabel('Protocol'),
          const SizedBox(height: SnapSpace.s4),
          Wrap(
            spacing: SnapSpace.s3,
            runSpacing: SnapSpace.s3,
            children: [
              for (final protocol in Protocol.all)
                PillButton(
                  label: settings.gentle || settings.faith ? _timerPlan(protocol) : protocol.label,
                  selected: settings.protocolId == protocol.id,
                  enabled: FastingEngine.protocolAllowed(protocol, gentleSupport: settings.gentleSupport),
                  onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(protocolId: protocol.id)),
                ),
            ],
          ),
          if (settings.protocolId == 'custom') ...[
            const SizedBox(height: 12),
            Text(
              settings.gentle ? 'Your plan' : 'Custom ${settings.gentleSupport ? settings.customFastHours.clamp(12, 14) : settings.customFastHours.clamp(12, 23)} h fast',
              style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                FButton(
                  variant: .outline,
                  onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(customFastHours: (s.customFastHours - 1).clamp(12, s.gentleSupport ? 14 : 23))),
                  child: const Text('−'),
                ),
                const SizedBox(width: 8),
                FButton(
                  variant: .outline,
                  onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(customFastHours: (s.customFastHours + 1).clamp(12, s.gentleSupport ? 14 : 23))),
                  child: const Text('+'),
                ),
              ],
            ),
          ],
          const SizedBox(height: SnapSpace.s8),
          const MicroLabel('History'),
          const SizedBox(height: SnapSpace.s3),
          if (fasts.isEmpty) const Text('Ended fasts show up here.'),
          for (final fast in fasts.take(8))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: HairlineCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        settings.gentle ? 'Fast logged' : '${fast.protocolId}  ·  ${fast.targetHours} h',
                        style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
                      ),
                    ),
                    FButton(variant: .ghost, onPress: () => ref.read(dbProvider).deleteFast(fast.id), child: const Text('Delete')),
                  ],
                ),
              ),
            ),
        ],
      )),
    );
  }
}

class _WatchSync extends ConsumerStatefulWidget {
  const _WatchSync();

  @override
  ConsumerState<_WatchSync> createState() => _WatchSyncState();
}

class _WatchSyncState extends ConsumerState<_WatchSync> {
  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    unawaited(WatchBridge.push(WatchSnapshot.of(fasting: settings.activeFastStartMs > 0, gentle: settings.gentle, sinceMs: settings.activeFastStartMs)));
    WatchBridge.listen((command) {
      unawaited(_command(command));
    });
  }

  Future<void> _command(String command) async {
    final settings = ref.read(settingsProvider);
    if (command == 'start' && settings.activeFastStartMs == 0) {
      final since = DateTime.now().millisecondsSinceEpoch;
      await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: since));
      await WatchBridge.push(WatchSnapshot.of(fasting: true, gentle: settings.gentle, sinceMs: since));
    }
    if (command == 'end' && settings.activeFastStartMs > 0) {
      final now = DateTime.now();
      final status = FastingEngine.status(settings.fasting, now);
      await ref.read(dbProvider).insertFast(FastRowsCompanion.insert(
            startMs: settings.activeFastStartMs,
            endMs: Value(now.millisecondsSinceEpoch),
            targetHours: status.targetHours,
            protocolId: settings.protocolId,
          ));
      await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: 0));
      await WatchBridge.push(WatchSnapshot.of(fasting: false, gentle: settings.gentle, sinceMs: 0));
    }
  }

  @override
  void dispose() {
    WatchBridge.listen(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _TimerLive extends ConsumerWidget {
  const _TimerLive();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider.select((s) => (fasting: s.fasting, gentle: s.gentle, faith: s.faith, cap: s.gentleSupport, pregnant: s.pregnant, activeFastStartMs: s.activeFastStartMs, protocolId: s.protocolId)));
    return ClockBuilder(builder: (context, clock) {
    final status = FastingEngine.status(settings.fasting, clock);
    final elapsed = FastingEngine.elapsedHours(status, clock);
    final stage = FastingEngine.stageAt(status.inEatingWindow ? 0 : elapsed);
    final quiet = settings.gentle || settings.faith;
    final center = quiet
        ? (status.inEatingWindow ? 'Eating' : 'Fasting')
        : (status.nextChange == null ? '—' : FastingEngine.clock(status.nextChange!.difference(clock)));
    final shown = _visibleStage(stage, gentle: settings.gentle, cap: settings.cap, faith: settings.faith);
    final box = MediaQuery.sizeOf(context);
    final floor = box.height < 700 ? 240.0 : 280.0;
    final share = box.width * 0.64;
    final ring = share > floor ? share : floor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HeroWash(
          child: Center(
          child: FastRing(
            size: ring,
            centerSize: MediaQuery.sizeOf(context).height < 700 ? 56 : 76,
            progress: status.inEatingWindow ? 0 : status.progress,
            elapsedHours: elapsed,
            goalHours: status.targetHours,
            color: SnapPalette.of(context).fasting,
            center: center,
            subtitle: quiet ? (status.inEatingWindow ? 'Eating window' : 'Fasting') : shown.label,
            marks: settings.faith ? const [] : [4, 12, if (!settings.cap && !settings.gentle) ...const [18, 24]],
          ),
        ),
        ),
        const SizedBox(height: SnapSpace.s2),
        if (!settings.faith) ...[
          StageTrack(elapsed: status.inEatingWindow ? 0 : elapsed, hideNumbers: settings.gentle, gentle: settings.gentle, cap: settings.cap, faith: settings.faith),
          const SizedBox(height: SnapSpace.s6),
        ],
        if (settings.pregnant)
          const Text('Fasting targets are off while pregnancy mode is on.')
        else if (status.manualFast) ...[
          Row(
            children: [
              FButton(
                variant: .outline,
                onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: s.activeFastStartMs - const Duration(hours: 1).inMilliseconds)),
                child: const Text('−1 h'),
              ),
              const SizedBox(width: 8),
              FButton(
                variant: .outline,
                onPress: () {
                  final now = LiveClock.read(context);
                  ref.read(settingsProvider.notifier).patch((s) {
                    final next = s.activeFastStartMs + const Duration(hours: 1).inMilliseconds;
                    final capped = next > now.millisecondsSinceEpoch ? now.millisecondsSinceEpoch : next;
                    return s.copyWith(activeFastStartMs: capped);
                  });
                },
                child: const Text('+1 h'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SnapButton(
                  variant: .outline,
                  onPress: () async {
                    final now = LiveClock.read(context);
                    final db = ref.read(dbProvider);
                    await db.insertFast(FastRowsCompanion.insert(
                      startMs: settings.activeFastStartMs,
                      endMs: Value(now.millisecondsSinceEpoch),
                      targetHours: status.targetHours,
                      protocolId: settings.protocolId,
                    ));
                    ref.read(checkInOfferProvider.notifier).ask('fast');
                    if (!context.mounted) return;
                    await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: 0));
                    unawaited(WatchBridge.push(WatchSnapshot.of(fasting: false, gentle: settings.gentle, sinceMs: 0)));
                  },
                  label: 'End fast',
                ),
              ),
            ],
          ),
          if (!settings.gentle && status.fastStartedAt != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Started ${status.fastStartedAt!.hour.toString().padLeft(2, '0')}:${status.fastStartedAt!.minute.toString().padLeft(2, '0')}',
                style: SnapType.figures(SnapType.caption.copyWith(color: SnapColors.of(context).label)),
              ),
            ),
        ] else
          SnapButton(
            onPress: () {
              final now = LiveClock.read(context);
              final since = now.millisecondsSinceEpoch;
              ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: since));
              unawaited(WatchBridge.push(WatchSnapshot.of(fasting: true, gentle: settings.gentle, sinceMs: since)));
            },
            label: 'Start fast',
          ),
        if (!settings.faith) ...[
          const SizedBox(height: SnapSpace.s6),
          HairlineCard(
            key: const Key('journey-card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(shown.label, style: SnapType.sectionTitle),
                const SizedBox(height: SnapSpace.s2),
                Text(FastingEngine.stageNoteFor(shown), style: SnapType.body.copyWith(height: 1.4)),
                const SizedBox(height: SnapSpace.s3),
                Text(FastingEngine.stageNote, key: const Key('journey-learn'), style: SnapType.caption.copyWith(color: SnapColors.of(context).label, height: 1.4)),
              ],
            ),
          ),
        ],
      ],
    );
    });
  }
}

Stage _visibleStage(Stage stage, {required bool gentle, required bool cap, required bool faith}) {
  if (RhythmRules.stageVisible(stage, gentle: gentle, cap: cap, faith: faith)) return stage;
  final allowed = [for (final item in Stage.values) if (RhythmRules.stageVisible(item, gentle: gentle, cap: cap, faith: faith)) item];
  if (allowed.isEmpty) return Stage.fed;
  for (final item in allowed.reversed) {
    if (item.fromHours <= stage.fromHours) return item;
  }
  return allowed.first;
}
