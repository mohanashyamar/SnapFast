package com.snapfast.app.ui

import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.snapfast.app.R
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter

@Composable
fun WaterCard(vm: MainViewModel) {
    val s by vm.settings.collectAsStateWithLifecycle()
    val water by vm.water.collectAsStateWithLifecycle()
    val today = vm.waterToday(water)
    SectionCard(stringResource(R.string.water)) {
        Text(stringResource(R.string.water_today, today, s.waterTargetMl))
        LinearProgressIndicator(progress = { (today / s.waterTargetMl.toFloat()).coerceIn(0f, 1f) }, Modifier.fillMaxWidth().height(8.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            listOf(250, 500).forEach { ml ->
                FilledTonalButton(onClick = { vm.addWater(ml) }) { Icon(Icons.Filled.WaterDrop, null); Text(stringResource(R.string.water_btn, ml)) }
            }
            val last = water.firstOrNull()
            if (last != null && today > 0) TextButton(onClick = { vm.deleteWater(last) }) { Text(stringResource(R.string.undo)) }
        }
    }
}

@Composable
fun WeightCard(vm: MainViewModel) {
    val weights by vm.weights.collectAsStateWithLifecycle()
    var input by remember { mutableStateOf("") }
    val df = DateTimeFormatter.ofPattern("d MMM")
    SectionCard(stringResource(R.string.weight)) {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            OutlinedTextField(input, { input = it }, label = { Text(stringResource(R.string.weight_kg)) }, singleLine = true,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal), modifier = Modifier.weight(1f))
            Button(onClick = { input.replace(',', '.').toFloatOrNull()?.takeIf { it in 30f..300f }?.let { vm.addWeight(it); input = "" } }) {
                Text(stringResource(R.string.log))
            }
        }
        val series = weights.sortedBy { it.timestamp }.takeLast(60)
        if (series.size >= 2) {
            val min = series.minOf { it.kg }; val max = series.maxOf { it.kg }
            val first = series.first(); val last = series.last()
            val desc = stringResource(R.string.weight_chart_desc, first.kg, last.kg, series.size)
            // Plot relative to the min so small changes are visible.
            Text(stringResource(R.string.v13_axis_kg), style = MaterialTheme.typography.labelMedium)
            LineChart(listOf(series.map { it.kg - min + 0.5f } to MaterialTheme.colorScheme.primary),
                Modifier.fillMaxWidth().height(140.dp).semantics { contentDescription = desc })
            Text(stringResource(R.string.weight_range, min, max,
                Instant.ofEpochMilli(first.timestamp).atZone(ZoneId.systemDefault()).format(df),
                Instant.ofEpochMilli(last.timestamp).atZone(ZoneId.systemDefault()).format(df)), style = MaterialTheme.typography.bodySmall)
            val d = last.kg - first.kg
            Text(stringResource(R.string.weight_change, (if (d >= 0) "+" else "") + "%.1f".format(d)))
        } else Text(stringResource(R.string.weight_need_two))
        weights.take(3).forEach { w ->
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(stringResource(R.string.weight_row, Instant.ofEpochMilli(w.timestamp).atZone(ZoneId.systemDefault()).format(df), w.kg) +
                    if (w.source == "health_connect") " · Health Connect" else "", Modifier.weight(1f))
                IconButton(onClick = { vm.deleteWeight(w) }) { Icon(Icons.Filled.Delete, stringResource(R.string.delete)) }
            }
        }
    }
}

@Composable
fun HealthCard(vm: MainViewModel) {
    val s by vm.settings.collectAsStateWithLifecycle()
    val steps by vm.steps.collectAsStateWithLifecycle()
    val available = remember { vm.health.available }
    val launcher = rememberLauncherForActivityResult(vm.health.permissionContract()) { granted ->
        val ok = granted.containsAll(vm.health.permissions)
        vm.updateSettings { it.copy(healthSync = ok) }
        if (ok) vm.syncHealth()
    }
    SectionCard("Health Connect") {
        if (!available) { Text(stringResource(R.string.hc_unavailable)); return@SectionCard }
        Text(stringResource(R.string.hc_desc), style = MaterialTheme.typography.bodySmall)
        SwitchRow(stringResource(R.string.hc_sync), s.healthSync) { on -> if (on) launcher.launch(vm.health.permissions) else vm.updateSettings { it.copy(healthSync = false) } }
        if (s.healthSync) {
            steps?.let { Text(stringResource(R.string.steps_today, it)) }
            OutlinedButton(onClick = { vm.syncHealth() }) { Icon(Icons.Filled.Sync, null); Text(stringResource(R.string.sync_now)) }
        }
    }
}

@Composable
fun InsightsCard(vm: MainViewModel, premium: Boolean, openPaywall: () -> Unit) {
    if (!premium) {
        OutlinedCard(onClick = openPaywall, modifier = Modifier.fillMaxWidth()) {
            Row(Modifier.padding(16.dp), verticalAlignment = androidx.compose.ui.Alignment.CenterVertically) { Icon(androidx.compose.material.icons.Icons.Filled.Lock, null); Spacer(Modifier.width(8.dp)); Text(stringResource(R.string.weekly_insights_locked)) }
        }
        return
    }
    val meals by vm.meals.collectAsStateWithLifecycle()
    val fasts by vm.fasts.collectAsStateWithLifecycle()
    val water by vm.water.collectAsStateWithLifecycle()
    val weights by vm.weights.collectAsStateWithLifecycle()
    val ins = remember(meals, fasts, water, weights) { vm.insights() }
    val a = ins.thisWeek; val b = ins.lastWeek
    SectionCard(stringResource(R.string.weekly_insights)) {
        InsightRow("", stringResource(R.string.this_week), stringResource(R.string.last_week))
        InsightRow(stringResource(R.string.days_logged), "${a.daysLogged}/7", "${b.daysLogged}/7")
        if (!com.snapfast.app.ui.theme.LocalGentle.current) InsightRow(stringResource(R.string.avg_kcal), "${a.avgKcal}", "${b.avgKcal}")
        InsightRow(stringResource(R.string.avg_protein), "${a.avgProtein} g", "${b.avgProtein} g")
        InsightRow(stringResource(R.string.in_window), "${a.inWindowPct}%", "${b.inWindowPct}%")
        InsightRow(stringResource(R.string.fasts_done), "${a.fastsCompleted}", "${b.fastsCompleted}")
        InsightRow(stringResource(R.string.avg_water), "${a.avgWaterMl} ml", "${b.avgWaterMl} ml")
        ins.weightChangeKg?.let { Text(stringResource(R.string.weight_change, (if (it >= 0) "+" else "") + "%.1f".format(it))) }
        HorizontalDivider()
        ins.tips.forEach { Text("• $it") }
    }
}

@Composable
private fun InsightRow(label: String, now: String, prev: String) = Row(Modifier.semantics(mergeDescendants = true) {}) {
    Text(label, Modifier.weight(1.4f)); Text(now, Modifier.weight(1f)); Text(prev, Modifier.weight(1f), color = Color.Gray)
}
