package com.snapfast.app.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable

import androidx.compose.foundation.selection.selectable

import androidx.compose.foundation.selection.toggleable

import android.Manifest
import android.graphics.BitmapFactory
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.core.content.FileProvider
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import com.snapfast.app.ai.Confidence
import com.snapfast.app.ai.MealEstimate
import com.snapfast.app.ai.MealItem
import com.snapfast.app.billing.FREE_SCANS_PER_DAY
import com.snapfast.app.R
import androidx.compose.ui.res.stringResource
import kotlin.math.roundToInt
import com.snapfast.app.data.MealEntity
import com.snapfast.app.domain.FastingEngine
import com.snapfast.app.domain.Protocol
import kotlinx.coroutines.delay
import java.io.File
import java.time.*
import java.time.format.DateTimeFormatter

internal val hm = DateTimeFormatter.ofPattern("HH:mm")

@Composable
internal fun nowTicker(): LocalDateTime {
    var now by remember { mutableStateOf(LocalDateTime.now()) }
    LaunchedEffect(Unit) { while (true) { delay(1000); now = LocalDateTime.now() } }
    return now
}

internal fun fmt(d: Duration): String {
    val s = d.seconds.coerceAtLeast(0)
    return "%02d:%02d:%02d".format(s / 3600, (s % 3600) / 60, s % 60)
}

@Composable
internal fun AdBanner(premium: Boolean) {
    if (premium) return
    // Placeholder only — no ad SDK is included.
    Surface(tonalElevation = 2.dp, modifier = Modifier.fillMaxWidth().height(50.dp)) {
        Box(contentAlignment = Alignment.Center) { Text(stringResource(R.string.s_ad_placeholder_removed_with_premium), style = MaterialTheme.typography.labelMedium) }
    }
}

