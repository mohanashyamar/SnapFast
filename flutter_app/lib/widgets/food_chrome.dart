import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../domain/diet.dart';
import '../theme/diet_palette.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';

/// Food screens take their foreground, fields, and primary actions from SnapColors.
///
/// A parent [FTheme] animates, so the first frame can still be the light theme.
/// This applies the settled Snap theme immediately: light text on dark surfaces,
/// card fills instead of white fields, and the diet accent on primary actions.
class FoodChrome extends StatelessWidget {
  const FoodChrome({super.key, required this.diet, required this.child});

  final DietKind diet;
  final Widget child;

  static final Map<String, FThemeData> _themes = {};

  static FThemeData _theme(bool dark, DietKind diet, SnapPalette palette) {
    if (diet == DietKind.unset) {
      final key = '${dark ? 'd' : 'l'}-palette-${palette.id}-${palette.fasting.toARGB32()}';
      return _themes.putIfAbsent(key, () {
        final base = dark ? SnapThemes.dark : SnapThemes.light;
        return FThemeData(
          touch: true,
          debugLabel: base.debugLabel,
          typography: base.typography,
          colors: base.colors.copyWith(primary: palette.fasting, primaryForeground: palette.ink),
        );
      });
    }
    final key = '${dark ? 'd' : 'l'}-${diet.name}';
    return _themes.putIfAbsent(key, () {
      final base = dark ? SnapThemes.dark : SnapThemes.light;
      final tone = DietPalette.of(diet, dark: dark);
      return FThemeData(
        touch: true,
        debugLabel: 'SnapFast ${diet.name}',
        typography: base.typography,
        colors: base.colors.copyWith(
          primary: tone.accent,
          primaryForeground: tone.ink,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = SnapCanvas.darkOf(context);
    final colors = SnapColors.of(context);
    final data = _theme(dark, diet, SnapPalette.of(context));
    return FBasicTheme(
      data: data,
      child: DefaultTextStyle(
        style: SnapType.body.copyWith(color: colors.text),
        child: IconTheme(
          data: IconThemeData(color: colors.text),
          child: child,
        ),
      ),
    );
  }
}
