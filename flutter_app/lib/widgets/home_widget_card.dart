import 'package:flutter/widgets.dart';

import '../domain/widget_board.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';

/// The Android home-widget layout, drawn with the active palette.
/// Missed and locked copy stays slate. The card has no offset shadow.
class HomeWidgetCard extends StatelessWidget {
  const HomeWidgetCard({super.key, required this.face, required this.wide, required this.dark});

  final WidgetFace face;
  final bool wide;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final slate = face.tone != WidgetTone.live;
    final ink = slate ? const Color(WidgetBoard.slate) : (dark ? SnapTokens.text : SnapTokens.textLight);
    final surface = dark ? const Color(0xFF12161C) : const Color(0xFFF3F5F7);
    final actionFill = slate ? (dark ? const Color(0xFF1A2028) : const Color(0xFFE7ECF1)) : palette.fasting;
    final actionInk = slate ? const Color(WidgetBoard.slate) : palette.ink;
    final action = Text(
      wide ? face.actionLabel : face.actionShort,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: SnapType.body.copyWith(color: actionInk, fontWeight: FontWeight.w600, fontSize: wide ? 16 : 14, decoration: TextDecoration.none),
    );
    final actionBox = DecoratedBox(
      decoration: BoxDecoration(color: actionFill, borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Center(child: action),
        ),
      ),
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          face.state,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: SnapType.body.copyWith(color: ink, fontWeight: FontWeight.w700, fontSize: wide ? 16 : 14, decoration: TextDecoration.none),
        ),
        if (face.stage.isNotEmpty)
          Text(
            face.stage,
            maxLines: wide ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: SnapType.body.copyWith(color: ink, fontSize: wide ? 20 : 12, height: 1.2, decoration: TextDecoration.none),
          ),
        if (face.showClock && face.clock.isNotEmpty)
          Text(face.clock, style: SnapType.value.copyWith(color: ink, fontSize: wide ? 28 : 13, decoration: TextDecoration.none)),
      ],
    );
    return Semantics(
      container: true,
      label: face.spoken,
      child: DecoratedBox(
        decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: EdgeInsets.fromLTRB(wide ? 16 : 12, wide ? 16 : 8, wide ? 16 : 8, wide ? 16 : 8),
          child: wide
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    words,
                    const SizedBox(height: 12),
                    actionBox,
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: words),
                    const SizedBox(width: 8),
                    actionBox,
                  ],
                ),
        ),
      ),
    );
  }
}
