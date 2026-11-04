@file:OptIn(androidx.compose.foundation.layout.ExperimentalLayoutApi::class)
package com.snapfast.app.ui

import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material.icons.outlined.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.snapfast.app.R
import com.snapfast.app.domain.*
import com.snapfast.app.share.Invite
import com.snapfast.app.share.ShareCard
import java.time.LocalDate
import java.time.LocalTime

private val LESSONS = listOf(
    R.string.lesson_1_t to R.string.lesson_1_b, R.string.lesson_2_t to R.string.lesson_2_b, R.string.lesson_3_t to R.string.lesson_3_b,
    R.string.lesson_4_t to R.string.lesson_4_b, R.string.lesson_5_t to R.string.lesson_5_b, R.string.lesson_6_t to R.string.lesson_6_b,
    R.string.lesson_7_t to R.string.lesson_7_b, R.string.lesson_8_t to R.string.lesson_8_b, R.string.lesson_9_t to R.string.lesson_9_b,
    R.string.lesson_10_t to R.string.lesson_10_b, R.string.lesson_11_t to R.string.lesson_11_b, R.string.lesson_12_t to R.string.lesson_12_b,
    R.string.lesson_13_t to R.string.lesson_13_b, R.string.lesson_14_t to R.string.lesson_14_b,
)
private fun programRes(id: String) = when (id) { "p7" -> R.string.prog_p7 to R.string.prog_p7_d; "p14" -> R.string.prog_p14 to R.string.prog_p14_d; else -> R.string.prog_p30 to R.string.prog_p30_d }
internal fun stageRes(s: Stage) = when (s) {
    Stage.FED -> R.string.stage_fed to R.string.stage_fed_b; Stage.EARLY -> R.string.stage_early to R.string.stage_early_b
    Stage.FAT_BURN -> R.string.stage_fat to R.string.stage_fat_b; Stage.KETOSIS -> R.string.stage_ketosis to R.string.stage_ketosis_b
    Stage.AUTOPHAGY -> R.string.stage_autophagy to R.string.stage_autophagy_b
}
private fun badgeRes(b: Badge) = when (b) {
    Badge.FIRST_FAST -> R.string.badge_FIRST_FAST to R.string.badge_FIRST_FAST_d; Badge.FAST_16 -> R.string.badge_FAST_16 to R.string.badge_FAST_16_d
    Badge.FAST_18 -> R.string.badge_FAST_18 to R.string.badge_FAST_18_d; Badge.STREAK_3 -> R.string.badge_STREAK_3 to R.string.badge_STREAK_3_d
    Badge.STREAK_7 -> R.string.badge_STREAK_7 to R.string.badge_STREAK_7_d; Badge.STREAK_30 -> R.string.badge_STREAK_30 to R.string.badge_STREAK_30_d
    Badge.FASTS_10 -> R.string.badge_FASTS_10 to R.string.badge_FASTS_10_d; Badge.MEALS_10 -> R.string.badge_MEALS_10 to R.string.badge_MEALS_10_d
    Badge.MEALS_50 -> R.string.badge_MEALS_50 to R.string.badge_MEALS_50_d; Badge.HYDRATED -> R.string.badge_HYDRATED to R.string.badge_HYDRATED_d
    Badge.PROGRAM -> R.string.badge_PROGRAM to R.string.badge_PROGRAM_d
}
private fun badgeIcon(b: Badge) = when (b) {
    Badge.FIRST_FAST -> Icons.Outlined.Flag; Badge.FAST_16, Badge.FAST_18 -> Icons.Outlined.Timer
    Badge.STREAK_3, Badge.STREAK_7, Badge.STREAK_30 -> Icons.Outlined.LocalFireDepartment; Badge.FASTS_10 -> Icons.Outlined.EmojiEvents
    Badge.MEALS_10, Badge.MEALS_50 -> Icons.Outlined.Restaurant; Badge.HYDRATED -> Icons.Outlined.WaterDrop; Badge.PROGRAM -> Icons.Outlined.School
}

@Composable
fun JourneyScreen(vm: MainViewModel, openPaywall: () -> Unit) {
    val s by vm.settings.collectAsStateWithLifecycle()
    val fasts by vm.fasts.collectAsStateWithLifecycle()
    vm.mealCount.collectAsStateWithLifecycle().value
    LaunchedEffect(s.programId, fasts.size) { vm.closeFinishedProgram() }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(stringResource(R.string.journey_title), style = MaterialTheme.typography.headlineMedium)
        ProgramCard(vm, s)
        StagesCard(s.activeFastStart)
        MealPlanCard(vm, s.premium, openPaywall)
        AchievementsCard(vm)
        ShareInviteCard(vm)
        Spacer(Modifier.height(8.dp))
    }
}

