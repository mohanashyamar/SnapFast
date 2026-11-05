package com.snapfast.app.ui

import androidx.compose.ui.graphics.luminance

import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material.icons.outlined.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.snapfast.app.R
import com.snapfast.app.data.FastEntity
import com.snapfast.app.domain.*
import java.time.*
import java.time.format.DateTimeFormatter

private val hmFmt = DateTimeFormatter.ofPattern("HH:mm")

/** Chunky macro ring with the value inside and label below — never truncates. */
@Composable
internal fun MacroRing(label: String, value: Float, target: Int, color: Color, modifier: Modifier = Modifier, size: Dp = 84.dp) {
    val p by androidx.compose.animation.core.animateFloatAsState((value / target.coerceAtLeast(1)).coerceIn(0f, 1f), spatialSpring(), label = "m")
    Column(modifier, horizontalAlignment = Alignment.CenterHorizontally) {
        Box(Modifier.size(size), contentAlignment = Alignment.Center) {
            Canvas(Modifier.fillMaxSize().padding(7.dp)) {
                val sw = 14.dp.toPx()
                drawArc(color.copy(alpha = 0.16f), 0f, 360f, false, style = Stroke(sw))
                drawArc(color, -90f, 360f * p, false, style = Stroke(sw, cap = StrokeCap.Round))
            }
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Text("${value.toInt()}", style = MaterialTheme.typography.titleMedium, maxLines = 1)
                Text("/ $target", style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant, maxLines = 1)
            }
        }
        Text(label, style = MaterialTheme.typography.labelLarge, maxLines = 1)
    }
}

@Composable
internal fun MacroRings(p: Float, c: Float, f: Float, pt: Int, ct: Int, ft: Int) {
    val cs = MaterialTheme.colorScheme
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceEvenly) {
        MacroRing(stringResource(R.string.label_protein), p, pt, cs.primary, Modifier.weight(1f))
        MacroRing(stringResource(R.string.label_carbs), c, ct, cs.tertiary, Modifier.weight(1f))
        MacroRing(stringResource(R.string.label_fat), f, ft, cs.secondary, Modifier.weight(1f))
    }
}

/** Simple drawn illustrations (no bitmap assets): a plate with leaf, a moon, an hourglass. */
enum class Illo { PLATE, MOON, HOURGLASS }

@Composable
internal fun Illustration(kind: Illo, modifier: Modifier = Modifier.size(120.dp)) {
    val c = MaterialTheme.colorScheme
    Canvas(modifier) {
        val w = size.minDimension; val ctr = center
        drawCircle(c.primaryContainer, w * 0.48f, ctr)
        when (kind) {
            Illo.PLATE -> {
                drawCircle(c.surface, w * 0.32f, ctr); drawCircle(c.outlineVariant, w * 0.32f, ctr, style = Stroke(w * 0.02f))
                drawCircle(c.surfaceContainerHigh, w * 0.22f, ctr)
                drawOval(c.primary, Offset(ctr.x - w * 0.02f, ctr.y - w * 0.16f), Size(w * 0.16f, w * 0.09f))
                drawCircle(c.tertiary, w * 0.05f, Offset(ctr.x - w * 0.08f, ctr.y + w * 0.05f))
                drawCircle(c.secondary, w * 0.04f, Offset(ctr.x + w * 0.07f, ctr.y + w * 0.07f))
                drawRoundRect(c.outline, Offset(ctr.x - w * 0.44f, ctr.y - w * 0.22f), Size(w * 0.04f, w * 0.44f), androidx.compose.ui.geometry.CornerRadius(w * 0.02f))
                drawRoundRect(c.outline, Offset(ctr.x + w * 0.40f, ctr.y - w * 0.22f), Size(w * 0.04f, w * 0.44f), androidx.compose.ui.geometry.CornerRadius(w * 0.02f))
            }
            Illo.MOON -> {
                drawCircle(c.tertiary, w * 0.26f, ctr)
                drawCircle(c.primaryContainer, w * 0.22f, Offset(ctr.x + w * 0.12f, ctr.y - w * 0.06f))
                listOf(Offset(.72f, .28f), Offset(.62f, .70f), Offset(.30f, .22f)).forEach { o -> drawCircle(c.primary, w * 0.025f, Offset(o.x * w, o.y * w)) }
            }
            Illo.HOURGLASS -> {
                val path = androidx.compose.ui.graphics.Path().apply {
                    moveTo(ctr.x - w * .18f, ctr.y - w * .26f); lineTo(ctr.x + w * .18f, ctr.y - w * .26f); lineTo(ctr.x, ctr.y)
                    lineTo(ctr.x + w * .18f, ctr.y + w * .26f); lineTo(ctr.x - w * .18f, ctr.y + w * .26f); lineTo(ctr.x, ctr.y); close()
                }
                drawPath(path, c.surface); drawPath(path, c.primary, style = Stroke(w * 0.025f))
                drawCircle(c.tertiary, w * 0.06f, Offset(ctr.x, ctr.y + w * 0.17f))
            }
        }
    }
}