@Composable
internal fun SectionCard(title: String, content: @Composable ColumnScope.() -> Unit) {
    Surface(Modifier.fillMaxWidth(), shape = androidx.compose.foundation.shape.RoundedCornerShape(20.dp), color = MaterialTheme.colorScheme.surfaceContainerLow) {
        Column(Modifier.padding(20.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Text(title, style = MaterialTheme.typography.titleMedium)
            content()
        }
    }
}

@Composable
private fun MacroBar(label: String, value: Float, target: Int, unit: String) {
    Column {
        Row { Text(label, Modifier.weight(1f)); Text(stringResource(R.string.macro_row, value.toInt(), target, unit, (target - value).toInt().coerceAtLeast(0))) }
        LinearProgressIndicator(progress = { (value / target.coerceAtLeast(1)).coerceIn(0f, 1f) }, Modifier.fillMaxWidth().height(8.dp), strokeCap = StrokeCap.Round)
    }
}

@Composable
fun TodayScreen(vm: MainViewModel, onSnap: () -> Unit, openPaywall: () -> Unit, onJourney: () -> Unit = {}) {
    @Suppress("UNUSED_VARIABLE") val fastsForStreak by vm.fasts.collectAsStateWithLifecycle() // recompose streak when fasts change
    val s by vm.settings.collectAsStateWithLifecycle()
    val meals by vm.meals.collectAsStateWithLifecycle()
    val water by vm.water.collectAsStateWithLifecycle()
    val gentle = com.snapfast.app.ui.theme.LocalGentle.current
    val now = nowTicker()
    val st = FastingEngine.status(s, now)
    val today = vm.todayMeals(meals)
    val c = MaterialTheme.colorScheme
    val ramadan = ramadanActive(s.ramadanMode, LocalDate.now())
    val coach by vm.coach.collectAsStateWithLifecycle()
    LazyColumn(Modifier.fillMaxSize(), contentPadding = PaddingValues(start = 20.dp, end = 20.dp, top = 24.dp, bottom = 24.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)) {
        item {
            Text(greeting(), style = MaterialTheme.typography.headlineLarge)
            Text(Protocol.of(s.protocolId).label, style = MaterialTheme.typography.bodyLarge, color = c.onSurfaceVariant)
        }
        if (coach.isNotEmpty()) item { CoachCard(coach) { vm.dismissCoach() } }
        if (s.pregnantOrBf) item { PregnancyNotice() }
        if (ramadan && !s.pregnantOrBf) item { RamadanHero(vm, s.cityId, now) }
        // v1.1: one hero (theme art inside the ring) and one main action.
        if (!ramadan && !s.pregnantOrBf) item {
            BentoTile(Modifier.fillMaxWidth(), container = c.primaryContainer) {
                Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text(stringResource(if (st.inEatingWindow) R.string.eating_window_open else R.string.fasting),
                        style = MaterialTheme.typography.titleLarge, color = c.onPrimaryContainer)
                    FastingRing(st.progress, 270.dp, modifier = Modifier.sharedHero("fast_ring")) {
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            PersonaHero(vm, s, st.progress, s.activeFastStart > 0 || !st.inEatingWindow, 110.dp)
                            st.nextChange?.let { Text(fmtShort(Duration.between(now, it)), style = MaterialTheme.typography.headlineLarge, color = c.onPrimaryContainer) }
                            Text(stringResource(if (st.inEatingWindow) R.string.until_fast else R.string.until_eating),
                                style = MaterialTheme.typography.bodyMedium, color = c.onPrimaryContainer)
                        }
                    }
                }
            }
        }
        if (!s.pregnantOrBf) item {
            val haptic = androidx.compose.ui.platform.LocalHapticFeedback.current
            if (s.activeFastStart > 0) OutlinedButton(onClick = { haptic.performHapticFeedback(androidx.compose.ui.hapticfeedback.HapticFeedbackType.LongPress); vm.endFast() },
                Modifier.fillMaxWidth().heightIn(min = 56.dp), shape = androidx.compose.foundation.shape.CircleShape) { Text(stringResource(R.string.v11_end_fast), style = MaterialTheme.typography.titleMedium) }
            else PillButton(stringResource(R.string.v11_start_fast), { vm.startFast() }, Modifier.fillMaxWidth().heightIn(min = 56.dp), icon = { Icon(Icons.Filled.PlayArrow, null) })
        }
        item { SeasonCard(vm, s) }
        if (!s.pregnantOrBf) item { WeekCard(vm, s) }
        // Two-up tiles.
        item {
            // Stack the two tiles at large font scales / narrow screens so words never break mid-word.
            val stack = androidx.compose.ui.platform.LocalDensity.current.fontScale >= 1.5f || androidx.compose.ui.platform.LocalConfiguration.current.screenWidthDp < 360
            val tileMod = if (stack) Modifier.fillMaxWidth() else Modifier
            AdaptiveTwoUp(stack) { m ->
                BentoTile(m.then(tileMod), container = c.secondaryContainer) {
                    Icon(Icons.Filled.Restaurant, null, tint = c.onSecondaryContainer)
                    Text(stringResource(R.string.nourish), style = MaterialTheme.typography.titleSmall, color = c.onSecondaryContainer)
                    val kcal = today.sumOf { it.calories }
                    Text(when {
                        today.isEmpty() -> stringResource(R.string.nourish_none)
                        gentle -> stringResource(R.string.nourish_some, today.size)
                        else -> stringResource(R.string.kcal_left, (st.calorieTarget - kcal).coerceAtLeast(0))
                    }, style = MaterialTheme.typography.bodyMedium, color = c.onSecondaryContainer)
                    if (!gentle) LinearProgressIndicator(progress = { (kcal / st.calorieTarget.coerceAtLeast(1).toFloat()).coerceIn(0f, 1f) },
                        Modifier.fillMaxWidth().height(6.dp), color = c.primary, trackColor = c.surface.copy(alpha = .6f), strokeCap = StrokeCap.Round)
                }
                val ml = vm.waterToday(water)
                BentoTile(m.then(tileMod), container = c.tertiaryContainer, onClick = { vm.addWater(250) }) {
                    WaterGlass(ml, s.waterTargetMl, stillArt(s))
                    Text(stringResource(R.string.water_short), style = MaterialTheme.typography.titleSmall, color = c.onTertiaryContainer)
                    Text(stringResource(R.string.water_today, ml, s.waterTargetMl), style = MaterialTheme.typography.bodyMedium, color = c.onTertiaryContainer)
                    Text(stringResource(R.string.water_btn, 250), style = MaterialTheme.typography.labelLarge, color = c.onTertiaryContainer)
                }
            }
        }
        // Everything else folds into one "Today's notes" row.
        item {
            var open by androidx.compose.runtime.saveable.rememberSaveable { mutableStateOf(false) }
            BentoTile(Modifier.fillMaxWidth(), onClick = { open = !open }) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(stringResource(R.string.v11_notes), style = MaterialTheme.typography.titleMedium, modifier = Modifier.weight(1f))
                    Icon(if (open) Icons.Filled.ExpandLess else Icons.Filled.ExpandMore, stringResource(if (open) R.string.v11_hide else R.string.v11_show))
                }
                if (open) {
                    TodayProgramTile(vm, onJourney)
                    if (s.observances.isNotEmpty()) ObservanceTile(s)
                    if (s.cycleOn && !s.pregnantOrBf) CycleTile(s.lastPeriodDay, s.cycleLength, FastingEngine.manualTargetHours(s))
                    if (s.quizDone && s.quizExp.isNotEmpty() && !s.pregnantOrBf && !ramadan) PlanCard(vm, s)
                    if (!gentle) MacroRings(today.sumOf { it.proteinG.toDouble() }.toFloat(), today.sumOf { it.carbsG.toDouble() }.toFloat(), today.sumOf { it.fatG.toDouble() }.toFloat(),
                    s.proteinTarget, s.carbsTarget, s.fatTarget)
                }
            }
        }
        if (!s.pregnantOrBf && (ramadan || (st.inEatingWindow && today.isEmpty()))) item { BreakFastIdeas(vm, com.snapfast.app.ai.FoodDb.cuisine, ramadan, onSnap) }
        item { Text(stringResource(R.string.s_today_s_meals), style = MaterialTheme.typography.titleMedium, modifier = Modifier.padding(top = 8.dp)) }
        if (today.isEmpty()) item { EmptyState(Illo.PLATE, stringResource(R.string.empty_meals_title), stringResource(R.string.empty_meals_body)) }
        items(today, key = { it.id }) { m -> MealRow(m, onRelog = { vm.relog(m) }, onDelete = { vm.deleteMeal(m) }) }
        item { PillButton(stringResource(R.string.v11_snap), onSnap, Modifier.fillMaxWidth().heightIn(min = 56.dp), icon = { Icon(Icons.Filled.CameraAlt, null) }) }
    }
}

internal fun fmtShort(d: Duration): String {
    val m = d.toMinutes().coerceAtLeast(0)
    return if (m >= 60) "%d:%02d".format(m / 60, m % 60) else "%d′".format(m)
}

