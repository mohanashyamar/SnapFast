package com.snapfast.app.ui.theme

import androidx.compose.runtime.remember

import android.os.Build
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.snapfast.app.R

/**
 * Colour themes. Every light/dark scheme was checked against WCAG 2.x AA (>= 4.5:1) for
 * text/icon pairs: on-primary, on-containers, on-surface, on-surface-variant and primary-on-surface.
 * See docs/THEMES.md for the computed ratios.
 */
enum class Palette(val id: String, val label: Int, val seed: Color, val accent: Color, val premium: Boolean) {
    SAGE("sage", R.string.th_sage, Color(0xFF3F6F5E), Color(0xFFB5654A), false),
    ROSE("rose", R.string.th_rose, Color(0xFF8E4A5C), Color(0xFFF3DDE0), false),
    SAND("sand", R.string.th_sand, Color(0xFF7A4E2D), Color(0xFF2F7A78), false),
    DYNAMIC("dynamic", R.string.th_dynamic, Color(0xFF6D7A6F), Color(0xFFC9B6A0), false),
    INDIGO("indigo", R.string.th_indigo, Color(0xFF4B4F9C), Color(0xFF8A5D12), true),
    LAVENDER("lavender", R.string.th_lavender, Color(0xFF6750A4), Color(0xFFFFD9E3), true),
    OCEAN("ocean", R.string.th_ocean, Color(0xFF1F6587), Color(0xFFC6E7FF), true);
    companion object { fun of(id: String?) = entries.firstOrNull { it.id == id } ?: SAGE }
}

val dynamicSupported get() = Build.VERSION.SDK_INT >= 31

