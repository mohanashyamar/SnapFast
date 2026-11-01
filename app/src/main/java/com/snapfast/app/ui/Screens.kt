package com.snapfast.app.ui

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
    ElevatedCard(Modifier.fillMaxWidth()) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text(title, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
            content()
        }
    }
}

@Composable
private fun MacroBar(label: String, value: Float, target: Int, unit: String) {
    Column {
        Row { Text(label, Modifier.weight(1f)); Text(stringResource(R.string.macro_row, value.toInt(), target, unit, (target - value).toInt().coerceAtLeast(0))) }
        LinearProgressIndicator(progress = { (value / target.coerceAtLeast(1)).coerceIn(0f, 1f) }, Modifier.fillMaxWidth().height(8.dp))
    }
}

@Composable
fun TodayScreen(vm: MainViewModel, onSnap: () -> Unit, openPaywall: () -> Unit) {
    val s by vm.settings.collectAsStateWithLifecycle()
    val meals by vm.meals.collectAsStateWithLifecycle()
    val now = nowTicker()
    val st = FastingEngine.status(s, now)
    val today = vm.todayMeals(meals)
    LazyColumn(Modifier.fillMaxSize().padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        item { Text(stringResource(R.string.app_name), style = MaterialTheme.typography.headlineMedium, fontWeight = FontWeight.Bold) }
        item {
            SectionCard(stringResource(if (st.inEatingWindow) R.string.eating_window_open else R.string.fasting)) {
                Text(stringResource(R.string.protocol_x, Protocol.of(s.protocolId).label))
                st.nextChange?.let { Text(stringResource(if (st.inEatingWindow) R.string.window_closes_in else R.string.window_opens_in, fmt(Duration.between(now, it)))) }
                if (st.isLowDay) Text(stringResource(R.string.low_day, st.calorieTarget))
                Text(stringResource(R.string.streak_days, FastingEngine.streak(s, meals)))
            }
        }
        item {
            SectionCard(stringResource(R.string.s_remaining_today)) {
                MacroBar(stringResource(R.string.label_calories), today.sumOf { it.calories }.toFloat(), st.calorieTarget, stringResource(R.string.unit_kcal))
                MacroBar(stringResource(R.string.label_protein), today.sumOf { it.proteinG.toDouble() }.toFloat(), s.proteinTarget, stringResource(R.string.unit_g))
                MacroBar(stringResource(R.string.label_carbs), today.sumOf { it.carbsG.toDouble() }.toFloat(), s.carbsTarget, stringResource(R.string.unit_g))
                MacroBar(stringResource(R.string.label_fat), today.sumOf { it.fatG.toDouble() }.toFloat(), s.fatTarget, stringResource(R.string.unit_g))
            }
        }
        item { Button(onClick = onSnap, Modifier.fillMaxWidth()) { Icon(Icons.Filled.CameraAlt, null); Spacer(Modifier.width(8.dp)); Text(stringResource(R.string.s_snap_a_meal)) } }
        item { Text(stringResource(R.string.s_today_s_meals), style = MaterialTheme.typography.titleMedium) }
        if (today.isEmpty()) item { Text(stringResource(R.string.no_recent)) }
        items(today, key = { it.id }) { m -> MealRow(m, onRelog = { vm.relog(m) }, onDelete = { vm.deleteMeal(m) }) }
        item { AdBanner(s.premium) }
    }
}