@Composable
internal fun MealRow(m: MealEntity, onRelog: (() -> Unit)? = null, onDelete: (() -> Unit)? = null) {
    val time = Instant.ofEpochMilli(m.timestamp).atZone(ZoneId.systemDefault()).format(hm)
    ListItem(
        headlineContent = { Text(m.name) },
        supportingContent = { Text((if (com.snapfast.app.ui.theme.LocalGentle.current) time else stringResource(R.string.meal_line, time, m.calories, m.proteinG.toInt(), m.carbsG.toInt(), m.fatG.toInt())) + if (!m.withinWindow) " · " + stringResource(R.string.outside_window_short) else "") },
        colors = ListItemDefaults.colors(containerColor = MaterialTheme.colorScheme.surfaceContainerLow),
        modifier = Modifier.clip(androidx.compose.foundation.shape.RoundedCornerShape(20.dp)),
        trailingContent = { Row {
            onRelog?.let { IconButton(onClick = it) { Icon(Icons.Filled.Replay, stringResource(R.string.cd_log_again, m.name)) } }
            onDelete?.let { IconButton(onClick = it) { Icon(Icons.Filled.Delete, stringResource(R.string.cd_delete_x, m.name)) } }
        } },
    )
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun EstimatePanel(vm: MainViewModel, est: MealEstimate) {
    val pd = stringResource(R.string.cd_portion)
    var manual by remember { mutableStateOf(false) }
    val (lvlText, lvlColor) = when (est.level) {
        Confidence.HIGH -> stringResource(R.string.conf_high) to MaterialTheme.colorScheme.primary
        Confidence.MEDIUM -> stringResource(R.string.conf_medium) to MaterialTheme.colorScheme.tertiary
        Confidence.LOW -> stringResource(R.string.conf_low) to MaterialTheme.colorScheme.error
    }
    SectionCard(est.name) {
        Text(stringResource(R.string.est_summary, est.calories, est.proteinG.toInt(), est.carbsG.toInt(), est.fatG.toInt(), est.grams),
            fontWeight = FontWeight.SemiBold)
        Text(lvlText, color = lvlColor, style = MaterialTheme.typography.labelLarge)
        Text(stringResource(R.string.portion, "%.2f".format(est.portion)), style = MaterialTheme.typography.bodyMedium)
        Slider(est.portion.coerceIn(0.1f, 3f), { vm.setPortion(((it * 20).roundToInt() / 20f).coerceAtLeast(0.1f)) }, valueRange = 0.1f..3f,
            modifier = Modifier.semantics { contentDescription = pd })
        SharedPlatter(est.portion) { vm.setPortion(it) }
        CoachCard(vm.previewTips(est))
        Text(stringResource(R.string.s_on_the_plate), style = MaterialTheme.typography.titleSmall)
        est.items.forEachIndexed { i, it ->
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(stringResource(R.string.item_kcal, it.name, (it.kcal * est.portion).roundToInt()), Modifier.weight(1f))
                if (est.items.size > 1) IconButton(onClick = { vm.removeItem(i) }) { Icon(Icons.Filled.Close, stringResource(R.string.cd_remove, it.name)) }
            }
        }
        if (est.suggestions.isNotEmpty()) {
            Text(stringResource(R.string.s_suggested_corrections), style = MaterialTheme.typography.titleSmall)
            Text(stringResource(R.string.s_top_row_replace_the_main_item_bottom_row), style = MaterialTheme.typography.bodySmall)
            FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                est.suggestions.forEach { f -> SuggestionChip(onClick = { vm.replaceItem(0, f) }, label = { Text(f.name) }) }
            }
            FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                est.suggestions.forEach { f -> AssistChip(onClick = { vm.addItem(f) }, label = { Text(stringResource(R.string.add_item, f.name)) }) }
            }
        }
        TextButton(onClick = { manual = !manual }) { Text(stringResource(if (manual) R.string.hide_manual else R.string.adjust_manual)) }
        if (manual) EstimateEditor(est.name, est.calories, est.proteinG, est.carbsG, est.fatG) { n, k, p, c, f ->
            vm.updateEstimate(est.copy(items = listOf(MealItem(n, est.grams, k, p, c, f)), portion = 1f, nameOverride = n))
        }
    }
}

@Composable
private fun EstimateEditor(name: String, kcal: Int, p: Float, c: Float, f: Float, onChange: (String, Int, Float, Float, Float) -> Unit) {
    OutlinedTextField(name, { onChange(it, kcal, p, c, f) }, label = { Text(stringResource(R.string.s_meal)) }, modifier = Modifier.fillMaxWidth())
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        NumField(stringResource(R.string.unit_kcal), kcal.toFloat(), Modifier.weight(1f)) { onChange(name, it.toInt(), p, c, f) }
        NumField(stringResource(R.string.label_protein), p, Modifier.weight(1f)) { onChange(name, kcal, it, c, f) }
        NumField(stringResource(R.string.label_carbs), c, Modifier.weight(1f)) { onChange(name, kcal, p, it, f) }
        NumField(stringResource(R.string.label_fat), f, Modifier.weight(1f)) { onChange(name, kcal, p, c, it) }
    }
}

@Composable
internal fun NumField(label: String, v: Float, modifier: Modifier, onValue: (Float) -> Unit) {
    var text by remember(v) { mutableStateOf(if (v % 1f == 0f) v.toInt().toString() else v.toString()) }
    OutlinedTextField(text, { t -> text = t; t.toFloatOrNull()?.let(onValue) }, label = { Text(label) },
        singleLine = true, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal), modifier = modifier)
}