@Composable
internal fun EmptyState(kind: Illo, title: String, body: String, @androidx.annotation.DrawableRes photo: Int? = null) {
    Column(Modifier.fillMaxWidth().padding(vertical = 12.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(6.dp)) {
        if (photo != null) PhotoHero(photo, 150.dp, scrim = if (MaterialTheme.colorScheme.background.luminance() < 0.5f) 0.45f else 0f) else Illustration(kind)
        Text(title, style = MaterialTheme.typography.titleMedium, textAlign = TextAlign.Center)
        Text(body, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant, textAlign = TextAlign.Center)
    }
}

internal fun ramadanActive(mode: String, d: LocalDate) = mode == "on" || (mode == "auto" && Ramadan.isRamadan(d))
internal fun cityFor(id: String) = if (id.isBlank()) Cities.defaultFor(ZoneId.systemDefault()) else Cities.byId(id)

/** Ramadan hero: progress from suhoor end to iftar, countdown, times and city. */
@Composable
internal fun RamadanHero(vm: MainViewModel, cityId: String, now: LocalDateTime) {
    val city = cityFor(cityId)
    val zNow = now.atZone(ZoneId.systemDefault())
    val d = zNow.withZoneSameInstant(ZoneId.of(city.zone)).toLocalDate()
    val day = Ramadan.day(d, city)
    val (kind, at) = Ramadan.next(zNow, city)
    val fasting = kind == "iftar"
    val total = Duration.between(day.suhoorEnds, day.iftar).seconds.toFloat()
    val prog = if (fasting) Duration.between(day.suhoorEnds, zNow).seconds / total else 1f
    val c = MaterialTheme.colorScheme
    BentoTile(Modifier.fillMaxWidth(), container = c.primaryContainer) {
        Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(Icons.Outlined.DarkMode, null, tint = c.onPrimaryContainer); Spacer(Modifier.width(8.dp))
                Text(if (day.isRamadan && day.hijriDay != null) stringResource(R.string.ramadan_day, day.hijriDay) else stringResource(R.string.ramadan_mode),
                    style = MaterialTheme.typography.titleLarge, color = c.onPrimaryContainer)
            }
            FastingRing(prog, 220.dp) {
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(fmtShort(Duration.between(zNow, at)), style = MaterialTheme.typography.displayMedium, color = c.onPrimaryContainer)
                    Text(stringResource(if (fasting) R.string.until_iftar else R.string.until_suhoor_ends), style = MaterialTheme.typography.bodyMedium, color = c.onPrimaryContainer)
                }
            }
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                TimeChip(Icons.Outlined.WbTwilight, stringResource(R.string.suhoor_ends_at, day.suhoorEnds.format(hmFmt)))
                TimeChip(Icons.Outlined.NightsStay, stringResource(R.string.iftar_at, day.iftar.format(hmFmt)))
            }
            Text(stringResource(R.string.prayer_calc_note, com.snapfast.app.domain.CityNames.label(city.id, androidx.compose.ui.platform.LocalConfiguration.current.locales[0].language)), style = MaterialTheme.typography.bodySmall, color = c.onPrimaryContainer, textAlign = TextAlign.Center)
        }
    }
}

