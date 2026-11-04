package com.snapfast.app.ui.icons

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.material3.Icon
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.PathBuilder
import androidx.compose.ui.graphics.vector.path
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

/**
 * "Petal": SnapFast's own icon set (original, drawn in code; not derived from any icon pack).
 * 24 dp grid, 2 dp live-area padding, 2 dp rounded strokes, and a duotone soft fill blob.
 */
class Petal(val name: String, val stroke: ImageVector, val fill: ImageVector)

private fun vec(name: String, filled: Boolean, block: PathBuilder.() -> Unit) = ImageVector.Builder(name, 24.dp, 24.dp, 24f, 24f).apply {
    if (filled) path(fill = SolidColor(Color.Black), pathBuilder = block)
    else path(stroke = SolidColor(Color.Black), strokeLineWidth = 2f, strokeLineCap = StrokeCap.Round, strokeLineJoin = StrokeJoin.Round, pathBuilder = block)
}.build()

private fun petal(name: String, fill: PathBuilder.() -> Unit, stroke: PathBuilder.() -> Unit) = Petal(name, vec(name, false, stroke), vec("$name.fill", true, fill))

// geometry helpers
private fun PathBuilder.circle(cx: Float, cy: Float, r: Float) { moveTo(cx - r, cy); arcToRelative(r, r, 0f, true, true, 2 * r, 0f); arcToRelative(r, r, 0f, true, true, -2 * r, 0f); close() }
private fun PathBuilder.rrect(l: Float, t: Float, r: Float, b: Float, rad: Float) {
    moveTo(l + rad, t); lineTo(r - rad, t); arcTo(rad, rad, 0f, false, true, r, t + rad); lineTo(r, b - rad); arcTo(rad, rad, 0f, false, true, r - rad, b)
    lineTo(l + rad, b); arcTo(rad, rad, 0f, false, true, l, b - rad); lineTo(l, t + rad); arcTo(rad, rad, 0f, false, true, l + rad, t); close()
}
private fun PathBuilder.line(x1: Float, y1: Float, x2: Float, y2: Float) { moveTo(x1, y1); lineTo(x2, y2) }
private fun PathBuilder.leaf(x1: Float, y1: Float, x2: Float, y2: Float, bulge: Float) {
    moveTo(x1, y1); quadTo((x1 + x2) / 2 - bulge, (y1 + y2) / 2 - bulge, x2, y2); quadTo((x1 + x2) / 2 + bulge, (y1 + y2) / 2 + bulge, x1, y1); close()
}
private fun PathBuilder.blob(cx: Float, cy: Float, r: Float) = circle(cx + 1f, cy + 1f, r)