@Composable
fun TimerScreen(vm: MainViewModel, openPaywall: () -> Unit) {
    val s by vm.settings.collectAsStateWithLifecycle()
    val now = nowTicker()
    val st = FastingEngine.status(s, now)
    val ring = MaterialTheme.colorScheme.primary
    val track = MaterialTheme.colorScheme.surfaceVariant
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(stringResource(if (st.inEatingWindow) R.string.eating_window else R.string.fasting), style = MaterialTheme.typography.headlineLarge)
        val haptic = androidx.compose.ui.platform.LocalHapticFeedback.current
        val target = FastingEngine.manualTargetHours(s).toFloat()
        val marks = if (st.manualFast) listOf(12f, 16f, 18f).map { it / target } else emptyList()
        FastingRing(st.progress, 280.dp, 26.dp, marks, Modifier.sharedHero("fast_ring")) {
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                st.nextChange?.let { Text(fmt(Duration.between(now, it)), style = MaterialTheme.typography.displaySmall) }
                Text(stringResource(if (st.inEatingWindow) R.string.until_fast else R.string.until_eating), style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                if (st.manualFast && s.activeFastStart > 0) {
                    val stage = com.snapfast.app.domain.Stages.at((System.currentTimeMillis() - s.activeFastStart) / 3_600_000.0)
                    androidx.compose.animation.AnimatedContent(stage, label = "stage") { stg ->
                        Surface(shape = androidx.compose.foundation.shape.CircleShape, color = MaterialTheme.colorScheme.primaryContainer, modifier = Modifier.padding(top = 6.dp)) {
                            Text(stringResource(stageRes(stg).first), style = MaterialTheme.typography.labelLarge, color = MaterialTheme.colorScheme.onPrimaryContainer,
                                modifier = Modifier.padding(horizontal = 12.dp, vertical = 4.dp))
                        }
                    }
                }
            }
        }
        if (!s.pregnantOrBf) PersonaHero(vm, s, st.progress, s.activeFastStart > 0 || !st.inEatingWindow, 150.dp)
        if (s.observances.isNotEmpty()) ObservanceTile(s)
        if (s.cycleOn && !s.pregnantOrBf) CycleTile(s.lastPeriodDay, s.cycleLength, FastingEngine.manualTargetHours(s))
        if (s.pregnantOrBf) PregnancyNotice()
        FastCheckCard(ramadanActive(s.ramadanMode, LocalDate.now()))
        if (s.pregnantOrBf) { } else if (st.manualFast && st.fastStartedAt != null) {
            Text(stringResource(R.string.manual_elapsed, fmt(Duration.between(st.fastStartedAt, now)), FastingEngine.manualTargetHours(s)))
            if (Duration.between(st.fastStartedAt, now).toHours() >= 24) DoctorNote(R.string.hc_long)
            FilledTonalButton(onClick = { haptic.performHapticFeedback(androidx.compose.ui.hapticfeedback.HapticFeedbackType.LongPress); vm.endFast() }, shape = androidx.compose.foundation.shape.CircleShape, modifier = Modifier.heightIn(min = 56.dp)) {
                Icon(Icons.Filled.Stop, null); Spacer(Modifier.width(8.dp)); Text(stringResource(R.string.s_end_fast))
            }
            Text(stringResource(R.string.ended_ok), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        } else {
            if (st.windowStart != null && st.windowEnd != null) Text(stringResource(R.string.scheduled_window, st.windowStart.format(hm), st.windowEnd.format(hm)))
            PillButton(stringResource(R.string.s_start_fast_now), { haptic.performHapticFeedback(androidx.compose.ui.hapticfeedback.HapticFeedbackType.LongPress); vm.startFast() }, icon = { Icon(Icons.Filled.PlayArrow, null) })
        }
        StagesCard(s.activeFastStart)
        FastHistory(vm)
        Text(stringResource(R.string.s_protocol), style = MaterialTheme.typography.titleMedium, modifier = Modifier.fillMaxWidth())
        if (s.edSafeguard) DoctorNoteText(stringResource(R.string.ed_on, com.snapfast.app.domain.EdSafeguard.CAP_HOURS))
        Protocol.entries.forEach { p ->
            val blocked = s.edSafeguard && (p == Protocol.P5_2 || !com.snapfast.app.domain.EdSafeguard.allowed(p.fastHours, true))
            Row(Modifier.fillMaxWidth().selectable(s.protocolId == p.id, enabled = !blocked, role = androidx.compose.ui.semantics.Role.RadioButton) {
                    if (p.premium && !s.premium) openPaywall() else vm.updateSettings { it.copy(protocolId = p.id) }
                }.padding(vertical = 4.dp), verticalAlignment = Alignment.CenterVertically) {
                RadioButton(selected = s.protocolId == p.id, onClick = null, enabled = !blocked)
                Column(Modifier.weight(1f, fill = false)) {
                Text(p.label + if (p.premium && !s.premium) "  · " + stringResource(R.string.s_premium) else "",
                    color = if (blocked) MaterialTheme.colorScheme.onSurfaceVariant else androidx.compose.ui.graphics.Color.Unspecified)
                if (blocked) Text(stringResource(R.string.ed_capped, com.snapfast.app.domain.EdSafeguard.CAP_HOURS), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                }
                if (p.premium && !s.premium) Icon(Icons.Filled.Lock, null, Modifier.padding(start = 4.dp).size(16.dp))
            }
        }
        if (Protocol.of(s.protocolId) == Protocol.CUSTOM) {
            Text(stringResource(R.string.custom_fast, s.customFastHours))
            Slider(s.customFastHours.toFloat(), { v -> vm.updateSettings { it.copy(customFastHours = v.toInt()) } }, valueRange = 12f..(if (s.edSafeguard) com.snapfast.app.domain.EdSafeguard.CAP_HOURS.toFloat() else 23f), steps = if (s.edSafeguard) com.snapfast.app.domain.EdSafeguard.CAP_HOURS - 13 else 10)
            if (com.snapfast.app.domain.HealthCheck.isLongFast(s.customFastHours)) DoctorNote(R.string.hc_long)
        }
        if (Protocol.of(s.protocolId) == Protocol.OMAD) DoctorNote(R.string.hc_long)
        if (Protocol.of(s.protocolId) != Protocol.P5_2) {
            Text(stringResource(R.string.s_eating_window_opens_at_02d_02d).format(s.eatingStartMinute / 60, s.eatingStartMinute % 60))
            Slider(s.eatingStartMinute / 30f, { v -> vm.updateSettings { it.copy(eatingStartMinute = v.toInt() * 30) } }, valueRange = 0f..47f, steps = 46)
        } else {
            if (!s.edSafeguard) Text(stringResource(R.string.low_days, s.lowDayCalories))
            Row { DayOfWeek.entries.forEach { d ->
                FilterChip(selected = d.value in s.lowDays, onClick = {
                    vm.updateSettings { st2 -> st2.copy(lowDays = if (d.value in st2.lowDays) st2.lowDays - d.value else st2.lowDays + d.value) }
                }, label = { Text(d.getDisplayName(java.time.format.TextStyle.SHORT, java.util.Locale.getDefault())) }, modifier = Modifier.padding(2.dp))
            } }
        }
    }
}

@Composable
private fun FastHistory(vm: MainViewModel) {
    val fasts by vm.fasts.collectAsStateWithLifecycle()
    FastHistoryCard(fasts) { vm.deleteFast(it) }
}

@Composable
internal fun BarChart(values: List<Float>, target: Float, modifier: Modifier) {
    val bar = MaterialTheme.colorScheme.primary
    val line = MaterialTheme.colorScheme.secondary
    Canvas(modifier) {
        val max = (values.maxOrNull() ?: 0f).coerceAtLeast(target) * 1.1f
        if (max <= 0f || values.isEmpty()) return@Canvas
        val w = size.width / values.size
        values.forEachIndexed { i, v ->
            val h = size.height * (v / max)
            drawRoundRect(bar, Offset(i * w + w * 0.15f, size.height - h), Size(w * 0.7f, h), CornerRadius(6f))
        }
        val ty = size.height * (1 - target / max)
        drawLine(line, Offset(0f, ty), Offset(size.width, ty), strokeWidth = 4f)
    }
}

@Composable
internal fun LineChart(series: List<Pair<List<Float>, Color>>, modifier: Modifier) {
    Canvas(modifier) {
        val max = series.flatMap { it.first }.maxOrNull()?.coerceAtLeast(1f) ?: return@Canvas
        series.forEach { (vals, color) ->
            if (vals.size < 2) return@forEach
            val dx = size.width / (vals.size - 1)
            for (i in 1 until vals.size) drawLine(color,
                Offset((i - 1) * dx, size.height * (1 - vals[i - 1] / max)), Offset(i * dx, size.height * (1 - vals[i] / max)), strokeWidth = 5f)
        }
    }
}

@Composable
fun ProgressScreen(vm: MainViewModel, openPaywall: () -> Unit, onJourney: () -> Unit = {}, onSettings: () -> Unit = {}) {
    @Suppress("UNUSED_VARIABLE") val fastsForStreak by vm.fasts.collectAsStateWithLifecycle() // recompose streak when fasts change
    val s by vm.settings.collectAsStateWithLifecycle()
    val meals by vm.meals.collectAsStateWithLifecycle()
    val week = remember(meals) { vm.dailyTotals(7) }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(stringResource(R.string.v11_nav_me), style = MaterialTheme.typography.headlineLarge, modifier = Modifier.weight(1f))
            FilledTonalButton(onClick = onSettings, Modifier.heightIn(min = 48.dp)) { Icon(Icons.Filled.Settings, null); Spacer(Modifier.width(8.dp)); Text(stringResource(R.string.nav_settings)) }
        }
        GardenCard(vm, s)
        WeekCard(vm, s)
        WaterCard(vm)
        OutlinedButton(onClick = onJourney, modifier = Modifier.fillMaxWidth().heightIn(min = 48.dp)) { Text(stringResource(R.string.journey_open)) }
        var more by androidx.compose.runtime.saveable.rememberSaveable { mutableStateOf(false) }
        TextButton(onClick = { more = !more }, Modifier.heightIn(min = 48.dp)) { Text(stringResource(if (more) R.string.v11_less_charts else R.string.v11_more_charts)) }
        if (more) {
        SectionCard(stringResource(R.string.s_calories_last_7_days)) {
            BarChart(week.map { it.second }, s.calorieTarget.toFloat(), Modifier.fillMaxWidth().height(160.dp))
            Row { week.forEach { Text(it.first.dayOfWeek.getDisplayName(java.time.format.TextStyle.SHORT, java.util.Locale.getDefault()), Modifier.weight(1f), style = MaterialTheme.typography.labelSmall) } }
            Text(stringResource(R.string.line_target, s.calorieTarget, week.map { it.second }.average().toInt()))
        }
        if (s.showOldStreak && !com.snapfast.app.ui.theme.LocalGentle.current) SectionCard(stringResource(R.string.s_streak)) { Text(stringResource(R.string.streak_days, vm.streak())); Text(stringResource(R.string.streak_best, vm.bestStreak()), style = MaterialTheme.typography.bodySmall) }
        InsightsCard(vm, s.premium, openPaywall)
        if (!com.snapfast.app.ui.theme.LocalGentle.current) WeightCard(vm)
        HealthCard(vm)
        if (s.premium) {
            val p = remember(meals) { vm.dailyTotals(30) { it.proteinG } }
            val c = remember(meals) { vm.dailyTotals(30) { it.carbsG } }
            val f = remember(meals) { vm.dailyTotals(30) { it.fatG } }
            val cal30 = remember(meals) { vm.dailyTotals(30) }
            SectionCard(stringResource(R.string.s_advanced_macros_30_days)) {
                LineChart(listOf(p.map { it.second } to Color(0xFF43A047), c.map { it.second } to Color(0xFFFFA000), f.map { it.second } to Color(0xFFE53935)),
                    Modifier.fillMaxWidth().height(160.dp))
                Text(stringResource(R.string.s_green_protein_amber_carbs_red_fat_g_day), style = MaterialTheme.typography.bodySmall)
            }
            SectionCard(stringResource(R.string.s_advanced_window_adherence_30_days)) {
                val inWin = meals.count { it.withinWindow }; val total = meals.size
                Text(if (total == 0) stringResource(R.string.no_data) else stringResource(R.string.in_window_pct, inWin * 100 / total, total))
                val logged = cal30.filter { it.second > 0 }
                Text(stringResource(R.string.days_logged_30, logged.size, if (logged.isEmpty()) 0 else logged.map { it.second }.average().toInt()))
            }
        } else {
            OutlinedCard(onClick = openPaywall, modifier = Modifier.fillMaxWidth()) {
                Text(stringResource(R.string.s_advanced_analytics_30_day_macros_adheren), Modifier.padding(16.dp))
            }
        }
        }
        AdBanner(s.premium)
    }
}

