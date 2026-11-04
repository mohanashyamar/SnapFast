package com.snapfast.app.ui

import android.provider.Settings as SysSettings
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.material.icons.filled.ExpandLess
import androidx.compose.material.icons.filled.ExpandMore
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.drawscope.drawIntoCanvas
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.snapfast.app.R
import com.snapfast.app.data.Settings
import com.snapfast.app.domain.*
import com.snapfast.app.ui.art.ArtColors
import com.snapfast.app.ui.art.PersonaPainter
import kotlinx.coroutines.delay

internal fun personaName(p: Persona) = when (p) {
    Persona.PLANT -> R.string.v10_p_plant; Persona.HERB -> R.string.v10_p_herb; Persona.LOTUS -> R.string.v10_p_lotus
    Persona.PATH -> R.string.v10_p_path; Persona.LANTERN -> R.string.v10_p_lantern; Persona.DIYA -> R.string.v10_p_diya
    Persona.OLIVE -> R.string.v10_p_olive; Persona.BUBBLES -> R.string.v10_p_bubbles; Persona.TIDE -> R.string.v10_p_tide
    Persona.SUNRISE -> R.string.v10_p_sunrise
}
private val STAGES = intArrayOf(R.string.v10_stage_0, R.string.v10_stage_1, R.string.v10_stage_2, R.string.v10_stage_3, R.string.v10_stage_4)
private fun seasonName(id: String) = when (id) {
    "ramadan_nights" -> R.string.v10_season_ramadan_nights; "festival_lights" -> R.string.v10_season_festival_lights
    "spring" -> R.string.v10_season_spring; else -> R.string.v10_season_autumn
}

/** True when art must be static: the Calm visuals switch, or Android "Remove animations" (animator scale 0). */
@Composable
internal fun stillArt(s: Settings): Boolean {
    val ctx = LocalContext.current
    val scale = remember { SysSettings.Global.getFloat(ctx.contentResolver, SysSettings.Global.ANIMATOR_DURATION_SCALE, 1f) }
    return s.calmVisuals || scale == 0f
}

@Composable
internal fun artColors(): ArtColors = MaterialTheme.colorScheme.let {
    ArtColors(it.primary.toArgb(), it.secondary.toArgb(), it.tertiary.toArgb(), it.surface.toArgb(), it.onSurface.toArgb())
}

/** Persona art drawn with Compose Canvas. Ambient motion runs one cycle and stops (WCAG 2.2.2); still when calm/Remove animations. */
@Composable
internal fun PersonaArt(persona: Persona, progress: Float, still: Boolean, size: Dp, description: String,
                        goal: Boolean = false, resting: Boolean = false, paused: Boolean = false) {
    val phase = remember(persona) { Animatable(0f) }
    val burst = remember { Animatable(if (goal) 1f else 0f) }
    LaunchedEffect(persona, still) { if (!still) { phase.snapTo(0f); phase.animateTo(1f, tween(6000, easing = LinearEasing)); phase.snapTo(0f) } }
    LaunchedEffect(goal, still) {
        if (goal && !still) { burst.snapTo(0f); burst.animateTo(1f, spring(dampingRatio = Spring.DampingRatioLowBouncy, stiffness = Spring.StiffnessVeryLow)) }
        else burst.snapTo(if (goal) 1f else 0f)
    }
    val col = artColors()
    Canvas(Modifier.size(size).semantics { contentDescription = description }) {
        drawIntoCanvas { PersonaPainter.draw(it.nativeCanvas, persona, this.size.width, this.size.height, col, progress,
            if (still) 0f else phase.value, burst.value, resting, paused) }
    }
}

