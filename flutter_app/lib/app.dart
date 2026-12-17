import 'dart:io';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import 'debug_log.dart';
import 'platform/health_sync_service.dart';
import 'platform/host.dart';
import 'platform/ios_surface.dart';
import 'platform/wallpaper.dart';
import 'router.dart';
import 'state/providers.dart';
import 'theme/palettes.dart';
import 'theme/tokens.dart';

class SnapFastApp extends ConsumerWidget {
  const SnapFastApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(healthLogBindingProvider);
    final router = ref.watch(routerProvider);
    final themeName = ref.watch(settingsProvider.select((s) => s.theme));
    final paletteId = ref.watch(settingsProvider.select((s) => s.palette));
    final materialYou = ref.watch(settingsProvider.select((s) => s.materialYou));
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
      theme: ThemeData(brightness: Brightness.light, useMaterial3: true, fontFamily: SnapType.bodyFace, fontFamilyFallback: SnapType.fallback),
      darkTheme: ThemeData(brightness: Brightness.dark, useMaterial3: true, fontFamily: SnapType.bodyFace, fontFamilyFallback: SnapType.fallback),
      builder: (context, child) {
        final platformDark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
        final dark = switch (themeName) {
          'light' => false,
          'system' => platformDark,
          _ => true,
        };
        final home = child ?? const SizedBox.shrink();
        return _Wallpaper(
          dark: dark,
          enabled: materialYou,
          paletteId: paletteId,
          child: PlatformHost(child: Platform.isIOS ? IosSurfaceSync(child: home) : home),
        );
      },
    );
  }
}

class _Wallpaper extends StatefulWidget {
  const _Wallpaper({required this.dark, required this.enabled, required this.paletteId, required this.child});

  final bool dark;
  final bool enabled;
  final String paletteId;
  final Widget child;

  @override
  State<_Wallpaper> createState() => _WallpaperState();
}

class _WallpaperState extends State<_Wallpaper> {
  ColorScheme? _light;
  ColorScheme? _dark;

  @override
  void initState() {
    super.initState();
    if (Platform.environment['FLUTTER_TEST'] == 'true') {
      final hex = Platform.environment['SNAPFAST_WALLPAPER_SEED'];
      if (hex != null && hex.length == 6) {
        final color = Color(int.parse(hex, radix: 16) + 0xFF000000);
        _light = ColorScheme.light(primary: color);
        _dark = ColorScheme.dark(primary: color);
      }
      return;
    }
    _load();
  }

  Future<void> _load() async {
    try {
      final core = await DynamicColorPlugin.getCorePalette();
      if (!mounted || core == null) return;
      setState(() {
        _light = core.toColorScheme();
        _dark = core.toColorScheme(brightness: Brightness.dark);
      });
    } catch (error) {
      debugNote('wallpaper palette', error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = widget.dark;
    var palette = SnapPalettes.resolve(widget.paletteId, dark: dark);
    if (widget.enabled) {
      final scheme = dark ? _dark : _light;
      palette = WallpaperAccent.adapt(palette, scheme?.primary, dark: dark);
    }
    final base = dark ? SnapThemes.dark : SnapThemes.light;
    final data = FThemeData(
      touch: true,
      debugLabel: base.debugLabel,
      colors: base.colors.copyWith(primary: palette.fasting, primaryForeground: palette.ink),
      typography: base.typography,
    );
    return FTheme(
      data: data,
      child: SnapCanvas(dark: dark, child: SnapPaletteScope(palette: palette, child: widget.child)),
    );
  }
}
