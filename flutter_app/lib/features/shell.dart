import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../theme/palettes.dart';
import '../theme/tokens.dart';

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
    return DecoratedBox(
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: SnapTokens.hairline))),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              _tab(context, 0, FLucideIcons.house, 'Today'),
              _tab(context, 1, FLucideIcons.bookOpen, 'Journal'),
            Expanded(
              child: Center(
                child: GestureDetector(
                  key: const Key('snap-tab'),
                  onTap: onSnap,
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(color: SnapPalette.of(context).fasting, shape: BoxShape.circle),
                    child: Icon(FLucideIcons.camera, color: SnapPalette.of(context).ink),
                  ),
                ),
              ),
            ),
              _tab(context, 2, FLucideIcons.chartLine, 'Progress'),
              _tab(context, 3, FLucideIcons.user, 'Me'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(BuildContext context, int i, IconData icon, String label) {
    final palette = SnapPalette.of(context);
    final selected = index == i;
    final color = selected ? palette.fasting : SnapTokens.label;
    return Expanded(
      child: GestureDetector(
        onTap: () => onTab(i),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(color: color, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