fun schemeFor(p: Palette, dark: Boolean, ctx: android.content.Context): ColorScheme = when (p) {
    Palette.DYNAMIC -> if (dynamicSupported) { if (dark) dynamicDarkColorScheme(ctx) else dynamicLightColorScheme(ctx) } else schemeFor(Palette.SAGE, dark, ctx)
    Palette.SAGE -> if (dark) darkColorScheme(
        primary = Color(0xFF9FD3BE),
        onPrimary = Color(0xFF0B3A2D),
        primaryContainer = Color(0xFF25574A),
        onPrimaryContainer = Color(0xFFC4E8D8),
        secondary = Color(0xFFD6C3B0),
        onSecondary = Color(0xFF3B2E22),
        secondaryContainer = Color(0xFF524437),
        onSecondaryContainer = Color(0xFFF3DFCB),
        tertiary = Color(0xFFF2B59D),
        onTertiary = Color(0xFF561F0B),
        tertiaryContainer = Color(0xFF7A3620),
        onTertiaryContainer = Color(0xFFFFDBCD),
        surface = Color(0xFF141917),
        onSurface = Color(0xFFE6E1DC),
        surfaceVariant = Color(0xFF3F4944),
        onSurfaceVariant = Color(0xFFBFC9C3),
        outline = Color(0xFF89938D),
        surfaceContainerLow = Color(0xFF1A201D),
        surfaceContainer = Color(0xFF1E2421),
        surfaceContainerHigh = Color(0xFF282E2B),
        surfaceContainerHighest = Color(0xFF333936),
        background = Color(0xFF141917), onBackground = Color(0xFFE6E1DC),
        surfaceContainerLowest = Color(0xFF141917))
    else lightColorScheme(
        primary = Color(0xFF3F6F5E),
        onPrimary = Color(0xFFFFFFFF),
        primaryContainer = Color(0xFFC4E8D8),
        onPrimaryContainer = Color(0xFF0B3A2D),
        secondary = Color(0xFF6B5D4F),
        onSecondary = Color(0xFFFFFFFF),
        secondaryContainer = Color(0xFFF3DFCB),
        onSecondaryContainer = Color(0xFF2A1E12),
        tertiary = Color(0xFF9A4F36),
        onTertiary = Color(0xFFFFFFFF),
        tertiaryContainer = Color(0xFFFFDBCD),
        onTertiaryContainer = Color(0xFF3A0B00),
        surface = Color(0xFFFBF8F4),
        onSurface = Color(0xFF1F1B17),
        surfaceVariant = Color(0xFFE8E1D8),
        onSurfaceVariant = Color(0xFF4D463F),
        outline = Color(0xFF7C756D),
        surfaceContainerLow = Color(0xFFF5F0EA),
        surfaceContainer = Color(0xFFF1ECE5),
        surfaceContainerHigh = Color(0xFFEAE4DC),
        surfaceContainerHighest = Color(0xFFE4DDD4),
        background = Color(0xFFFBF8F4), onBackground = Color(0xFF1F1B17),
        surfaceContainerLowest = Color(0xFFFBF8F4))
    Palette.INDIGO -> if (dark) darkColorScheme(
        primary = Color(0xFFBFC1FF),
        onPrimary = Color(0xFF1E2266),
        primaryContainer = Color(0xFF33377F),
        onPrimaryContainer = Color(0xFFE0E0FF),
        secondary = Color(0xFFC5C4DD),
        onSecondary = Color(0xFF2E2F42),
        secondaryContainer = Color(0xFF454559),
        onSecondaryContainer = Color(0xFFE1E0F9),
        tertiary = Color(0xFFF5BD6F),
        onTertiary = Color(0xFF472A00),
        tertiaryContainer = Color(0xFF664000),
        onTertiaryContainer = Color(0xFFFFDDB4),
        surface = Color(0xFF131318),
        onSurface = Color(0xFFE4E1E9),
        surfaceVariant = Color(0xFF46464F),
        onSurfaceVariant = Color(0xFFC7C5D0),
        outline = Color(0xFF918F9A),
        surfaceContainerLow = Color(0xFF1B1B21),
        surfaceContainer = Color(0xFF1F1F25),
        surfaceContainerHigh = Color(0xFF2A292F),
        surfaceContainerHighest = Color(0xFF35343A),
        background = Color(0xFF131318), onBackground = Color(0xFFE4E1E9),
        surfaceContainerLowest = Color(0xFF131318))
    else lightColorScheme(
        primary = Color(0xFF4B4F9C),
        onPrimary = Color(0xFFFFFFFF),
        primaryContainer = Color(0xFFE0E0FF),
        onPrimaryContainer = Color(0xFF1E2266),
        secondary = Color(0xFF5C5D72),
        onSecondary = Color(0xFFFFFFFF),
        secondaryContainer = Color(0xFFE1E0F9),
        onSecondaryContainer = Color(0xFF191A2C),
        tertiary = Color(0xFF8A5D12),
        onTertiary = Color(0xFFFFFFFF),
        tertiaryContainer = Color(0xFFFFDDB4),
        onTertiaryContainer = Color(0xFF2B1700),
        surface = Color(0xFFFAF8FF),
        onSurface = Color(0xFF1B1B21),
        surfaceVariant = Color(0xFFE3E1EC),
        onSurfaceVariant = Color(0xFF46464F),
        outline = Color(0xFF777680),
        surfaceContainerLow = Color(0xFFF4F2FA),
        surfaceContainer = Color(0xFFEFEDF4),
        surfaceContainerHigh = Color(0xFFE9E7EF),
        surfaceContainerHighest = Color(0xFFE3E1E9),
        background = Color(0xFFFAF8FF), onBackground = Color(0xFF1B1B21),
        surfaceContainerLowest = Color(0xFFFAF8FF))
    Palette.SAND -> if (dark) darkColorScheme(
        primary = Color(0xFFF0BB8E),
        onPrimary = Color(0xFF4A2A10),
        primaryContainer = Color(0xFF633F23),
        onPrimaryContainer = Color(0xFFFFDCC4),
        secondary = Color(0xFFDEC1AE),
        onSecondary = Color(0xFF3F2C1F),
        secondaryContainer = Color(0xFF574235),
        onSecondaryContainer = Color(0xFFFBDDCA),
        tertiary = Color(0xFF98D3D0),
        onTertiary = Color(0xFF003736),
        tertiaryContainer = Color(0xFF004F4D),
        onTertiaryContainer = Color(0xFFB4EFEC),
        surface = Color(0xFF19120D),
        onSurface = Color(0xFFEFE0D6),
        surfaceVariant = Color(0xFF52443B),
        onSurfaceVariant = Color(0xFFD7C3B7),
        outline = Color(0xFF9F8D82),
        surfaceContainerLow = Color(0xFF221A14),
        surfaceContainer = Color(0xFF261E18),
        surfaceContainerHigh = Color(0xFF312822),
        surfaceContainerHighest = Color(0xFF3C332C),
        background = Color(0xFF19120D), onBackground = Color(0xFFEFE0D6),
        surfaceContainerLowest = Color(0xFF19120D))
    else lightColorScheme(
        primary = Color(0xFF7A4E2D),
        onPrimary = Color(0xFFFFFFFF),
        primaryContainer = Color(0xFFFFDCC4),
        onPrimaryContainer = Color(0xFF2E1500),
        secondary = Color(0xFF705B4D),
        onSecondary = Color(0xFFFFFFFF),
        secondaryContainer = Color(0xFFFBDDCA),
        onSecondaryContainer = Color(0xFF28180D),
        tertiary = Color(0xFF2F7A78),
        onTertiary = Color(0xFFFFFFFF),
        tertiaryContainer = Color(0xFFB4EFEC),
        onTertiaryContainer = Color(0xFF002020),
        surface = Color(0xFFFFF8F1),
        onSurface = Color(0xFF221A14),
        surfaceVariant = Color(0xFFF3DFD3),
        onSurfaceVariant = Color(0xFF52443B),
        outline = Color(0xFF85746A),
        surfaceContainerLow = Color(0xFFFFF1E7),
        surfaceContainer = Color(0xFFFAEBE0),
        surfaceContainerHigh = Color(0xFFF4E5DA),
        surfaceContainerHighest = Color(0xFFEEDFD4),
        background = Color(0xFFFFF8F1), onBackground = Color(0xFF221A14),
        surfaceContainerLowest = Color(0xFFFFF8F1))
    Palette.ROSE -> if (dark) darkColorScheme(
        primary = Color(0xFFFFB1C3),
        onPrimary = Color(0xFF561D2E),
        primaryContainer = Color(0xFF72333F),
        onPrimaryContainer = Color(0xFFFFD9E0),
        secondary = Color(0xFFE4BDC4),
        onSecondary = Color(0xFF43292F),
        secondaryContainer = Color(0xFF5C3F45),
        onSecondaryContainer = Color(0xFFFFD9E0),
        tertiary = Color(0xFFEFBD93),
        onTertiary = Color(0xFF462A09),
        tertiaryContainer = Color(0xFF61401E),
        onTertiaryContainer = Color(0xFFFFDDBA),
        surface = Color(0xFF191113),
        onSurface = Color(0xFFF0DEE0),
        surfaceVariant = Color(0xFF524346),
        onSurfaceVariant = Color(0xFFD6C2C5),
        outline = Color(0xFF9F8C8F),
        surfaceContainerLow = Color(0xFF22191B),
        surfaceContainer = Color(0xFF261D1F),
        surfaceContainerHigh = Color(0xFF312829),
        surfaceContainerHighest = Color(0xFF3C3234),
        background = Color(0xFF191113), onBackground = Color(0xFFF0DEE0),
        surfaceContainerLowest = Color(0xFF191113))
    else lightColorScheme(
        primary = Color(0xFF8E4A5C),
        onPrimary = Color(0xFFFFFFFF),
        primaryContainer = Color(0xFFFFD9E0),
        onPrimaryContainer = Color(0xFF3A0719),
        secondary = Color(0xFF75565D),
        onSecondary = Color(0xFFFFFFFF),
        secondaryContainer = Color(0xFFFFD9E0),
        onSecondaryContainer = Color(0xFF2B151B),
        tertiary = Color(0xFF7B5733),
        onTertiary = Color(0xFFFFFFFF),
        tertiaryContainer = Color(0xFFFFDDBA),
        onTertiaryContainer = Color(0xFF2C1700),
        surface = Color(0xFFFFF8F8),
        onSurface = Color(0xFF22191B),
        surfaceVariant = Color(0xFFF3DDE0),
        onSurfaceVariant = Color(0xFF524346),
        outline = Color(0xFF847376),
        surfaceContainerLow = Color(0xFFFFF0F2),
        surfaceContainer = Color(0xFFFAEAEC),
        surfaceContainerHigh = Color(0xFFF4E4E6),
        surfaceContainerHighest = Color(0xFFEEDEE0),
        background = Color(0xFFFFF8F8), onBackground = Color(0xFF22191B),
        surfaceContainerLowest = Color(0xFFFFF8F8))
    Palette.LAVENDER -> if (dark) darkColorScheme(
        primary = Color(0xFFCFBCFF),
        onPrimary = Color(0xFF381E72),
        primaryContainer = Color(0xFF4F378A),
        onPrimaryContainer = Color(0xFFE9DDFF),
        secondary = Color(0xFFCBC2DB),
        onSecondary = Color(0xFF332D41),
        secondaryContainer = Color(0xFF4A4458),
        onSecondaryContainer = Color(0xFFE8DEF8),
        tertiary = Color(0xFFEFB8C8),
        onTertiary = Color(0xFF4A2532),
        tertiaryContainer = Color(0xFF633B48),
        onTertiaryContainer = Color(0xFFFFD9E3),
        surface = Color(0xFF141218),
        onSurface = Color(0xFFE6E0E9),
        surfaceVariant = Color(0xFF49454E),
        onSurfaceVariant = Color(0xFFCAC4CF),
        outline = Color(0xFF948F99),
        surfaceContainerLow = Color(0xFF1D1B20),
        surfaceContainer = Color(0xFF211F24),
        surfaceContainerHigh = Color(0xFF2B292F),
        surfaceContainerHighest = Color(0xFF36343A),
        background = Color(0xFF141218), onBackground = Color(0xFFE6E0E9),
        surfaceContainerLowest = Color(0xFF141218))
    else lightColorScheme(
        primary = Color(0xFF6750A4),
        onPrimary = Color(0xFFFFFFFF),
        primaryContainer = Color(0xFFE9DDFF),
        onPrimaryContainer = Color(0xFF22005D),
        secondary = Color(0xFF625B71),
        onSecondary = Color(0xFFFFFFFF),
        secondaryContainer = Color(0xFFE8DEF8),
        onSecondaryContainer = Color(0xFF1E192B),
        tertiary = Color(0xFF7E5260),
        onTertiary = Color(0xFFFFFFFF),
        tertiaryContainer = Color(0xFFFFD9E3),
        onTertiaryContainer = Color(0xFF31101D),
        surface = Color(0xFFFDF7FF),
        onSurface = Color(0xFF1D1B20),
        surfaceVariant = Color(0xFFE7E0EB),
        onSurfaceVariant = Color(0xFF49454E),
        outline = Color(0xFF7A757F),
        surfaceContainerLow = Color(0xFFF7F2FA),
        surfaceContainer = Color(0xFFF2ECF4),
        surfaceContainerHigh = Color(0xFFECE6EE),
        surfaceContainerHighest = Color(0xFFE6E0E9),
        background = Color(0xFFFDF7FF), onBackground = Color(0xFF1D1B20),
        surfaceContainerLowest = Color(0xFFFDF7FF))
    Palette.OCEAN -> if (dark) darkColorScheme(
        primary = Color(0xFF8CCFF5),
        onPrimary = Color(0xFF00344B),
        primaryContainer = Color(0xFF004C6C),
        onPrimaryContainer = Color(0xFFC6E7FF),
        secondary = Color(0xFFB5C9D7),
        onSecondary = Color(0xFF20333E),
        secondaryContainer = Color(0xFF364A55),
        onSecondaryContainer = Color(0xFFD1E5F4),
        tertiary = Color(0xFFB8C4FF),
        onTertiary = Color(0xFF21305E),
        tertiaryContainer = Color(0xFF384675),
        onTertiaryContainer = Color(0xFFDCE1FF),
        surface = Color(0xFF0F1417),
        onSurface = Color(0xFFDEE3E7),
        surfaceVariant = Color(0xFF41484D),
        onSurfaceVariant = Color(0xFFC1C7CE),
        outline = Color(0xFF8B9198),
        surfaceContainerLow = Color(0xFF171C1F),
        surfaceContainer = Color(0xFF1B2023),
        surfaceContainerHigh = Color(0xFF252B2E),
        surfaceContainerHighest = Color(0xFF303539),
        background = Color(0xFF0F1417), onBackground = Color(0xFFDEE3E7),
        surfaceContainerLowest = Color(0xFF0F1417))
    else lightColorScheme(
        primary = Color(0xFF1F6587),
        onPrimary = Color(0xFFFFFFFF),
        primaryContainer = Color(0xFFC6E7FF),
        onPrimaryContainer = Color(0xFF001E2D),
        secondary = Color(0xFF4E616D),
        onSecondary = Color(0xFFFFFFFF),
        secondaryContainer = Color(0xFFD1E5F4),
        onSecondaryContainer = Color(0xFF0A1E28),
        tertiary = Color(0xFF4F5C8E),
        onTertiary = Color(0xFFFFFFFF),
        tertiaryContainer = Color(0xFFDCE1FF),
        onTertiaryContainer = Color(0xFF0A1846),
        surface = Color(0xFFF6FAFE),
        onSurface = Color(0xFF171C1F),
        surfaceVariant = Color(0xFFDDE3EA),
        onSurfaceVariant = Color(0xFF41484D),
        outline = Color(0xFF71787E),
        surfaceContainerLow = Color(0xFFF0F4F8),
        surfaceContainer = Color(0xFFEAEEF2),
        surfaceContainerHigh = Color(0xFFE4E9ED),
        surfaceContainerHighest = Color(0xFFDFE3E7),
        background = Color(0xFFF6FAFE), onBackground = Color(0xFF171C1F),
        surfaceContainerLowest = Color(0xFFF6FAFE))
}