@Composable
internal fun MealRow(m: MealEntity, onRelog: (() -> Unit)? = null, onDelete: (() -> Unit)? = null) {
    val time = Instant.ofEpochMilli(m.timestamp).atZone(ZoneId.systemDefault()).format(hm)
    ListItem(
        headlineContent = { Text(m.name) },
        supportingContent = { Text(stringResource(R.string.meal_line, time, m.calories, m.proteinG.toInt(), m.carbsG.toInt(), m.fatG.toInt()) + if (!m.withinWindow) " · " + stringResource(R.string.outside_window_short) else "") },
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
        Slider(est.portion, { vm.setPortion((it * 4).roundToInt() / 4f) }, valueRange = 0.25f..3f, steps = 10,
            modifier = Modifier.semantics { contentDescription = pd })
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
        NumField("P g", p, Modifier.weight(1f)) { onChange(name, kcal, it, c, f) }
        NumField("C g", c, Modifier.weight(1f)) { onChange(name, kcal, p, it, f) }
        NumField("F g", f, Modifier.weight(1f)) { onChange(name, kcal, p, c, it) }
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
        Text(stringResource(if (st.inEatingWindow) R.string.eating_window else R.string.fasting), style = MaterialTheme.typography.headlineSmall)
        Box(contentAlignment = Alignment.Center, modifier = Modifier.size(240.dp)) {
            Canvas(Modifier.fillMaxSize()) {
                val sw = 22.dp.toPx()
                drawArc(track, 0f, 360f, false, style = Stroke(sw))
                drawArc(ring, -90f, 360f * st.progress.coerceIn(0f, 1f), false, style = Stroke(sw, cap = StrokeCap.Round))
            }
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                st.nextChange?.let { Text(fmt(Duration.between(now, it)), style = MaterialTheme.typography.headlineMedium) }
                Text(stringResource(if (st.inEatingWindow) R.string.until_fast else R.string.until_eating), style = MaterialTheme.typography.bodySmall)
            }
        }
        if (st.manualFast && st.fastStartedAt != null) {
            Text(stringResource(R.string.manual_elapsed, fmt(Duration.between(st.fastStartedAt, now)), FastingEngine.manualTargetHours(s)))
            Button(onClick = { vm.endFast() }, colors = ButtonDefaults.buttonColors(containerColor = MaterialTheme.colorScheme.error)) {
                Icon(Icons.Filled.Stop, null); Spacer(Modifier.width(8.dp)); Text(stringResource(R.string.s_end_fast))
            }
        } else {
            if (st.windowStart != null && st.windowEnd != null) Text(stringResource(R.string.scheduled_window, st.windowStart.format(hm), st.windowEnd.format(hm)))
            Button(onClick = { vm.startFast() }) { Icon(Icons.Filled.PlayArrow, null); Spacer(Modifier.width(8.dp)); Text(stringResource(R.string.s_start_fast_now)) }
        }
        FastHistory(vm)
        Text(stringResource(R.string.s_protocol), style = MaterialTheme.typography.titleMedium, modifier = Modifier.fillMaxWidth())
        Protocol.entries.forEach { p ->
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                RadioButton(selected = s.protocolId == p.id, onClick = {
                    if (p.premium && !s.premium) openPaywall() else vm.updateSettings { it.copy(protocolId = p.id) }
                })
                Text(p.label + if (p.premium && !s.premium) "  🔒 " + stringResource(R.string.s_premium) else "")
            }
        }
        if (Protocol.of(s.protocolId) == Protocol.CUSTOM) {
            Text(stringResource(R.string.custom_fast, s.customFastHours))
            Slider(s.customFastHours.toFloat(), { v -> vm.updateSettings { it.copy(customFastHours = v.toInt()) } }, valueRange = 12f..23f, steps = 10)
        }
        if (Protocol.of(s.protocolId) != Protocol.P5_2) {
            Text(stringResource(R.string.s_eating_window_opens_at_02d_02d).format(s.eatingStartMinute / 60, s.eatingStartMinute % 60))
            Slider(s.eatingStartMinute / 30f, { v -> vm.updateSettings { it.copy(eatingStartMinute = v.toInt() * 30) } }, valueRange = 0f..47f, steps = 46)
        } else {
            Text(stringResource(R.string.low_days, s.lowDayCalories))
            Row { DayOfWeek.entries.forEach { d ->
                FilterChip(selected = d.value in s.lowDays, onClick = {
                    vm.updateSettings { st2 -> st2.copy(lowDays = if (d.value in st2.lowDays) st2.lowDays - d.value else st2.lowDays + d.value) }
                }, label = { Text(d.name.take(2)) }, modifier = Modifier.padding(2.dp))
            } }
        }
    }
}

