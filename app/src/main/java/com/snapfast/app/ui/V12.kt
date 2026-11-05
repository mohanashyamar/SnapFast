package com.snapfast.app.ui

import android.view.HapticFeedbackConstants
import androidx.compose.animation.core.*
import androidx.compose.animation.animateColorAsState
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.snapfast.app.R
import com.snapfast.app.data.MealEntity
import com.snapfast.app.data.Settings
import com.snapfast.app.domain.FastingEngine
import com.snapfast.app.domain.FastingStatus
import com.snapfast.app.ui.icons.Petal
import com.snapfast.app.ui.icons.PetalIcon
import com.snapfast.app.ui.icons.Petals
import com.snapfast.app.ui.theme.*
import java.time.Duration
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import kotlin.math.*
import kotlin.random.Random
import kotlinx.coroutines.launch

// =====================================================================================
// v1.2 "Sky and light": sky backgrounds, sun/moon arc, growth scene, and the main screens.
// Rules: no boxes (at most one soft translucent panel per screen), pills, 28 dp+ corners,
// no outlines or shadows, cream text on skies, never red, everything static in Calm visuals.
// =====================================================================================

/** Sky phase follows the fast: evening start (dusk), deep fast (night), near the end (dawn), eating window (midday). */
internal fun skyPhase(st: FastingStatus, faith: Boolean): SkyPhase = when {
    faith -> SkyPhase.NIGHT
    st.inEatingWindow -> SkyPhase.MIDDAY
    st.progress < 0.2f -> SkyPhase.DUSK
    st.progress < 0.8f -> SkyPhase.NIGHT
    else -> SkyPhase.DAWN
}

/** Faith seasons and faith personas share one neutral night sky and moon. No symbols, no points; the same for every tradition. */
@Composable
internal fun faithNow(vm: MainViewModel, s: Settings): Boolean {
    val ramadan = ramadanActive(s.ramadanMode, LocalDate.now())
    val look by vm.appearance.state.collectAsStateWithLifecycle()
    return look.faith.isNotEmpty() || vm.persona(s).faith || com.snapfast.app.domain.Seasons.current(LocalDate.now(), ramadan, s.observances)?.faith == true
}

@Composable
internal fun isDark(s: Settings) = when (s.theme) { "dark" -> true; "light" -> false; else -> androidx.compose.foundation.isSystemInDarkTheme() }

/** Full-screen 3-stop sky with a slow drift (static when Calm visuals / Remove animations is on). Stars at night. */
@Composable
internal fun SkyBackground(sky: Sky, still: Boolean, night: Boolean, modifier: Modifier = Modifier) {
    val drift = if (still) 0f else rememberInfiniteTransition(label = "sky").animateFloat(0f, 1f,
        infiniteRepeatable(tween(24_000, easing = LinearEasing), RepeatMode.Reverse), label = "drift").value
    val top by animateColorAsState(sky.top, tween(if (still) 0 else 1200), label = "t")
    val mid by animateColorAsState(sky.mid, tween(if (still) 0 else 1200), label = "m")
    val low by animateColorAsState(sky.low, tween(if (still) 0 else 1200), label = "l")
    Canvas(modifier.fillMaxSize()) {
        drawRect(Brush.verticalGradient(0f to top, (0.5f + 0.08f * drift) to mid, 1f to low))
        if (night) {
            val r = Random(7)
            repeat(60) {
                val x = r.nextFloat() * size.width; val y = r.nextFloat() * size.height * 0.7f
                val a = 0.25f + 0.55f * r.nextFloat() * (if (still) 1f else (0.6f + 0.4f * sin((drift * 6.28f) + it)))
                drawCircle(Cream.copy(alpha = a.coerceIn(0f, 1f)), radius = 0.8.dp.toPx() + r.nextFloat() * 1.2.dp.toPx(), center = Offset(x, y))
            }
        }
    }
}

