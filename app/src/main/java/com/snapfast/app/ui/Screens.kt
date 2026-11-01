package com.snapfast.app.ui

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
import com.snapfast.app.billing.FREE_SCANS_PER_DAY
import com.snapfast.app.data.MealEntity
import com.snapfast.app.domain.FastingEngine
import com.snapfast.app.domain.Protocol
import kotlinx.coroutines.delay
import java.io.File
import java.time.*
import java.time.format.DateTimeFormatter

private val hm = DateTimeFormatter.ofPattern("HH:mm")

@Composable
private fun nowTicker(): LocalDateTime {
    var now by remember { mutableStateOf(LocalDateTime.now()) }
    LaunchedEffect(Unit) { while (true) { delay(1000); now = LocalDateTime.now() } }
    return now
}

private fun fmt(d: Duration): String {
    val s = d.seconds.coerceAtLeast(0)
    return "%02d:%02d:%02d".format(s / 3600, (s % 3600) / 60, s % 60)
}

@Composable
private fun AdBanner(premium: Boolean) {
    if (premium) return
    // Placeholder only — no ad SDK is included.
    Surface(tonalElevation = 2.dp, modifier = Modifier.fillMaxWidth().height(50.dp)) {
        Box(contentAlignment = Alignment.Center) { Text("Ad placeholder (removed with Premium)", style = MaterialTheme.typography.labelMedium) }
    }
}

@Composable
private fun SectionCard(title: String, content: @Composable ColumnScope.() -> Unit) {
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
        Row { Text(label, Modifier.weight(1f)); Text("${value.toInt()} / $target $unit  (${(target - value).toInt().coerceAtLeast(0)} left)") }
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
        item { Text("SnapFast", style = MaterialTheme.typography.headlineMedium, fontWeight = FontWeight.Bold) }
        item {
            SectionCard(if (st.inEatingWindow) "Eating window open" else "Fasting") {
                Text("Protocol: ${Protocol.of(s.protocolId).label}")
                st.nextChange?.let { Text((if (st.inEatingWindow) "Window closes in " else "Window opens in ") + fmt(Duration.between(now, it))) }
                if (st.isLowDay) Text("5:2 low-calorie day — target ${st.calorieTarget} kcal")
                Text("🔥 Streak: ${FastingEngine.streak(s, meals)} day(s)")
            }
        }
        item {
            SectionCard("Remaining today") {
                MacroBar("Calories", today.sumOf { it.calories }.toFloat(), st.calorieTarget, "kcal")
                MacroBar("Protein", today.sumOf { it.proteinG.toDouble() }.toFloat(), s.proteinTarget, "g")
                MacroBar("Carbs", today.sumOf { it.carbsG.toDouble() }.toFloat(), s.carbsTarget, "g")
                MacroBar("Fat", today.sumOf { it.fatG.toDouble() }.toFloat(), s.fatTarget, "g")
            }
        }
        item { Button(onClick = onSnap, Modifier.fillMaxWidth()) { Icon(Icons.Filled.CameraAlt, null); Spacer(Modifier.width(8.dp)); Text("Snap a meal") } }
        item { Text("Today's meals", style = MaterialTheme.typography.titleMedium) }
        if (today.isEmpty()) item { Text("No meals logged yet.") }
        items(today, key = { it.id }) { m -> MealRow(m) { vm.deleteMeal(m) } }
        item { AdBanner(s.premium) }
    }
}

@Composable
private fun MealRow(m: MealEntity, onDelete: () -> Unit) {
    val time = Instant.ofEpochMilli(m.timestamp).atZone(ZoneId.systemDefault()).format(hm)
    ListItem(
        headlineContent = { Text(m.name) },
        supportingContent = { Text("$time · ${m.calories} kcal · P${m.proteinG.toInt()} C${m.carbsG.toInt()} F${m.fatG.toInt()}" + if (!m.withinWindow) " · outside window" else "") },
        trailingContent = { IconButton(onClick = onDelete) { Icon(Icons.Filled.Delete, "Delete") } },
    )
}

