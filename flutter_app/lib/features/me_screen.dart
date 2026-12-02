import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../domain/fasting.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import 'me_hub.dart';
import 'me_pages.dart';

class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final hub = ref.watch(meHubProvider);
    final protocol = Protocol.of(settings.protocolId).label;
    return ListenableBuilder(
      listenable: hub,
      builder: (context, _) => FScaffold(
        header: const FHeader(title: Text('Me')),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
          children: [
            MeNotice(hub.notice),
            HairlineCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(
                'SnapFast · $protocol · ${meClock(settings.eatingStartMinute)}',
                style: const TextStyle(fontSize: 14, fontFeatures: [FontFeature.tabularFigures()]),
              ),
            ),
            const SizedBox(height: 8),
            _MeRow(
              icon: FLucideIcons.user,
              title: 'Account & Backup',
              subtitle: 'Sign in, backup, and photo analysis',
              onTap: () => context.go('/me/account'),
            ),
            _MeRow(
              icon: FLucideIcons.sparkles,
              title: 'SnapFast Pro',
              subtitle: settings.premium ? 'Pro is on' : 'Monthly and yearly plans',
              onTap: () => context.go('/me/pro'),
            ),
            _MeRow(
              icon: FLucideIcons.timer,
              title: 'Fasting & Eating Window',
              subtitle: '$protocol · ${meClock(settings.eatingStartMinute)}',
              onTap: () => context.go('/me/fasting'),
            ),
            _MeRow(
              icon: FLucideIcons.utensils,
              title: 'Food & Cuisines',
              subtitle: settings.cuisineId.isEmpty ? 'All cuisines' : (settings.cuisineId),
              onTap: () => context.go('/me/food'),
            ),
            _MeRow(
              icon: FLucideIcons.palette,
              title: 'Appearance',
              subtitle: '${settings.theme} · ${SnapPalettes.resolve(settings.palette, dark: true).label}',
              onTap: () => context.go('/me/appearance'),
            ),
            _MeRow(
              icon: FLucideIcons.bell,
              title: 'Reminders',
              subtitle: settings.remindersOn ? 'Window reminders on' : 'Reminders off',
              onTap: () => context.go('/me/reminders'),
            ),
            _MeRow(
              icon: FLucideIcons.shield,
              title: 'Gentle & Safety',
              subtitle: settings.gentle ? 'Gentle mode on' : 'Standard mode',
              onTap: () => context.go('/me/gentle'),
            ),
            _MeRow(
              icon: FLucideIcons.watch,
              title: 'Health & Wear OS',
              subtitle: settings.healthSync ? 'Health connected' : hub.wear.label,
              onTap: () => context.go('/me/devices'),
            ),
            _MeRow(
              icon: FLucideIcons.info,
              title: 'About & Credits',
              subtitle: '2.2.2 · open-source licenses',
              onTap: () => context.go('/me/credits'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MeRow extends StatelessWidget {
  const _MeRow({required this.icon, required this.title, required this.subtitle, required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: title,
      excludeSemantics: true,
      child: TapTarget(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Icon(icon, size: 18, color: SnapPalette.of(context).fasting),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 14, height: 1.1)),
                  Text(subtitle, style: TextStyle(color: SnapColors.of(context).label, fontSize: 11, height: 1.1)),
                ],
              ),
            ),
            Text('›', style: TextStyle(color: SnapColors.of(context).label, fontSize: 18)),
          ],
        ),
      ),
      ),
    );
  }
}