/** Today / Timer hero: persona art, stage label (words, never colour alone), and one-shot moments with haptics. */
@Composable
internal fun PersonaHero(vm: MainViewModel, s: Settings, progress: Float, fasting: Boolean, size: Dp = 180.dp) {
    val gentle = com.snapfast.app.ui.theme.LocalGentle.current
    val persona = vm.persona(s)
    val moment by vm.moment.collectAsStateWithLifecycle()
    val still = stillArt(s)
    val view = LocalView.current
    val rest = vm.restToday(s); val paused = !fasting && vm.paused(s)
    val pr = if (fasting) progress else 0f
    val stage = Personas.stage(pr)
    val goal = moment == Moment.GOAL || (fasting && stage == 4)
    val name = stringResource(personaName(persona))
    val stageText = stringResource(STAGES[if (goal) 4 else stage])
    val desc = when {
        rest -> stringResource(R.string.v10_rest_desc)
        paused -> stringResource(R.string.v10_paused_desc)
        gentle || !fasting -> stringResource(R.string.v10_art_desc, name, stageText)
        else -> stringResource(R.string.v10_art_desc_pct, name, stageText, (pr * 100).toInt())
    }
    LaunchedEffect(moment) {
        HapticsMap.forMoment(moment)?.let { view.performHapticFeedback(HapticsMap.supported(it, android.os.Build.VERSION.SDK_INT)) }
        if (moment != Moment.IDLE) { delay(6000); vm.consumeMoment() }
    }
    Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(4.dp)) {
        PersonaArt(persona, pr, still, size, desc, goal, rest, paused)
        Text(if (rest) stringResource(R.string.v10_rest_desc) else if (paused) stringResource(R.string.v10_paused_desc) else "$name · $stageText",
            style = MaterialTheme.typography.labelLarge, color = MaterialTheme.colorScheme.onSurfaceVariant)
        when (moment) {
            Moment.EARLY_END -> Text(stringResource(R.string.v10_early), style = MaterialTheme.typography.bodyMedium)
            Moment.GOAL -> Text(stringResource(R.string.v10_goal), style = MaterialTheme.typography.bodyMedium)
            Moment.FAST_START -> Text(stringResource(R.string.v10_started), style = MaterialTheme.typography.bodyMedium)
            Moment.REPAIRED -> Text(stringResource(R.string.v10_repaired), style = MaterialTheme.typography.bodyMedium)
            else -> {}
        }
    }
}

/** "This week" card: replaces the streak as the hero metric. Paused, never broken; one free repair a week; rest days count. */
@Composable
internal fun WeekCard(vm: MainViewModel, s: Settings) {
    val gentle = com.snapfast.app.ui.theme.LocalGentle.current
    val persona = vm.persona(s)
    val noNumbers = gentle || persona.faith // no numbers in gentle mode; no points for faith fasts
    SectionCard(stringResource(R.string.v10_week_title)) {
        Text(when {
            persona.faith -> stringResource(R.string.v10_week_faith)
            gentle -> stringResource(R.string.v10_week_gentle)
            else -> stringResource(R.string.v10_week_count, vm.fastsThisWeek(s))
        })
        if (!noNumbers) Text(stringResource(R.string.v10_collection, vm.collection().size), style = MaterialTheme.typography.bodySmall)
        if (vm.paused(s)) {
            AssistChip(onClick = {}, label = { Text(stringResource(R.string.v10_paused_chip)) })
            if (vm.repairsLeft(s) > 0) {
                OutlinedButton(onClick = { vm.repair() }) { Text(stringResource(R.string.v10_repair)) }
                Text(stringResource(R.string.v10_repair_note), style = MaterialTheme.typography.bodySmall)
            }
        }
        SwitchRow(stringResource(R.string.v10_rest_mark), LocalDateNow() in s.restDays) { vm.toggleRestToday() }
    }
}
private fun LocalDateNow() = java.time.LocalDate.now().toEpochDay()

/** One-time seasonal intro card. No countdowns. */
@Composable
internal fun SeasonCard(vm: MainViewModel, s: Settings) {
    val season = vm.seasonToIntroduce(s) ?: return
    val name = stringResource(seasonName(season.id))
    SectionCard(name) {
        Text(stringResource(R.string.v10_season_intro, name))
        TextButton(onClick = { vm.markSeasonSeen(season.id) }) { Text(stringResource(R.string.v10_ok)) }
    }
}