@Composable
fun SnapScreen(vm: MainViewModel, openPaywall: () -> Unit) {
    val ctx = LocalContext.current
    val s by vm.settings.collectAsStateWithLifecycle()
    val scan by vm.scan.collectAsStateWithLifecycle()
    val used by vm.scansToday.collectAsStateWithLifecycle()
    var pending by remember { mutableStateOf<File?>(null) }
    var hint by remember { mutableStateOf("") }
    val launcher = rememberLauncherForActivityResult(ActivityResultContracts.TakePicture()) { ok ->
        val f = pending
        if (ok && f != null) vm.onPhotoTaken(FileProvider.getUriForFile(ctx, "${ctx.packageName}.fileprovider", f), f.absolutePath, hint)
        else f?.delete()
    }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text("Snap a meal", style = MaterialTheme.typography.headlineSmall)
        if (!s.premium) Text("Free scans today: $used / $FREE_SCANS_PER_DAY")
        val est = scan.estimate
        if (scan.photo == null) {
            OutlinedTextField(hint, { hint = it }, label = { Text("Optional hint (e.g. \"pasta\")") }, modifier = Modifier.fillMaxWidth())
            Button(onClick = {
                if (!vm.canScan()) { openPaywall(); return@Button }
                val f = vm.newPhotoFile(); pending = f
                launcher.launch(FileProvider.getUriForFile(ctx, "${ctx.packageName}.fileprovider", f))
            }, Modifier.fillMaxWidth()) { Icon(Icons.Filled.CameraAlt, null); Spacer(Modifier.width(8.dp)); Text("Open camera") }
            Text("Photos stay on this device. Analysis runs on-device by default.", style = MaterialTheme.typography.bodySmall)
        } else {
            scan.photoPath?.let { p ->
                val bmp = remember(p) {
                    BitmapFactory.decodeFile(p, BitmapFactory.Options().apply { inSampleSize = 4 })?.asImageBitmap()
                }
                bmp?.let { Image(it, null, Modifier.fillMaxWidth().height(220.dp), contentScale = ContentScale.Crop) }
            }
            if (scan.analyzing || est == null) {
                Row(verticalAlignment = Alignment.CenterVertically) { CircularProgressIndicator(); Spacer(Modifier.width(12.dp)); Text("Estimating…") }
            } else {
                EstimateEditor(est.name, est.calories, est.proteinG, est.carbsG, est.fatG) { n, k, p, c, f ->
                    vm.updateEstimate(est.copy(name = n, calories = k, proteinG = p, carbsG = c, fatG = f))
                }
                Text("Estimate source: ${est.source} · confidence ${(est.confidence * 100).toInt()}%" +
                    if (est.labels.isNotEmpty()) " · labels: ${est.labels.take(4).joinToString()}" else "", style = MaterialTheme.typography.bodySmall)
                AssistChip(onClick = {}, label = { Text(if (scan.fitsWindow) "✅ Inside eating window" else "⚠️ Outside eating window — breaks your fast") })
                AssistChip(onClick = {}, label = { Text(if (scan.fitsCalories) "✅ Fits today's calorie target" else "⚠️ Exceeds today's calorie target") })
                Text("Estimates are approximate. Edit values before saving.", style = MaterialTheme.typography.bodySmall)
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Button(onClick = { vm.saveScan(); hint = "" }) { Text("Save meal") }
                    OutlinedButton(onClick = { vm.discardScan() }) { Text("Discard") }
                }
            }
        }
    }
}

@Composable
private fun EstimateEditor(name: String, kcal: Int, p: Float, c: Float, f: Float, onChange: (String, Int, Float, Float, Float) -> Unit) {
    OutlinedTextField(name, { onChange(it, kcal, p, c, f) }, label = { Text("Meal") }, modifier = Modifier.fillMaxWidth())
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        NumField("kcal", kcal.toFloat(), Modifier.weight(1f)) { onChange(name, it.toInt(), p, c, f) }
        NumField("P g", p, Modifier.weight(1f)) { onChange(name, kcal, it, c, f) }
        NumField("C g", c, Modifier.weight(1f)) { onChange(name, kcal, p, it, f) }
        NumField("F g", f, Modifier.weight(1f)) { onChange(name, kcal, p, c, it) }
    }
}

