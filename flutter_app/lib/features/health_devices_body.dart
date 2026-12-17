import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/platform_guidance.dart';
import '../platform/health_share.dart';
import '../platform/health_share_store.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import 'health_chrome.dart';
import 'me_hub.dart';

/// Health settings that follow whether sync is on. Off shows one Connect action.
class HealthDevicesBody extends ConsumerStatefulWidget {
  const HealthDevicesBody({super.key});

  @override
  ConsumerState<HealthDevicesBody> createState() => _HealthDevicesBodyState();
}

class _HealthDevicesBodyState extends ConsumerState<HealthDevicesBody> {
  HealthShareChoice choice = HealthShareChoice.standard;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final stored = await ref.read(healthShareStoreProvider).load();
    if (!mounted) return;
    setState(() => choice = stored);
  }

  Future<void> _connect() async {
    final hub = ref.read(meHubProvider);
    final ready = await hub.openHealthConnect();
    if (!mounted || !ready) return;
    unawaited(context.push('/me/health-share'));
  }

  Future<void> _delete() async {
    final ok = await confirmHealthDelete(context);
    if (!ok || !mounted) return;
    await ref.read(meHubProvider).deleteSharedHealth();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final hub = ref.watch(meHubProvider);
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final on = settings.healthSync;
    final synced = HealthShareCopy.relativeSync(settings.healthLastSyncMs, DateTime.now(), gentle: settings.gentle);
    return ListenableBuilder(
      listenable: hub,
      builder: (context, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (on)
              HealthGlowCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(HealthShareCopy.connected, style: SnapType.body.copyWith(color: colors.text)),
                    if (synced.isNotEmpty) ...[
                      const SizedBox(height: SnapSpace.s1),
                      Text(synced, style: SnapType.caption.copyWith(color: colors.label)),
                    ],
                    const SizedBox(height: SnapSpace.s3),
                    Wrap(
                      spacing: SnapSpace.s2,
                      runSpacing: SnapSpace.s2,
                      children: [for (final label in HealthShareCopy.sharedChips(choice)) HealthChip(label: label)],
                    ),
                  ],
                ),
              )
            else
              HealthGlowCard(
                child: Column(
                  children: [
                    const HealthMark(),
                    const SizedBox(height: SnapSpace.s4),
                    Text(PlatformGuidance.healthDisconnected, style: SnapType.body.copyWith(color: colors.text), textAlign: TextAlign.center),
                    const SizedBox(height: SnapSpace.s4),
                    if (hub.healthCanInstall)
                      SizedBox(
                        height: 48,
                        width: double.infinity,
                        child: SnapButton(key: const Key('health-install'), label: HealthShareCopy.install, expand: true, onPress: hub.installHealth),
                      )
                    else
                      SizedBox(
                        height: 48,
                        width: double.infinity,
                        child: SnapButton(key: const Key('health-connect'), label: HealthShareCopy.connect, expand: true, onPress: () { unawaited(_connect()); }),
                      ),
                  ],
                ),
              ),
            if (on) ...[
              HealthTextAction(key: const Key('health-sync'), label: HealthShareCopy.syncNow, onPress: hub.syncHealth),
              HealthTextAction(key: const Key('health-review'), label: HealthShareCopy.review, onPress: () { context.push('/me/health-share'); }),
            ],
            const HealthWhyRow(),
            const SizedBox(height: SnapSpace.s2),
            if (hub.wear.paired) ...[
              Text(hub.wear.label, style: SnapType.body.copyWith(color: colors.text)),
              if (!settings.gentle && settings.wearLastSyncMs > 0)
                Padding(
                  padding: const EdgeInsets.only(top: SnapSpace.s1),
                  child: Text(
                    HealthShareCopy.relativeSync(settings.wearLastSyncMs, DateTime.now(), gentle: false),
                    style: SnapType.caption.copyWith(color: colors.label),
                  ),
                ),
              HealthTextAction(key: const Key('wear-sync'), label: HealthShareCopy.watchSync, onPress: hub.syncWear),
            ] else
              Text(hub.wear.label, style: SnapType.caption.copyWith(color: colors.label)),
            if (on) ...[
              const SizedBox(height: SnapSpace.s6),
              Text(HealthShareCopy.manage, style: SnapType.sectionTitle.copyWith(color: palette.fasting)),
              HealthTextAction(key: const Key('health-disconnect'), label: HealthShareCopy.disconnect, onPress: hub.disconnectHealth),
              HealthTextAction(key: const Key('health-delete'), label: HealthShareCopy.deleteData, destructive: true, onPress: () { unawaited(_delete()); }),
            ],
          ],
        );
      },
    );
  }
}