/** M3 Expressive corner scale (May 2025): 12/16/20/32/48 dp. */
val SnapShapes = Shapes(
    // v1.1: three radii only — 12 (chips, fields), 20 (cards), full (buttons).
    // v1.2 "Sky and light": soft M3 Expressive corners, 28 dp and up for surfaces.
    extraSmall = RoundedCornerShape(16.dp), small = RoundedCornerShape(20.dp), medium = RoundedCornerShape(28.dp),
    large = RoundedCornerShape(32.dp), extraLarge = RoundedCornerShape(40.dp),
)
val XXL = RoundedCornerShape(48.dp)

@OptIn(androidx.compose.ui.text.ExperimentalTextApi::class)
private fun varFamily(res: Int) = androidx.compose.ui.text.font.FontFamily(listOf(400, 500, 600, 700).map { w ->
    androidx.compose.ui.text.font.Font(res, FontWeight(w), variationSettings = androidx.compose.ui.text.font.FontVariation.Settings(androidx.compose.ui.text.font.FontVariation.weight(w)))
})
/** Plus Jakarta Sans for Latin scripts; Noto Sans for Arabic, Devanagari and Tamil (all OFL, bundled). */
fun familyFor(lang: String) = when (lang) {
    "ar" -> varFamily(com.snapfast.app.R.font.noto_arabic)
    "hi" -> varFamily(com.snapfast.app.R.font.noto_devanagari)
    "ta" -> varFamily(com.snapfast.app.R.font.noto_tamil)
    "ja", "zh", "ru" -> androidx.compose.ui.text.font.FontFamily.Default // CJK/Cyrillic: system Noto (Jakarta has no glyphs)
    else -> varFamily(com.snapfast.app.R.font.jakarta)
}
private val base = Typography()
fun Typography.withFamily(f: androidx.compose.ui.text.font.FontFamily) = copy(
    displayLarge = displayLarge.copy(fontFamily = f), displayMedium = displayMedium.copy(fontFamily = f), displaySmall = displaySmall.copy(fontFamily = f),
    headlineLarge = headlineLarge.copy(fontFamily = f), headlineMedium = headlineMedium.copy(fontFamily = f), headlineSmall = headlineSmall.copy(fontFamily = f),
    titleLarge = titleLarge.copy(fontFamily = f), titleMedium = titleMedium.copy(fontFamily = f), titleSmall = titleSmall.copy(fontFamily = f),
    bodyLarge = bodyLarge.copy(fontFamily = f), bodyMedium = bodyMedium.copy(fontFamily = f), bodySmall = bodySmall.copy(fontFamily = f),
    labelLarge = labelLarge.copy(fontFamily = f), labelMedium = labelMedium.copy(fontFamily = f), labelSmall = labelSmall.copy(fontFamily = f),
)
val SnapType = base.copy(
    displayLarge = base.displayLarge.copy(fontWeight = FontWeight.Bold, letterSpacing = (-1).sp),
    displaySmall = base.displaySmall.copy(fontWeight = FontWeight.SemiBold),
    headlineMedium = base.headlineMedium.copy(fontWeight = FontWeight.Bold),
    headlineSmall = base.headlineSmall.copy(fontWeight = FontWeight.SemiBold),
    // v1.1 type scale: Display 40 (timer), Headline 28, Title 22, Body 18, Label 16, Caption 14 minimum.
    displayMedium = base.displayMedium.copy(fontSize = 40.sp, lineHeight = 48.sp, fontWeight = FontWeight.Bold),
    headlineLarge = base.headlineLarge.copy(fontSize = 28.sp, lineHeight = 36.sp, fontWeight = FontWeight.Bold),
    titleLarge = base.titleLarge.copy(fontSize = 22.sp, fontWeight = FontWeight.SemiBold),
    titleMedium = base.titleMedium.copy(fontSize = 18.sp, fontWeight = FontWeight.SemiBold),
    bodyLarge = base.bodyLarge.copy(fontSize = 18.sp, lineHeight = 26.sp),
    bodyMedium = base.bodyMedium.copy(fontSize = 18.sp, lineHeight = 26.sp),
    bodySmall = base.bodySmall.copy(fontSize = 16.sp, lineHeight = 22.sp),
    labelLarge = base.labelLarge.copy(fontSize = 16.sp),
    labelMedium = base.labelMedium.copy(fontSize = 14.sp),
    labelSmall = base.labelSmall.copy(fontSize = 14.sp),
)