@Composable
private fun NumField(label: String, v: Float, modifier: Modifier, onValue: (Float) -> Unit) {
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
        Text(if (st.inEatingWindow) "Eating window" else "Fasting", style = MaterialTheme.typography.headlineSmall)
        Box(contentAlignment = Alignment.Center, modifier = Modifier.size(240.dp)) {
            Canvas(Modifier.fillMaxSize()) {
                val sw = 22.dp.toPx()
                drawArc(track, 0f, 360f, false, style = Stroke(sw))
                drawArc(ring, -90f, 360f * st.progress.coerceIn(0f, 1f), false, style = Stroke(sw, cap = StrokeCap.Round))
            }
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                st.nextChange?.let { Text(fmt(Duration.between(now, it)), style = MaterialTheme.typography.headlineMedium) }
                Text(if (st.inEatingWindow) "until fast" else "until eating", style = MaterialTheme.typography.bodySmall)
            }
        }
        if (st.windowStart != null && st.windowEnd != null) Text("Window: ${st.windowStart.format(hm)} – ${st.windowEnd.format(hm)}")
        Text("Protocol", style = MaterialTheme.typography.titleMedium, modifier = Modifier.fillMaxWidth())
        Protocol.entries.forEach { p ->
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                RadioButton(selected = s.protocolId == p.id, onClick = {
                    if (p.premium && !s.premium) openPaywall() else vm.updateSettings { it.copy(protocolId = p.id) }
                })
                Text(p.label + if (p.premium && !s.premium) "  🔒 Premium" else "")
            }
        }
        if (Protocol.of(s.protocolId) == Protocol.CUSTOM) {
            Text("Custom fast: ${s.customFastHours} h")
            Slider(s.customFastHours.toFloat(), { v -> vm.updateSettings { it.copy(customFastHours = v.toInt()) } }, valueRange = 12f..23f, steps = 10)
        }
        if (Protocol.of(s.protocolId) != Protocol.P5_2) {
            Text("Eating window opens at %02d:%02d".format(s.eatingStartMinute / 60, s.eatingStartMinute % 60))
            Slider(s.eatingStartMinute / 30f, { v -> vm.updateSettings { it.copy(eatingStartMinute = v.toInt() * 30) } }, valueRange = 0f..47f, steps = 46)
        } else {
            Text("Low-calorie days (${s.lowDayCalories} kcal)")
            Row { DayOfWeek.entries.forEach { d ->
                FilterChip(selected = d.value in s.lowDays, onClick = {
                    vm.updateSettings { st2 -> st2.copy(lowDays = if (d.value in st2.lowDays) st2.lowDays - d.value else st2.lowDays + d.value) }
                }, label = { Text(d.name.take(2)) }, modifier = Modifier.padding(2.dp))
            } }
        }
    }
}

@Composable
private fun BarChart(values: List<Float>, target: Float, modifier: Modifier) {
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
private fun LineChart(series: List<Pair<List<Float>, Color>>, modifier: Modifier) {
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
        Text("Progress", style = MaterialTheme.typography.headlineSmall)
        SectionCard("Calories — last 7 days") {
            BarChart(week.map { it.second }, s.calorieTarget.toFloat(), Modifier.fillMaxWidth().height(160.dp))
            Row { week.forEach { Text(it.first.dayOfWeek.name.take(2), Modifier.weight(1f), style = MaterialTheme.typography.labelSmall) } }
            Text("Line = daily target (${s.calorieTarget} kcal). Avg: ${week.map { it.second }.average().toInt()} kcal")
        }
        SectionCard("Streak") { Text("${FastingEngine.streak(s, meals)} day(s) within window and target") }
        if (s.premium) {
            val p = remember(meals) { vm.dailyTotals(30) { it.proteinG } }
            val c = remember(meals) { vm.dailyTotals(30) { it.carbsG } }
            val f = remember(meals) { vm.dailyTotals(30) { it.fatG } }
            val cal30 = remember(meals) { vm.dailyTotals(30) }
            SectionCard("Advanced: macros — 30 days") {
                LineChart(listOf(p.map { it.second } to Color(0xFF43A047), c.map { it.second } to Color(0xFFFFA000), f.map { it.second } to Color(0xFFE53935)),
                    Modifier.fillMaxWidth().height(160.dp))
                Text("Green = protein, amber = carbs, red = fat (g/day)", style = MaterialTheme.typography.bodySmall)
            }
            SectionCard("Advanced: window adherence — 30 days") {
                val inWin = meals.count { it.withinWindow }; val total = meals.size
                Text(if (total == 0) "No data yet" else "${inWin * 100 / total}% of $total meals logged inside the eating window")
                val logged = cal30.filter { it.second > 0 }
                Text("Days logged: ${logged.size}/30 · Avg on logged days: ${if (logged.isEmpty()) 0 else logged.map { it.second }.average().toInt()} kcal")
            }
        } else {
            OutlinedCard(onClick = openPaywall, modifier = Modifier.fillMaxWidth()) {
                Text("🔒 Advanced analytics (30-day macros, adherence) — Premium", Modifier.padding(16.dp))
            }
        }
        AdBanner(s.premium)
    }
}

