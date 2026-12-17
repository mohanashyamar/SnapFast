import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../domain/drinks.dart';
import '../domain/surface_copy.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import 'me_pages.dart';

class DrinksPage extends StatelessWidget {
  const DrinksPage({super.key});

  @override
  Widget build(BuildContext context) {
    final kept = DrinkCheck.items.where((drink) => !drink.mayBreak);
    final caution = DrinkCheck.items.where((drink) => drink.mayBreak);
    return MePage(
      title: SurfaceCopy.drinksTitle,
      children: [
        const WaterGoalCard(),
        const SizedBox(height: SnapSpace.s4),
        Text(DrinkCheck.disclaimer, style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
        const SizedBox(height: SnapSpace.s4),
        if (kept.isEmpty && caution.isEmpty)
          const DrinkEmpty()
        else ...[
          if (kept.isNotEmpty) ...[
            const MicroLabel(SurfaceCopy.drinksKept),
            const SizedBox(height: SnapSpace.s2),
            for (final drink in kept) DrinkRow(drink: drink),
          ],
          if (caution.isNotEmpty) ...[
            const SizedBox(height: SnapSpace.s3),
            const MicroLabel(SurfaceCopy.drinksBreak),
            const SizedBox(height: SnapSpace.s2),
            for (final drink in caution) DrinkRow(drink: drink),
          ],
        ],
      ],
    );
  }
}

/// Daily water goal. It lives with drinks, not on the eating-window screen.
class WaterGoalCard extends ConsumerWidget {
  const WaterGoalCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final calm = settings.hideNumbers;
    final colors = SnapColors.of(context);
    return HairlineCard(
      child: Row(
        children: [
          _step(
            key: const Key('water-less'),
            icon: FLucideIcons.minus,
            label: 'Less water',
            onTap: () {
              ref.read(settingsProvider.notifier).patch((s) => s.copyWith(waterTarget: (s.waterTarget - 250).clamp(250, 5000)));
            },
          ),
          Expanded(
            child: Text(
              calm ? 'Water goal' : '${settings.waterTarget} ml',
              textAlign: TextAlign.center,
              style: calm ? SnapType.body : SnapType.figures(SnapType.body).copyWith(color: colors.text),
            ),
          ),
          _step(
            key: const Key('water-more'),
            icon: FLucideIcons.plus,
            label: 'More water',
            onTap: () {
              ref.read(settingsProvider.notifier).patch((s) => s.copyWith(waterTarget: (s.waterTarget + 250).clamp(250, 5000)));
            },
          ),
        ],
      ),
    );
  }

  Widget _step({required Key key, required IconData icon, required String label, required VoidCallback onTap}) {
    return Semantics(
      button: true,
      label: label,
        child: TapTarget(
        key: key,
        onTap: onTap,
        child: Icon(icon, size: SnapIcon.row),
      ),
    );
  }
}

class DrinkEmpty extends StatelessWidget {
  const DrinkEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    return HairlineCard(
      padding: const EdgeInsets.all(SnapSpace.s4),
      child: Text(DrinkCheck.disclaimer, style: SnapType.body.copyWith(color: SnapColors.of(context).label)),
    );
  }
}

class DrinkRow extends StatelessWidget {
  const DrinkRow({super.key, required this.drink});

  final DrinkNote drink;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final tone = drink.mayBreak ? SnapTokens.pause : SnapPalette.of(context).fasting;
    return Padding(
      padding: const EdgeInsets.only(bottom: SnapSpace.s2),
      child: Semantics(
        label: '${drink.name}. ${drink.note}',
        child: HairlineCard(
          padding: const EdgeInsets.all(SnapSpace.s3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(drink.mayBreak ? FLucideIcons.cupSoda : FLucideIcons.droplet, size: SnapIcon.row, color: tone),
              const SizedBox(width: SnapSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(drink.name, style: SnapType.body.copyWith(color: colors.text)),
                    const SizedBox(height: SnapSpace.s1),
                    Text(drink.note, style: SnapType.caption.copyWith(color: colors.label)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
