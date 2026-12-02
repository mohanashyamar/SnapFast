import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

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
              _tab(0, FLucideIcons.house, 'Today'),
              _tab(1, FLucideIcons.bookOpen, 'Journal'),
              Expanded(
                child: Center(
                  child: FButton.icon(
                    onPress: onSnap,
                    child: const Icon(FLucideIcons.camera),
                  ),
                ),
              ),
              _tab(2, FLucideIcons.chartLine, 'Progress'),
              _tab(3, FLucideIcons.user, 'Me'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(int i, IconData icon, String label) {
    final selected = index == i;
    final color = selected ? SnapTokens.fasting : SnapTokens.label;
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
