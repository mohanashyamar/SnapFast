import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import 'router.dart';
import 'state/providers.dart';
import 'theme/palettes.dart';
import 'theme/tokens.dart';

class SnapFastApp extends ConsumerWidget {
  const SnapFastApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeName = ref.watch(settingsProvider.select((s) => s.theme));
    final paletteId = ref.watch(settingsProvider.select((s) => s.palette));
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
        final palette = SnapPalettes.resolve(paletteId, dark: dark);
        final base = dark ? SnapThemes.dark : SnapThemes.light;
        final data = FThemeData(
          touch: true,
          debugLabel: base.debugLabel,
          colors: base.colors.copyWith(primary: palette.fasting, primaryForeground: palette.ink),
        );
        return FTheme(
          data: data,
          child: SnapPaletteScope(palette: palette, child: child ?? const SizedBox.shrink()),
        );
      },
    );
  }
}
