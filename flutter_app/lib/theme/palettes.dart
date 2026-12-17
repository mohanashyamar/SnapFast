import 'package:flutter/widgets.dart';

import 'tokens.dart';

/// Whoop-style surfaces stay on [SnapTokens]. These palettes only recolor the data accent.
class SnapPalette {
  const SnapPalette({
    required this.id,
    required this.label,
    required this.premium,
    required this.fasting,
    required this.ink,
    required this.meal,
  });

  final String id;
  final String label;
  final bool premium;
  final Color fasting;
  final Color ink;
  final Color meal;

  /// Second tone for a ring or dial. Sand stays brown. Its meal color is a teal,
  /// and a sweep from brown through that teal reads as Sage.
  Color get companion {
    if (id != 'sand') return meal;
    final light = fasting.computeLuminance() > 0.45;
    return Color.lerp(fasting, ink, light ? 0.42 : 0.32)!;
  }

  /// A lighter stop for rings, buttons, and the hero wash. Not a new surface token.
  Color get glow => Color.lerp(fasting, const Color(0xFFFFFFFF), 0.42)!;

  /// A deeper stop in the same family. Keeps stripes and arcs off a second hue.
  Color get depth => Color.lerp(fasting, ink, 0.35)!;

  static const sage = SnapPalette(id: 'sage', label: 'Sage', premium: false, fasting: Color(0xFF9FD3BE), ink: Color(0xFF0B3A2D), meal: Color(0xFF7EC8E3));

  static SnapPalette of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SnapPaletteScope>();
    return scope?.palette ?? sage;
  }
}

class SnapPaletteScope extends InheritedWidget {
  const SnapPaletteScope({super.key, required this.palette, required super.child});

  final SnapPalette palette;

  @override
  bool updateShouldNotify(SnapPaletteScope oldWidget) => oldWidget.palette.id != palette.id || oldWidget.palette.fasting != palette.fasting;
}

class SnapPalettes {
  const SnapPalettes._();

  static const ids = ['sage', 'rose', 'sand', 'indigo', 'lavender', 'ocean'];

  static SnapPalette resolve(String id, {required bool dark}) {
    final pair = _all[id] ?? _all['sage']!;
    return dark ? pair.$1 : pair.$2;
  }

  static final _all = <String, (SnapPalette, SnapPalette)>{
    'sage': (
      const SnapPalette(id: 'sage', label: 'Sage', premium: false, fasting: Color(0xFF9FD3BE), ink: Color(0xFF0B3A2D), meal: Color(0xFF7EC8E3)),
      const SnapPalette(id: 'sage', label: 'Sage', premium: false, fasting: Color(0xFF3F6F5E), ink: Color(0xFFFFFFFF), meal: Color(0xFF0C6E93)),
    ),
    'rose': (
      const SnapPalette(id: 'rose', label: 'Rose', premium: false, fasting: Color(0xFFF0C2CC), ink: Color(0xFF3A1520), meal: Color(0xFFE7B4C0)),
      const SnapPalette(id: 'rose', label: 'Rose', premium: false, fasting: Color(0xFF8E4A5C), ink: Color(0xFFFFFFFF), meal: Color(0xFFA85172)),
    ),
    'sand': (
      const SnapPalette(id: 'sand', label: 'Sand', premium: false, fasting: Color(0xFFE6C7A2), ink: Color(0xFF3A2412), meal: Color(0xFF7FB8B6)),
      const SnapPalette(id: 'sand', label: 'Sand', premium: false, fasting: Color(0xFF7A4E2D), ink: Color(0xFFFFFFFF), meal: Color(0xFF2F7A78)),
    ),
    'indigo': (
      const SnapPalette(id: 'indigo', label: 'Indigo', premium: true, fasting: Color(0xFFC5C8F5), ink: Color(0xFF1C2048), meal: Color(0xFFE0A84A)),
      const SnapPalette(id: 'indigo', label: 'Indigo', premium: true, fasting: Color(0xFF4B4F9C), ink: Color(0xFFFFFFFF), meal: Color(0xFF8A5D12)),
    ),
    'lavender': (
      const SnapPalette(id: 'lavender', label: 'Lavender', premium: true, fasting: Color(0xFFD4C4F5), ink: Color(0xFF2A1848), meal: Color(0xFFFFD9E3)),
      const SnapPalette(id: 'lavender', label: 'Lavender', premium: true, fasting: Color(0xFF6750A4), ink: Color(0xFFFFFFFF), meal: Color(0xFF8E4A5C)),
    ),
    'ocean': (
      const SnapPalette(id: 'ocean', label: 'Ocean', premium: true, fasting: Color(0xFF9AD4F0), ink: Color(0xFF062433), meal: Color(0xFFC6E7FF)),
      const SnapPalette(id: 'ocean', label: 'Ocean', premium: true, fasting: Color(0xFF1F6587), ink: Color(0xFFFFFFFF), meal: Color(0xFF0C6E93)),
    ),
  };
}
