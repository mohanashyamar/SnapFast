import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/db.dart';
import '../domain/fasting.dart';
import '../domain/watch_link.dart';
import '../platform/watch_bridge.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import 'me_pages.dart';

/// The home widget opens this page. The fast changes only after a tap.
class WidgetConfirmPage extends ConsumerWidget {
  const WidgetConfirmPage({super.key, required this.action});

  final String action;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final ending = action == 'end';
    final locked = settings.pregnant;
    final running = settings.activeFastStartMs > 0;
    final title = ending ? 'End this fast?' : 'Start a fast?';
    final body = locked
        ? 'Fasting is off. You can leave it as it is.'
        : ending
            ? (running ? 'Ending is optional. The record stays on this phone.' : 'There is no fast to end. You can leave it.')
            : (running ? 'A fast is already running. You can leave it.' : 'Starting is optional. You can close this and keep the window as it is.');
    final label = locked || (ending && !running) || (!ending && running) ? 'Leave it' : (ending ? 'End fast' : 'Start fast');
    final canChange = !locked && ((ending && running) || (!ending && !running));
    return MePage(
      title: title,
      children: [
        Text(body, style: SnapType.body.copyWith(height: 1.4)),
        const SizedBox(height: 16),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: SnapButton(
            key: const Key('widget-confirm'),
            label: label,
            expand: true,
            onPress: () async {
              if (canChange) {
                if (ending) {
                  await _end(ref);
                } else {
                  await _start(ref);
                }
              }
              if (context.mounted) context.go('/today');
            },
          ),
        ),
      ],
    );
  }

  Future<void> _start(WidgetRef ref) async {
    final since = DateTime.now().millisecondsSinceEpoch;
    final gentle = ref.read(settingsProvider).gentle;
    await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: since));
    unawaited(WatchBridge.push(WatchSnapshot.of(fasting: true, gentle: gentle, sinceMs: since)));
  }

  Future<void> _end(WidgetRef ref) async {
    final settings = ref.read(settingsProvider);
    final now = DateTime.now();
    final status = FastingEngine.status(settings.fasting, now);
    await ref.read(dbProvider).insertFast(FastRowsCompanion.insert(
          startMs: settings.activeFastStartMs,
          endMs: Value(now.millisecondsSinceEpoch),
          targetHours: status.targetHours,
          protocolId: settings.protocolId,
        ));
    ref.read(checkInOfferProvider.notifier).ask('fast');
    await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: 0));
    unawaited(WatchBridge.push(WatchSnapshot.of(fasting: false, gentle: settings.gentle, sinceMs: 0)));
  }
}