/** Gentle mode: hide calories, weight and streak numbers. */
val LocalGentle = staticCompositionLocalOf { false }

@Composable
fun SnapFastTheme(theme: String = "system", palette: String = "sage", gentle: Boolean = false, matchPhone: Boolean = false, faith: Boolean = false, content: @Composable () -> Unit) {
    val dark = when (theme) { "dark" -> true; "light" -> false; else -> isSystemInDarkTheme() }
    // "Match my phone" uses wallpaper colours, except while a faith season theme is showing (it keeps its own palette).
    val scheme = schemeFor(if (matchPhone && !faith && dynamicSupported) Palette.DYNAMIC else Palette.of(palette), dark, LocalContext.current)
    CompositionLocalProvider(LocalGentle provides gentle) {
        val lang = androidx.compose.ui.platform.LocalConfiguration.current.locales[0].language
        val type = remember(lang) { SnapType.withFamily(familyFor(lang)).let { if (lang in latinLangs) it.withDisplay(Fraunces) else it } }
        MaterialTheme(colorScheme = skyScheme(scheme, dark), shapes = SnapShapes, typography = type, content = content)
    }
}

// ---------------- v1.2 "Sky and light" ----------------
private val latinLangs = setOf("en", "fr", "es", "de", "it", "pt", "nl", "id", "ms", "tr", "sw", "fil", "tl", "pl", "ro", "sv", "da", "nb", "fi")
/** Fraunces (OFL, Latin subset, opsz 72 / SOFT 100) for display numbers and headlines. */
@OptIn(androidx.compose.ui.text.ExperimentalTextApi::class)
val Fraunces = androidx.compose.ui.text.font.FontFamily(listOf(400, 500, 600).map { w ->
    androidx.compose.ui.text.font.Font(com.snapfast.app.R.font.fraunces, FontWeight(w), variationSettings = androidx.compose.ui.text.font.FontVariation.Settings(androidx.compose.ui.text.font.FontVariation.weight(w)))
})
fun Typography.withDisplay(f: androidx.compose.ui.text.font.FontFamily) = copy(
    displayLarge = displayLarge.copy(fontFamily = f, fontWeight = FontWeight.Normal, fontSize = 88.sp, lineHeight = 92.sp, letterSpacing = (-2).sp),
    displayMedium = displayMedium.copy(fontFamily = f, fontWeight = FontWeight.Normal, fontSize = 56.sp, lineHeight = 62.sp, letterSpacing = (-1).sp),
    displaySmall = displaySmall.copy(fontFamily = f, fontWeight = FontWeight.Normal, fontSize = 40.sp, lineHeight = 46.sp),
    headlineLarge = headlineLarge.copy(fontFamily = f, fontWeight = FontWeight.Medium, fontSize = 32.sp, lineHeight = 38.sp),
    headlineMedium = headlineMedium.copy(fontFamily = f, fontWeight = FontWeight.Medium, fontSize = 28.sp, lineHeight = 34.sp),
    headlineSmall = headlineSmall.copy(fontFamily = f, fontWeight = FontWeight.Medium, fontSize = 24.sp, lineHeight = 30.sp),
)
/** Cream text used on every sky. */
val Cream = Color(0xFFFFF7E8)
val CreamDim = Color(0xE6FFF7E8)
/** Botanical accents for Journal and the garden. */
val Sage = Color(0xFF7FA58C)
val Terracotta = Color(0xFFC9805C)

