package com.snapfast.app.ui

import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.*
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.snapfast.app.R
import com.snapfast.app.ui.theme.*

/** Spring tokens approximating M3 Expressive "spatial" (bouncy) and "effects" (no bounce) springs. */
internal fun <T> spatialSpring() = spring<T>(dampingRatio = 0.72f, stiffness = Spring.StiffnessLow)
internal fun <T> effectsSpring() = spring<T>(dampingRatio = 1f, stiffness = Spring.StiffnessMediumLow)

/** Large fasting ring with a spring-animated sweep and a soft gradient. */
@Composable
internal fun FastingRing(progress: Float, size: Dp, stroke: Dp = 22.dp, marks: List<Float> = emptyList(), modifier: Modifier = Modifier, content: @Composable BoxScope.() -> Unit) {
    val p by animateFloatAsState(progress.coerceIn(0f, 1f), spatialSpring(), label = "ring")
    val c = MaterialTheme.colorScheme
    val track = c.primary.copy(alpha = 0.14f)
    val ring = c.primary
    val ring2 = c.tertiary
    val markOn = c.onPrimary; val markOff = c.outline
    // Slow "breathing" glow behind the solid ring.
    val pulse by androidx.compose.animation.core.rememberInfiniteTransition(label = "glow").animateFloat(0.18f, 0.38f,
        androidx.compose.animation.core.infiniteRepeatable(androidx.compose.animation.core.tween(2200), androidx.compose.animation.core.RepeatMode.Reverse), label = "a")
    Box(modifier.size(size), contentAlignment = Alignment.Center) {
        Canvas(Modifier.fillMaxSize().padding(stroke / 2)) {
            val sw = stroke.toPx()
            drawArc(track, 0f, 360f, false, style = Stroke(sw))
            rotate(-90f) {
                if (p > 0.005f) {
                    drawArc(ring.copy(alpha = pulse * 0.5f), 0f, 360f * p, false, style = Stroke(sw * 2.2f, cap = StrokeCap.Round))
                    drawArc(ring.copy(alpha = pulse), 0f, 360f * p, false, style = Stroke(sw * 1.5f, cap = StrokeCap.Round))
                }
                // Expressive two-tone sweep: primary -> tertiary along the progress.
                drawArc(Brush.sweepGradient(0f to ring, (p.coerceIn(0.01f, 0.97f)) to ring2, 1f to ring), 0f, 360f * p, false, style = Stroke(sw, cap = StrokeCap.Round))
            }
            // Phase markers (e.g. 12 h / 16 h / 18 h) as small dots on the track.
            val r0 = this.size.minDimension / 2
            marks.filter { it in 0.01f..0.99f }.forEach { m ->
                val a = Math.toRadians((360.0 * m) - 90.0)
                drawCircle(if (m <= p) markOn else markOff, sw * 0.16f, center + androidx.compose.ui.geometry.Offset((r0 * kotlin.math.cos(a)).toFloat(), (r0 * kotlin.math.sin(a)).toFloat()))
            }
            if (p > 0.005f) { // bright head dot
                val a = Math.toRadians((360.0 * p) - 90.0); val r = this.size.minDimension / 2
                drawCircle(Color.White.copy(alpha = 0.9f), sw * 0.22f, center + androidx.compose.ui.geometry.Offset((r * kotlin.math.cos(a)).toFloat(), (r * kotlin.math.sin(a)).toFloat()))
            }
        }
        content()
    }
}
/** Tonal bento tile with large expressive corners. */
@Composable
internal fun BentoTile(modifier: Modifier = Modifier, container: Color = MaterialTheme.colorScheme.surfaceContainerHigh,
                       onClick: (() -> Unit)? = null, content: @Composable ColumnScope.() -> Unit) {
    val shape = RoundedCornerShape(20.dp)
    val inner: @Composable () -> Unit = { Column(Modifier.padding(20.dp), verticalArrangement = Arrangement.spacedBy(6.dp), content = content) }
    if (onClick != null) Surface(onClick = onClick, modifier = modifier, shape = shape, color = container, content = inner)
    else Surface(modifier = modifier, shape = shape, color = container, content = inner)
}

@Composable
internal fun PillButton(text: String, onClick: () -> Unit, modifier: Modifier = Modifier, enabled: Boolean = true, icon: (@Composable () -> Unit)? = null) {
    val haptic = LocalHapticFeedback.current
    Button(onClick = { haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove); onClick() }, enabled = enabled,
        modifier = modifier.heightIn(min = 56.dp), shape = CircleShape, contentPadding = PaddingValues(horizontal = 28.dp, vertical = 16.dp)) {
        icon?.let { it(); Spacer(Modifier.width(10.dp)) }
        Text(text, style = MaterialTheme.typography.titleMedium)
    }
}