@Composable
fun SettingsScreen(vm: MainViewModel, openPaywall: () -> Unit, onEditProfile: () -> Unit, onQuiz: () -> Unit = {}) {
    val s by vm.settings.collectAsStateWithLifecycle()
    var confirmDelete by remember { mutableStateOf(false) }
    var showDisclosure by remember { mutableStateOf(false) }
    val ongoingPerm = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        vm.updateSettings { it.copy(ongoingNotification = granted) }
    }
    val notifPerm = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        vm.updateSettings { it.copy(remindersOn = granted) }
    }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(stringResource(R.string.nav_settings), style = MaterialTheme.typography.headlineLarge)
        AccountCard(vm)
        SettingsGroup(stringResource(R.string.v11_g_fasting)) {
            RamadanSettings(vm, s)
            EdSettings(vm, s)
            PersonalizeSettings(vm, s, onQuiz)
            CycleSettingsV8(vm, s)
            ObservanceSettings(vm, s)
            SectionCard(stringResource(R.string.s_timer_notification)) {
                SwitchRow(stringResource(R.string.s_show_ongoing_countdown_notification), s.ongoingNotification) { on ->
                    if (on && Build.VERSION.SDK_INT >= 33) ongoingPerm.launch(Manifest.permission.POST_NOTIFICATIONS)
                    else vm.updateSettings { it.copy(ongoingNotification = on) }
                }
                Text(stringResource(R.string.s_add_the_snapfast_widget_from_your_home_s), style = MaterialTheme.typography.bodySmall)
            }
        }
        SettingsGroup(stringResource(R.string.v11_g_food)) {
            if (s.edSafeguard) SectionCard(stringResource(R.string.s_daily_targets)) { Text(stringResource(R.string.ed_targets_hidden)) }
            else SectionCard(stringResource(R.string.s_daily_targets)) {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    NumField(stringResource(R.string.unit_kcal), s.calorieTarget.toFloat(), Modifier.weight(1f)) { v -> vm.updateSettings { it.copy(calorieTarget = v.toInt()) } }
                    NumField(stringResource(R.string.label_protein), s.proteinTarget.toFloat(), Modifier.weight(1f)) { v -> vm.updateSettings { it.copy(proteinTarget = v.toInt()) } }
                }
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    NumField(stringResource(R.string.label_carbs), s.carbsTarget.toFloat(), Modifier.weight(1f)) { v -> vm.updateSettings { it.copy(carbsTarget = v.toInt()) } }
                    NumField(stringResource(R.string.label_fat), s.fatTarget.toFloat(), Modifier.weight(1f)) { v -> vm.updateSettings { it.copy(fatTarget = v.toInt()) } }
                }
            }
            SectionCard(stringResource(R.string.s_profile)) {
                val pr = s.profile
                Text(stringResource(R.string.profile_line, pr.weightKg.toInt(), pr.heightCm.toInt(), pr.age, stringResource(goalRes(pr.goal)), stringResource(activityRes(pr.activity))))
                OutlinedButton(onClick = onEditProfile) { Text(stringResource(R.string.s_edit_profile_recalculate_targets)) }
            }
            SectionCard(stringResource(R.string.s_ai_analyzer)) {
                listOf("on_device" to stringResource(R.string.an_on_device),
                    "gemini" to stringResource(R.string.an_gemini),
                    "cloud" to if (vm.cloudConfigured) stringResource(R.string.an_cloud) else stringResource(R.string.an_cloud_nc)).forEach { (id, label) ->
                    Row(Modifier.fillMaxWidth().selectable(s.analyzer == id, role = androidx.compose.ui.semantics.Role.RadioButton) { vm.updateSettings { it.copy(analyzer = id) } }
                        .padding(vertical = 4.dp), verticalAlignment = Alignment.CenterVertically) {
                        RadioButton(s.analyzer == id, onClick = null); Spacer(Modifier.width(8.dp)); Text(label)
                    }
                }
                if (s.analyzer == "gemini") {
                    var key by remember { mutableStateOf(s.geminiKey) }
                    OutlinedTextField(key, { key = it.trim(); vm.updateSettings { st -> st.copy(geminiKey = key) } }, label = { Text(stringResource(R.string.gemini_key)) },
                        singleLine = true, visualTransformation = androidx.compose.ui.text.input.PasswordVisualTransformation(), modifier = Modifier.fillMaxWidth())
                    Text(stringResource(if (vm.geminiConfigured) R.string.gemini_ready else R.string.gemini_missing), style = MaterialTheme.typography.bodySmall)
                    Text(stringResource(R.string.gemini_privacy), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                }
            }
        }
        SettingsGroup(stringResource(R.string.v11_g_reminders)) {
            SectionCard(stringResource(R.string.s_reminders)) {
                SwitchRow(stringResource(R.string.s_notify_when_window_opens_closes), s.remindersOn) { on ->
                    if (on && Build.VERSION.SDK_INT >= 33) notifPerm.launch(Manifest.permission.POST_NOTIFICATIONS)
                    else vm.updateSettings { it.copy(remindersOn = on) }
                }
            }
        }
        SettingsGroup(stringResource(R.string.v11_g_look)) {
            PersonaSettings(vm, s)
            SectionCard(stringResource(R.string.th_title)) {
                val look by vm.appearance.state.collectAsStateWithLifecycle()
                val dark = when (s.theme) { "dark" -> true; "light" -> false; else -> androidx.compose.foundation.isSystemInDarkTheme() }
                ThemePicker(look.palette, s.premium, dark, onPick = { vm.appearance.setPalette(it.id) }, onLocked = openPaywall)
                GentleSwitch(look.gentle) { vm.appearance.setGentle(it) }
                if (com.snapfast.app.ui.theme.dynamicSupported) MatchPhoneSwitch(look.matchPhone) { vm.appearance.setMatchPhone(it) }
            }
            SectionCard(stringResource(R.string.s_appearance)) {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    listOf("system" to R.string.theme_system, "light" to R.string.theme_light, "dark" to R.string.theme_dark).forEach { (id, l) ->
                        FilterChip(s.theme == id, { vm.updateSettings { it.copy(theme = id) } }, label = { Text(stringResource(l)) })
                    }
                }
                LanguagePicker()
            }
            ArabicAddressSettings(vm, s)
        }
        SettingsGroup(stringResource(R.string.v11_g_privacy)) {
            SectionCard(stringResource(R.string.s_privacy)) {
                Text(stringResource(R.string.s_meals_and_photos_are_stored_only_on_this))
                FilledTonalButton(onClick = { showDisclosure = true }, Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.pv_title)) }
                OutlinedButton(onClick = { confirmDelete = true }) { Text(stringResource(R.string.s_delete_all_my_data)) }
                if (com.snapfast.app.BuildConfig.DEBUG) TextButton(onClick = { vm.loadDemoData() }) { Text(stringResource(R.string.s_debug_load_demo_data)) }
            }
            BackupSettings(vm)
            SectionCard(stringResource(R.string.s_about)) {
                DoctorNote(R.string.hc_about)
                Text(stringResource(R.string.medical_disclaimer), style = MaterialTheme.typography.bodySmall)
            }
        }
        SettingsGroup(stringResource(R.string.v11_g_plan)) {
            SectionCard(stringResource(R.string.s_premium)) {
                Text(if (s.premium) stringResource(R.string.premium_active) else stringResource(R.string.free_plan, FREE_SCANS_PER_DAY))
                if (!s.premium) Button(onClick = openPaywall) { Text(stringResource(R.string.s_see_premium)) }
                SubscriptionControls(vm, s)
                if (s.mockBilling) {
                    Text(stringResource(R.string.s_debug_mock_billing_is_on), style = MaterialTheme.typography.bodySmall)
                    Row(Modifier.fillMaxWidth().toggleable(value = s.premium, role = androidx.compose.ui.semantics.Role.Switch,
                            onValueChange = { v -> vm.updateSettings { it.copy(premium = v) } }),
                        verticalAlignment = Alignment.CenterVertically) {
                        Text(stringResource(R.string.s_mock_premium), Modifier.weight(1f))
                        Switch(s.premium, onCheckedChange = null)
                    }
                }
            }
        }
    }
    if (showDisclosure) PrivacyDisclosureDialog(vm, s) { showDisclosure = false }
    if (confirmDelete) AlertDialog(onDismissRequest = { confirmDelete = false },
        confirmButton = { TextButton({ vm.deleteAllData(); confirmDelete = false }) { Text(stringResource(R.string.delete)) } },
        dismissButton = { TextButton({ confirmDelete = false }) { Text(stringResource(R.string.s_cancel)) } },
        title = { Text(stringResource(R.string.s_delete_all_data)) }, text = { Text(stringResource(R.string.s_this_removes_every_logged_meal_and_photo)) })
}

