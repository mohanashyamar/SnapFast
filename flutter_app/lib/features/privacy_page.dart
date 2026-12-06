import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../domain/surface_copy.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import 'me_pages.dart';

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const MePage(
      title: SurfaceCopy.privacyTitle,
      children: [
        PrivacyBlock(icon: FLucideIcons.smartphone, title: SurfaceCopy.privacyStaysTitle, body: SurfaceCopy.privacyStaysBody),
        SizedBox(height: SnapSpace.s3),
        PrivacyBlock(icon: FLucideIcons.cloud, title: SurfaceCopy.privacyLeavesTitle, body: SurfaceCopy.privacyLeavesBody),
        SizedBox(height: SnapSpace.s3),
        PrivacyBlock(icon: FLucideIcons.activity, title: SurfaceCopy.privacyCrashTitle, body: SurfaceCopy.privacyCrashBody),
        SizedBox(height: SnapSpace.s3),
        PrivacyBlock(icon: FLucideIcons.shield, title: SurfaceCopy.privacyNotTitle, body: SurfaceCopy.privacyNotBody),
      ],
    );
  }
}

class PrivacyBlock extends StatelessWidget {
  const PrivacyBlock({super.key, required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Semantics(
      container: true,
      label: title,
      child: HairlineCard(
        padding: const EdgeInsets.all(SnapSpace.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: SnapIcon.row, color: SnapPalette.of(context).fasting),
                const SizedBox(width: SnapSpace.s3),
                Expanded(child: Text(title, style: SnapType.sectionTitle.copyWith(color: colors.text))),
              ],
            ),
            const SizedBox(height: SnapSpace.s2),
            Text(body, style: SnapType.body.copyWith(color: colors.label)),
          ],
        ),
      ),
    );
  }
}
