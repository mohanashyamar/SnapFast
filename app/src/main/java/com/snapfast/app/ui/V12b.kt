package com.snapfast.app.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.snapfast.app.R
import com.snapfast.app.ai.MealEstimate
import com.snapfast.app.ai.MealVisionStatus
import com.snapfast.app.ui.icons.PetalIcon
import com.snapfast.app.ui.icons.Petals
import com.snapfast.app.ui.theme.*

// v1.2 snap flow and meal result, in the Sky and light style (generic patterns only, original layout and copy).

/** Soft palette for plate slices and macro rings. Never red. */
internal val PlateTones = listOf(Sage, Terracotta, Color(0xFFE8C07A), Color(0xFF8FA7D6), Color(0xFFC7A4D9), Color(0xFF9CC9B8))

/** Full-bleed capture screen: night backdrop, corner-bracket frame, hint pill, round shutter, gallery and tips pills, and an optional skippable checklist. */
@Composable
internal fun SnapCaptureV12(scansLine: String?, hint: String, onHint: (String) -> Unit, onShutter: () -> Unit, onGallery: () -> Unit, onBarcode: () -> Unit, extra: @Composable ColumnScope.() -> Unit) {
    var checklist by rememberSaveable { mutableStateOf(true) }
    val night = Color(0xFF0B0F2E)
    Box(Modifier.fillMaxSize().background(androidx.compose.ui.graphics.Brush.verticalGradient(listOf(night, Color(0xFF1C2366))))) {
        Column(Modifier.fillMaxSize().statusBarsPadding().padding(24.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            Surface(shape = CircleShape, color = Cream.copy(alpha = 0.16f), contentColor = Cream) {
                Text(stringResource(R.string.v12_hint_pill), Modifier.padding(horizontal = 18.dp, vertical = 8.dp), style = MaterialTheme.typography.labelLarge)
            }
            Spacer(Modifier.height(20.dp))
            // Corner-bracket framing (no outline box: four soft corners only).
            Canvas(Modifier.fillMaxWidth().aspectRatio(1f).semantics { contentDescription = "" }) {
                val l = size.minDimension * 0.14f; val w = 4.dp.toPx(); val c = Cream.copy(alpha = 0.85f); val r = size.width; val b = size.height
                listOf(Offset(0f, 0f) to Offset(1f, 1f), Offset(r, 0f) to Offset(-1f, 1f), Offset(0f, b) to Offset(1f, -1f), Offset(r, b) to Offset(-1f, -1f)).forEach { (p, d) ->
                    drawLine(c, p, p + Offset(l * d.x, 0f), w, StrokeCap.Round); drawLine(c, p, p + Offset(0f, l * d.y), w, StrokeCap.Round)
                }
                drawCircle(Cream.copy(alpha = 0.06f), size.minDimension * 0.36f)
            }
            Text(stringResource(R.string.v12_frame_hint), color = CreamDim, style = MaterialTheme.typography.bodyLarge, textAlign = TextAlign.Center, modifier = Modifier.padding(top = 12.dp))
            OutlinedTextField(hint, onHint, label = { Text(stringResource(R.string.hint_label)) }, singleLine = true, modifier = Modifier.fillMaxWidth().padding(top = 8.dp),
                colors = OutlinedTextFieldDefaults.colors(focusedTextColor = Cream, unfocusedTextColor = Cream, focusedLabelColor = CreamDim, unfocusedLabelColor = CreamDim, cursorColor = Cream, focusedBorderColor = Cream, unfocusedBorderColor = CreamDim))
            scansLine?.let { Text(it, color = CreamDim, style = MaterialTheme.typography.bodyMedium) }
            Spacer(Modifier.weight(1f))
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceEvenly, verticalAlignment = Alignment.CenterVertically) {
                FilledTonalButton(onGallery, shape = CircleShape, modifier = Modifier.heightIn(min = 48.dp)) {
                    PetalIcon(Petals.Album, null, size = 20.dp); Spacer(Modifier.width(6.dp)); Text(stringResource(R.string.v12_gallery)) }
                Surface(onClick = onShutter, shape = CircleShape, color = Cream, modifier = Modifier.size(84.dp)) {
                    Box(contentAlignment = Alignment.Center) {
                        Box(Modifier.size(68.dp).clip(CircleShape).background(Color(0xFFFFE6A8)), contentAlignment = Alignment.Center) {
                            PetalIcon(Petals.Camera, stringResource(R.string.open_camera), size = 32.dp, tint = Color(0xFF1C2366), accent = Terracotta)
                        }
                    }
                }
                FilledTonalButton(onBarcode, shape = CircleShape, modifier = Modifier.heightIn(min = 48.dp)) {
                    PetalIcon(Petals.Barcode, null, size = 20.dp); Spacer(Modifier.width(6.dp)); Text(stringResource(R.string.tab_barcode)) }
            }
            Spacer(Modifier.height(12.dp))
            TextButton(onClick = { checklist = true }, Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.v12_tips), color = Cream) }
            Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(8.dp), content = extra)
        }
        if (checklist) Surface(Modifier.align(Alignment.BottomCenter).fillMaxWidth(), shape = RoundedCornerShape(topStart = 32.dp, topEnd = 32.dp), color = MaterialTheme.colorScheme.surfaceContainerLow) {
            Column(Modifier.navigationBarsPadding().padding(24.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Text(stringResource(R.string.v12_check_title), style = MaterialTheme.typography.headlineSmall)
                listOf(Petals.Celebrate to R.string.v12_check_light, Petals.Camera to R.string.v12_check_distance, Petals.Meal to R.string.v12_check_plate).forEach { (ic, t) ->
                    Row(verticalAlignment = Alignment.CenterVertically) { PetalIcon(ic, null, size = 28.dp, accent = Sage); Spacer(Modifier.width(14.dp)); Text(stringResource(t), style = MaterialTheme.typography.bodyLarge) }
                }
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    FilledTonalButton({ checklist = false }, Modifier.weight(1f).heightIn(min = 56.dp), shape = CircleShape) { Text(stringResource(R.string.v12_skip)) }
                    Button({ checklist = false; onShutter() }, Modifier.weight(1f).heightIn(min = 56.dp), shape = CircleShape) { Text(stringResource(R.string.v12_ready)) }
                }
            }
        }
    }
}