@Composable
private fun ProgramCard(vm: MainViewModel, s: com.snapfast.app.data.Settings) {
    val p = Programs.byId(s.programId)
    SectionCard(stringResource(R.string.prog_title)) {
        if (p == null) {
            Programs.ALL.forEach { pr ->
                val (t, d) = programRes(pr.id)
                Surface(shape = RoundedCornerShape(20.dp), color = MaterialTheme.colorScheme.surfaceContainerHigh, modifier = Modifier.fillMaxWidth()) {
                    Row(Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                        Column(Modifier.weight(1f)) { Text(stringResource(t), style = MaterialTheme.typography.titleSmall); Text(stringResource(d), style = MaterialTheme.typography.bodySmall) }
                        FilledTonalButton(onClick = { vm.startProgram(pr.id) }) { Text(stringResource(R.string.prog_start)) }
                    }
                }
            }
        } else {
            val day = (Programs.dayOf(p, s.programStart, LocalDate.now().toEpochDay()) ?: 1).coerceAtMost(p.days)
            val done = vm.programDone()
            Text(stringResource(programRes(p.id).first), style = MaterialTheme.typography.titleSmall)
            Text(stringResource(R.string.prog_day, day, p.days) + " · " + stringResource(R.string.prog_target, p.targetFor(day)))
            FlowRow(horizontalArrangement = Arrangement.spacedBy(4.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                (1..p.days).forEach { d ->
                    val c = when { d in done -> MaterialTheme.colorScheme.primary; d == day -> MaterialTheme.colorScheme.tertiary; d < day -> MaterialTheme.colorScheme.outlineVariant; else -> MaterialTheme.colorScheme.surfaceContainerHighest }
                    Box(Modifier.size(18.dp).background(c, CircleShape))
                }
            }
            Text(stringResource(R.string.prog_done_days, done.size), style = MaterialTheme.typography.bodySmall)
            LessonCard(Programs.lessonFor(day))
            TextButton(onClick = { vm.quitProgram() }) { Text(stringResource(R.string.prog_quit)) }
        }
        Text(stringResource(R.string.prog_offline), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
}

@Composable
internal fun LessonCard(n: Int) {
    val (t, b) = LESSONS[(n - 1).mod(LESSONS.size)]
    Surface(shape = RoundedCornerShape(20.dp), color = MaterialTheme.colorScheme.secondaryContainer, modifier = Modifier.fillMaxWidth()) {
        Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(Icons.Outlined.MenuBook, null); Spacer(Modifier.width(8.dp))
                Text(stringResource(R.string.prog_lesson), style = MaterialTheme.typography.labelLarge)
            }
            Text(stringResource(t), style = MaterialTheme.typography.titleSmall)
            Text(stringResource(b), style = MaterialTheme.typography.bodyMedium)
        }
    }
}

/** Today screen: the program's lesson of the day with a link to the Journey screen. */
@Composable
internal fun TodayProgramTile(vm: MainViewModel, onOpen: () -> Unit) {
    val s by vm.settings.collectAsStateWithLifecycle()
    val p = Programs.byId(s.programId)
    if (p != null) {
        val day = (Programs.dayOf(p, s.programStart, LocalDate.now().toEpochDay()) ?: 1).coerceAtMost(p.days)
        Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Text(stringResource(R.string.prog_day, day, p.days) + " · " + stringResource(R.string.prog_target, p.targetFor(day)), style = MaterialTheme.typography.titleSmall)
            LessonCard(Programs.lessonFor(day))
        }
    }
    OutlinedButton(onClick = onOpen, modifier = Modifier.fillMaxWidth()) {
        Icon(Icons.Outlined.Explore, null); Spacer(Modifier.width(8.dp)); Text(stringResource(R.string.journey_open))
    }
}