/** Progress: the collection garden. Each kept day adds an item; nothing is ever removed. */
@Composable
internal fun GardenCard(vm: MainViewModel, s: Settings) {
    val gentle = com.snapfast.app.ui.theme.LocalGentle.current
    val items = vm.collection()
    val persona = vm.persona(s)
    val col = artColors()
    SectionCard(stringResource(R.string.v10_garden_title)) {
        if (items.isEmpty()) { Text(stringResource(R.string.v10_garden_empty)); return@SectionCard }
        val desc = if (gentle || persona.faith) stringResource(R.string.v10_garden_desc_gentle) else stringResource(R.string.v10_garden_desc, items.size)
        val shown = items.takeLast(28)
        val rows = (shown.size + 6) / 7
        Canvas(Modifier.fillMaxWidth().height((rows * 46).dp).semantics { contentDescription = desc }) {
            val cell = size.width / 7f
            shown.forEachIndexed { i, it ->
                val p = Persona.of(it.type) ?: Persona.PLANT
                drawIntoCanvas { c ->
                    c.nativeCanvas.save(); c.nativeCanvas.translate((i % 7) * cell, (i / 7) * cell.coerceAtMost(46.dp.toPx()))
                    PersonaPainter.draw(c.nativeCanvas, p, cell, cell.coerceAtMost(46.dp.toPx()), col, 1f)
                    c.nativeCanvas.restore()
                }
            }
        }
        if (!gentle && !persona.faith) Text(desc, style = MaterialTheme.typography.bodySmall)
    }
}

/** Settings → Appearance: persona theme (auto or chosen) and Calm visuals. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun PersonaSettings(vm: MainViewModel, s: Settings) {
    SectionCard(stringResource(R.string.v10_theme_title)) {
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            FilterChip(s.themeId.isEmpty(), { vm.updateSettings { it.copy(themeId = "") } }, label = { Text(stringResource(R.string.v10_persona_auto)) })
            Persona.entries.forEach { p ->
                FilterChip(s.themeId == p.id, { vm.updateSettings { it.copy(themeId = p.id) } }, label = { Text(stringResource(personaName(p))) })
            }
        }
        Text(stringResource(R.string.v10_theme_note), style = MaterialTheme.typography.bodySmall)
        SwitchRow(stringResource(R.string.v10_calm), s.calmVisuals) { on -> vm.updateSettings { it.copy(calmVisuals = on) } }
        if (!com.snapfast.app.ui.theme.LocalGentle.current)
            SwitchRow(stringResource(R.string.v10_old_streak), s.showOldStreak) { on -> vm.updateSettings { it.copy(showOldStreak = on) } }
    }
}

/** Water glass with a wave (Canvas). Level jumps when still. */
@Composable
internal fun WaterGlass(ml: Int, target: Int, still: Boolean) {
    val glasses = ml / 250; val goal = (target / 250).coerceAtLeast(1)
    val level = remember { Animatable(0f) }
    val t = (ml.toFloat() / target.coerceAtLeast(1)).coerceIn(0f, 1f)
    LaunchedEffect(t, still) { if (still) level.snapTo(t) else level.animateTo(t, spring(stiffness = Spring.StiffnessLow)) }
    val col = artColors()
    val desc = stringResource(R.string.v10_water_desc, glasses, goal)
    Canvas(Modifier.size(44.dp).semantics { contentDescription = desc }) {
        drawIntoCanvas { PersonaPainter.glass(it.nativeCanvas, size.width, size.height, col, level.value, 0f) }
    }
}
internal fun v10StageRes(i: Int) = STAGES[i.coerceIn(0, 4)]

/** v1.1 Settings group: one plain title, opens to show its options. */
@Composable
internal fun SettingsGroup(title: String, icon: com.snapfast.app.ui.icons.Petal = com.snapfast.app.ui.icons.Petals.Settings, content: @Composable ColumnScope.() -> Unit) {
    var open by androidx.compose.runtime.saveable.rememberSaveable(title) { mutableStateOf(false) }
    Surface(onClick = { open = !open }, shape = androidx.compose.foundation.shape.RoundedCornerShape(28.dp), color = MaterialTheme.colorScheme.surfaceContainerLow, modifier = Modifier.fillMaxWidth()) {
        Row(Modifier.padding(horizontal = 20.dp, vertical = 16.dp).heightIn(min = 32.dp), verticalAlignment = Alignment.CenterVertically) {
            com.snapfast.app.ui.icons.PetalIcon(icon, null, size = 28.dp)
            Spacer(Modifier.width(16.dp))
            Text(title, style = MaterialTheme.typography.titleMedium, modifier = Modifier.weight(1f))
            Icon(if (open) androidx.compose.material.icons.Icons.Filled.ExpandLess else androidx.compose.material.icons.Icons.Filled.ExpandMore, null)
        }
    }
    if (open) Column(verticalArrangement = Arrangement.spacedBy(12.dp), content = content)
}
