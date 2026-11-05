package com.snapfast.app.ui

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.core.*
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.composed
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.snapfast.app.R
import com.snapfast.app.domain.Stage
import com.snapfast.app.ui.icons.PetalIcon
import com.snapfast.app.ui.icons.Petals
import com.snapfast.app.ui.theme.*
import kotlin.math.*

// v1.2 living details: tilt parallax, real-time sun/moon, clouds, rolling numbers, press scale, shimmer, journey path, fast-end moment.

/** Device tilt in -1..1 (x, y), smoothed. Zero (and no sensor listener) when still. */
@Composable
internal fun rememberTilt(still: Boolean): State<Offset> {
    val ctx = LocalContext.current
    val tilt = remember { mutableStateOf(Offset.Zero) }
    DisposableEffect(still) {
        if (still) { tilt.value = Offset.Zero; return@DisposableEffect onDispose {} }
        val sm = ctx.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        val acc = sm?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        val l = object : SensorEventListener {
            override fun onSensorChanged(e: SensorEvent) {
                val x = (-e.values[0] / 9.81f).coerceIn(-1f, 1f); val y = ((e.values[1] - 6.5f) / 9.81f).coerceIn(-1f, 1f)
                tilt.value = Offset(tilt.value.x * 0.9f + x * 0.1f, tilt.value.y * 0.9f + y * 0.1f)
            }
            override fun onAccuracyChanged(s: Sensor?, a: Int) {}
        }
        if (acc != null) sm.registerListener(l, acc, SensorManager.SENSOR_DELAY_UI)
        onDispose { sm?.unregisterListener(l) }
    }
    return tilt
}

/** Real-time sun (06-18) or moon position across the sky, 0..1 along its path. */
internal fun celestialNow(now: java.time.LocalDateTime = java.time.LocalDateTime.now()): Pair<Boolean, Float> {
    val m = now.hour * 60 + now.minute
    return if (m in 360 until 1080) true to (m - 360) / 720f else false to (((m - 1080 + 1440) % 1440) / 720f)
}

/** Soft clouds and a real-time sun or moon, drawn over the sky with tilt parallax. */
@Composable
internal fun SkyLife(still: Boolean, night: Boolean, modifier: Modifier = Modifier) {
    val tilt by rememberTilt(still)
    val drift = if (still) 0f else rememberInfiniteTransition(label = "c").animateFloat(0f, 1f, infiniteRepeatable(tween(90_000, easing = LinearEasing)), label = "cd").value
    val (sun, f) = celestialNow()
    Canvas(modifier.fillMaxSize().clearAndSetSemantics {}) {
        val w = size.width; val h = size.height
        val px = tilt.x * 14.dp.toPx(); val py = tilt.y * 10.dp.toPx()
        // Body along a shallow arc across the top third.
        val bx = w * (0.08f + 0.84f * f) + px * 0.4f; val by = h * (0.2f - 0.12f * sin(PI * f).toFloat()) + py * 0.4f
        val r = 10.dp.toPx()
        drawCircle(Brush.radialGradient(listOf(Color(0xFFFFE6A8).copy(alpha = 0.35f), Color.Transparent), Offset(bx, by), r * 4), r * 4, Offset(bx, by))
        if (sun) drawCircle(Color(0xFFFFD27A).copy(alpha = 0.9f), r, Offset(bx, by))
        else { drawCircle(Color(0xFFF3E3B0).copy(alpha = 0.85f), r, Offset(bx, by)); drawCircle(Color(0xFF151A45).copy(alpha = 0.8f), r * 0.8f, Offset(bx + r * 0.5f, by - r * 0.2f)) }
        // Three soft clouds, more transparent at night.
        val a = if (night) 0.07f else 0.22f
        listOf(0.15f to 0.12f, 0.6f to 0.22f, 0.85f to 0.08f).forEachIndexed { i, (x0, y0) ->
            val cx = ((x0 + drift * (0.4f + i * 0.2f)) % 1.2f - 0.1f) * w + px * (1 + i * 0.5f)
            val cy = y0 * h + py * (1 + i * 0.5f); val s = (34 + i * 10).dp.toPx()
            drawOval(Color.White.copy(alpha = a), Offset(cx - s, cy - s * 0.3f), androidx.compose.ui.geometry.Size(s * 2, s * 0.6f))
            drawOval(Color.White.copy(alpha = a), Offset(cx - s * 0.5f, cy - s * 0.55f), androidx.compose.ui.geometry.Size(s, s * 0.6f))
        }
    }
}

/** Number roll: each changed character slides up (fades only when still). */
@Composable
internal fun RollingText(text: String, style: TextStyle, color: Color, still: Boolean, modifier: Modifier = Modifier) {
    Row(modifier.semantics(mergeDescendants = true) { contentDescription = text }) {
        text.forEachIndexed { i, ch ->
            AnimatedContent(ch, transitionSpec = {
                if (still) fadeIn(snap()) togetherWith fadeOut(snap())
                else (slideInVertically(spring(stiffness = 300f)) { it } + fadeIn()) togetherWith (slideOutVertically(spring(stiffness = 300f)) { -it } + fadeOut())
            }, label = "roll$i") { c -> Text(c.toString(), style = style, color = color) }
        }
    }
}