/** Real indigo night in dark mode, warm cream paper in light mode, and no red anywhere (errors are amber). */
fun skyScheme(s: ColorScheme, dark: Boolean): ColorScheme = if (dark) s.copy(
    background = Color(0xFF0E1233), surface = Color(0xFF0E1233), onBackground = Cream, onSurface = Cream,
    surfaceVariant = Color(0xFF262B5C), onSurfaceVariant = Color(0xFFD9D3E8),
    surfaceContainerLowest = Color(0xFF0A0D29), surfaceContainerLow = Color(0xFF151A45), surfaceContainer = Color(0xFF1A2050),
    surfaceContainerHigh = Color(0xFF222860), surfaceContainerHighest = Color(0xFF2A316D),
    outline = Color(0xFF6E6F9A), outlineVariant = Color(0xFF383D72),
    error = Color(0xFFF2B866), onError = Color(0xFF3A2600), errorContainer = Color(0xFF5A3F12), onErrorContainer = Color(0xFFFFE3B8),
) else s.copy(
    background = Color(0xFFFBF6EC), surface = Color(0xFFFBF6EC),
    surfaceContainerLowest = Color(0xFFFFFFFF), surfaceContainerLow = Color(0xFFF6EFE2), surfaceContainer = Color(0xFFF1E9DA),
    surfaceContainerHigh = Color(0xFFEBE2D1), surfaceContainerHighest = Color(0xFFE5DBC8),
    error = Color(0xFF8A5A00), onError = Color.White, errorContainer = Color(0xFFFFE3B8), onErrorContainer = Color(0xFF2E1D00),
)