object Petals {
    val Today = petal("today", { blob(12f, 11f, 6f) }) { circle(12f, 11f, 4f); line(3f, 18f, 21f, 18f); line(12f, 3f, 12f, 4.5f); line(5.5f, 6f, 6.5f, 7f); line(18.5f, 6f, 17.5f, 7f); line(7f, 21f, 17f, 21f) }
    val Journal = petal("journal", { rrect(6f, 4f, 19f, 20f, 3f) }) { rrect(5f, 3f, 19f, 21f, 3f); line(9f, 3f, 9f, 21f); leaf(12f, 14f, 16f, 8f, 1.6f) }
    val Me = petal("me", { blob(12f, 9f, 4f) }) { circle(12f, 8.5f, 3.5f); moveTo(5f, 20.5f); curveTo(5.5f, 15.5f, 18.5f, 15.5f, 19f, 20.5f) }
    val Timer = petal("timer", { blob(12f, 15f, 4f) }) { line(7f, 3f, 17f, 3f); line(7f, 21f, 17f, 21f); moveTo(8f, 3f); curveTo(8f, 9f, 16f, 9f, 16f, 3f); moveTo(8f, 21f); curveTo(8f, 15f, 12f, 12f, 12f, 12f); curveTo(12f, 12f, 16f, 15f, 16f, 21f) }
    val Garden = petal("garden", { rrect(7f, 14f, 18f, 21f, 2.5f) }) { moveTo(6f, 14f); lineTo(18f, 14f); lineTo(16.5f, 21f); lineTo(7.5f, 21f); close(); line(12f, 14f, 12f, 8f); leaf(12f, 9f, 7f, 5f, 1.8f); leaf(12f, 8f, 17f, 4f, 1.8f) }
    val Camera = petal("camera", { blob(12f, 13f, 5f) }) { rrect(3f, 7f, 21f, 19f, 4f); circle(12f, 13f, 3.5f); line(8f, 7f, 9.5f, 4.5f); line(9.5f, 4.5f, 14.5f, 4.5f); line(14.5f, 4.5f, 16f, 7f) }
    val Barcode = petal("barcode", { rrect(4f, 5f, 20f, 19f, 3f) }) { line(5f, 6f, 5f, 18f); line(8f, 6f, 8f, 18f); line(11f, 6f, 11f, 14f); line(14f, 6f, 14f, 18f); line(17f, 6f, 17f, 14f); line(19.5f, 6f, 19.5f, 18f) }
    val Search = petal("search", { blob(10.5f, 10.5f, 5.5f) }) { circle(10.5f, 10.5f, 6f); line(15f, 15f, 20f, 20f) }
    val MyFoods = petal("my_foods", { blob(12f, 15f, 5f) }) { moveTo(3f, 12f); lineTo(21f, 12f); curveTo(21f, 17f, 17f, 20f, 12f, 20f); curveTo(7f, 20f, 3f, 17f, 3f, 12f); close(); moveTo(12f, 9f); curveTo(10f, 5f, 6f, 7f, 8.5f, 9.5f); moveTo(12f, 9f); curveTo(14f, 5f, 18f, 7f, 15.5f, 9.5f) }
    val Meal = petal("meal", { blob(12f, 16f, 5f) }) { moveTo(3f, 13f); lineTo(21f, 13f); curveTo(21f, 17.5f, 17f, 20f, 12f, 20f); curveTo(7f, 20f, 3f, 17.5f, 3f, 13f); close(); moveTo(9f, 10f); curveTo(8f, 8f, 10f, 7f, 9f, 4f); moveTo(14f, 10f); curveTo(13f, 8f, 15f, 7f, 14f, 4f) }
    val Water = petal("water", { moveTo(7f, 13f); lineTo(17f, 13f); lineTo(16f, 21f); lineTo(8f, 21f); close() }) { moveTo(6f, 3f); lineTo(18f, 3f); lineTo(16.5f, 21f); lineTo(7.5f, 21f); close(); moveTo(7f, 12f); quadTo(9.5f, 10.5f, 12f, 12f); quadTo(14.5f, 13.5f, 17f, 12f) }
    val Cup = petal("cup", { blob(10f, 14f, 5f) }) { moveTo(4f, 9f); lineTo(16f, 9f); lineTo(16f, 15f); curveTo(16f, 18f, 13.5f, 20f, 10f, 20f); curveTo(6.5f, 20f, 4f, 18f, 4f, 15f); close(); moveTo(16f, 11f); curveTo(20f, 11f, 20f, 16f, 16f, 16f); moveTo(8f, 6f); curveTo(7.5f, 5f, 8.5f, 4f, 8f, 3f); moveTo(12f, 6f); curveTo(11.5f, 5f, 12.5f, 4f, 12f, 3f) }
    val Seed = petal("seed", { blob(12f, 13f, 5f) }) { moveTo(12f, 5f); curveTo(18f, 8f, 18f, 18f, 12f, 19f); curveTo(6f, 18f, 6f, 8f, 12f, 5f); close(); line(12f, 9f, 12f, 15f) }
    val Sprout = petal("sprout", { leaf(12f, 12f, 5f, 6f, 2f) }) { line(12f, 21f, 12f, 11f); leaf(12f, 12f, 5f, 6f, 2f); leaf(12f, 10f, 19f, 4f, 2f); line(7f, 21f, 17f, 21f) }
    val Leaf = petal("leaf", { leaf(5f, 19f, 19f, 5f, 4f) }) { leaf(5f, 19f, 19f, 5f, 4.5f); line(5f, 19f, 13f, 11f) }
    val Bloom = petal("bloom", { blob(12f, 10f, 5f) }) { circle(12f, 10f, 2f); circle(12f, 5.5f, 2.5f); circle(16.5f, 10f, 2.5f); circle(12f, 14.5f, 2.5f); circle(7.5f, 10f, 2.5f); line(12f, 17f, 12f, 21f) }
    val Star = petal("star", { blob(12f, 12f, 5f) }) { moveTo(12f, 3f); quadTo(13f, 11f, 21f, 12f); quadTo(13f, 13f, 12f, 21f); quadTo(11f, 13f, 3f, 12f); quadTo(11f, 11f, 12f, 3f); close() }
    val Moon = petal("moon", { blob(11f, 12f, 6f) }) { moveTo(15f, 4f); curveTo(9f, 3.5f, 5f, 8f, 5f, 12f); curveTo(5f, 17f, 9f, 20.5f, 14f, 20f); curveTo(17f, 19.7f, 19.5f, 18f, 20f, 15.5f); curveTo(14f, 18f, 9f, 12f, 15f, 4f); close() }
    val Rest = petal("rest", { blob(11f, 15f, 5f) }) { moveTo(7f, 19f); curveTo(3f, 19f, 3f, 13f, 7.5f, 13f); curveTo(8f, 9f, 14f, 9f, 15f, 12.5f); curveTo(19f, 12f, 20f, 19f, 16f, 19f); close(); line(15f, 3f, 19f, 3f); line(19f, 3f, 15f, 7f); line(15f, 7f, 19f, 7f) }
    val Reminder = petal("reminder", { blob(12f, 12f, 5f) }) { moveTo(6f, 17f); lineTo(6f, 11f); curveTo(6f, 7f, 8.5f, 4.5f, 12f, 4.5f); curveTo(15.5f, 4.5f, 18f, 7f, 18f, 11f); lineTo(18f, 17f); lineTo(19.5f, 18f); lineTo(4.5f, 18f); close(); moveTo(10f, 21f); lineTo(14f, 21f) }
    val Shield = petal("shield", { blob(12f, 12f, 5.5f) }) { moveTo(12f, 3f); lineTo(19f, 6f); curveTo(19f, 13f, 16.5f, 18f, 12f, 21f); curveTo(7.5f, 18f, 5f, 13f, 5f, 6f); close(); leaf(9.5f, 15f, 14.5f, 9f, 1.4f) }
    val Repair = petal("repair", { blob(10f, 14f, 5f) }) { moveTo(4f, 10f); lineTo(14f, 10f); lineTo(13f, 20f); lineTo(5f, 20f); close(); moveTo(14f, 13f); lineTo(20f, 8f); moveTo(4f, 12f); curveTo(1.5f, 12f, 1.5f, 16f, 4.5f, 16f); circle(20.5f, 6.5f, 1f) }
    val Reflection = petal("reflection", { rrect(5f, 5f, 17f, 20f, 3f) }) { rrect(4f, 3f, 16f, 21f, 3f); line(8f, 8f, 12f, 8f); line(8f, 12f, 12f, 12f); line(14f, 17f, 20.5f, 10.5f); line(20.5f, 10.5f, 21.5f, 11.5f) }
    val Album = petal("album", { rrect(7f, 8f, 20f, 21f, 3f) }) { rrect(6f, 7f, 20f, 21f, 3.5f); moveTo(4f, 17f); lineTo(4f, 6f); curveTo(4f, 4.5f, 5f, 3.5f, 6.5f, 3.5f); lineTo(17f, 3.5f); circle(13f, 14f, 2.5f) }
    val Season = petal("season", { leaf(6f, 18f, 18f, 6f, 3.5f) }) { leaf(6f, 18f, 18f, 6f, 4f); line(4f, 20f, 13f, 11f); line(11f, 13f, 9f, 10f); line(13f, 11f, 15.5f, 12.5f) }
    val Celebrate = petal("celebrate", { blob(12f, 12f, 4.5f) }) { circle(12f, 12f, 3f); line(12f, 3f, 12f, 5.5f); line(12f, 18.5f, 12f, 21f); line(3f, 12f, 5.5f, 12f); line(18.5f, 12f, 21f, 12f); line(5.6f, 5.6f, 7.4f, 7.4f); line(16.6f, 16.6f, 18.4f, 18.4f); line(5.6f, 18.4f, 7.4f, 16.6f); line(16.6f, 7.4f, 18.4f, 5.6f) }
    val Settings = petal("settings", { blob(12f, 12f, 5f) }) { circle(12f, 12f, 3f); circle(12f, 12f, 8f); line(12f, 2f, 12f, 4f); line(12f, 20f, 12f, 22f); line(2f, 12f, 4f, 12f); line(20f, 12f, 22f, 12f) }
    val Privacy = petal("privacy", { rrect(6f, 11f, 19f, 21f, 3f) }) { rrect(5f, 10f, 19f, 21f, 3.5f); moveTo(8f, 10f); lineTo(8f, 7.5f); curveTo(8f, 5f, 10f, 3f, 12f, 3f); curveTo(14f, 3f, 16f, 5f, 16f, 7.5f); lineTo(16f, 10f); line(12f, 14f, 12f, 17f) }
    val Backup = petal("backup", { blob(12f, 13f, 6f) }) { moveTo(7f, 19f); curveTo(2.5f, 19f, 2.5f, 12f, 7.5f, 12f); curveTo(8f, 7f, 15.5f, 6.5f, 16.5f, 11f); curveTo(21.5f, 11f, 21.5f, 19f, 17f, 19f); line(12f, 18f, 12f, 12f); line(9.5f, 14.5f, 12f, 12f); line(14.5f, 14.5f, 12f, 12f) }
    val Premium = petal("premium", { blob(12f, 12f, 5.5f) }) { moveTo(12f, 3f); curveTo(14f, 7f, 17f, 8f, 21f, 9f); curveTo(18f, 12f, 17f, 15f, 17.5f, 20f); curveTo(14f, 18f, 10f, 18f, 6.5f, 20f); curveTo(7f, 15f, 6f, 12f, 3f, 9f); curveTo(7f, 8f, 10f, 7f, 12f, 3f); close() }
    val Faith = petal("faith_night", { blob(12f, 12f, 5f) }) { circle(12f, 12f, 4f); line(4f, 5f, 5f, 6f); line(19f, 4f, 19f, 5.5f); line(20f, 18f, 18.5f, 18f); line(4.5f, 19f, 5.5f, 18f) } // a neutral night sky dot field, not a symbol
    val Credits = petal("credits", { rrect(5f, 5f, 19f, 20f, 3f) }) { rrect(4f, 3f, 20f, 21f, 3.5f); line(8f, 8f, 16f, 8f); line(8f, 12f, 16f, 12f); line(8f, 16f, 13f, 16f) }
    val Play = petal("play", { blob(12f, 12f, 5f) }) { moveTo(8f, 5f); lineTo(19f, 12f); lineTo(8f, 19f); close() }
    val Stop = petal("stop", { blob(12f, 12f, 5f) }) { rrect(6f, 6f, 18f, 18f, 4f) }
    val Plus = petal("plus", { blob(12f, 12f, 4f) }) { line(12f, 5f, 12f, 19f); line(5f, 12f, 19f, 12f) }
    val Close = petal("close", { blob(12f, 12f, 4f) }) { line(6f, 6f, 18f, 18f); line(18f, 6f, 6f, 18f) }
    val Chevron = petal("chevron", { blob(11f, 12f, 3f) }) { line(9f, 5f, 16f, 12f); line(16f, 12f, 9f, 19f) }
    val Back = petal("back", { blob(12f, 12f, 3f) }) { line(15f, 5f, 8f, 12f); line(8f, 12f, 15f, 19f) }
    val Info = petal("info", { blob(12f, 12f, 6f) }) { circle(12f, 12f, 8.5f); line(12f, 11f, 12f, 16.5f); line(12f, 7.5f, 12f, 7.6f) }
    val all = listOf(Today, Journal, Me, Timer, Garden, Camera, Barcode, Search, MyFoods, Meal, Water, Cup, Seed, Sprout, Leaf, Bloom, Star, Moon,
        Rest, Reminder, Shield, Repair, Reflection, Album, Season, Celebrate, Settings, Privacy, Backup, Premium, Faith, Credits, Play, Stop, Plus, Close, Chevron, Back, Info)
}

/** Duotone icon: soft fill in the accent at 22% under a rounded stroke. Pass a label, or null only when a text label sits next to it. */
@Composable
fun PetalIcon(p: Petal, label: String?, modifier: Modifier = Modifier, size: Dp = 24.dp, tint: Color = LocalContentColor.current,
              accent: Color = MaterialTheme.colorScheme.primary, selected: Boolean = false) {
    Box(modifier.size(size).then(if (label != null) Modifier.semantics { contentDescription = label } else Modifier)) {
        Icon(p.fill, null, Modifier.size(size), tint = accent.copy(alpha = if (selected) 0.55f else 0.22f))
        Icon(p.stroke, null, Modifier.size(size), tint = tint)
    }
}