@Composable
fun PaywallDialog(vm: MainViewModel, onBuy: (String) -> Unit, onDismiss: () -> Unit) {
    val plans by vm.billing.plans.collectAsStateWithLifecycle()
    val err by vm.billing.error.collectAsStateWithLifecycle()
    var selected by remember { mutableStateOf(com.snapfast.app.billing.BASE_PLAN_YEARLY) }
    val c = MaterialTheme.colorScheme
    androidx.compose.ui.window.Dialog(onDismissRequest = onDismiss,
        properties = androidx.compose.ui.window.DialogProperties(usePlatformDefaultWidth = false, decorFitsSystemWindows = false)) {
        Surface(Modifier.fillMaxSize(), color = c.surface) {
            Column(Modifier.fillMaxSize().systemBarsPadding()) {
                Column(Modifier.weight(1f).verticalScroll(rememberScrollState()).padding(24.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
                    Box(Modifier.fillMaxWidth().height(190.dp).clip(androidx.compose.foundation.shape.RoundedCornerShape(20.dp))
                        .background(androidx.compose.ui.graphics.Brush.linearGradient(listOf(c.primaryContainer, c.tertiaryContainer))), contentAlignment = Alignment.Center) {
                        FastingRing(0.72f, 150.dp, 16.dp) { Icon(Icons.Filled.Spa, null, tint = c.primary, modifier = Modifier.size(48.dp)) }
                    }
                    Text(stringResource(R.string.s_snapfast_premium), style = MaterialTheme.typography.headlineLarge)
                    Text(stringResource(R.string.pw_sub), style = MaterialTheme.typography.bodyLarge, color = c.onSurfaceVariant)
                    listOf(R.string.pw_unlimited, R.string.pw_analytics, R.string.pw_custom, R.string.pw_noads).forEach {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Filled.CheckCircle, null, tint = c.primary); Spacer(Modifier.width(12.dp))
                            Text(stringResource(it), style = MaterialTheme.typography.bodyLarge)
                        }
                    }
                    Surface(shape = androidx.compose.foundation.shape.RoundedCornerShape(20.dp), color = c.secondaryContainer, modifier = Modifier.fillMaxWidth()) {
                        Row(Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Filled.NightsStay, null, tint = c.onSecondaryContainer); Spacer(Modifier.width(10.dp))
                            Text(stringResource(R.string.pw_always_free), style = MaterialTheme.typography.bodyMedium, color = c.onSecondaryContainer)
                        }
                    }
                    if (plans.isEmpty()) Text(err ?: stringResource(R.string.loading_plans), style = MaterialTheme.typography.bodySmall)
                    plans.forEach { p ->
                        val yearly = p.basePlanId == com.snapfast.app.billing.BASE_PLAN_YEARLY
                        val period = stringResource(if (yearly) R.string.per_year else R.string.per_month)
                        val title = stringResource(if (yearly) R.string.plan_yearly else R.string.plan_monthly)
                        val sel = selected == p.basePlanId
                        Surface(shape = androidx.compose.foundation.shape.RoundedCornerShape(20.dp),
                            color = if (sel) c.primaryContainer else c.surfaceContainerHigh,
                            border = if (sel) androidx.compose.foundation.BorderStroke(2.dp, c.primary) else null,
                            modifier = Modifier.fillMaxWidth().selectable(sel, role = androidx.compose.ui.semantics.Role.RadioButton) { selected = p.basePlanId }) {
                            Row(Modifier.padding(16.dp), verticalAlignment = Alignment.CenterVertically) {
                                RadioButton(sel, onClick = null)
                                Column(Modifier.padding(start = 12.dp).weight(1f)) {
                                    if (yearly) Surface(shape = androidx.compose.foundation.shape.CircleShape, color = c.tertiary) {
                                        Text(stringResource(R.string.best_value), Modifier.padding(horizontal = 10.dp, vertical = 2.dp), style = MaterialTheme.typography.labelMedium, color = c.onTertiary)
                                    }
                                    Text(stringResource(R.string.plan_price, title, p.price, period), style = MaterialTheme.typography.titleMedium,
                                        color = if (sel) c.onPrimaryContainer else c.onSurface)
                                    Text(if (p.hasTrial) stringResource(R.string.trial_terms, p.price, period) else stringResource(R.string.renew_terms, p.price, period),
                                        style = MaterialTheme.typography.bodyMedium, color = if (sel) c.onPrimaryContainer else c.onSurfaceVariant)
                                }
                            }
                        }
                    }
                    Text(stringResource(R.string.sub_terms), style = MaterialTheme.typography.bodySmall, color = c.onSurfaceVariant)
                    Text(stringResource(R.string.medical_disclaimer), style = MaterialTheme.typography.bodySmall, color = c.onSurfaceVariant)
                }
                Column(Modifier.fillMaxWidth().padding(horizontal = 24.dp, vertical = 12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    PriceFactsBox(plans.firstOrNull { it.basePlanId == selected })
                    PillButton(stringResource(if (plans.firstOrNull { it.basePlanId == selected }?.hasTrial == true) R.string.start_trial else R.string.subscribe),
                        { onBuy(selected) }, Modifier.fillMaxWidth(), enabled = plans.isNotEmpty())
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        OutlinedButton(onClick = onDismiss, Modifier.weight(1f).heightIn(min = 48.dp), shape = androidx.compose.foundation.shape.CircleShape) { Text(stringResource(R.string.s_not_now)) }
                        TextButton(onClick = { vm.billing.restore() }, Modifier.weight(1f).heightIn(min = 48.dp)) { Text(stringResource(R.string.s_restore_purchases), maxLines = 1) }
                    }
                }
            }
        }
    }
}