@Composable
fun SettingsScreen(vm: MainViewModel, openPaywall: () -> Unit) {
    val s by vm.settings.collectAsStateWithLifecycle()
    var confirmDelete by remember { mutableStateOf(false) }
    val notifPerm = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        vm.updateSettings { it.copy(remindersOn = granted) }
    }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text("Settings", style = MaterialTheme.typography.headlineSmall)
        SectionCard("Daily targets") {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                NumField("kcal", s.calorieTarget.toFloat(), Modifier.weight(1f)) { v -> vm.updateSettings { it.copy(calorieTarget = v.toInt()) } }
                NumField("Protein", s.proteinTarget.toFloat(), Modifier.weight(1f)) { v -> vm.updateSettings { it.copy(proteinTarget = v.toInt()) } }
            }
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                NumField("Carbs", s.carbsTarget.toFloat(), Modifier.weight(1f)) { v -> vm.updateSettings { it.copy(carbsTarget = v.toInt()) } }
                NumField("Fat", s.fatTarget.toFloat(), Modifier.weight(1f)) { v -> vm.updateSettings { it.copy(fatTarget = v.toInt()) } }
            }
        }
        SectionCard("Reminders") {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text("Notify when window opens/closes", Modifier.weight(1f))
                Switch(s.remindersOn, { on ->
                    if (on && Build.VERSION.SDK_INT >= 33) notifPerm.launch(Manifest.permission.POST_NOTIFICATIONS)
                    else vm.updateSettings { it.copy(remindersOn = on) }
                })
            }
        }
        SectionCard("AI analyzer") {
            listOf("on_device" to "On-device (ML Kit labels + food database)", "cloud_stub" to "Cloud API (stub — not connected)").forEach { (id, label) ->
                Row(verticalAlignment = Alignment.CenterVertically) {
                    RadioButton(s.analyzer == id, { vm.updateSettings { it.copy(analyzer = id) } }); Text(label)
                }
            }
        }
        SectionCard("Premium") {
            Text(if (s.premium) "Premium active ✨" else "Free plan: $FREE_SCANS_PER_DAY scans/day, basic timer")
            if (!s.premium) Button(onClick = openPaywall) { Text("See Premium") }
            if (s.mockBilling) {
                Text("Debug: mock billing is ON", style = MaterialTheme.typography.bodySmall)
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text("Mock premium", Modifier.weight(1f))
                    Switch(s.premium, { v -> vm.updateSettings { it.copy(premium = v) } })
                }
            }
        }
        SectionCard("Privacy") {
            Text("Meals and photos are stored only on this device. No account, no analytics, no ads SDK.")
            OutlinedButton(onClick = { confirmDelete = true }) { Text("Delete all my data") }
        }
    }
    if (confirmDelete) AlertDialog(onDismissRequest = { confirmDelete = false },
        confirmButton = { TextButton({ vm.deleteAllData(); confirmDelete = false }) { Text("Delete") } },
        dismissButton = { TextButton({ confirmDelete = false }) { Text("Cancel") } },
        title = { Text("Delete all data?") }, text = { Text("This removes every logged meal and photo.") })
}

@Composable
fun PaywallDialog(vm: MainViewModel, onBuy: () -> Unit, onDismiss: () -> Unit) {
    AlertDialog(onDismissRequest = onDismiss,
        icon = { Icon(Icons.Filled.Star, null) },
        title = { Text("SnapFast Premium") },
        text = { Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
            listOf("Unlimited meal scans", "Advanced analytics", "Custom fasting plans", "No ads").forEach { Text("• $it") }
            Text("Price is shown by Google Play at checkout.", style = MaterialTheme.typography.bodySmall)
        } },
        confirmButton = { Button(onClick = onBuy) { Text("Subscribe") } },
        dismissButton = { TextButton(onClick = onDismiss) { Text("Not now") } })
}
