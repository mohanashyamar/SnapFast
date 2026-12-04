import 'package:flutter/widgets.dart';

import '../domain/surface_copy.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import 'chrome.dart';

/// One store plan on the paywall. The price string comes from the store.
class ProOfferCard extends StatelessWidget {
  const ProOfferCard({
    super.key,
    required this.icon,
    required this.title,
    required this.price,
    required this.waiting,
    required this.buttonKey,
    required this.onPress,
    this.primary = false,
    this.showButton = true,
  });

  final IconData icon;
  final String title;
  final String price;
  final bool waiting;
  final Key buttonKey;
  final VoidCallback onPress;
  final bool primary;
  final bool showButton;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final accent = SnapPalette.of(context).fasting;
    final priceStyle = waiting ? SnapType.caption.copyWith(color: colors.label) : SnapType.value.copyWith(color: accent);
    final card = Semantics(
      container: true,
      label: waiting ? '$title. ${SurfaceCopy.proWaiting}' : '$title. $price',
      child: HairlineCard(
        padding: const EdgeInsets.all(SnapSpace.s4),
        wash: primary ? accent.withValues(alpha: 0.14) : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (primary) ...[
              Text('Best value', style: SnapType.caption.copyWith(color: accent)),
              const SizedBox(height: SnapSpace.s2),
            ],
            Row(
              children: [
                Icon(icon, size: SnapIcon.row, color: accent),
                const SizedBox(width: SnapSpace.s3),
                Expanded(child: Text(title, style: SnapType.sectionTitle.copyWith(color: colors.text))),
              ],
            ),
            const SizedBox(height: SnapSpace.s2),
            Text(waiting ? SurfaceCopy.proWaiting : price, style: priceStyle),
            if (showButton) ...[
              const SizedBox(height: SnapSpace.s3),
              SnapButton(key: buttonKey, label: title, variant: primary ? .primary : .outline, onPress: onPress),
            ],
          ],
        ),
      ),
    );
    if (showButton) return card;
    return GestureDetector(key: buttonKey, onTap: onPress, child: card);
  }
}