@Composable
private fun FastHistory(vm: MainViewModel) {
    val fasts by vm.fasts.collectAsStateWithLifecycle()
    val dt = DateTimeFormatter.ofPattern("EEE d MMM HH:mm")
    SectionCard(stringResource(R.string.s_fast_history)) {
        if (fasts.isEmpty()) Text(stringResource(R.string.no_fasts))
        val done = fasts.count { it.completed }
        if (fasts.isNotEmpty()) Text(stringResource(R.string.fast_summary, done, fasts.size, "%.1f".format(fasts.maxOf { it.hours })))
        fasts.take(10).forEach { f ->
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text((if (f.completed) "✅ " else "⏹ ") +
                    Instant.ofEpochMilli(f.startMs).atZone(ZoneId.systemDefault()).format(dt) +
                    " · " + stringResource(R.string.fast_hours, "%.1f".format(f.hours), f.targetHours), Modifier.weight(1f))
                IconButton(onClick = { vm.deleteFast(f) }) { Icon(Icons.Filled.Delete, stringResource(R.string.cd_delete_fast)) }
            }
        }
    }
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
fun ProgressScreen(vm: MainViewModel, openPaywall: () -> Unit) {
    val s by vm.settings.collectAsStateWithLifecycle()
    val meals by vm.meals.collectAsStateWithLifecycle()
    val week = remember(meals) { vm.dailyTotals(7) }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(stringResource(R.string.nav_progress), style = MaterialTheme.typography.headlineSmall)
        SectionCard(stringResource(R.string.s_calories_last_7_days)) {
            BarChart(week.map { it.second }, s.calorieTarget.toFloat(), Modifier.fillMaxWidth().height(160.dp))
            Row { week.forEach { Text(it.first.dayOfWeek.getDisplayName(java.time.format.TextStyle.SHORT, java.util.Locale.getDefault()), Modifier.weight(1f), style = MaterialTheme.typography.labelSmall) } }
            Text(stringResource(R.string.line_target, s.calorieTarget, week.map { it.second }.average().toInt()))
        }
        SectionCard(stringResource(R.string.s_streak)) { Text("${FastingEngine.streak(s, meals)} day(s) within window and target") }
        InsightsCard(vm, s.premium, openPaywall)
        WaterCard(vm)
        WeightCard(vm)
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
        AdBanner(s.premium)
    }
}