enum class SkyPhase { DAWN, MIDDAY, DUSK, NIGHT }
/** 3-stop sky per theme and phase (top, middle, horizon) plus one accent. Faith seasons always use the neutral night sky. */
data class Sky(val top: Color, val mid: Color, val low: Color, val accent: Color)
fun skyFor(palette: Palette, phase: SkyPhase, dark: Boolean): Sky {
    if (dark || phase == SkyPhase.NIGHT) return Sky(Color(0xFF0B0F2E), Color(0xFF1C2366), Color(0xFF3A3F8F), Color(0xFFF3E3B0))
    val tint = palette.seed
    return when (phase) {
        SkyPhase.DAWN -> Sky(Color(0xFF6C7FC4), Color(0xFFE6A4A8), Color(0xFFF7D2A6), Color(0xFFFFE6A8))
        SkyPhase.MIDDAY -> Sky(Color(0xFF3F86C9), Color(0xFF7FB6E3), lerp(Color(0xFFCFE6F2), tint, 0.12f), Color(0xFFFFE08A))
        SkyPhase.DUSK -> Sky(Color(0xFF3E3A7A), Color(0xFFB36A8F), Color(0xFFF0A878), Color(0xFFFFD08A))
        SkyPhase.NIGHT -> Sky(Color(0xFF0B0F2E), Color(0xFF1C2366), Color(0xFF3A3F8F), Color(0xFFF3E3B0))
    }
}
private fun lerp(a: Color, b: Color, f: Float) = androidx.compose.ui.graphics.lerp(a, b, f)