/** Thin arc with a sun (day) or moon (night) at the current progress. */
@Composable
internal fun SunArc(progress: Float, moon: Boolean, still: Boolean, modifier: Modifier = Modifier) {
    val p by animateFloatAsState(progress.coerceIn(0f, 1f), if (still) snap() else spring(dampingRatio = 0.9f, stiffness = 200f), label = "arc")
    val glow = if (still) 0.5f else rememberInfiniteTransition(label = "g").animateFloat(0.35f, 0.6f,
        infiniteRepeatable(tween(3000, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "gl").value
    Canvas(modifier) {
        val w = size.width; val h = size.height
        val r = min(w / 2f - 24.dp.toPx(), h - 24.dp.toPx())
        val c = Offset(w / 2f, h - 8.dp.toPx())
        val tl = Offset(c.x - r, c.y - r)
        drawArc(Cream.copy(alpha = 0.28f), 180f, 180f, false, tl, Size(2 * r, 2 * r), style = Stroke(2.dp.toPx(), cap = StrokeCap.Round))
        drawArc(Cream.copy(alpha = 0.9f), 180f, 180f * p, false, tl, Size(2 * r, 2 * r), style = Stroke(3.dp.toPx(), cap = StrokeCap.Round))
        val ang = PI * (1 - p)
        val body = Offset(c.x + r * cos(ang).toFloat(), c.y - r * sin(ang).toFloat())
        val br = 16.dp.toPx()
        drawCircle(Brush.radialGradient(listOf(Color(0xFFFFE6A8).copy(alpha = glow), Color.Transparent), body, br * 3.2f), br * 3.2f, body)
        if (moon) {
            drawCircle(Color(0xFFF3E3B0), br, body)
            drawCircle(Color(0xFF1C2366).copy(alpha = 0.85f), br * 0.82f, body + Offset(br * 0.55f, -br * 0.25f))
        } else drawCircle(Color(0xFFFFD27A), br, body)
    }
}

/** A scene that only grows: one leaf, flower or star per kept fast. Faith modes: neutral night with a moon and stars. Never shows zero. */
@Composable
internal fun GrowthScene(count: Int, faith: Boolean, still: Boolean, modifier: Modifier = Modifier, onSky: Boolean = true) {
    val sway = if (still) 0f else rememberInfiniteTransition(label = "sway").animateFloat(-1f, 1f,
        infiniteRepeatable(tween(4200, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "s").value
    Canvas(modifier) {
        val w = size.width; val h = size.height
        val hill1 = Path().apply { moveTo(0f, h * 0.72f); cubicTo(w * 0.3f, h * 0.45f, w * 0.6f, h * 0.9f, w, h * 0.62f); lineTo(w, h); lineTo(0f, h); close() }
        val hill2 = Path().apply { moveTo(0f, h * 0.88f); cubicTo(w * 0.35f, h * 0.7f, w * 0.7f, h * 0.98f, w, h * 0.82f); lineTo(w, h); lineTo(0f, h); close() }
        drawPath(hill1, (if (onSky) Cream else Sage).copy(alpha = if (onSky) 0.16f else 0.35f))
        drawPath(hill2, Sage.copy(alpha = if (onSky) 0.45f else 0.6f))
        val r = Random(11)
        val n = count.coerceIn(0, 80)
        if (faith) {
            for (i in 0 until n) drawStar(Offset(r.nextFloat() * w, r.nextFloat() * h * 0.5f), (2.5f + r.nextFloat() * 2f).dp.toPx(), Color(0xFFF3E3B0))
            return@Canvas
        }
        if (n == 0) { drawSeed(Offset(w * 0.5f, h * 0.8f), 7.dp.toPx()); return@Canvas }
        for (i in 0 until n) {
            val x = (0.06f + 0.88f * r.nextFloat()) * w
            val ground = h * (0.86f - 0.08f * sin(x / w * 3.1f))
            when (i % 4) {
                3 -> drawStar(Offset(r.nextFloat() * w, r.nextFloat() * h * 0.35f), (3f + r.nextFloat() * 2f).dp.toPx(), Color(0xFFFFE6A8))
                1 -> drawFlower(Offset(x, ground), (10f + r.nextFloat() * 8f).dp.toPx(), sway, if (i % 8 == 1) Terracotta else Color(0xFFF2C2C9))
                else -> drawLeafStem(Offset(x, ground), (12f + r.nextFloat() * 10f).dp.toPx(), sway * (0.5f + r.nextFloat()))
            }
        }
    }
}
private fun DrawScope.drawStar(c: Offset, r: Float, col: Color) {
    val p = Path().apply { moveTo(c.x, c.y - r); quadraticBezierTo(c.x + r * .15f, c.y - r * .15f, c.x + r, c.y); quadraticBezierTo(c.x + r * .15f, c.y + r * .15f, c.x, c.y + r)
        quadraticBezierTo(c.x - r * .15f, c.y + r * .15f, c.x - r, c.y); quadraticBezierTo(c.x - r * .15f, c.y - r * .15f, c.x, c.y - r); close() }
    drawPath(p, col)
}
private fun DrawScope.drawLeafStem(base: Offset, len: Float, sway: Float) {
    val tip = Offset(base.x + sway * len * 0.15f, base.y - len)
    drawLine(Color(0xFF4F7A60), base, tip, 1.6.dp.toPx(), StrokeCap.Round)
    rotate(-35f + sway * 6f, tip) { drawOval(Color(0xFF7FA58C), Offset(tip.x - len * .18f, tip.y - len * .42f), Size(len * .36f, len * .5f)) }
    rotate(35f + sway * 6f, Offset(tip.x, tip.y + len * .35f)) { drawOval(Color(0xFF94B89D), Offset(tip.x - len * .14f, tip.y), Size(len * .28f, len * .42f)) }
}
private fun DrawScope.drawFlower(base: Offset, len: Float, sway: Float, col: Color) {
    val head = Offset(base.x + sway * len * .12f, base.y - len)
    drawLine(Color(0xFF4F7A60), base, head, 1.6.dp.toPx(), StrokeCap.Round)
    val pr = len * .2f
    for (k in 0 until 5) { val a = k * 72.0 * PI / 180; drawCircle(col, pr, head + Offset((cos(a) * pr).toFloat(), (sin(a) * pr).toFloat())) }
    drawCircle(Color(0xFFFFE08A), pr * .7f, head)
}
private fun DrawScope.drawSeed(c: Offset, r: Float) {
    drawOval(Terracotta, Offset(c.x - r * .7f, c.y - r), Size(r * 1.4f, r * 2f))
    drawLine(Color(0xFF4F7A60), c + Offset(0f, -r), c + Offset(0f, -r * 2.2f), 1.6.dp.toPx(), StrokeCap.Round)
}

/** Fast-end celebration: soft glow plus petals drifting outwards for about 1.6 s; a calm static glow when animations are off. */
@Composable
internal fun PetalBurst(trigger: Int, still: Boolean) {
    if (trigger == 0) return
    val a = remember(trigger) { Animatable(0f) }
    LaunchedEffect(trigger) { a.snapTo(0f); a.animateTo(1f, if (still) tween(1500) else tween(1600, easing = LinearOutSlowInEasing)) }
    if (a.value >= 1f) return
    Canvas(Modifier.fillMaxSize()) {
        val c = Offset(size.width / 2, size.height * 0.36f)
        val t = a.value
        drawCircle(Brush.radialGradient(listOf(Color(0xFFFFE6A8).copy(alpha = 0.5f * (1 - t)), Color.Transparent), c, size.minDimension * 0.6f), size.minDimension * 0.6f, c)
        if (!still) {
            val r = Random(3)
            repeat(18) {
                val ang = r.nextFloat() * 6.28f; val dist = (0.2f + r.nextFloat() * 0.6f) * size.minDimension * t
                val p = c + Offset(cos(ang) * dist, sin(ang) * dist + 120f * t * t)
                rotate(ang * 57f + t * 90f, p) { drawOval((if (it % 3 == 0) Terracotta else Color(0xFFF2C2C9)).copy(alpha = 1 - t), p - Offset(6f, 10f), Size(12f, 20f)) }
            }
        }
    }
}

/** Scalloped badge shape (M3 Expressive style), drawn as a path. */
internal class ScallopShape(private val bumps: Int = 12) : Shape {
    override fun createOutline(size: Size, layoutDirection: LayoutDirection, density: Density): Outline {
        val c = Offset(size.width / 2, size.height / 2); val R = min(size.width, size.height) / 2; val amp = R * 0.08f
        val p = Path(); val steps = 180
        for (i in 0..steps) {
            val a = 2 * PI * i / steps; val rr = R - amp + amp * cos(bumps * a).toFloat()
            val x = c.x + rr * cos(a).toFloat(); val y = c.y + rr * sin(a).toFloat()
            if (i == 0) p.moveTo(x, y) else p.lineTo(x, y)
        }
        p.close(); return Outline.Generic(p)
    }
}

private fun View_haptic(view: android.view.View, strong: Boolean) {
    val c = if (strong && android.os.Build.VERSION.SDK_INT >= 30) HapticFeedbackConstants.CONFIRM else HapticFeedbackConstants.CLOCK_TICK
    view.performHapticFeedback(c)
}

/** Big pill (64 dp) in thumb reach. */
@Composable
internal fun SkyPill(text: String, icon: Petal, onClick: () -> Unit, modifier: Modifier = Modifier, onSky: Boolean = true) {
    val src = remember { androidx.compose.foundation.interaction.MutableInteractionSource() }
    Button(onClick = onClick, interactionSource = src, modifier = modifier.pressScale(src, false).fillMaxWidth().heightIn(min = 64.dp), shape = CircleShape,
        colors = if (onSky) ButtonDefaults.buttonColors(containerColor = Cream, contentColor = Color(0xFF1C2366)) else ButtonDefaults.buttonColors(),
        elevation = null) {
        PetalIcon(icon, null, tint = LocalContentColor.current, accent = if (onSky) Color(0xFFE6A4A8) else MaterialTheme.colorScheme.onPrimary)
        Spacer(Modifier.width(10.dp)); Text(text, style = MaterialTheme.typography.titleMedium)
    }
}

/** Plain pill row used for lists: icon, title, optional summary, chevron. No outlines. */
@Composable
internal fun PillRow(icon: Petal, title: String, summary: String? = null, onClick: (() -> Unit)? = null, color: Color = MaterialTheme.colorScheme.surfaceContainerLow,
                     content: Color = MaterialTheme.colorScheme.onSurface, trailing: (@Composable () -> Unit)? = null) {
    Surface(onClick = onClick ?: {}, enabled = onClick != null, shape = RoundedCornerShape(28.dp), color = color, contentColor = content, modifier = Modifier.fillMaxWidth().heightIn(min = 64.dp)) {
        Row(Modifier.padding(horizontal = 20.dp, vertical = 12.dp), verticalAlignment = Alignment.CenterVertically) {
            PetalIcon(icon, null, size = 28.dp)
            Column(Modifier.weight(1f).padding(start = 16.dp)) {
                Text(title, style = MaterialTheme.typography.titleMedium)
                summary?.let { Text(it, style = MaterialTheme.typography.bodyMedium, color = content.copy(alpha = 0.75f)) }
            }
            if (trailing != null) trailing() else if (onClick != null) PetalIcon(Petals.Chevron, null, size = 20.dp)
        }
    }
}

@Composable
private fun WeekDots(dots: List<Int>, onSky: Boolean) {
    val days = java.time.DayOfWeek.entries
    val desc = stringResource(R.string.v12_week_desc, dots.count { it > 0 })
    Row(Modifier.fillMaxWidth().semantics(mergeDescendants = true) { contentDescription = desc }, horizontalArrangement = Arrangement.SpaceBetween) {
        days.forEachIndexed { i, d ->
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                val on = if (onSky) Cream else MaterialTheme.colorScheme.onSurface
                Box(Modifier.size(28.dp).clip(CircleShape).background(when (dots[i]) { 2 -> Sage; 1 -> on.copy(alpha = 0.35f); else -> on.copy(alpha = 0.12f) }), contentAlignment = Alignment.Center) {
                    if (dots[i] == 2) PetalIcon(Petals.Leaf, null, size = 16.dp, tint = Cream, accent = Cream)
                    if (dots[i] == 1) PetalIcon(Petals.Rest, null, size = 16.dp, tint = on, accent = on)
                }
                Text(d.getDisplayName(java.time.format.TextStyle.NARROW, java.util.Locale.getDefault()), style = MaterialTheme.typography.labelMedium, color = on.copy(alpha = 0.8f))
            }
        }
    }
}

private fun hm(d: Duration): String { val m = d.toMinutes().coerceAtLeast(0); return "%d:%02d".format(m / 60, m % 60) }

// ------------------------------------------------------------------ Today
@Composable
fun TodayV12(vm: MainViewModel, onTimer: () -> Unit, onJournal: () -> Unit, onSnap: () -> Unit, onJourney: () -> Unit) {
    @Suppress("UNUSED_VARIABLE") val f by vm.fasts.collectAsStateWithLifecycle()
    val s by vm.settings.collectAsStateWithLifecycle()
    val meals by vm.meals.collectAsStateWithLifecycle()
    val water by vm.water.collectAsStateWithLifecycle()
    val look by vm.appearance.state.collectAsStateWithLifecycle()
    val gentle = LocalGentle.current
    val still = stillArt(s)
    val now = nowTicker()
    val st = FastingEngine.status(s, now)
    val faith = faithNow(vm, s)
    val phase = skyPhase(st, faith)
    val dark = isDark(s)
    val sky = skyFor(Palette.of(look.palette), phase, dark)
    val night = phase == SkyPhase.NIGHT || dark
    val view = LocalView.current
    var burst by remember { mutableIntStateOf(0) }
    var endedH by remember { mutableStateOf<Double?>(null) }
    val ramadan = ramadanActive(s.ramadanMode, LocalDate.now())
    Box(Modifier.fillMaxSize()) {
        SkyBackground(sky, still, night)
        SkyLife(still, night)
        Column(Modifier.fillMaxSize().statusBarsPadding().verticalScroll(rememberScrollState()).padding(horizontal = 24.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
            Spacer(Modifier.height(12.dp))
            Text(greeting(), style = MaterialTheme.typography.headlineLarge, color = Cream, modifier = Modifier.semantics { heading() })
            Surface(shape = CircleShape, color = Cream.copy(alpha = 0.18f), contentColor = Cream) {
                Text(LocalDate.now().format(DateTimeFormatter.ofPattern("EEE d MMM")) + "  ·  " + com.snapfast.app.domain.Protocol.of(s.protocolId).id,
                    Modifier.padding(horizontal = 16.dp, vertical = 6.dp), style = MaterialTheme.typography.labelLarge)
            }
            if (s.pregnantOrBf) PregnancyNotice()
            else {
                val label = st.nextChange?.let { hm(Duration.between(now, it)) } ?: "—"
                val untilText = stringResource(if (st.inEatingWindow) R.string.until_fast else R.string.until_eating)
                Box(Modifier.fillMaxWidth().clip(RoundedCornerShape(40.dp)).clickable(onClickLabel = stringResource(R.string.v12_open_timer)) { onTimer() }
                    .semantics(mergeDescendants = true) {}, contentAlignment = Alignment.BottomCenter) {
                    SunArc(st.progress, night, still, Modifier.fillMaxWidth().height(210.dp).sharedHero("fast_ring"))
                    Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.padding(bottom = 4.dp)) {
                        RollingText(label, MaterialTheme.typography.displayLarge, Cream, still)
                        Text(untilText, style = MaterialTheme.typography.bodyLarge, color = CreamDim)
                    }
                }
                val stage = if (st.inEatingWindow) stringResource(R.string.eating_window_open) else stringResource(v10StageRes(com.snapfast.app.domain.Personas.stage(st.progress)))
                Text(stage, style = MaterialTheme.typography.titleMedium, color = Cream, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth())
            }
            if (ramadan && !s.pregnantOrBf) RamadanHero(vm, s.cityId, now)
            // The scene that only grows.
            val n = vm.sceneCount()
            GrowthScene(n, faith, still, Modifier.fillMaxWidth().height(130.dp).semantics { contentDescription = "" })
            Text(when { faith -> stringResource(R.string.v12_scene_faith); n == 0 -> stringResource(R.string.v12_scene_first); gentle -> stringResource(R.string.v12_scene_gentle)
                else -> pluralStringResource(R.plurals.v12_scene_count, n, n) }, style = MaterialTheme.typography.bodyLarge, color = Cream)
            // The one soft panel.
            Surface(shape = RoundedCornerShape(32.dp), color = if (night) Cream.copy(alpha = 0.10f) else Color(0xFF1C2366).copy(alpha = 0.30f), contentColor = Cream) {
                Column(Modifier.padding(20.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                    if (!s.pregnantOrBf && !faith) WeekDots(vm.weekDots(s), true)
                    val ml = vm.waterToday(water)
                    PillRow(Petals.Water, stringResource(R.string.water_short),
                        if (ml == 0) stringResource(R.string.v12_water_first) else if (gentle) stringResource(R.string.v12_water_some) else stringResource(R.string.water_today, ml, s.waterTargetMl),
                        onClick = { View_haptic(view, false); vm.addWater(250) }, color = Cream.copy(alpha = 0.14f), content = Cream,
                        trailing = { Text(stringResource(R.string.water_btn, 250), style = MaterialTheme.typography.labelLarge) })
                    val today = vm.todayMeals(meals)
                    PillRow(Petals.Meal, stringResource(R.string.nourish), if (today.isEmpty()) stringResource(R.string.v12_meals_ready) else if (gentle) stringResource(R.string.nourish_some, today.size)
                        else stringResource(R.string.kcal_left, (st.calorieTarget - today.sumOf { it.calories }).coerceAtLeast(0)), onClick = onJournal, color = Cream.copy(alpha = 0.14f), content = Cream)
                    if (today.isNotEmpty()) {
                        Text(stringResource(R.string.v12_meals_today), style = MaterialTheme.typography.titleMedium)
                        today.sortedByDescending { it.timestamp }.take(4).forEach { m ->
                            Row(Modifier.fillMaxWidth().clip(CircleShape).background(Cream.copy(alpha = 0.10f)).clickable { onJournal() }.padding(8.dp), verticalAlignment = Alignment.CenterVertically) {
                                val bmp = remember(m.photoPath) { m.photoPath?.let { runCatching { android.graphics.BitmapFactory.decodeFile(it, android.graphics.BitmapFactory.Options().apply { inSampleSize = 8 })?.asImageBitmap() }.getOrNull() } }
                                Box(Modifier.size(44.dp).clip(CircleShape).background(Sage.copy(alpha = 0.4f)), contentAlignment = Alignment.Center) {
                                    if (bmp != null) Image(bmp, null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop) else PetalIcon(Petals.Meal, null, tint = Cream, accent = Cream) }
                                Text(m.name, Modifier.weight(1f).padding(horizontal = 12.dp), style = MaterialTheme.typography.bodyLarge, maxLines = 1)
                                Text(Instant.ofEpochMilli(m.timestamp).atZone(ZoneId.systemDefault()).toLocalTime().format(DateTimeFormatter.ofPattern("HH:mm")), style = MaterialTheme.typography.labelLarge)
                            }
                        }
                    }
                    PillRow(Petals.Garden, stringResource(R.string.v12_plans), null, onClick = onJourney, color = Cream.copy(alpha = 0.14f), content = Cream)
                }
            }
            Spacer(Modifier.height(96.dp))
        }
        if (!s.pregnantOrBf) Box(Modifier.align(Alignment.BottomCenter).padding(horizontal = 24.dp, vertical = 16.dp)) {
            if (s.activeFastStart > 0) SkyPill(stringResource(R.string.v11_end_fast), Petals.Stop, { View_haptic(view, true); endedH = (System.currentTimeMillis() - s.activeFastStart) / 3_600_000.0; vm.endFast(); burst++ })
            else SkyPill(stringResource(R.string.v11_start_fast), Petals.Play, { View_haptic(view, false); vm.startFast() })
        }
        PetalBurst(burst, still)
        endedH?.let { h -> FastEndMoment(h, LocalGentle.current || faithNow(vm, s), still) { endedH = null } }
    }
}

// ------------------------------------------------------------------ Timer
@Composable
fun TimerV12(vm: MainViewModel, openPaywall: () -> Unit, onBack: () -> Unit, onJourney: () -> Unit = {}) {
    val s by vm.settings.collectAsStateWithLifecycle()
    val look by vm.appearance.state.collectAsStateWithLifecycle()
    val still = stillArt(s)
    val now = nowTicker()
    val st = FastingEngine.status(s, now)
    val faith = faithNow(vm, s)
    val phase = skyPhase(st, faith)
    val dark = isDark(s)
    val night = phase == SkyPhase.NIGHT || dark
    val view = LocalView.current
    var burst by remember { mutableIntStateOf(0) }
    var endedH by remember { mutableStateOf<Double?>(null) }
    val conf = androidx.compose.ui.platform.LocalConfiguration.current
    Box(Modifier.fillMaxSize().background(MaterialTheme.colorScheme.background)) {
        Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState())) {
            Box(Modifier.fillMaxWidth().heightIn(min = (conf.screenHeightDp * 0.78f).dp)) {
                SkyBackground(skyFor(Palette.of(look.palette), phase, dark), still, night, Modifier.matchParentSize())
                SkyLife(still, night, Modifier.matchParentSize())
                Column(Modifier.fillMaxWidth().statusBarsPadding().padding(horizontal = 24.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                        IconButton(onClick = onBack, Modifier.size(48.dp)) { PetalIcon(Petals.Back, stringResource(R.string.back), tint = Cream, accent = Cream) }
                        Text(stringResource(if (st.inEatingWindow) R.string.eating_window else R.string.fasting), style = MaterialTheme.typography.titleLarge, color = Cream)
                    }
                    Spacer(Modifier.height(24.dp))
                    Box(contentAlignment = Alignment.BottomCenter) {
                        SunArc(st.progress, night, still, Modifier.fillMaxWidth().height(240.dp).sharedHero("fast_ring"))
                        RollingText(st.nextChange?.let { hm(Duration.between(now, it)) } ?: "—", MaterialTheme.typography.displayLarge.copy(fontSize = androidx.compose.ui.unit.TextUnit(104f, androidx.compose.ui.unit.TextUnitType.Sp)), Cream, still)
                    }
                    Text(stringResource(if (st.inEatingWindow) R.string.until_fast else R.string.until_eating), style = MaterialTheme.typography.bodyLarge, color = CreamDim)
                    if (st.manualFast && s.activeFastStart > 0) {
                        val stg = com.snapfast.app.domain.Stages.at((System.currentTimeMillis() - s.activeFastStart) / 3_600_000.0)
                        Surface(shape = CircleShape, color = Cream.copy(alpha = 0.18f), contentColor = Cream, modifier = Modifier.padding(top = 12.dp)) {
                            Text(stringResource(stageRes(stg).first), Modifier.padding(horizontal = 16.dp, vertical = 6.dp), style = MaterialTheme.typography.labelLarge)
                        }
                    }
                    Spacer(Modifier.weight(1f, fill = false).height(48.dp))
                    if (!s.pregnantOrBf) {
                        if (s.activeFastStart > 0) SkyPill(stringResource(R.string.s_end_fast), Petals.Stop, { View_haptic(view, true); endedH = (System.currentTimeMillis() - s.activeFastStart) / 3_600_000.0; vm.endFast(); burst++ })
                        else SkyPill(stringResource(R.string.s_start_fast_now), Petals.Play, { View_haptic(view, false); vm.startFast() })
                    }
                    TextButton(onClick = onJourney, Modifier.heightIn(min = 48.dp)) { PetalIcon(Petals.Season, null, tint = Cream, accent = Cream); Spacer(Modifier.width(8.dp))
                        Text(stringResource(R.string.v12_journey_title), color = Cream, style = MaterialTheme.typography.titleMedium) }
                    Spacer(Modifier.height(16.dp))
                }
            }
            TimerDetails(vm, openPaywall)
        }
        PetalBurst(burst, still)
        endedH?.let { h -> FastEndMoment(h, LocalGentle.current || faithNow(vm, s), still) { endedH = null } }
    }
}

// ------------------------------------------------------------------ Journal (timeline)
@Composable
@OptIn(ExperimentalMaterial3Api::class)
fun JournalV12(vm: MainViewModel, onAdd: () -> Unit) {
    val meals by vm.meals.collectAsStateWithLifecycle()
    val gentle = LocalGentle.current
    val zone = ZoneId.systemDefault()
    val byDay = remember(meals) { meals.sortedByDescending { it.timestamp }.groupBy { Instant.ofEpochMilli(it.timestamp).atZone(zone).toLocalDate() } }
    Box(Modifier.fillMaxSize().background(MaterialTheme.colorScheme.background)) {
        var refreshing by remember { mutableStateOf(false) }
        val scope = rememberCoroutineScope()
        val prs = androidx.compose.material3.pulltorefresh.rememberPullToRefreshState()
        androidx.compose.material3.pulltorefresh.PullToRefreshBox(refreshing, { refreshing = true; scope.launch { kotlinx.coroutines.delay(700); refreshing = false } }, Modifier.fillMaxSize().statusBarsPadding(), state = prs,
            indicator = { SunRefresh(prs.distanceFraction, refreshing, Modifier.align(Alignment.TopCenter)) }) {
        LazyColumn(Modifier.fillMaxSize(), contentPadding = PaddingValues(start = 24.dp, end = 24.dp, top = 8.dp, bottom = 120.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            item {
                Box(Modifier.fillMaxWidth().height(150.dp)) {
                    Image(painterResource(R.drawable.botanical_fern), null, Modifier.align(Alignment.TopEnd).size(150.dp).alpha(if (isSystemDark()) 0.22f else 0.35f), contentScale = ContentScale.Fit)
                    Column(Modifier.align(Alignment.BottomStart)) {
                        Text(stringResource(R.string.v11_nav_journal), style = MaterialTheme.typography.displaySmall, modifier = Modifier.semantics { heading() })
                        Text(stringResource(R.string.v12_journal_sub), style = MaterialTheme.typography.bodyLarge, color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                }
            }
            if (byDay.isEmpty()) item {
                Column(Modifier.fillMaxWidth().padding(top = 32.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    GrowthScene(0, false, true, Modifier.fillMaxWidth().height(120.dp), onSky = false)
                    Text(stringResource(R.string.v12_journal_empty), style = MaterialTheme.typography.headlineSmall, textAlign = TextAlign.Center)
                    Text(stringResource(R.string.v12_journal_empty_sub), style = MaterialTheme.typography.bodyLarge, textAlign = TextAlign.Center, color = MaterialTheme.colorScheme.onSurfaceVariant)
                }
            }
            byDay.forEach { (day, list) ->
                item(key = "d$day") {
                    val t = LocalDate.now()
                    Text(when (day) { t -> stringResource(R.string.v12_today); t.minusDays(1) -> stringResource(R.string.v12_yesterday); else -> day.format(DateTimeFormatter.ofPattern("EEEE d MMMM")) },
                        style = MaterialTheme.typography.headlineSmall, modifier = Modifier.padding(top = 16.dp, bottom = 4.dp).semantics { heading() })
                }
                items(list, key = { it.id }) { m -> JournalRow(m, gentle, onRelog = { vm.relog(m) }) }
            }
        }
        }
        Box(Modifier.align(Alignment.BottomCenter).padding(24.dp)) { SkyPill(stringResource(R.string.v11_snap), Petals.Camera, onAdd, onSky = false) }
    }
}
/** Custom pull-to-refresh: a small sun that rises with the pull and turns while refreshing. */
@Composable
private fun SunRefresh(frac: Float, refreshing: Boolean, modifier: Modifier) {
    if (frac <= 0f && !refreshing) return
    val spin = if (refreshing) rememberInfiniteTransition(label = "sr").animateFloat(0f, 360f, infiniteRepeatable(tween(1600, easing = LinearEasing)), label = "s").value else frac * 180f
    Canvas(modifier.padding(top = (8 + 40 * frac.coerceAtMost(1f)).dp).size(36.dp)) {
        val c = Offset(size.width / 2, size.height / 2)
        rotate(spin, c) { for (k in 0 until 8) { val a = k * PI / 4; drawLine(Terracotta, c + Offset((cos(a) * 12.dp.toPx()).toFloat(), (sin(a) * 12.dp.toPx()).toFloat()), c + Offset((cos(a) * 17.dp.toPx()).toFloat(), (sin(a) * 17.dp.toPx()).toFloat()), 2.5.dp.toPx(), StrokeCap.Round) } }
        drawCircle(Color(0xFFFFD27A), 8.dp.toPx() * frac.coerceIn(0.5f, 1f), c)
    }
}
@Composable private fun isSystemDark() = MaterialTheme.colorScheme.background.luminance() < 0.3f

@Composable
private fun JournalRow(m: MealEntity, gentle: Boolean, onRelog: () -> Unit) {
    val time = Instant.ofEpochMilli(m.timestamp).atZone(ZoneId.systemDefault()).toLocalTime().format(DateTimeFormatter.ofPattern("HH:mm"))
    Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(28.dp)).background(MaterialTheme.colorScheme.surfaceContainerLow).padding(10.dp), verticalAlignment = Alignment.CenterVertically) {
        val bmp = remember(m.photoPath) { m.photoPath?.let { runCatching { android.graphics.BitmapFactory.decodeFile(it, android.graphics.BitmapFactory.Options().apply { inSampleSize = 8 })?.asImageBitmap() }.getOrNull() } }
        Box(Modifier.size(56.dp).clip(CircleShape).background(Sage.copy(alpha = 0.25f)), contentAlignment = Alignment.Center) {
            if (bmp != null) Image(bmp, null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop) else PetalIcon(Petals.Meal, null, size = 28.dp, accent = Terracotta)
        }
        Column(Modifier.weight(1f).padding(horizontal = 16.dp)) {
            Text(m.name, style = MaterialTheme.typography.titleMedium, maxLines = 2)
            Text(if (gentle) time else "$time  ·  " + stringResource(R.string.v12_kcal, m.calories), style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
        }
        IconButton(onClick = onRelog, Modifier.size(48.dp)) { PetalIcon(Petals.Plus, stringResource(R.string.v12_relog, m.name)) }
    }
}

// ------------------------------------------------------------------ Me
@Composable
fun MeV12(vm: MainViewModel, onSettings: () -> Unit, onAlbum: () -> Unit, onReflect: () -> Unit, onJourney: () -> Unit, onCharts: () -> Unit, onCredits: () -> Unit) {
    val s by vm.settings.collectAsStateWithLifecycle()
    val look by vm.appearance.state.collectAsStateWithLifecycle()
    @Suppress("UNUSED_VARIABLE") val f by vm.fasts.collectAsStateWithLifecycle()
    val gentle = LocalGentle.current
    val faith = faithNow(vm, s)
    val still = stillArt(s)
    val dark = isDark(s)
    Column(Modifier.fillMaxSize().background(MaterialTheme.colorScheme.background).statusBarsPadding().verticalScroll(rememberScrollState()).padding(horizontal = 24.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Row(Modifier.fillMaxWidth().padding(top = 16.dp), verticalAlignment = Alignment.CenterVertically) {
            Text(stringResource(R.string.v11_nav_me), style = MaterialTheme.typography.displaySmall, modifier = Modifier.weight(1f).semantics { heading() })
            IconButton(onClick = onSettings, Modifier.size(56.dp)) { PetalIcon(Petals.Settings, stringResource(R.string.v12_settings), size = 28.dp) }
        }
        // The one panel: the garden under its own sky.
        val n = vm.sceneCount()
        Box(Modifier.fillMaxWidth().height(260.dp).clip(RoundedCornerShape(40.dp))) {
            SkyBackground(skyFor(Palette.of(look.palette), if (faith) SkyPhase.NIGHT else SkyPhase.DAWN, dark), still, faith || dark, Modifier.matchParentSize())
            GrowthScene(n, faith, still, Modifier.fillMaxSize())
            Column(Modifier.padding(24.dp)) {
                Text(stringResource(if (faith) R.string.v12_garden_faith else R.string.v12_garden), style = MaterialTheme.typography.headlineMedium, color = Cream)
                Text(when { faith -> stringResource(R.string.v12_scene_faith); n == 0 -> stringResource(R.string.v12_scene_first); gentle -> stringResource(R.string.v12_scene_gentle)
                    else -> pluralStringResource(R.plurals.v12_scene_count, n, n) }, style = MaterialTheme.typography.bodyLarge, color = CreamDim)
            }
        }
        if (!faith && !s.pregnantOrBf) WeekDots(vm.weekDots(s), false)
        PillRow(Petals.Rest, stringResource(R.string.v12_rest_today), stringResource(R.string.v12_rest_note), onClick = { vm.toggleRestToday() },
            trailing = { Switch(vm.restToday(s), null) })
        PillRow(Petals.Album, stringResource(R.string.v12_album), stringResource(R.string.v12_album_sub), onAlbum)
        PillRow(Petals.Reflection, stringResource(R.string.v12_reflect), stringResource(R.string.v12_reflect_sub), onReflect)
        PillRow(Petals.Garden, stringResource(R.string.v12_plans), stringResource(R.string.v12_plans_sub), onJourney)
        if (!gentle) PillRow(Petals.Timer, stringResource(R.string.v12_charts), stringResource(R.string.v12_charts_sub), onCharts)
        PillRow(Petals.Settings, stringResource(R.string.v12_settings), stringResource(R.string.v12_settings_sub), onSettings)
        PillRow(Petals.Credits, stringResource(R.string.v12_credits), null, onCredits)
        Spacer(Modifier.height(24.dp))
    }
}

// ------------------------------------------------------------------ Album
@Composable
fun AlbumV12(vm: MainViewModel, onBack: () -> Unit) {
    @Suppress("UNUSED_VARIABLE") val s by vm.settings.collectAsStateWithLifecycle()
    val items = vm.collection().sortedByDescending { it.day }
    Column(Modifier.fillMaxSize().background(MaterialTheme.colorScheme.background).statusBarsPadding().padding(horizontal = 24.dp)) {
        BackTitle(stringResource(R.string.v12_album), onBack)
        if (items.isEmpty()) {
            Column(Modifier.fillMaxWidth().padding(top = 40.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Badge(Petals.Seed, stringResource(R.string.v12_album_first), Sage)
                Text(stringResource(R.string.v12_album_empty), style = MaterialTheme.typography.bodyLarge, textAlign = TextAlign.Center)
            }
            return
        }
        LazyVerticalGrid(GridCells.Adaptive(104.dp), contentPadding = PaddingValues(vertical = 16.dp), verticalArrangement = Arrangement.spacedBy(16.dp), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            items(items) { it2 ->
                val (icon, col) = when (it2.type) { "flower", "bloom" -> Petals.Bloom to Color(0xFFF2C2C9); "star" -> Petals.Star to Color(0xFFFFE6A8); "lantern", "light" -> Petals.Celebrate to Color(0xFFFFD08A); else -> Petals.Leaf to Sage }
                Badge(icon, LocalDate.ofEpochDay(it2.day).format(DateTimeFormatter.ofPattern("d MMM")), col)
            }
        }
    }
}
@Composable
private fun Badge(icon: Petal, label: String, col: Color) {
    Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.semantics(mergeDescendants = true) { contentDescription = label }) {
        Box(Modifier.size(88.dp).clip(ScallopShape()).background(col.copy(alpha = 0.45f)), contentAlignment = Alignment.Center) {
            PetalIcon(icon, null, size = 40.dp, accent = col)
        }
        Text(label, style = MaterialTheme.typography.labelLarge, modifier = Modifier.padding(top = 6.dp))
    }
}
@Composable
internal fun BackTitle(title: String, onBack: () -> Unit) {
    Row(Modifier.fillMaxWidth().padding(top = 8.dp), verticalAlignment = Alignment.CenterVertically) {
        IconButton(onClick = onBack, Modifier.size(48.dp)) { PetalIcon(Petals.Back, stringResource(R.string.back)) }
        Text(title, style = MaterialTheme.typography.headlineMedium, modifier = Modifier.semantics { heading() })
    }
}

// ------------------------------------------------------------------ Weekly reflection
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun ReflectionV12(vm: MainViewModel, onBack: () -> Unit) {
    val s by vm.settings.collectAsStateWithLifecycle()
    val look by vm.appearance.state.collectAsStateWithLifecycle()
    val week = com.snapfast.app.domain.Weekly.weekStart(LocalDate.now())
    val past = look.reflections.split(';').filter { it.isNotBlank() }.mapNotNull { e -> e.split(':').takeIf { it.size == 4 } }
    val mine = past.firstOrNull { it[0] == week.toString() }
    var energy by rememberSaveable { mutableIntStateOf(mine?.get(1)?.toIntOrNull() ?: -1) }
    var mood by rememberSaveable { mutableIntStateOf(mine?.get(2)?.toIntOrNull() ?: -1) }
    var helped by rememberSaveable { mutableIntStateOf(mine?.get(3)?.toIntOrNull() ?: -1) }
    val view = LocalView.current
    Column(Modifier.fillMaxSize().background(MaterialTheme.colorScheme.background).statusBarsPadding().verticalScroll(rememberScrollState()).padding(horizontal = 24.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)) {
        BackTitle(stringResource(R.string.v12_reflect), onBack)
        Text(stringResource(R.string.v12_reflect_intro), style = MaterialTheme.typography.bodyLarge)
        if (!faithNow(vm, s)) WeekDots(vm.weekDots(s), false)
        @Composable fun Q(q: Int, opts: List<Int>, sel: Int, onSel: (Int) -> Unit) {
            Text(stringResource(q), style = MaterialTheme.typography.titleMedium)
            FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                opts.forEachIndexed { i, o -> FilterChip(sel == i, { onSel(i); View_haptic(view, false) }, { Text(stringResource(o), style = MaterialTheme.typography.bodyLarge) },
                    shape = CircleShape, border = null, modifier = Modifier.heightIn(min = 48.dp)) }
            }
        }
        Q(R.string.v12_q_energy, listOf(R.string.v12_low, R.string.v12_steady, R.string.v12_bright), energy) { energy = it }
        Q(R.string.v12_q_mood, listOf(R.string.v12_heavy, R.string.v12_okay, R.string.v12_light), mood) { mood = it }
        Q(R.string.v12_q_helped, listOf(R.string.v12_h_sleep, R.string.v12_h_water, R.string.v12_h_meals, R.string.v12_h_people), helped) { helped = it }
        SkyPill(stringResource(R.string.v12_reflect_save), Petals.Reflection, {
            val rest = past.filter { it[0] != week.toString() }.map { it.joinToString(":") }.takeLast(25)
            vm.appearance.setReflections((rest + "$week:$energy:$mood:$helped").joinToString(";")); View_haptic(view, true); onBack()
        }, onSky = false, modifier = Modifier.alpha(if (energy >= 0 && mood >= 0 && helped >= 0) 1f else 0.5f))
        Text(stringResource(R.string.v12_reflect_private), style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
        Spacer(Modifier.height(24.dp))
    }
}

// ------------------------------------------------------------------ Faith tradition picker (same neutral visuals for all)
internal val FAITHS = listOf("" to R.string.v12_f_none, "islamic" to R.string.v12_f_islamic, "hindu" to R.string.v12_f_hindu, "christian" to R.string.v12_f_christian,
    "orthodox" to R.string.v12_f_orthodox, "jewish" to R.string.v12_f_jewish, "buddhist" to R.string.v12_f_buddhist, "jain" to R.string.v12_f_jain,
    "bahai" to R.string.v12_f_bahai, "other" to R.string.v12_f_other)

@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun FaithPicker(current: String, onPick: (String) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text(stringResource(R.string.v12_faith_note), style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            FAITHS.forEach { (id, res) -> FilterChip(current == id, { onPick(id) }, { Text(stringResource(res), style = MaterialTheme.typography.bodyLarge) },
                shape = CircleShape, border = null, modifier = Modifier.heightIn(min = 48.dp)) }
        }
    }
}

// ------------------------------------------------------------------ Credits & licences
internal data class Credit(val title: String, val author: String, val url: String, val licence: String)
internal val CREDITS = listOf(
    Credit("Fraunces (font, Latin subset)", "Undercase Type (Phaedra Charles, Flavia Zimbardi)", "https://github.com/undercasetype/Fraunces", "SIL Open Font License 1.1"),
    Credit("Plus Jakarta Sans (font)", "Tokotype", "https://github.com/tokotype/PlusJakartaSans", "SIL Open Font License 1.1"),
    Credit("Noto Sans Arabic, Devanagari, Tamil (fonts)", "Google / Noto project", "https://github.com/notofonts", "SIL Open Font License 1.1"),
    Credit("Petal icons, fern, sky, garden and persona art", "SnapFast (original work, drawn in code)", "https://github.com/mohanashyamar/SnapFast", "Part of SnapFast"),
    Credit("Photo: Sunrise sky", "Pexels photographer (name to be confirmed on the photo page)", "https://www.pexels.com/photo/13922023/", "Pexels License (free commercial use, attribution not required). Checked 2026-11-05"),
    Credit("Photo: Pink clouds", "Pexels photographer (name to be confirmed on the photo page)", "https://www.pexels.com/photo/15099134/", "Pexels License (free commercial use, attribution not required). Checked 2026-11-05"),
    Credit("Photo: Leaves", "Pexels photographer (name to be confirmed on the photo page)", "https://www.pexels.com/photo/29731003/", "Pexels License (free commercial use, attribution not required). Checked 2026-11-05"),
    Credit("Photo: Lemon water", "Pexels photographer (name to be confirmed on the photo page)", "https://www.pexels.com/photo/9004767/", "Pexels License (free commercial use, attribution not required). Checked 2026-11-05"),
    Credit("Photo: Strawberries and blueberries", "Pexels photographer (name to be confirmed on the photo page)", "https://www.pexels.com/photo/23884181/", "Pexels License (free commercial use, attribution not required). Checked 2026-11-05"),
    Credit("Photo: Dew on a leaf", "Pexels photographer (name to be confirmed on the photo page)", "https://www.pexels.com/photo/1692689/", "Pexels License (free commercial use, attribution not required). Checked 2026-11-05"),
    Credit("Photo: Sprout", "Pexels photographer (name to be confirmed on the photo page)", "https://www.pexels.com/photo/36541765/", "Pexels License (free commercial use, attribution not required). Checked 2026-11-05"),
    Credit("Photo: Fruit plate", "Pexels photographer (name to be confirmed on the photo page)", "https://www.pexels.com/photo/8600567/", "Pexels License (free commercial use, attribution not required). Checked 2026-11-05"),
    Credit("Photo: Oats bowl", "Pexels photographer (name to be confirmed on the photo page)", "https://www.pexels.com/photo/4736808/", "Pexels License (free commercial use, attribution not required). Checked 2026-11-05"),
    Credit("Photo: Dates bowl", "Pexels photographer (name to be confirmed on the photo page)", "https://www.pexels.com/photo/40209706/", "Pexels License (free commercial use, attribution not required). Checked 2026-11-05"),
    Credit("Photo: Dried citrus", "Pexels photographer (name to be confirmed on the photo page)", "https://www.pexels.com/photo/30291266/", "Pexels License (free commercial use, attribution not required). Checked 2026-11-05"),
    Credit("Photo: Botanical leaves", "Pexels photographer (name to be confirmed on the photo page)", "https://www.pexels.com/photo/10722266/", "Pexels License (free commercial use, attribution not required). Checked 2026-11-05"),
    Credit("Photo: Mint leaves", "Pexels photographer (name to be confirmed on the photo page)", "https://www.pexels.com/photo/13632808/", "Pexels License (free commercial use, attribution not required). Checked 2026-11-05"),
    Credit("Photo: Morning mist", "Pexels photographer (name to be confirmed on the photo page)", "https://www.pexels.com/photo/39826666/", "Pexels License (free commercial use, attribution not required). Checked 2026-11-05"),
    Credit("AndroidX, Jetpack Compose, Material 3, Room, WorkManager, DataStore, Glance, CameraX, Credentials", "The Android Open Source Project", "https://developer.android.com/jetpack/androidx", "Apache License 2.0"),
    Credit("Kotlin, kotlinx.coroutines", "JetBrains", "https://github.com/JetBrains/kotlin", "Apache License 2.0"),
    Credit("Firebase Android SDK (Auth, Firestore)", "Google", "https://github.com/firebase/firebase-android-sdk", "Apache License 2.0"),
    Credit("Google Play services, Play Billing, ML Kit", "Google", "https://developers.google.com/android/guides/overview", "Android Software Development Kit License / Google APIs Terms"),
)

@Composable
fun CreditsV12(onBack: () -> Unit) {
    var show by remember { mutableStateOf<String?>(null) }
    val ctx = androidx.compose.ui.platform.LocalContext.current
    LazyColumn(Modifier.fillMaxSize().background(MaterialTheme.colorScheme.background).statusBarsPadding(), contentPadding = PaddingValues(horizontal = 24.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp)) {
        item { BackTitle(stringResource(R.string.v12_credits), onBack) }
        item { Text(stringResource(R.string.v12_credits_intro), style = MaterialTheme.typography.bodyLarge) }
        items(CREDITS) { c ->
            Column(Modifier.fillMaxWidth().padding(vertical = 10.dp).semantics(mergeDescendants = true) {}) {
                Text(c.title, style = MaterialTheme.typography.titleMedium)
                Text(c.author, style = MaterialTheme.typography.bodyMedium)
                Text(c.licence, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.primary)
                Text(c.url, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
        }
        item {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.padding(top = 8.dp)) {
                FilledTonalButton({ show = ctx.resources.openRawResource(R.raw.ofl).bufferedReader().readText() }, shape = CircleShape, modifier = Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.v12_ofl)) }
                FilledTonalButton({ show = ctx.resources.openRawResource(R.raw.apache2).bufferedReader().readText() }, shape = CircleShape, modifier = Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.v12_apache)) }
            }
        }
        item { Spacer(Modifier.height(24.dp)) }
    }
    show?.let { txt -> AlertDialog({ show = null }, confirmButton = { TextButton({ show = null }) { Text(stringResource(R.string.v12_close)) } },
        text = { Text(txt, Modifier.verticalScroll(rememberScrollState()), style = MaterialTheme.typography.bodySmall) }) }
}