@Composable
fun SettingsScreen(vm: MainViewModel, openPaywall: () -> Unit, onEditProfile: () -> Unit) {
    val s by vm.settings.collectAsStateWithLifecycle()
    var confirmDelete by remember { mutableStateOf(false) }
    val ongoingPerm = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        vm.updateSettings { it.copy(ongoingNotification = granted) }
    }
    val notifPerm = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        vm.updateSettings { it.copy(remindersOn = granted) }
    }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(stringResource(R.string.nav_settings), style = MaterialTheme.typography.headlineSmall)
        SectionCard(stringResource(R.string.s_daily_targets)) {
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
        SectionCard(stringResource(R.string.s_reminders)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(stringResource(R.string.s_notify_when_window_opens_closes), Modifier.weight(1f))
                Switch(s.remindersOn, { on ->
                    if (on && Build.VERSION.SDK_INT >= 33) notifPerm.launch(Manifest.permission.POST_NOTIFICATIONS)
                    else vm.updateSettings { it.copy(remindersOn = on) }
                })
            }
        }
        SectionCard(stringResource(R.string.s_appearance)) {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                listOf("system" to R.string.theme_system, "light" to R.string.theme_light, "dark" to R.string.theme_dark).forEach { (id, l) ->
                    FilterChip(s.theme == id, { vm.updateSettings { it.copy(theme = id) } }, label = { Text(stringResource(l)) })
                }
            }
            LanguagePicker()
        }
        SectionCard(stringResource(R.string.s_timer_notification)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(stringResource(R.string.s_show_ongoing_countdown_notification), Modifier.weight(1f))
                Switch(s.ongoingNotification, { on ->
                    if (on && Build.VERSION.SDK_INT >= 33) ongoingPerm.launch(Manifest.permission.POST_NOTIFICATIONS)
                    else vm.updateSettings { it.copy(ongoingNotification = on) }
                })
            }
            Text(stringResource(R.string.s_add_the_snapfast_widget_from_your_home_s), style = MaterialTheme.typography.bodySmall)
        }
        SectionCard(stringResource(R.string.s_ai_analyzer)) {
            listOf("on_device" to stringResource(R.string.an_on_device),
                "cloud" to if (vm.cloudConfigured) stringResource(R.string.an_cloud) else stringResource(R.string.an_cloud_nc)).forEach { (id, label) ->
                Row(verticalAlignment = Alignment.CenterVertically) {
                    RadioButton(s.analyzer == id, { vm.updateSettings { it.copy(analyzer = id) } }); Text(label)
                }
            }
        }
        SectionCard(stringResource(R.string.s_premium)) {
            Text(if (s.premium) stringResource(R.string.premium_active) else stringResource(R.string.free_plan, FREE_SCANS_PER_DAY))
            if (!s.premium) Button(onClick = openPaywall) { Text(stringResource(R.string.s_see_premium)) }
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
        SectionCard(stringResource(R.string.s_about)) {
            Text(stringResource(R.string.medical_disclaimer), style = MaterialTheme.typography.bodySmall)
        }
        SectionCard(stringResource(R.string.s_privacy)) {
            Text(stringResource(R.string.s_meals_and_photos_are_stored_only_on_this))
            OutlinedButton(onClick = { confirmDelete = true }) { Text(stringResource(R.string.s_delete_all_my_data)) }
            if (com.snapfast.app.BuildConfig.DEBUG) TextButton(onClick = { vm.loadDemoData() }) { Text(stringResource(R.string.s_debug_load_demo_data)) }
        }
    }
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
    AlertDialog(onDismissRequest = onDismiss,
        icon = { Icon(Icons.Filled.Star, null) },
        title = { Text(stringResource(R.string.s_snapfast_premium)) },
        text = { Column(Modifier.verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            listOf(R.string.pw_unlimited, R.string.pw_analytics, R.string.pw_custom, R.string.pw_noads).forEach { Text("• " + stringResource(it)) }
            if (plans.isEmpty()) Text(err ?: stringResource(R.string.loading_plans), style = MaterialTheme.typography.bodySmall)
            plans.forEach { p ->
                val period = stringResource(if (p.basePlanId == com.snapfast.app.billing.BASE_PLAN_YEARLY) R.string.per_year else R.string.per_month)
                val title = stringResource(if (p.basePlanId == com.snapfast.app.billing.BASE_PLAN_YEARLY) R.string.plan_yearly else R.string.plan_monthly)
                Row(Modifier.fillMaxWidth().selectable(selected == p.basePlanId, role = androidx.compose.ui.semantics.Role.RadioButton) { selected = p.basePlanId },
                    verticalAlignment = Alignment.CenterVertically) {
                    RadioButton(selected == p.basePlanId, onClick = null)
                    Column(Modifier.padding(start = 8.dp)) {
                        Text(stringResource(R.string.plan_price, title, p.price, period), fontWeight = FontWeight.SemiBold)
                        Text(if (p.hasTrial) stringResource(R.string.trial_terms, p.price, period) else stringResource(R.string.renew_terms, p.price, period),
                            style = MaterialTheme.typography.bodySmall)
                    }
                }
            }
            Text(stringResource(R.string.sub_terms), style = MaterialTheme.typography.bodySmall)
            Text(stringResource(R.string.medical_disclaimer), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
            TextButton(onClick = { vm.billing.restore() }) { Text(stringResource(R.string.s_restore_purchases)) }
        } },
        confirmButton = { Button(onClick = { onBuy(selected) }, enabled = plans.isNotEmpty()) {
            Text(stringResource(if (plans.firstOrNull { it.basePlanId == selected }?.hasTrial == true) R.string.start_trial else R.string.subscribe)) } },
        dismissButton = { TextButton(onClick = onDismiss) { Text(stringResource(R.string.s_not_now)) } })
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
