package com.snapfast.app.ui

import com.snapfast.app.R
import androidx.compose.ui.res.stringResource
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import com.snapfast.app.data.*
import com.snapfast.app.domain.TargetCalculator

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun OnboardingScreen(initial: Profile, onDone: (Profile) -> Unit, onSkip: (() -> Unit)? = null) {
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

    Column(Modifier.fillMaxSize().statusBarsPadding().verticalScroll(rememberScrollState()).padding(24.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(stringResource(R.string.s_welcome_to_snapfast), style = MaterialTheme.typography.headlineMedium, fontWeight = FontWeight.Bold)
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
        if (t != null) ElevatedCard(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(16.dp)) {
                Text(stringResource(R.string.s_your_daily_targets), style = MaterialTheme.typography.titleMedium)
                Text("${t.calories} kcal · protein ${t.proteinG} g · carbs ${t.carbsG} g · fat ${t.fatG} g")
                Text("BMR ${t.bmr} kcal (Mifflin-St Jeor) · maintenance ≈ ${t.tdee} kcal", style = MaterialTheme.typography.bodySmall)
                Text(stringResource(R.string.s_general_guidance_only_not_medical_advice),
                    style = MaterialTheme.typography.bodySmall)
            }
        } else Text(stringResource(R.string.s_enter_weight_30_300_kg_height_120_230_cm), color = MaterialTheme.colorScheme.error)
        Button(onClick = { profile?.let(onDone) }, enabled = valid, modifier = Modifier.fillMaxWidth()) { Text(stringResource(R.string.s_save_targets)) }
        onSkip?.let { TextButton(onClick = it, modifier = Modifier.fillMaxWidth()) { Text(stringResource(R.string.s_cancel)) } }
    }
}
