import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../theme/palettes.dart';
import '../theme/tokens.dart';
import 'chrome.dart';

/// Plain day count. Shown only when the caller already decided it applies.
class RamadanChip extends StatelessWidget {
  const RamadanChip(this.line, {super.key});

  final String line;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Semantics(
      key: const Key('ramadan-count'),
      label: line,
      excludeSemantics: true,
      child: HairlineCard(
        padding: const EdgeInsets.symmetric(horizontal: SnapSpace.s4, vertical: SnapSpace.s3),
        child: Row(
          children: [
            Icon(FLucideIcons.calendar, size: SnapIcon.row, color: SnapPalette.of(context).fasting),
            const SizedBox(width: SnapSpace.s3),
            Expanded(child: Text(line, style: SnapType.body.copyWith(color: colors.text))),
          ],
        ),
      ),
    );
  }
}
