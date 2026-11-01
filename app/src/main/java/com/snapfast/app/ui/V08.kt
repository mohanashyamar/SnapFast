@file:OptIn(androidx.compose.material3.ExperimentalMaterial3Api::class, androidx.compose.foundation.layout.ExperimentalLayoutApi::class)
package com.snapfast.app.ui

import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.snapfast.app.R
import com.snapfast.app.data.Settings
import com.snapfast.app.domain.*
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneOffset
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle

private fun obsName(o: Observance) = when (o) {
    Observance.NAVRATRI -> R.string.obs_navratri; Observance.EKADASHI -> R.string.obs_ekadashi
    Observance.LENT -> R.string.obs_lent; Observance.ORTHODOX_LENT -> R.string.obs_orthodox_lent
}
private fun obsNote(o: Observance) = when (o) {
    Observance.NAVRATRI -> R.string.obs_navratri_note to R.string.obs_navratri_food
    Observance.EKADASHI -> R.string.obs_ekadashi_note to R.string.obs_ekadashi_food
    Observance.LENT -> R.string.obs_lent_note to R.string.obs_lent_food
    Observance.ORTHODOX_LENT -> R.string.obs_orthodox_note to R.string.obs_orthodox_food
}
private val shortDate: DateTimeFormatter get() = DateTimeFormatter.ofLocalizedDate(FormatStyle.MEDIUM)

