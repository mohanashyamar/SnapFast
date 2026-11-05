package com.snapfast.app.ui

import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.snapfast.app.R
import androidx.compose.ui.res.stringResource
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.selection.toggleable
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import com.snapfast.app.data.*
import com.snapfast.app.domain.TargetCalculator

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun OnboardingScreen(initial: Profile, onDone: (Profile) -> Unit, onSkip: (() -> Unit)? = null,
                     appearance: com.snapfast.app.data.AppearanceStore? = null, premium: Boolean = false, dark: Boolean = false, yearlyPrice: String? = null) {
    // v1.3 first run: 3 short steps (welcome → your way → targets), big buttons, plain words, "Just start" skip.
    var step by rememberSaveable { mutableIntStateOf(if (onSkip == null) 0 else 3) }
    var agreed by rememberSaveable { mutableStateOf(false) }
    val total = 4
    if (step < 3) {
        Column(Modifier.fillMaxSize().systemBarsPadding().padding(24.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
            LinearProgressIndicator(progress = { (step + 1) / total.toFloat() }, Modifier.fillMaxWidth().height(6.dp), strokeCap = androidx.compose.ui.graphics.StrokeCap.Round)
            Text(stringResource(R.string.step_x, step + 1, total), style = MaterialTheme.typography.labelLarge, color = MaterialTheme.colorScheme.onSurfaceVariant)
            Column(Modifier.weight(1f).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                if (step == 0) {
                    PhotoHero(Photos.onboarding[0], 300.dp) {
                        Text(stringResource(R.string.s_welcome_to_snapfast), style = MaterialTheme.typography.headlineLarge, color = androidx.compose.ui.graphics.Color.White,
                            modifier = Modifier.align(androidx.compose.ui.Alignment.BottomStart).padding(20.dp))
                    }
                    Text(stringResource(R.string.v13_onb_plain), style = MaterialTheme.typography.titleMedium)
                    yearlyPrice?.let { WelcomePriceNote(it) }
                } else if (step == 2) {
                    // Health acknowledgement (always) + optional account (only when Firebase is configured).
                    Text(stringResource(R.string.v13_onb_safety), style = MaterialTheme.typography.headlineMedium)
                    Surface(shape = androidx.compose.foundation.shape.RoundedCornerShape(24.dp), color = MaterialTheme.colorScheme.secondaryContainer) {
                        Text(stringResource(R.string.medical_disclaimer), Modifier.padding(16.dp), color = MaterialTheme.colorScheme.onSecondaryContainer)
                    }
                    Row(Modifier.fillMaxWidth().heightIn(min = 56.dp).toggleable(agreed, role = androidx.compose.ui.semantics.Role.Checkbox) { agreed = it },
                        verticalAlignment = androidx.compose.ui.Alignment.CenterVertically) {
                        Checkbox(agreed, null); Spacer(Modifier.width(12.dp)); Text(stringResource(R.string.v13_onb_agree), style = MaterialTheme.typography.bodyLarge)
                    }
                    if (agreed && com.snapfast.app.security.Account.available) {
                        Text(stringResource(R.string.v13_onb_account), style = MaterialTheme.typography.titleLarge)
                        Text(stringResource(R.string.v13_onb_account_sub), color = MaterialTheme.colorScheme.onSurfaceVariant)
                        AccountCard(null)
                    }
                } else {
                    PhotoHero(Photos.onboarding[2], 180.dp)
                    Text(stringResource(R.string.v12_onb_faith), style = MaterialTheme.typography.headlineMedium)
                    Text(stringResource(R.string.v12_onb_faith_sub), color = MaterialTheme.colorScheme.onSurfaceVariant)
                    appearance?.let { a -> val look by a.state.collectAsStateWithLifecycle(); FaithPicker(look.faith) { a.setFaith(it) } }
                    Text(stringResource(R.string.v12_onb_numbers), style = MaterialTheme.typography.titleLarge)
                    appearance?.let { a -> val look by a.state.collectAsStateWithLifecycle(); GentleSwitch(look.gentle) { a.setGentle(it) } }
                }
            }
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                if (step > 0) OutlinedButton(onClick = { step-- }, Modifier.weight(1f).heightIn(min = 56.dp), shape = androidx.compose.foundation.shape.CircleShape) { Text(stringResource(R.string.back)) }
                PillButton(stringResource(if (step == 2 && com.snapfast.app.security.Account.available) R.string.v13_continue_no_account else R.string.next), { step++ }, Modifier.weight(1f), enabled = step != 2 || agreed)
            }
            // Skip to defaults (editable in Settings); the health acknowledgement is still required.
            if (step < 2) TextButton(onClick = { step = 2 }, Modifier.fillMaxWidth().heightIn(min = 56.dp)) { Text(stringResource(R.string.v13_just_start), style = MaterialTheme.typography.titleMedium) }
            else if (agreed) TextButton(onClick = { onDone(initial) }, Modifier.fillMaxWidth().heightIn(min = 56.dp)) { Text(stringResource(R.string.v13_just_start), style = MaterialTheme.typography.titleMedium) }
        }
        return
    }
    OnboardingProfile(initial, onDone, onSkip, if (onSkip == null) { { step = 2 } } else null)
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun OnboardingProfile(initial: Profile, onDone: (Profile) -> Unit, onSkip: (() -> Unit)?, onBack: (() -> Unit)?) {
    var w by remember { mutableStateOf(initial.weightKg.toInt().toString()) }
    var h by remember { mutableStateOf(initial.heightCm.toInt().toString()) }
    var a by remember { mutableStateOf(initial.age.toString()) }
    var sex by remember { mutableStateOf(initial.sex) }
    var goal by remember { mutableStateOf(initial.goal) }
    var act by remember { mutableStateOf(initial.activity) }
    val wv = w.toFloatOrNull(); val hv = h.toFloatOrNull(); val av = a.toIntOrNull()
    val valid = wv != null && wv in 30f..300f && hv != null && hv in 120f..230f && av != null && av in 16..100
    val profile = if (valid) Profile(wv!!, hv!!, av!!, sex, goal, act) else null
    val t = profile?.let(TargetCalculator::compute)

    Column(Modifier.fillMaxSize().systemBarsPadding().verticalScroll(rememberScrollState()).padding(24.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        if (onBack != null) {
            LinearProgressIndicator(progress = { 1f }, Modifier.fillMaxWidth().height(6.dp), strokeCap = androidx.compose.ui.graphics.StrokeCap.Round)
            Text(stringResource(R.string.step_x, 4, 4), style = MaterialTheme.typography.labelLarge, color = MaterialTheme.colorScheme.onSurfaceVariant)
        }
        Text(stringResource(R.string.s_your_daily_targets), style = MaterialTheme.typography.headlineMedium, fontWeight = FontWeight.Bold)
        Text(stringResource(R.string.s_a_few_details_to_set_your_daily_targets_))
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            OutlinedTextField(w, { w = it }, label = { Text(stringResource(R.string.weight_kg)) }, singleLine = true,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal), modifier = Modifier.weight(1f))
            OutlinedTextField(h, { h = it }, label = { Text(stringResource(R.string.s_height_cm)) }, singleLine = true,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number), modifier = Modifier.weight(1f))
            OutlinedTextField(a, { a = it }, label = { Text(stringResource(R.string.s_age)) }, singleLine = true,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number), modifier = Modifier.weight(1f))
        }
        Text(stringResource(R.string.s_sex_for_the_bmr_formula), style = MaterialTheme.typography.titleSmall)
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Sex.entries.forEach { FilterChip(sex == it, { sex = it }, label = { Text(stringResource(if (it == Sex.MALE) R.string.sex_male else R.string.sex_female)) }) }
        }
        Text(stringResource(R.string.s_goal), style = MaterialTheme.typography.titleSmall)
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            mapOf(Goal.LOSE to R.string.goal_lose, Goal.MAINTAIN to R.string.goal_maintain, Goal.GAIN to R.string.goal_gain).forEach { (g, l) ->
                FilterChip(goal == g, { goal = g }, label = { Text(stringResource(l)) })
            }
        }
        Text(stringResource(R.string.s_activity_level), style = MaterialTheme.typography.titleSmall)
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            mapOf(Activity.SEDENTARY to R.string.act_sedentary, Activity.LIGHT to R.string.act_light, Activity.MODERATE to R.string.act_moderate,
                Activity.ACTIVE to R.string.act_active, Activity.VERY_ACTIVE to R.string.act_very_active).forEach { (x, l) ->
                FilterChip(act == x, { act = x }, label = { Text(stringResource(l)) })
            }
        }
        if (t != null) Surface(Modifier.fillMaxWidth(), shape = androidx.compose.foundation.shape.RoundedCornerShape(28.dp), color = MaterialTheme.colorScheme.primaryContainer) {
            Column(Modifier.padding(20.dp)) {
                Text(stringResource(R.string.onb_targets, t.calories, t.proteinG, t.carbsG, t.fatG))
                Text(stringResource(R.string.onb_bmr, t.bmr, t.tdee), style = MaterialTheme.typography.bodySmall)
                Text(stringResource(R.string.s_general_guidance_only_not_medical_advice),
                    style = MaterialTheme.typography.bodySmall)
            }
        } else Text(stringResource(R.string.s_enter_weight_30_300_kg_height_120_230_cm), color = MaterialTheme.colorScheme.error)
        PillButton(stringResource(R.string.s_save_targets), { profile?.let(onDone) }, Modifier.fillMaxWidth(), enabled = valid)
        onBack?.let { OutlinedButton(onClick = it, Modifier.fillMaxWidth().heightIn(min = 48.dp), shape = androidx.compose.foundation.shape.CircleShape) { Text(stringResource(R.string.back)) } }
        onSkip?.let { TextButton(onClick = it, modifier = Modifier.fillMaxWidth()) { Text(stringResource(R.string.s_cancel)) } }
    }
}