/** Soft press scaling for pills (none when still). */
internal fun Modifier.pressScale(source: MutableInteractionSource, still: Boolean): Modifier = composed {
    val pressed by source.collectIsPressedAsState()
    val s by animateFloatAsState(if (pressed && !still) 0.96f else 1f, spring(dampingRatio = 0.6f, stiffness = 600f), label = "ps")
    this.graphicsLayer { scaleX = s; scaleY = s }
}

/** Theme-tinted loading shimmer. */
internal fun Modifier.shimmer(still: Boolean): Modifier = composed {
    val x = if (still) 0.5f else rememberInfiniteTransition(label = "sh").animateFloat(-0.5f, 1.5f, infiniteRepeatable(tween(1400, easing = LinearEasing)), label = "shx").value
    val base = MaterialTheme.colorScheme.surfaceContainerHigh; val hi = MaterialTheme.colorScheme.surfaceContainerLow
    drawWithContent { drawRect(Brush.linearGradient(listOf(base, hi, base), Offset(size.width * (x - 0.3f), 0f), Offset(size.width * (x + 0.3f), size.height))) }
}

@Composable
internal fun ShimmerLines(still: Boolean) {
    Column(verticalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.fillMaxWidth().semantics { contentDescription = "" }) {
        listOf(0.8f, 0.5f, 0.95f, 0.7f).forEach { Box(Modifier.fillMaxWidth(it).height(22.dp).clip(CircleShape).shimmer(still)) }
    }
}

// ------------------------------------------------------------------ Fasting journey: stages as a path through the sky
@Composable
fun StagesJourneyV12(vm: MainViewModel, onBack: () -> Unit) {
    val s by vm.settings.collectAsStateWithLifecycle()
    val still = stillArt(s)
    val hours = if (s.activeFastStart > 0) (System.currentTimeMillis() - s.activeFastStart) / 3_600_000.0 else 0.0
    val current = com.snapfast.app.domain.Stages.at(hours)
    val stages = Stage.entries
    Box(Modifier.fillMaxSize()) {
        SkyBackground(Sky(Color(0xFF0B0F2E), Color(0xFF2A316D), Color(0xFFC9805C), Cream), still, true)
        Column(Modifier.fillMaxSize().statusBarsPadding().verticalScroll(rememberScrollState()).padding(horizontal = 24.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                IconButton(onClick = onBack, Modifier.size(48.dp)) { PetalIcon(Petals.Back, stringResource(R.string.back), tint = Cream, accent = Cream) }
                Text(stringResource(R.string.v12_journey_title), style = MaterialTheme.typography.headlineMedium, color = Cream, modifier = Modifier.semantics { heading() })
            }
            Text(stringResource(R.string.v12_journey_intro), style = MaterialTheme.typography.bodyLarge, color = CreamDim, modifier = Modifier.padding(vertical = 8.dp))
            stages.forEachIndexed { i, st ->
                val reached = st.ordinal <= current.ordinal && s.activeFastStart > 0
                val here = st == current && s.activeFastStart > 0
                Row(Modifier.fillMaxWidth().height(IntrinsicSize.Min)) {
                    // The path: a dotted cream line with a glowing waypoint, winding left and right.
                    Canvas(Modifier.width(56.dp).fillMaxHeight()) {
                        val cx = size.width / 2
                        if (i < stages.lastIndex) drawLine(Cream.copy(alpha = if (reached) 0.8f else 0.3f), Offset(cx, 28.dp.toPx()), Offset(cx, size.height), 3.dp.toPx(),
                            StrokeCap.Round, PathEffect.dashPathEffect(floatArrayOf(2f, 14f)))
                        val c = Offset(cx, 20.dp.toPx())
                        if (here) drawCircle(Brush.radialGradient(listOf(Color(0xFFFFE6A8).copy(alpha = 0.6f), Color.Transparent), c, 26.dp.toPx()), 26.dp.toPx(), c)
                        drawCircle(if (reached) Color(0xFFFFE6A8) else Cream.copy(alpha = 0.25f), 9.dp.toPx(), c)
                    }
                    Column(Modifier.weight(1f).padding(start = 8.dp, bottom = 28.dp).semantics(mergeDescendants = true) {}) {
                        Text(stringResource(R.string.v12_from_h, st.fromH), style = MaterialTheme.typography.labelLarge, color = CreamDim)
                        Text(stringResource(stageRes(st).first), style = MaterialTheme.typography.titleLarge, color = Cream)
                        Text(stringResource(stageRes(st).second), style = MaterialTheme.typography.bodyLarge, color = Cream.copy(alpha = 0.85f))
                        if (here) Surface(shape = CircleShape, color = Cream.copy(alpha = 0.18f), contentColor = Cream, modifier = Modifier.padding(top = 8.dp)) {
                            Text(stringResource(R.string.v12_you_are_here), Modifier.padding(horizontal = 14.dp, vertical = 4.dp), style = MaterialTheme.typography.labelLarge) }
                    }
                }
            }
            Text(stringResource(R.string.v12_journey_doctor), style = MaterialTheme.typography.bodyMedium, color = CreamDim, modifier = Modifier.padding(bottom = 32.dp))
        }
    }
}