/** Settings: opt-in cultural fasting observances (Ramadan keeps its own section). */
@Composable
internal fun ObservanceSettings(vm: MainViewModel, s: Settings) {
    SectionCard(stringResource(R.string.obs_title)) {
        Text(stringResource(R.string.obs_sub), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Observance.entries.forEach { o ->
                val on = o.id in s.observances
                FilterChip(on, { vm.updateSettings { it.copy(observances = if (on) it.observances - o.id else it.observances + o.id) } },
                    label = { Text(stringResource(obsName(o))) },
                    leadingIcon = if (on) { { Icon(Icons.Outlined.Check, null, Modifier.size(18.dp)) } } else null,
                    modifier = Modifier.heightIn(min = 48.dp))
            }
        }
        if (s.observances.isNotEmpty()) {
            val next = remember(s.observances) { Observances.upcoming(s.observances, LocalDate.now(), 60).firstOrNull() }
            next?.let { n ->
                val today = LocalDate.now()
                Text(if (!n.start.isAfter(today)) stringResource(R.string.obs_today, stringResource(obsName(n.obs)))
                     else stringResource(R.string.obs_next, stringResource(obsName(n.obs)), n.start.format(shortDate)),
                    style = MaterialTheme.typography.titleSmall)
                if (n.approximate) Text(stringResource(R.string.obs_approx), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
        }
        Text(stringResource(R.string.obs_disclaimer), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
}

/** Today: gentle card while an observance is on (or starts tomorrow). */
@Composable
internal fun ObservanceTile(s: Settings) {
    if (s.observances.isEmpty()) return
    val today = LocalDate.now()
    val o = remember(s.observances, today) { Observances.upcoming(s.observances, today, 1).firstOrNull() } ?: return
    val c = MaterialTheme.colorScheme
    val (note, food) = obsNote(o.obs)
    BentoTile(Modifier.fillMaxWidth(), container = c.secondaryContainer) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.Outlined.Celebration, null, tint = c.onSecondaryContainer); Spacer(Modifier.width(8.dp))
            Text(if (!o.start.isAfter(today)) stringResource(R.string.obs_today, stringResource(obsName(o.obs)))
                 else stringResource(R.string.obs_next, stringResource(obsName(o.obs)), o.start.format(shortDate)),
                style = MaterialTheme.typography.titleSmall, color = c.onSecondaryContainer, modifier = Modifier.semantics { heading() })
        }
        if (o.strictDay && !o.start.isAfter(today)) AssistChip({}, { Text(stringResource(R.string.obs_strict)) })
        Text(stringResource(note), style = MaterialTheme.typography.bodyMedium, color = c.onSecondaryContainer)
        Text(stringResource(food), style = MaterialTheme.typography.bodyMedium, color = c.onSecondaryContainer)
        if (o.approximate) Text(stringResource(R.string.obs_approx), style = MaterialTheme.typography.bodySmall, color = c.onSecondaryContainer.copy(alpha = 0.8f))
    }
}

/** Arabic only: choose masculine or feminine form of address (applied to every Arabic string we have a variant for). */
@Composable
internal fun ArabicAddressSettings(vm: MainViewModel, s: Settings) {
    if (LocalConfiguration.current.locales[0].language != "ar") return
    val act = LocalContext.current as? android.app.Activity
    SectionCard("كيف نخاطبك؟") {
        Text("نستخدم صيغة المخاطبة التي تختارها في كل نصوص التطبيق.", style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            listOf("m" to "بصيغة المذكّر", "f" to "بصيغة المؤنّث").forEach { (id, label) ->
                FilterChip(s.arAddress == id, {
                    if (s.arAddress != id) { vm.updateSettings { it.copy(arAddress = id) }; act?.recreate() }
                }, label = { Text(label) }, modifier = Modifier.heightIn(min = 48.dp))
            }
        }
    }
}

/** Cycle-aware fasting settings: opt-in, private, on-device. */
@Composable
internal fun CycleSettingsV8(vm: MainViewModel, s: Settings) {
    val ctx = LocalContext.current
    var picking by remember { mutableStateOf(false) }
    val hcPerm = rememberLauncherForActivityResult(vm.health.permissionContract()) { granted ->
        if (granted.containsAll(vm.health.cyclePermissions)) vm.importCycleFromHealth()
    }
    SectionCard(stringResource(R.string.cy_title)) {
        SwitchRow(stringResource(R.string.cy_toggle), s.cycleOn) { on -> vm.updateSettings { it.copy(cycleOn = on) } }
        if (s.cycleOn) {
            val todayE = LocalDate.now().toEpochDay()
            val dayOf = if (s.lastPeriodDay > 0) (todayE - s.lastPeriodDay).toInt() + 1 else 0
            Text(if (dayOf > 0) stringResource(R.string.cy_day, dayOf) else stringResource(R.string.cy_unknown), style = MaterialTheme.typography.titleSmall)
            FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                OutlinedButton(onClick = { vm.logPeriodStart(todayE) }) { Text(stringResource(R.string.cy_started_today)) }
                OutlinedButton(onClick = { picking = true }) { Icon(Icons.Outlined.CalendarMonth, null); Spacer(Modifier.width(6.dp)); Text(stringResource(R.string.cy_log_date)) }
                if (vm.health.available) OutlinedButton(onClick = { hcPerm.launch(vm.health.cyclePermissions) }) { Text(stringResource(R.string.cy_hc_import)) }
            }
            Cycle.averageLength(s.periodStarts)?.let { Text(stringResource(R.string.cy_avg, it), style = MaterialTheme.typography.bodySmall) }
            Cycle.nextStart(s.lastPeriodDay, s.cycleLength, todayE)?.let {
                Text(stringResource(R.string.cy_next, LocalDate.ofEpochDay(it).format(shortDate)), style = MaterialTheme.typography.bodySmall)
            }
            Text(stringResource(R.string.cy_length, s.cycleLength))
            Slider(s.cycleLength.toFloat(), { v -> vm.updateSettings { it.copy(cycleLength = v.toInt()) } }, valueRange = 21f..40f, steps = 18)
            Text(stringResource(R.string.cy_private), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
            if (s.lastPeriodDay > 0 || s.periodStarts.isNotEmpty())
                TextButton(onClick = { vm.clearCycleData() }) { Icon(Icons.Outlined.DeleteOutline, null); Spacer(Modifier.width(6.dp)); Text(stringResource(R.string.cy_clear)) }
        }
        SwitchRow(stringResource(R.string.preg_toggle), s.pregnantOrBf) { on -> vm.updateSettings { it.copy(pregnantOrBf = on, activeFastStart = if (on) 0L else it.activeFastStart) } }
        Text(stringResource(R.string.cy_disclaimer), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
    if (picking) {
        val st = rememberDatePickerState(initialSelectedDateMillis = System.currentTimeMillis(),
            selectableDates = object : SelectableDates { override fun isSelectableDate(utcTimeMillis: Long) = utcTimeMillis <= System.currentTimeMillis() })
        DatePickerDialog(onDismissRequest = { picking = false }, confirmButton = {
            TextButton(onClick = {
                st.selectedDateMillis?.let { vm.logPeriodStart(Instant.ofEpochMilli(it).atZone(ZoneOffset.UTC).toLocalDate().toEpochDay()) }
                picking = false
            }) { Text(stringResource(android.R.string.ok)) }
        }, dismissButton = { TextButton(onClick = { picking = false }) { Text(stringResource(android.R.string.cancel)) } }) { DatePicker(st) }
    }
}
