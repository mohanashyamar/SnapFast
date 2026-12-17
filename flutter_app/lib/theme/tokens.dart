import 'package:flutter/widgets.dart';

import 'package:forui/forui.dart';

import 'snap_motion.dart';

/// SnapFast surfaces in the roles used by a dark fitness dashboard.
/// Saturated color is reserved for data. A missed day stays on [pause].
class SnapTokens {
  const SnapTokens._();

  static const canvas = Color(0xFF0A0D10);
  static const card = Color(0xFF12161C);
  static const sheet = Color(0xFF1A2028);
  static const hairline = Color(0xFF243040);
  static const text = Color(0xFFF2F5F7);
  static const label = Color(0xFF8B97A6);
  static const fasting = Color(0xFF1FBF86);
  static const fastingInk = Color(0xFF06281A);
  static const meal = Color(0xFF3CB4E8);
  static const fat = Color(0xFFE0A84A);
  static const pause = Color(0xFF6B7785);
  static const error = Color(0xFFE15D64);
  static const brandPurple = Color(0xFF8B6CFF);

  static const canvasLight = Color(0xFFF3F5F7);
  static const cardLight = Color(0xFFFFFFFF);
  static const sheetLight = Color(0xFFE7ECF1);
  static const hairlineLight = Color(0xFFD5DCE3);
  static const textLight = Color(0xFF12161C);
  static const labelLight = Color(0xFF5C6B7A);
  static const fastingLight = Color(0xFF0E7A56);
  static const mealLight = Color(0xFF0C6E93);
  static const fatLight = Color(0xFF8A5A10);
  static const pauseLight = Color(0xFF8B97A6);
  static const errorLight = Color(0xFFA33B42);
  static const brandPurpleLight = Color(0xFF6D4AFF);

  static const litEdge = Color(0x33F2F5F7);
  static const litEdgeLight = Color(0xFFFFFFFF);
  static const recess = Color(0xFF080B0E);
  static const recessLight = Color(0xFFE4E9EE);
  static const notice = Color(0xFFE0A84A);
  static const noticeLight = Color(0xFF8A5A10);
  static const lift = Color(0x66000000);
  static const liftLight = Color(0x2412161C);
}

class SnapColors {
  const SnapColors({
    required this.dark,
    required this.canvas,
    required this.card,
    required this.sheet,
    required this.hairline,
    required this.label,
    required this.recess,
    required this.text,
    required this.litEdge,
    required this.notice,
    required this.error,
    required this.lift,
    required this.brandPurple,
  });

  final bool dark;
  final Color canvas;
  final Color card;
  final Color sheet;
  final Color hairline;
  final Color label;
  final Color recess;
  final Color text;
  final Color litEdge;
  final Color notice;
  final Color error;
  final Color lift;
  final Color brandPurple;

  static const darkColors = SnapColors(
    dark: true,
    canvas: SnapTokens.canvas,
    card: SnapTokens.card,
    sheet: SnapTokens.sheet,
    hairline: SnapTokens.hairline,
    label: SnapTokens.label,
    recess: SnapTokens.recess,
    text: SnapTokens.text,
    litEdge: SnapTokens.litEdge,
    notice: SnapTokens.notice,
    error: SnapTokens.error,
    lift: SnapTokens.lift,
    brandPurple: SnapTokens.brandPurple,
  );

  static const lightColors = SnapColors(
    dark: false,
    canvas: SnapTokens.canvasLight,
    card: SnapTokens.cardLight,
    sheet: SnapTokens.sheetLight,
    hairline: SnapTokens.hairlineLight,
    label: SnapTokens.labelLight,
    recess: SnapTokens.recessLight,
    text: SnapTokens.textLight,
    litEdge: SnapTokens.litEdgeLight,
    notice: SnapTokens.noticeLight,
    error: SnapTokens.errorLight,
    lift: SnapTokens.liftLight,
    brandPurple: SnapTokens.brandPurpleLight,
  );

  static SnapColors of(BuildContext context) => SnapCanvas.darkOf(context) ? darkColors : lightColors;
}

class SnapType {
  const SnapType._();

  static const displayFace = 'Fraunces';
  static const bodyFace = 'Outfit';
  static const fallback = [bodyFace, 'packages/forui/Inter'];