@Composable
private fun TimeChip(icon: ImageVector, text: String) {
    Surface(shape = CircleShape, color = MaterialTheme.colorScheme.surface.copy(alpha = 0.7f)) {
        Row(Modifier.padding(horizontal = 12.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
            Icon(icon, null, Modifier.size(18.dp)); Spacer(Modifier.width(6.dp)); Text(text, style = MaterialTheme.typography.labelLarge)
        }
    }
}

/** Break-fast ideas from the regional dish DB. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun BreakFastIdeas(vm: MainViewModel, cuisine: String?, ramadan: Boolean, onPick: () -> Unit) {
    val st by vm.settings.collectAsStateWithLifecycle()
    val ideas = remember(cuisine, ramadan, CuisineDb.dishes.size, st.foodPrefs, st.foodPrefsSet, st.regions) { BreakFast.suggest(cuisine, ramadan) }
    if (ideas.isEmpty()) return
    val gentle = com.snapfast.app.ui.theme.LocalGentle.current
    SectionCard(stringResource(if (ramadan) R.string.iftar_ideas else R.string.breakfast_ideas)) {
        Text(stringResource(R.string.breakfast_ideas_sub), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            ideas.forEach { d ->
                AssistChip(onClick = { vm.showFood(d.toFood()); onPick() }, leadingIcon = { Icon(Icons.Outlined.RestaurantMenu, null, Modifier.size(18.dp)) },
                    label = { Text(if (gentle) d.name() else "${d.name()} · ${d.kcal}") })
            }
        }
        WhyThis(buildList { if (ramadan) add(com.snapfast.app.domain.Why.RAMADAN_TIMES); if (st.foodPrefsSet && st.foodPrefs.isNotEmpty()) add(com.snapfast.app.domain.Why.FOOD); if (st.regions.isNotEmpty()) add(com.snapfast.app.domain.Why.REGION) })
    }
}

private fun checkRes(k: String) = when (k) {
    "water" -> R.string.fc_water; "sparkling_water" -> R.string.fc_sparkling_water; "black_coffee" -> R.string.fc_black_coffee
    "plain_tea" -> R.string.fc_plain_tea; "herbal_tea" -> R.string.fc_herbal_tea; "electrolytes" -> R.string.fc_electrolytes
    "medication" -> R.string.fc_medication; "coffee_splash_milk" -> R.string.fc_coffee_splash_milk; "sugar_free_gum" -> R.string.fc_sugar_free_gum
    "diet_soda" -> R.string.fc_diet_soda; "lemon_water" -> R.string.fc_lemon_water; "apple_cider_vinegar" -> R.string.fc_apple_cider_vinegar
    "coffee_sugar" -> R.string.fc_coffee_sugar; "latte" -> R.string.fc_latte; "karak" -> R.string.fc_karak; "juice" -> R.string.fc_juice
    "milk" -> R.string.fc_milk; "bone_broth" -> R.string.fc_bone_broth; "protein_shake" -> R.string.fc_protein_shake; "bcaa" -> R.string.fc_bcaa
    "honey" -> R.string.fc_honey; "dates" -> R.string.fc_dates; "soda" -> R.string.fc_soda; else -> R.string.fc_smoothie
}

/** "Does this break my fast?" */
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun FastCheckCard(ramadan: Boolean) {
    var picked by remember { mutableStateOf<FastCheck?>(null) }
    val c = MaterialTheme.colorScheme
    SectionCard(stringResource(R.string.fc_title)) {
        FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            FastBreak.items.forEach { it2 -> FilterChip(picked == it2, { picked = it2 }, label = { Text(stringResource(checkRes(it2.key))) }) }
        }
        picked?.let { p ->
            val v = FastBreak.check(p, ramadan)
            val (icon, color, text) = when (v) {
                Verdict.NO -> Triple(Icons.Filled.CheckCircle, c.primary, R.string.fc_no)
                Verdict.MINIMAL -> Triple(Icons.Filled.Info, c.tertiary, R.string.fc_minimal)
                Verdict.YES -> Triple(Icons.Filled.Cancel, c.error, R.string.fc_yes)
            }
            Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(icon, null, tint = color); Spacer(Modifier.width(8.dp))
                Text(stringResource(text), style = MaterialTheme.typography.titleSmall, color = color)
            }
            if (ramadan) Text(stringResource(if (p.key == "medication") R.string.fc_ramadan_meds else R.string.fc_ramadan), style = MaterialTheme.typography.bodySmall)
            else Text(stringResource(R.string.fc_note), style = MaterialTheme.typography.bodySmall, color = c.onSurfaceVariant)
        }
    }
}

internal fun tipRes(t: Tip) = when (t) {
    Tip.OUTSIDE_WINDOW -> R.string.tip_outside_window; Tip.PROTEIN_GOOD -> R.string.tip_protein_good; Tip.PROTEIN_LOW -> R.string.tip_protein_low
    Tip.BIG_AFTER_LONG_FAST -> R.string.tip_big_after_long; Tip.OVER_TARGET -> R.string.tip_over_target; Tip.FIBER_VEG -> R.string.tip_fiber
    Tip.IFTAR_DATES_WATER -> R.string.tip_iftar; Tip.SUHOOR_SLOW -> R.string.tip_suhoor; Tip.HYDRATE_RAMADAN -> R.string.tip_hydrate
    Tip.FAST_DONE -> R.string.tip_fast_done; Tip.FAST_SHORT -> R.string.tip_fast_short; Tip.FAST_LONG_CHECK -> R.string.tip_fast_long
}