@Composable
private fun MacroRing(label: String, grams: Float, frac: Float, col: Color) {
    Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.semantics(mergeDescendants = true) {}) {
        Box(Modifier.size(76.dp), contentAlignment = Alignment.Center) {
            Canvas(Modifier.fillMaxSize()) {
                val w = 8.dp.toPx(); val inset = w / 2
                drawArc(col.copy(alpha = 0.2f), -90f, 360f, false, Offset(inset, inset), Size(size.width - w, size.height - w), style = Stroke(w))
                drawArc(col, -90f, 360f * frac.coerceIn(0.03f, 1f), false, Offset(inset, inset), Size(size.width - w, size.height - w), style = Stroke(w, cap = StrokeCap.Round))
            }
            val shown by androidx.compose.animation.core.animateIntAsState(grams.toInt(), androidx.compose.animation.core.tween(900), label = "cu")
            var started by remember { mutableStateOf(false) }; LaunchedEffect(Unit) { started = true }
            Text(stringResource(R.string.v12_grams, if (started) shown else 0), style = MaterialTheme.typography.titleMedium)
        }
        Text(label, style = MaterialTheme.typography.labelLarge)
    }
}

/** Segmented "what's on the plate" ring for mixed dishes, with a labelled legend. */
@Composable
private fun PlateRing(est: MealEstimate, gentle: Boolean, sel: Int, onSel: (Int) -> Unit) {
    val total = est.items.sumOf { it.grams }.coerceAtLeast(1)
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(20.dp)) {
        Canvas(Modifier.size(132.dp).semantics { contentDescription = est.items.joinToString { it.name } }.pointerInput(est.items) {
            detectTapGestures { p -> val d = p - Offset(size.width / 2f, size.height / 2f)
                var ang = Math.toDegrees(kotlin.math.atan2(d.y, d.x).toDouble()).toFloat() + 90f; if (ang < 0) ang += 360f
                var acc = 0f; est.items.forEachIndexed { i, it -> val sw = 360f * it.grams / total; if (ang >= acc && ang < acc + sw) { onSel(if (sel == i) -1 else i); return@detectTapGestures }; acc += sw } }
        }) {
            val w = 18.dp.toPx(); var a = -90f
            est.items.forEachIndexed { i, it -> val sw = 360f * it.grams / total
                val on = sel == -1 || sel == i; val ww = if (sel == i) w * 1.35f else w
                drawArc(PlateTones[i % PlateTones.size].copy(alpha = if (on) 1f else 0.3f), a + 2f, (sw - 4f).coerceAtLeast(2f), false, Offset(w * 0.7f, w * 0.7f), Size(size.width - w * 1.4f, size.height - w * 1.4f), style = Stroke(ww, cap = StrokeCap.Round)); a += sw }
        }
        Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
            est.items.forEachIndexed { i, it ->
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(Modifier.size(12.dp).clip(CircleShape).background(PlateTones[i % PlateTones.size])); Spacer(Modifier.width(8.dp))
                    Text(if (gentle) it.name else "${it.name} · ${it.grams * 100 / total}%", style = if (sel == i) MaterialTheme.typography.titleMedium else MaterialTheme.typography.bodyMedium,
                        modifier = Modifier.clickable { onSel(if (sel == i) -1 else i) })
                }
            }
        }
    }
}