@Composable
internal fun StagesCard(activeStart: Long) {
    val now = nowTicker()
    val hours = if (activeStart > 0) (System.currentTimeMillis() - activeStart) / 3_600_000.0 else -1.0
    val cur = if (hours >= 0) Stages.at(hours) else null
    var showSources by remember { mutableStateOf(false) }
    SectionCard(stringResource(R.string.stages_title)) {
        Stage.entries.forEach { st ->
            val (t, b) = stageRes(st); val here = st == cur
            Row(verticalAlignment = Alignment.Top) {
                Box(Modifier.padding(top = 4.dp).size(14.dp).background(if (here) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.outlineVariant, CircleShape))
                Spacer(Modifier.width(10.dp))
                Column {
                    Text(stringResource(t) + if (here) "  · " + stringResource(R.string.stages_now) else "", style = MaterialTheme.typography.titleSmall,
                        color = if (here) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurface)
                    Text(stringResource(b), style = MaterialTheme.typography.bodySmall)
                }
            }
        }
        Text(stringResource(R.string.stages_disclaimer), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        TextButton(onClick = { showSources = !showSources }) { Text(stringResource(R.string.stages_sources)) }
        if (showSources) Stages.SOURCES.forEach { Text("• $it", style = MaterialTheme.typography.bodySmall) }
        now.hashCode()
    }
}

@Composable
private fun MealPlanCard(vm: MainViewModel, premium: Boolean, openPaywall: () -> Unit) {
    var seed by remember { mutableIntStateOf(0) }
    SectionCard(stringResource(R.string.mp_title)) {
        if (!premium) {
            Row(verticalAlignment = Alignment.CenterVertically) { Icon(Icons.Filled.Lock, null); Spacer(Modifier.width(8.dp)); Text(stringResource(R.string.mp_premium), Modifier.weight(1f)) }
            // Blurred-looking preview (low alpha) so free users see what they get.
            Column(Modifier.alpha(0.35f)) { vm.mealPlan(0).take(2).forEach { Text("• " + it.dish.name()) } }
            PillButton(stringResource(R.string.mp_unlock), openPaywall)
            return@SectionCard
        }
        val plan = remember(seed) { vm.mealPlan(seed) }
        if (plan.isEmpty()) { Text(stringResource(R.string.mp_none)); return@SectionCard }
        Text(stringResource(R.string.mp_desc), style = MaterialTheme.typography.bodySmall)
        plan.forEach { m ->
            Surface(shape = RoundedCornerShape(20.dp), color = MaterialTheme.colorScheme.surfaceContainerHigh, modifier = Modifier.fillMaxWidth()) {
                Row(Modifier.padding(12.dp), verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) {
                        val slot = stringResource(when (m.slot) { Slot.FIRST -> R.string.mp_first; Slot.SECOND -> R.string.mp_second; Slot.SNACK -> R.string.mp_snack })
                        Text("$slot · " + LocalTime.of(m.minuteOfDay / 60, m.minuteOfDay % 60).toString(), style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.primary)
                        Text(m.dish.name() + if (m.dish.approx) " ≈" else "", style = MaterialTheme.typography.titleSmall)
                        if (!com.snapfast.app.ui.theme.LocalGentle.current) Text(stringResource(R.string.mp_portion, java.text.NumberFormat.getInstance().format(m.portion), m.kcal), style = MaterialTheme.typography.bodySmall)
                    }
                    TextButton(onClick = { vm.logPlanned(m) }) { Text(stringResource(R.string.mp_log)) }
                }
            }
        }
        Text(stringResource(R.string.mp_total, plan.sumOf { it.kcal }, plan.sumOf { it.protein.toDouble() }.toInt()), style = MaterialTheme.typography.titleSmall)
        OutlinedButton(onClick = { seed++ }) { Icon(Icons.Filled.Shuffle, null); Spacer(Modifier.width(6.dp)); Text(stringResource(R.string.mp_shuffle)) }
    }
}

@Composable
private fun AchievementsCard(vm: MainViewModel) {
    val list = vm.achievements()
    SectionCard(stringResource(R.string.ach_title)) {
        Text(stringResource(R.string.ach_count, list.count { it.earned }, list.size), style = MaterialTheme.typography.bodySmall)
        list.chunked(3).forEach { row ->
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                row.forEach { b ->
                    val (t, d) = badgeRes(b.badge)
                    Column(Modifier.weight(1f).alpha(if (b.earned) 1f else 0.45f), horizontalAlignment = Alignment.CenterHorizontally) {
                        Box(Modifier.size(56.dp).background(if (b.earned) MaterialTheme.colorScheme.primaryContainer else MaterialTheme.colorScheme.surfaceContainerHighest, CircleShape), contentAlignment = Alignment.Center) {
                            Icon(if (b.earned) badgeIcon(b.badge) else Icons.Outlined.Lock, stringResource(d), tint = MaterialTheme.colorScheme.onPrimaryContainer)
                        }
                        Text(stringResource(t), style = MaterialTheme.typography.labelMedium, maxLines = 2)
                        if (!b.earned && b.badge.goal > 1) Text("${b.progress}/${b.badge.goal}", style = MaterialTheme.typography.labelSmall)
                    }
                }
                repeat(3 - row.size) { Spacer(Modifier.weight(1f)) }
            }
        }
    }
}

