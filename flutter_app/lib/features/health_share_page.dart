import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../platform/health_share.dart';
import '../platform/health_share_store.dart';
import '../platform/health_sync_service.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import 'health_chrome.dart';
import 'me_hub.dart';
import 'me_pages.dart';

/// The list shown before Health Connect or Apple Health is asked for anything.
class HealthSharePage extends ConsumerStatefulWidget {
  const HealthSharePage({super.key});

  @override
  ConsumerState<HealthSharePage> createState() => _HealthSharePageState();
}

class _HealthSharePageState extends ConsumerState<HealthSharePage> {
  HealthShareChoice choice = HealthShareChoice.standard;
  String? note;
  var ready = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final stored = await ref.read(healthShareStoreProvider).load();
    if (!mounted) return;
    setState(() {
      choice = stored;
      ready = true;
    });
  }

  Future<void> _confirm() async {
    final router = GoRouter.of(context);
    final hub = ref.read(meHubProvider);
    final report = await ref.read(healthSyncServiceProvider).connect(choice);
    hub.announce(report.note);
    if (report.connected) {
      router.go('/me/devices');
      return;
    }
    if (!mounted) return;
    setState(() => note = report.note);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final gentle = settings.gentle;
    final colors = SnapColors.of(context);
    return RepaintBoundary(
      key: const Key('health-shot'),
      child: MePage(
        title: HealthShareCopy.title,
        children: [
          Text(HealthShareCopy.intro, style: SnapType.body.copyWith(color: colors.text)),
          const SizedBox(height: SnapSpace.s4),
          HealthGlowCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HealthKindRow(
                  key: const Key('health-toggle-meal'),
                  icon: FLucideIcons.utensils,
                  title: HealthShareCopy.mealsTitle,
                  body: gentle ? HealthShareCopy.mealsGentle : HealthShareCopy.mealsBody,
                  value: choice.meals,
                  onChanged: (value) {
                    if (!ready) return;
                    setState(() => choice = choice.copyWith(meals: value));
                  },
                ),
                const SizedBox(height: SnapSpace.s3),
                HealthKindRow(
                  key: const Key('health-toggle-water'),
                  icon: FLucideIcons.droplet,
                  title: HealthShareCopy.waterTitle,
                  body: HealthShareCopy.waterBody,
                  value: choice.water,
                  onChanged: (value) {
                    if (!ready) return;
                    setState(() => choice = choice.copyWith(water: value));
                  },
                ),
                const SizedBox(height: SnapSpace.s3),
                HealthKindRow(
                  key: const Key('health-toggle-weight-write'),
                  icon: FLucideIcons.scale,
                  title: HealthShareCopy.weightWriteTitle,
                  body: HealthShareCopy.weightWriteBody,
                  value: choice.weightWrite,
                  onChanged: (value) {
                    if (!ready) return;
                    setState(() => choice = choice.copyWith(weightWrite: value));
                  },
                ),
                const SizedBox(height: SnapSpace.s3),
                HealthKindRow(
                  key: const Key('health-toggle-weight-read'),
                  icon: FLucideIcons.scale,
                  title: HealthShareCopy.weightReadTitle,
                  body: HealthShareCopy.weightReadBody,
                  value: choice.weightRead,
                  onChanged: (value) {
                    if (!ready) return;
                    setState(() => choice = choice.copyWith(weightRead: value));
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: SnapSpace.s4),
          const HealthFastNote(),
          const SizedBox(height: SnapSpace.s2),
          const HealthWhyRow(),
          if (note != null) ...[
            const SizedBox(height: SnapSpace.s4),
            Text(note!, key: const Key('health-share-note'), style: SnapType.body.copyWith(color: colors.text)),
          ],
          const SizedBox(height: SnapSpace.s4),
          SizedBox(
            height: 48,
            width: double.infinity,
            child: SnapButton(
              key: const Key('health-share-confirm'),
              label: settings.healthSync ? HealthShareCopy.save : HealthShareCopy.connect,
              expand: true,
              onPress: ready && choice.any ? _confirm : null,
            ),
          ),
          const SizedBox(height: SnapSpace.s2),
          SizedBox(
            height: 48,
            width: double.infinity,
            child: SnapButton(
              key: const Key('health-share-cancel'),
              label: HealthShareCopy.notNow,
              variant: .outline,
              expand: true,
              onPress: () => context.pop(),
            ),
          ),
        ],
      ),
    );
  }
}
