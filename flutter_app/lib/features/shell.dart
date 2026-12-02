import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../theme/palettes.dart';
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
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(top: BorderSide(color: colors.hairline))),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Row(
                children: [
                  _tab(context, 0, FLucideIcons.house, 'Today'),
                  _tab(context, 1, FLucideIcons.bookOpen, 'Journal'),
                  const Expanded(child: SizedBox.shrink()),
                  _tab(context, 2, FLucideIcons.chartLine, 'Progress'),
                  _tab(context, 3, FLucideIcons.user, 'Me'),
                ],
              ),
              Positioned(
                top: -22,
                left: 0,
                right: 0,
                child: Center(
                  child: Semantics(
                    button: true,
                    label: 'Snap a meal',
                    excludeSemantics: true,
                    child: GestureDetector(
                    key: const Key('snap-tab'),
                    onTap: onSnap,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: SnapPalette.of(context).fasting,
                        shape: BoxShape.circle,
                        border: Border.all(color: colors.canvas, width: 3),
                      ),
                      child: SizedBox(
                        width: 58,
                        height: 58,
                        child: Icon(FLucideIcons.camera, color: SnapPalette.of(context).ink),
                      ),
                    ),
                    ),
                  ),
                ),
              ),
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
        excludeSemantics: true,
        child: GestureDetector(
        onTap: () => onTab(i),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Container(
              width: 16,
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
              Text(label, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis, style: TextStyle(color: color, fontSize: 12)),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