internal fun goalRes(g: com.snapfast.app.data.Goal) = when (g) {
    com.snapfast.app.data.Goal.LOSE -> R.string.goal_lose; com.snapfast.app.data.Goal.MAINTAIN -> R.string.goal_maintain; com.snapfast.app.data.Goal.GAIN -> R.string.goal_gain }
internal fun activityRes(a: com.snapfast.app.data.Activity) = when (a) {
    com.snapfast.app.data.Activity.SEDENTARY -> R.string.act_sedentary; com.snapfast.app.data.Activity.LIGHT -> R.string.act_light
    com.snapfast.app.data.Activity.MODERATE -> R.string.act_moderate; com.snapfast.app.data.Activity.ACTIVE -> R.string.act_active
    com.snapfast.app.data.Activity.VERY_ACTIVE -> R.string.act_very_active }

@Composable
internal fun LanguagePicker() {
    val ctx = androidx.compose.ui.platform.LocalContext.current
    var open by remember { mutableStateOf(false) }
    val cur = remember { com.snapfast.app.L10n.current(ctx) }
    fun name(t: String) = if (t.isEmpty()) null else com.snapfast.app.L10n.displayName(t)
    val sys = stringResource(R.string.lang_system)
    Row(Modifier.fillMaxWidth().clickable { open = true }.padding(vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
        Text(stringResource(R.string.s_language), Modifier.weight(1f))
        Text(name(cur) ?: sys, color = MaterialTheme.colorScheme.primary)
    }
    if (open) AlertDialog(onDismissRequest = { open = false },
        title = { Text(stringResource(R.string.s_language)) },
        text = { Column(Modifier.verticalScroll(rememberScrollState())) {
            com.snapfast.app.L10n.supported.forEach { t ->
                Row(Modifier.fillMaxWidth().selectable(t == cur, role = androidx.compose.ui.semantics.Role.RadioButton) {
                        open = false; com.snapfast.app.L10n.set(ctx, t)
                        if (android.os.Build.VERSION.SDK_INT < 33) (ctx as? android.app.Activity)?.recreate()
                    }.padding(vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                    RadioButton(t == cur, onClick = null); Text(name(t) ?: sys, Modifier.padding(start = 8.dp))
                }
            }
        } },
        confirmButton = { TextButton(onClick = { open = false }) { Text(stringResource(R.string.s_cancel)) } })
}


/** Row of equal-weight children, or a Column when [stack] is true. Children receive the modifier to use. */
@Composable
internal fun AdaptiveTwoUp(stack: Boolean, content: @Composable (Modifier) -> Unit) {
    if (stack) Column(verticalArrangement = Arrangement.spacedBy(12.dp)) { content(Modifier) }
    else Row(horizontalArrangement = Arrangement.spacedBy(12.dp), modifier = Modifier.height(IntrinsicSize.Min)) { content(Modifier.weight(1f).fillMaxHeight()) }
}