/** Meal result: round photo hero, Fraunces name, weight, macro rings (none in Gentle), plate ring, item pills with portion chips, sticky Add pill. */
@Composable
internal fun MealResultV12(
    vm: MainViewModel, est: MealEstimate?, photoPath: String?, analyzing: Boolean, fitsWindow: Boolean,
    onRetake: () -> Unit, onSave: () -> Unit, onDiscard: () -> Unit,
    onManual: () -> Unit = {}, onBarcode: () -> Unit = {}, onPremium: () -> Unit = {},
) {
    val gentle = LocalGentle.current
    var sel by remember(est?.items) { mutableIntStateOf(-1) }
    val still = stillArt(vm.settings.collectAsState().value)
    Box(Modifier.fillMaxSize().background(MaterialTheme.colorScheme.background)) {
        Column(Modifier.fillMaxSize().statusBarsPadding().verticalScroll(rememberScrollState()).padding(horizontal = 24.dp), verticalArrangement = Arrangement.spacedBy(16.dp),
            horizontalAlignment = Alignment.CenterHorizontally) {
            Row(Modifier.fillMaxWidth()) { IconButton(onClick = onDiscard, Modifier.size(48.dp)) { PetalIcon(Petals.Close, stringResource(R.string.discard)) } }
            val bmp = remember(photoPath) { photoPath?.let { runCatching { com.snapfast.app.ai.MealJpeg.decodePreview(it, 512)?.asImageBitmap() }.getOrNull() } }
            Box(Modifier.size(220.dp).clip(CircleShape).background(Sage.copy(alpha = 0.25f)), contentAlignment = Alignment.Center) {
                if (bmp != null) Image(bmp, stringResource(R.string.meal_photo), Modifier.fillMaxSize(), contentScale = ContentScale.Crop)
                else PetalIcon(Petals.Meal, null, size = 72.dp, accent = Terracotta)
                // Highlight the tapped food on the photo: tinted halo plus its name.
                val selItem = est?.items?.getOrNull(sel)
                if (selItem != null) {
                    val tone = PlateTones[sel % PlateTones.size]
                    Canvas(Modifier.fillMaxSize()) { drawCircle(tone.copy(alpha = 0.22f)); drawCircle(tone, style = Stroke(10.dp.toPx())) }
                    Surface(shape = CircleShape, color = tone, contentColor = Color(0xFF1C2366), modifier = Modifier.align(Alignment.BottomCenter).padding(bottom = 24.dp)) {
                        Text(selItem.name, Modifier.padding(horizontal = 14.dp, vertical = 6.dp), style = MaterialTheme.typography.labelLarge) }
                }
            }
            if (analyzing || est == null) {
                Text(stringResource(R.string.estimating), style = MaterialTheme.typography.bodyLarge); ShimmerLines(still)
                return@Column
            }
            val showPlate = est.errorCode == null && est.isFood && est.items.isNotEmpty()
            if (!showPlate) {
                Text(visionMessage(est), style = MaterialTheme.typography.headlineSmall, textAlign = TextAlign.Center)
                Text(stringResource(R.string.estimates_disclaimer), style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant, textAlign = TextAlign.Center)
                VisionFallbacks(est, onRetake, onManual, onBarcode, onPremium)
                return@Column
            }
            if (est.status == MealVisionStatus.REVIEW) {
                Text(stringResource(R.string.vision_low_confidence), style = MaterialTheme.typography.bodyLarge, textAlign = TextAlign.Center, color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
            Text(est.name, style = MaterialTheme.typography.headlineMedium, textAlign = TextAlign.Center)
            Surface(shape = CircleShape, color = MaterialTheme.colorScheme.surfaceContainerLow) {
                Text(if (gentle) stringResource(if (fitsWindow) R.string.fits_window else R.string.outside_window) else stringResource(R.string.v12_weight, est.grams) + "  ·  " + stringResource(if (fitsWindow) R.string.fits_window else R.string.outside_window),
                    Modifier.padding(horizontal = 16.dp, vertical = 6.dp), style = MaterialTheme.typography.labelLarge)
            }
            if (!gentle && est.items.all { it.macrosKnown }) {
                val sum = (est.proteinG + est.carbsG + est.fatG).coerceAtLeast(1f)
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceEvenly) {
                    MacroRing(stringResource(R.string.v12_protein), est.proteinG, est.proteinG / sum, Sage)
                    MacroRing(stringResource(R.string.v12_carbs), est.carbsG, est.carbsG / sum, Color(0xFFE8C07A))
                    MacroRing(stringResource(R.string.v12_fat), est.fatG, est.fatG / sum, Terracotta)
                }
            }
            if (est.items.size > 1) {
                Text(stringResource(R.string.v12_on_plate), style = MaterialTheme.typography.titleMedium, modifier = Modifier.fillMaxWidth())
                PlateRing(est, gentle, sel) { sel = it }
            }
            Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(stringResource(R.string.v13_edit_items), style = MaterialTheme.typography.titleMedium, modifier = Modifier.fillMaxWidth())
                est.items.forEachIndexed { i, it ->
                    Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(24.dp)).background(if (sel == i) PlateTones[i % PlateTones.size].copy(alpha = 0.35f) else MaterialTheme.colorScheme.surfaceContainerLow).padding(horizontal = 12.dp, vertical = 8.dp)) {
                        Text(it.name, style = MaterialTheme.typography.titleMedium)
                        if (!gentle && it.macrosKnown) Text(stringResource(R.string.v12_item_line, (it.grams * est.portion).toInt(), (it.kcal * est.portion).toInt()), style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                            TextButton(onClick = { vm.setItemGrams(i, it.grams - 25) }, Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.v13_grams_less)) }
                            TextButton(onClick = { vm.setItemGrams(i, it.grams + 25) }, Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.v13_grams_more)) }
                            TextButton(onClick = { vm.removeItem(i) }, Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.cd_remove, it.name)) }
                        }
                    }
                }
                if (est.suggestions.isNotEmpty()) {
                    Text(stringResource(R.string.s_suggested_corrections), style = MaterialTheme.typography.titleSmall)
                    est.suggestions.forEach { f ->
                        TextButton(onClick = { vm.addItem(f) }, Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.add_item, f.name)) }
                    }
                }
            }
            if (est.items.all { it.macrosKnown }) Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(12.dp)) { SnapQuick(vm, est, photoPath, onRetake) }
            Text(stringResource(R.string.estimates_disclaimer), style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
            Spacer(Modifier.height(96.dp))
        }
        if (est != null && !analyzing && est.canLog) Box(Modifier.align(Alignment.BottomCenter).navigationBarsPadding().padding(24.dp)) { SkyPill(stringResource(R.string.v12_add_journal), Petals.Plus, onSave, onSky = false) }
        else if (est != null && !analyzing && est.status == MealVisionStatus.REVIEW) {
            Column(Modifier.align(Alignment.BottomCenter).navigationBarsPadding().padding(24.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                VisionFallbacks(est, onRetake, onManual, onBarcode, onPremium)
            }
        }
    }
}

