import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import 'router.dart';
import 'state/providers.dart';
import 'theme/tokens.dart';

class SnapFastApp extends ConsumerWidget {
  const SnapFastApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeName = ref.watch(settingsProvider.select((s) => s.theme));
    final mode = switch (themeName) {
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      _ => ThemeMode.dark,
    };
    return MaterialApp.router(
      title: 'SnapFast',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      themeMode: mode,
      theme: ThemeData(brightness: Brightness.light, useMaterial3: true),
      darkTheme: ThemeData(brightness: Brightness.dark, useMaterial3: true),
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        return FTheme(
          data: dark ? SnapThemes.dark : SnapThemes.light,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