@Composable
internal fun CoachCard(tips: List<Tip>, onDismiss: (() -> Unit)? = null) {
    if (tips.isEmpty()) return
    val c = MaterialTheme.colorScheme
    Surface(Modifier.fillMaxWidth(), shape = RoundedCornerShape(24.dp), color = c.secondaryContainer) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(Icons.Outlined.TipsAndUpdates, null, tint = c.onSecondaryContainer); Spacer(Modifier.width(8.dp))
                Text(stringResource(R.string.coach_title), style = MaterialTheme.typography.titleSmall, color = c.onSecondaryContainer, modifier = Modifier.weight(1f))
                onDismiss?.let { IconButton(onClick = it) { Icon(Icons.Filled.Close, stringResource(R.string.cd_dismiss)) } }
            }
            val gentleTips = com.snapfast.app.ui.theme.LocalGentle.current
            tips.filter { !gentleTips || (it != Tip.OVER_TARGET && it != Tip.BIG_AFTER_LONG_FAST) }.forEach { Text("• " + stringResource(tipRes(it)), style = MaterialTheme.typography.bodyMedium, color = c.onSecondaryContainer) }
        }
    }
}

/** Shared platter: quick "I had 1/n of it" chips. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun SharedPlatter(portion: Float, onPortion: (Float) -> Unit) {
    Text(stringResource(R.string.shared_platter), style = MaterialTheme.typography.titleSmall)
    FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        FilterChip(portion == 1f, { onPortion(1f) }, label = { Text(stringResource(R.string.just_me)) }, leadingIcon = { Icon(Icons.Outlined.Person, null, Modifier.size(18.dp)) })
        (2..6).forEach { n ->
            val v = 1f / n
            FilterChip(kotlin.math.abs(portion - v) < 0.01f, { onPortion(v) }, label = { Text(stringResource(R.string.shared_by, n)) }, leadingIcon = { Icon(Icons.Outlined.Groups, null, Modifier.size(18.dp)) })
        }
    }
}

/** Cycle-aware suggestion tile (opt-in). */
@Composable
internal fun CycleTile(lastPeriodDay: Long, len: Int, planHours: Int) {
    if (lastPeriodDay <= 0) return
    val dayOf = (LocalDate.now().toEpochDay() - lastPeriodDay).toInt() + 1
    val ph = Cycle.phase(dayOf, len)
    val (title, body) = when (ph) {
        CyclePhase.MENSTRUAL -> R.string.cy_menstrual to R.string.cy_menstrual_tip
        CyclePhase.FOLLICULAR -> R.string.cy_follicular to R.string.cy_follicular_tip
        CyclePhase.OVULATION -> R.string.cy_ovulation to R.string.cy_ovulation_tip
        CyclePhase.LUTEAL -> R.string.cy_luteal to R.string.cy_luteal_tip
    }
    val max = Cycle.suggestedMaxFast(ph, planHours)
    BentoTile(Modifier.fillMaxWidth(), container = MaterialTheme.colorScheme.tertiaryContainer) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.Outlined.Favorite, null, tint = MaterialTheme.colorScheme.onTertiaryContainer); Spacer(Modifier.width(8.dp))
            Text(stringResource(title), style = MaterialTheme.typography.titleSmall, color = MaterialTheme.colorScheme.onTertiaryContainer)
        }
        Text(stringResource(body), style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onTertiaryContainer)
        if (max < planHours) Text(stringResource(R.string.cy_shorter, max), style = MaterialTheme.typography.labelLarge, color = MaterialTheme.colorScheme.onTertiaryContainer)
    }
}

@Composable
internal fun PregnancyNotice() {
    Surface(Modifier.fillMaxWidth(), shape = RoundedCornerShape(24.dp), color = MaterialTheme.colorScheme.surfaceContainerHigh) {
        Row(Modifier.padding(16.dp), verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.Outlined.ChildFriendly, null); Spacer(Modifier.width(12.dp))
            Text(stringResource(R.string.preg_notice), style = MaterialTheme.typography.bodyMedium)
        }
    }
}