  static const displayTimer = TextStyle(fontFamily: displayFace, fontFamilyFallback: fallback, fontSize: 64, fontWeight: FontWeight.w600, height: 1.02, letterSpacing: -1.4, fontFeatures: [FontFeature.tabularFigures()]);
  static const stageTitle = TextStyle(fontFamily: displayFace, fontFamilyFallback: fallback, fontSize: 26, fontWeight: FontWeight.w600, height: 1.15, letterSpacing: -0.4);
  static const sectionTitle = TextStyle(fontFamily: bodyFace, fontFamilyFallback: fallback, fontSize: 18, fontWeight: FontWeight.w600, letterSpacing: -0.3, height: 1.25);
  static const body = TextStyle(fontFamily: bodyFace, fontFamilyFallback: fallback, fontSize: 15, height: 1.35);
  static const value = TextStyle(fontFamily: bodyFace, fontFamilyFallback: fallback, fontSize: 16, fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()]);
  static const label = TextStyle(fontFamily: bodyFace, fontFamilyFallback: fallback, fontSize: 12, height: 1.3);
  static const caption = TextStyle(fontFamily: bodyFace, fontFamilyFallback: fallback, fontSize: 12, height: 1.3, fontWeight: FontWeight.w500);
  static const micro = TextStyle(fontFamily: bodyFace, fontFamilyFallback: fallback, fontSize: 12, letterSpacing: 1.1, fontWeight: FontWeight.w600);

  static TextStyle figures(TextStyle style) => style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}

class SnapSpace {
  const SnapSpace._();

  static const s1 = 4.0;
  static const s2 = 8.0;
  static const s3 = 12.0;
  static const s4 = 16.0;
  static const s5 = 20.0;
  static const s6 = 24.0;
  static const s8 = 32.0;
}

class SnapRadius {
  const SnapRadius._();

  static const card = 26.0;
  static const recess = 16.0;
  static const pill = 999.0;
}

class SnapIcon {
  const SnapIcon._();

  static const row = 18.0;
  static const tab = 22.0;
  static const header = 24.0;
}

class SnapInsets {
  const SnapInsets._();

  /// Raised camera overlap (22) plus the tab row (64).
  static const nav = 86.0;

  /// Clears the raised Snap control and the tab bar on every main tab.
  static const bottom = 128.0;

  /// Nav height plus the system gesture inset, so the last card can scroll clear.
  static double scrollBottom(BuildContext context) {
    final safe = MediaQuery.paddingOf(context).bottom;
    final pad = nav + safe + SnapSpace.s6;
    return pad > bottom ? pad : bottom.toDouble();
  }
}

class SnapScroll {
  const SnapScroll._();

  static const physics = ClampingScrollPhysics();
}

class SnapSprings {
  const SnapSprings._();

  static const settle = SnapMotion.settle;
  static const slosh = SnapMotion.slosh;
  static const reveal = SnapMotion.reveal;
}

class SnapCanvas extends InheritedWidget {
  const SnapCanvas({super.key, required this.dark, required super.child});

  final bool dark;

  static bool darkOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SnapCanvas>()?.dark ?? true;

  @override
  bool updateShouldNotify(SnapCanvas oldWidget) => dark != oldWidget.dark;
}

class SnapThemes {
  const SnapThemes._();

  static FTypography type(FColors colors) => FTypography(
        display: FTypeface.inherit(colors: colors, touch: true, fontFamily: SnapType.bodyFace, fontFamilyFallback: SnapType.fallback),
        body: FTypeface.inherit(colors: colors, touch: true, fontFamily: SnapType.bodyFace, fontFamilyFallback: SnapType.fallback),
      );

  static final dark = FThemeData(
    touch: true,
    debugLabel: 'SnapFast Dark',
    typography: type(FColors.neutralDark),
    colors: FColors.neutralDark.copyWith(
      background: SnapTokens.canvas,
      foreground: SnapTokens.text,
      card: SnapTokens.card,
      secondary: SnapTokens.sheet,
      secondaryForeground: SnapTokens.text,
      muted: SnapTokens.sheet,
      mutedForeground: SnapTokens.label,
      border: SnapTokens.hairline,
      primary: SnapTokens.fasting,
      primaryForeground: SnapTokens.fastingInk,
      destructive: SnapTokens.error,
      destructiveForeground: SnapTokens.text,
      error: SnapTokens.error,
      errorForeground: SnapTokens.text,
    ),
  );

  static final light = FThemeData(
    touch: true,
    debugLabel: 'SnapFast Light',
    typography: type(FColors.neutralLight),
    colors: FColors.neutralLight.copyWith(
      background: SnapTokens.canvasLight,
      foreground: SnapTokens.textLight,
      card: SnapTokens.cardLight,
      secondary: SnapTokens.sheetLight,
      secondaryForeground: SnapTokens.textLight,
      muted: SnapTokens.sheetLight,
      mutedForeground: SnapTokens.labelLight,
      border: SnapTokens.hairlineLight,
      primary: SnapTokens.fastingLight,
      primaryForeground: const Color(0xFFFFFFFF),
      destructive: SnapTokens.errorLight,
      error: SnapTokens.errorLight,
    ),
  );
}
