import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../platform/haptics.dart';
import '../theme/palettes.dart';
import '../theme/snap_motion.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return FScaffold(
      footer: _Bar(
        index: shell.currentIndex,
        onTab: shell.goBranch,
        onSnap: () => context.push('/snap'),
      ),
      child: shell,
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.index, required this.onTab, required this.onSnap});

  final int index;
  final ValueChanged<int> onTab;
  final VoidCallback onSnap;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
      child: DecoratedBox(
      decoration: BoxDecoration(
        color: colors.dark ? colors.sheet : colors.card,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(color: colors.lift.withValues(alpha: colors.dark ? 0.28 : 0.14), blurRadius: 22),
          BoxShadow(color: SnapPalette.of(context).fasting.withValues(alpha: colors.dark ? 0.28 : 0.18), blurRadius: 28),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 22),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 64),
                  child: Row(
                    children: [
                      _tab(context, 0, FLucideIcons.house, 'Today'),
                      _tab(context, 1, FLucideIcons.bookOpen, 'Journal'),
                      const Expanded(child: SizedBox.shrink()),
                      _tab(context, 2, FLucideIcons.chartLine, 'Progress'),
                      _tab(context, 3, FLucideIcons.user, 'Me'),
                    ],
                  ),
                ),
              ],
            ),
            Positioned(top: 0, left: 0, right: 0, child: Center(child: _SnapButton(onSnap: onSnap))),
          ],
        ),
      ),
      ),
    );
  }

  Widget _tab(BuildContext context, int i, IconData icon, String label) {
    final palette = SnapPalette.of(context);
    final selected = index == i;
    final color = selected ? palette.fasting : SnapColors.of(context).label;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        sortKey: OrdinalSortKey(switch (i) {
          0 => 0,
          1 => 1,
          2 => 3,
          _ => 4,
        }),
        excludeSemantics: true,
        child: GestureDetector(
        onTap: () => onTab(i),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: SnapIcon.tab),
            const SizedBox(height: SnapSpace.s1),
            Container(
              width: selected ? 28 : 16,
              height: 3,
              decoration: BoxDecoration(
                color: selected ? palette.fasting : const Color(0x00000000),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 4),
            SnapScale.clamp(
              context,
              1.3,
              Text(label, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis, style: SnapType.caption.copyWith(color: color, fontWeight: selected ? FontWeight.w600 : FontWeight.w500)),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _SnapButton extends StatefulWidget {
  const _SnapButton({required this.onSnap});

  final VoidCallback onSnap;

  @override
  State<_SnapButton> createState() => _SnapButtonState();
}

class _SnapButtonState extends State<_SnapButton> {
  var pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduce = HapticsService.reduceMotionOf(context);
    final palette = SnapPalette.of(context);
    return Semantics(
      button: true,
      label: 'Snap a meal',
      sortKey: const OrdinalSortKey(2),
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('snap-tab'),
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) {
          if (!reduce) setState(() => pressed = true);
        },
        onTapUp: (_) {
          if (pressed) setState(() => pressed = false);
        },
        onTapCancel: () {
          if (pressed) setState(() => pressed = false);
        },
        onTap: widget.onSnap,
        child: AnimatedScale(
          scale: pressed ? 0.94 : 1,
          duration: reduce ? Duration.zero : SnapMotion.short,
          curve: SnapMotion.hero,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.fasting,
              shape: BoxShape.circle,
              border: Border.all(color: SnapColors.of(context).canvas, width: 4),
              boxShadow: [BoxShadow(color: palette.fasting.withValues(alpha: 0.45), blurRadius: 18)],
            ),
            child: SizedBox(
              width: 58,
              height: 58,
              child: Icon(FLucideIcons.camera, size: SnapIcon.header, color: palette.ink),
            ),
          ),
        ),
      ),
    );
  }
}