@Composable
internal fun greeting(): String {
    val h = java.time.LocalTime.now().hour
    return stringResource(when (h) { in 5..11 -> R.string.greet_morning; in 12..17 -> R.string.greet_afternoon; else -> R.string.greet_evening })
}

/** Horizontal theme swatches + a live preview rendered with the candidate scheme. */
@Composable
internal fun ThemePicker(current: String, premium: Boolean, dark: Boolean, onPick: (Palette) -> Unit, onLocked: () -> Unit) {
    val ctx = LocalContext.current
    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        LazyRow(horizontalArrangement = Arrangement.spacedBy(12.dp), contentPadding = PaddingValues(horizontal = 2.dp)) {
            items(Palette.entries) { p ->
                val sel = p.id == current
                val locked = p.premium && !premium
                val unavailable = p == Palette.DYNAMIC && !dynamicSupported
                val sc = schemeFor(p, dark, ctx)
                val ring by animateColorAsState(if (sel) MaterialTheme.colorScheme.primary else Color.Transparent, effectsSpring(), label = "sel")
                Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.width(84.dp)
                    .selectable(sel, role = Role.RadioButton, enabled = !unavailable) { if (locked) onLocked() else onPick(p) }) {
                    Box(Modifier.size(64.dp).border(BorderStroke(3.dp, ring), CircleShape).padding(6.dp).clip(CircleShape)
                        .background(Brush.linearGradient(listOf(sc.primary, sc.primaryContainer, sc.tertiary))), contentAlignment = Alignment.Center) {
                        when {
                            sel -> Icon(Icons.Filled.Check, null, tint = sc.onPrimary)
                            locked -> Icon(Icons.Filled.Lock, stringResource(R.string.s_premium), tint = sc.onPrimary, modifier = Modifier.size(18.dp))
                        }
                    }
                    Spacer(Modifier.height(6.dp))
                    Text(stringResource(p.label), style = MaterialTheme.typography.labelMedium, textAlign = TextAlign.Center, maxLines = 2,
                        overflow = TextOverflow.Ellipsis, color = if (unavailable) MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = .6f) else MaterialTheme.colorScheme.onSurface)
                }
            }
        }
        if (current == Palette.DYNAMIC.id || !dynamicSupported) Text(stringResource(R.string.th_dynamic_na), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        ThemePreview()
    }
}

/** Miniature Today card drawn with the active theme; recomposes as the palette changes. */
@Composable
internal fun ThemePreview() {
    val c = MaterialTheme.colorScheme
    Surface(shape = RoundedCornerShape(20.dp), color = c.surfaceContainer, modifier = Modifier.fillMaxWidth()) {
        Row(Modifier.padding(16.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(16.dp)) {
            FastingRing(0.72f, 76.dp, 10.dp) { Text("72%", style = MaterialTheme.typography.labelLarge, color = c.primary) }
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Text(stringResource(R.string.th_preview), style = MaterialTheme.typography.labelMedium, color = c.onSurfaceVariant)
                Text(stringResource(R.string.fasting), style = MaterialTheme.typography.titleMedium)
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    Surface(shape = CircleShape, color = c.primary) { Text(stringResource(R.string.s_snap_a_meal), Modifier.padding(horizontal = 12.dp, vertical = 6.dp), color = c.onPrimary, style = MaterialTheme.typography.labelMedium, maxLines = 1) }
                    Surface(shape = CircleShape, color = c.secondaryContainer) { Text(stringResource(R.string.water_short), Modifier.padding(horizontal = 12.dp, vertical = 6.dp), color = c.onSecondaryContainer, style = MaterialTheme.typography.labelMedium, maxLines = 1) }
                }
            }
        }
    }
}

@Composable
internal fun GentleSwitch(on: Boolean, onChange: (Boolean) -> Unit) {
    Row(Modifier.fillMaxWidth().toggleableRow(on, onChange), verticalAlignment = Alignment.CenterVertically) {
        Column(Modifier.weight(1f)) {
            Text(stringResource(R.string.gentle_mode), style = MaterialTheme.typography.titleSmall)
            Text(stringResource(R.string.gentle_desc), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        }
        Spacer(Modifier.width(12.dp))
        Switch(on, onCheckedChange = null)
    }
}
internal fun Modifier.toggleableRow(v: Boolean, f: (Boolean) -> Unit) =
    this.toggleable(value = v, role = Role.Switch, onValueChange = f).padding(vertical = 4.dp)

/** Whole row (label + switch) toggles; the switch itself is not separately clickable, so one tap target, announced as a switch. */
@Composable
internal fun SwitchRow(label: String, checked: Boolean, onChange: (Boolean) -> Unit) {
    Row(Modifier.fillMaxWidth().toggleableRow(checked, onChange), verticalAlignment = Alignment.CenterVertically) {
        Text(label, Modifier.weight(1f)); Spacer(Modifier.width(12.dp)); Switch(checked, onCheckedChange = null)
    }
}