@Composable
private fun visionMessage(est: MealEstimate): String = stringResource(when (est.status) {
    MealVisionStatus.OFFLINE -> R.string.vision_offline
    MealVisionStatus.QUOTA -> R.string.vision_quota
    MealVisionStatus.RATE -> R.string.vision_rate
    MealVisionStatus.UNAVAILABLE -> R.string.vision_unavailable
    MealVisionStatus.FAILED -> R.string.vision_failed
    MealVisionStatus.REVIEW -> R.string.vision_low_confidence
    else -> R.string.vision_not_food
})

@Composable
private fun VisionFallbacks(est: MealEstimate, onRetake: () -> Unit, onManual: () -> Unit, onBarcode: () -> Unit, onPremium: () -> Unit) {
    TextButton(onRetake, Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.vision_retake)) }
    TextButton(onManual, Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.vision_manual)) }
    TextButton(onBarcode, Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.vision_barcode)) }
    if (est.status == MealVisionStatus.QUOTA) TextButton(onPremium, Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.s_see_premium)) }
}

/** Floating pill bottom nav with a raised centre camera button. */
@Composable
internal fun FloatingNav(items: List<Triple<String, Int, com.snapfast.app.ui.icons.Petal>>, selected: (String) -> Boolean, onTab: (String) -> Unit, onCamera: () -> Unit) {
    Box(Modifier.fillMaxWidth().navigationBarsPadding().padding(horizontal = 20.dp, vertical = 10.dp), contentAlignment = Alignment.BottomCenter) {
        Surface(shape = CircleShape, color = MaterialTheme.colorScheme.surfaceContainerHigh.copy(alpha = 0.94f), modifier = Modifier.fillMaxWidth().height(72.dp)) {
            Row(Modifier.fillMaxSize().padding(horizontal = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                items.forEachIndexed { i, (route, label, icon) ->
                    if (i == items.size / 2) Spacer(Modifier.width(80.dp))
                    val sel = selected(route)
                    Column(Modifier.weight(1f).clip(CircleShape).clickable { onTab(route) }.padding(vertical = 4.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                        Box(Modifier.clip(CircleShape).background(if (sel) MaterialTheme.colorScheme.secondaryContainer else Color.Transparent).padding(horizontal = 16.dp, vertical = 4.dp)) {
                            PetalIcon(icon, null, selected = sel) }
                        Text(stringResource(label), style = MaterialTheme.typography.labelMedium, maxLines = 1)
                    }
                }
            }
        }
        Surface(onClick = onCamera, shape = CircleShape, color = MaterialTheme.colorScheme.primary, contentColor = MaterialTheme.colorScheme.onPrimary,
            modifier = Modifier.offset(y = (-22).dp).size(68.dp)) {
            Box(contentAlignment = Alignment.Center) { PetalIcon(Petals.Camera, stringResource(R.string.v11_snap), size = 30.dp, accent = MaterialTheme.colorScheme.onPrimary) }
        }
    }
}