// ------------------------------------------------------------------ End-of-fast moment
@Composable
internal fun FastEndMoment(hours: Double, gentle: Boolean, still: Boolean, onClose: () -> Unit) {
    val ctx = LocalContext.current
    val grow = remember { Animatable(if (still) 1f else 0f) }
    LaunchedEffect(Unit) { if (!still) grow.animateTo(1f, spring(dampingRatio = 0.55f, stiffness = 60f)) }
    val words = stringArrayResource(R.array.v12_kind_words)
    val line = remember { words.random() }
    Dialog(onClose, DialogProperties(usePlatformDefaultWidth = false)) {
        Box(Modifier.fillMaxSize()) {
            SkyBackground(Sky(Color(0xFF3A3F8F), Color(0xFFE6A4A8), Color(0xFFFFD9A8), Cream), still, false)
            androidx.compose.foundation.Image(androidx.compose.ui.res.painterResource(Photos.fastDone), null, Modifier.matchParentSize(), contentScale = androidx.compose.ui.layout.ContentScale.Crop, alpha = 0.55f)
            // Cream wash keeps the navy text at >= 4.5:1 over the photo in light and dark mode.
            Box(Modifier.matchParentSize().background(Cream.copy(alpha = 0.62f)))
            Column(Modifier.fillMaxSize().systemBarsPadding().padding(28.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
                Canvas(Modifier.size(220.dp).clearAndSetSemantics {}) {
                    val c = Offset(size.width / 2, size.height / 2); val g = grow.value
                    drawCircle(Brush.radialGradient(listOf(Color(0xFFFFF1C9).copy(alpha = 0.7f * g), Color.Transparent), c, size.minDimension / 2), size.minDimension / 2, c)
                    for (k in 0 until 8) {
                        val a = k * PI / 4 + (1 - g) * 0.6
                        val d = size.minDimension * 0.2f * g
                        val p = c + Offset((cos(a) * d).toFloat(), (sin(a) * d).toFloat())
                        drawCircle((if (k % 2 == 0) Color(0xFFF2C2C9) else Terracotta).copy(alpha = 0.9f), size.minDimension * 0.11f * g, p)
                    }
                    drawCircle(Color(0xFFFFE08A), size.minDimension * 0.09f * g, c)
                }
                Text(stringResource(R.string.v12_fast_done), style = MaterialTheme.typography.displaySmall, color = Color(0xFF1C2366), textAlign = TextAlign.Center)
                if (!gentle && hours >= 1) Text(stringResource(R.string.v12_fast_hours, hours.toInt()), style = MaterialTheme.typography.titleLarge, color = Color(0xFF1C2366))
                Text(line, style = MaterialTheme.typography.bodyLarge, color = Color(0xFF1C2366), textAlign = TextAlign.Center, modifier = Modifier.padding(vertical = 16.dp))
                Text(stringResource(R.string.v12_break_gently), style = MaterialTheme.typography.bodyMedium, color = Color(0xFF1C2366).copy(alpha = 0.8f), textAlign = TextAlign.Center)
                Spacer(Modifier.height(28.dp))
                Button({
                    val text = if (gentle || hours < 1) ctx.getString(R.string.v12_share_text_gentle) else ctx.getString(R.string.v12_share_text, hours.toInt())
                    ctx.startActivity(android.content.Intent.createChooser(android.content.Intent(android.content.Intent.ACTION_SEND).setType("text/plain").putExtra(android.content.Intent.EXTRA_TEXT, text), null))
                }, Modifier.fillMaxWidth().heightIn(min = 56.dp), shape = CircleShape, colors = ButtonDefaults.buttonColors(Color(0xFF1C2366), Cream)) {
                    PetalIcon(Petals.Celebrate, null, tint = Cream, accent = Cream); Spacer(Modifier.width(8.dp)); Text(stringResource(R.string.v12_share)) }
                Spacer(Modifier.height(8.dp))
                FilledTonalButton(onClose, Modifier.fillMaxWidth().heightIn(min = 56.dp), shape = CircleShape, colors = ButtonDefaults.filledTonalButtonColors(Cream.copy(alpha = 0.7f), Color(0xFF1C2366))) { Text(stringResource(R.string.v12_close)) }
            }
        }
    }
}
@Composable private fun stringArrayResource(id: Int): Array<String> = LocalContext.current.resources.getStringArray(id)