/** Nicer fast history: 14-day strip + rows with a duration pill. */
@Composable
internal fun FastHistoryCard(fasts: List<FastEntity>, onDelete: (FastEntity) -> Unit) {
    val c = MaterialTheme.colorScheme
    val dt = DateTimeFormatter.ofPattern("EEE d MMM · HH:mm")
    SectionCard(stringResource(R.string.s_fast_history)) {
        if (fasts.isEmpty()) { EmptyState(Illo.HOURGLASS, stringResource(R.string.empty_fasts_title), stringResource(R.string.empty_fasts_body), Photos.fasts); return@SectionCard }
        val zone = ZoneId.systemDefault(); val today = LocalDate.now()
        val byDay = fasts.groupBy { Instant.ofEpochMilli(it.endMs).atZone(zone).toLocalDate() }
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
            (13 downTo 0).forEach { i ->
                val d = today.minusDays(i.toLong()); val fs = byDay[d].orEmpty()
                val col = when { fs.any { it.completed } -> c.primary; fs.isNotEmpty() -> c.tertiary; else -> c.surfaceVariant }
                Box(Modifier.size(16.dp).background(col, CircleShape))
            }
        }
        val done = fasts.count { it.completed }
        Text(stringResource(R.string.fast_summary, done, fasts.size, "%.1f".format(fasts.maxOf { it.hours })), style = MaterialTheme.typography.bodyMedium, color = c.onSurfaceVariant)
        fasts.take(10).forEach { f ->
            Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(if (f.completed) Icons.Filled.CheckCircle else Icons.Outlined.TimerOff, null, tint = if (f.completed) c.primary else c.onSurfaceVariant)
                Spacer(Modifier.width(10.dp))
                Text(Instant.ofEpochMilli(f.startMs).atZone(zone).format(dt), Modifier.weight(1f), style = MaterialTheme.typography.bodyMedium)
                Surface(shape = CircleShape, color = if (f.completed) c.primaryContainer else c.surfaceContainerHigh) {
                    Text(stringResource(R.string.fast_hours, "%.1f".format(f.hours), f.targetHours), Modifier.padding(horizontal = 10.dp, vertical = 4.dp), style = MaterialTheme.typography.labelLarge)
                }
                IconButton(onClick = { onDelete(f) }) { Icon(Icons.Outlined.Delete, stringResource(R.string.cd_delete_fast)) }
            }
        }
    }
}


@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun RamadanSettings(vm: MainViewModel, s: com.snapfast.app.data.Settings) {
    SectionCard(stringResource(R.string.ramadan_mode)) {
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            listOf("auto" to R.string.rm_auto, "on" to R.string.rm_on, "off" to R.string.rm_off).forEach { (id, l) ->
                FilterChip(s.ramadanMode == id, { vm.updateSettings { it.copy(ramadanMode = id) } }, label = { Text(stringResource(l)) })
            }
        }
        Text(stringResource(R.string.rm_auto_note), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        if (s.ramadanMode != "off") {
            Text(stringResource(R.string.rm_city), style = MaterialTheme.typography.titleSmall)
            val cur = cityFor(s.cityId)
            FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                Cities.all.forEach { c -> FilterChip(cur.id == c.id, { vm.updateSettings { it.copy(cityId = c.id) } }, label = { Text(com.snapfast.app.domain.CityNames.label(c.id, androidx.compose.ui.platform.LocalConfiguration.current.locales[0].language)) }) }
            }
        }
    }
}

@Composable
internal fun CycleSettings(vm: MainViewModel, s: com.snapfast.app.data.Settings) {
    SectionCard(stringResource(R.string.cy_title)) {
        SwitchRow(stringResource(R.string.cy_toggle), s.cycleOn) { on -> vm.updateSettings { it.copy(cycleOn = on) } }
        if (s.cycleOn) {
            val dayOf = if (s.lastPeriodDay > 0) (LocalDate.now().toEpochDay() - s.lastPeriodDay).toInt() + 1 else 0
            Text(if (dayOf > 0) stringResource(R.string.cy_day, dayOf) else stringResource(R.string.cy_unknown))
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedButton(onClick = { vm.updateSettings { it.copy(lastPeriodDay = LocalDate.now().toEpochDay()) } }) { Text(stringResource(R.string.cy_started_today)) }
            }
            Text(stringResource(R.string.cy_length, s.cycleLength))
            Slider(s.cycleLength.toFloat(), { v -> vm.updateSettings { it.copy(cycleLength = v.toInt()) } }, valueRange = 21f..40f, steps = 18)
        }
        SwitchRow(stringResource(R.string.preg_toggle), s.pregnantOrBf) { on -> vm.updateSettings { it.copy(pregnantOrBf = on, activeFastStart = if (on) 0L else it.activeFastStart) } }
        Text(stringResource(R.string.cy_disclaimer), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
}
