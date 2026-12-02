import 'package:flutter/widgets.dart';

import 'package:forui/forui.dart';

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
}

class SnapThemes {
  const SnapThemes._();

  static final dark = FThemeData(
    touch: true,
    debugLabel: 'SnapFast Dark',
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