@Composable
private fun ShareInviteCard(vm: MainViewModel) {
    val ctx = LocalContext.current
    val c = MaterialTheme.colorScheme
    val fasts by vm.fasts.collectAsStateWithLifecycle()
    val streak = vm.streak()
    val s by vm.settings.collectAsStateWithLifecycle()
    val art = artColors()
    val headline = stringResource(R.string.v10_share_head)
    val longest = java.text.DecimalFormat("0.#").format(fasts.maxOfOrNull { it.hours } ?: 0f)
    val sub = stringResource(R.string.share_fasts, fasts.count { it.hours >= 12f }, longest)
    val footer = stringResource(R.string.share_footer); val chooser = stringResource(R.string.share_title)
    val code = remember { Invite.newCode() }
    val inviteText = stringResource(R.string.share_invite_text, code, Invite.link(code))
    SectionCard(stringResource(R.string.share_title)) {
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            PillButton(stringResource(R.string.share_card), {
                val bmp = ShareCard.render(ShareCard.Content(headline, sub, footer, (streak / 7f).coerceAtMost(1f), c.primary.toArgb(), c.surface.toArgb(), c.onSurface.toArgb(), vm.persona(s), art))
                ShareCard.share(ctx, bmp, "$headline · $footer", chooser)
            }, icon = { Icon(Icons.Filled.Share, null) })
            OutlinedButton(onClick = { Invite.share(ctx, inviteText, chooser) }) { Icon(Icons.Outlined.PersonAdd, null); Spacer(Modifier.width(6.dp)); Text(stringResource(R.string.share_invite)) }
        }
        Text(stringResource(R.string.share_groups_note), style = MaterialTheme.typography.bodySmall, color = c.onSurfaceVariant)
    }
}

// ---------- Settings: backup / export / restore ----------
@Composable
internal fun BackupSettings(vm: MainViewModel) {
    var pending by androidx.compose.runtime.saveable.rememberSaveable { mutableStateOf<String?>(null) }   // "backup" | "restore"
    var uri by androidx.compose.runtime.saveable.rememberSaveable { mutableStateOf<Uri?>(null) }
    val create = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("application/octet-stream")) { u -> if (u != null) { uri = u; pending = "backup" } }
    val open = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { u -> if (u != null) { uri = u; pending = "restore" } }
    val csv = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("application/zip")) { u -> u?.let(vm::writeCsvZip) }
    SectionCard(stringResource(R.string.bk_title)) {
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            FilledTonalButton(onClick = { create.launch("snapfast-${LocalDate.now()}.sfbackup") }) { Icon(Icons.Outlined.Lock, null); Spacer(Modifier.width(6.dp)); Text(stringResource(R.string.bk_export)) }
            OutlinedButton(onClick = { open.launch(arrayOf("*/*")) }) { Icon(Icons.Outlined.Restore, null); Spacer(Modifier.width(6.dp)); Text(stringResource(R.string.bk_restore)) }
            OutlinedButton(onClick = { csv.launch("snapfast-${LocalDate.now()}-csv.zip") }) { Icon(Icons.Outlined.TableChart, null); Spacer(Modifier.width(6.dp)); Text(stringResource(R.string.bk_csv)) }
        }
        Text(stringResource(R.string.bk_note), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
    val ctx = LocalContext.current
    val mode = pending; val u = uri
    // Cancelling a new backup removes the empty file the picker already created.
    val cancel = { if (mode == "backup" && u != null) runCatching { android.provider.DocumentsContract.deleteDocument(ctx.contentResolver, u) }; pending = null }
    if (mode != null && u != null) {
        var pw by remember { mutableStateOf("") }
        AlertDialog(onDismissRequest = cancel,
            title = { Text(stringResource(if (mode == "backup") R.string.bk_export else R.string.bk_restore)) },
            text = { Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedTextField(pw, { pw = it }, label = { Text(stringResource(R.string.bk_password)) }, singleLine = true,
                    visualTransformation = PasswordVisualTransformation(), keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password))
                Text(stringResource(R.string.bk_password_hint), style = MaterialTheme.typography.bodySmall)
            } },
            confirmButton = { TextButton(enabled = pw.length >= 8 || mode == "restore", onClick = {
                if (mode == "backup") vm.writeBackup(u, pw.toCharArray()) else vm.restoreBackup(u, pw.toCharArray()); pending = null }) { Text(stringResource(R.string.bk_continue)) } },
            dismissButton = { TextButton(onClick = cancel) { Text(stringResource(R.string.bk_cancel)) } })
    }
}
