package com.snapfast.app.ui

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
        Text("Welcome to SnapFast", style = MaterialTheme.typography.headlineMedium, fontWeight = FontWeight.Bold)
        Text("A few details to set your daily targets. Stored only on this device.")
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            OutlinedTextField(w, { w = it }, label = { Text("Weight (kg)") }, singleLine = true,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal), modifier = Modifier.weight(1f))
            OutlinedTextField(h, { h = it }, label = { Text("Height (cm)") }, singleLine = true,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number), modifier = Modifier.weight(1f))
            OutlinedTextField(a, { a = it }, label = { Text("Age") }, singleLine = true,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number), modifier = Modifier.weight(1f))
        }
        Text("Sex (for the BMR formula)", style = MaterialTheme.typography.titleSmall)
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Sex.entries.forEach { FilterChip(sex == it, { sex = it }, label = { Text(it.name.lowercase().replaceFirstChar(Char::titlecase)) }) }
        }
        Text("Goal", style = MaterialTheme.typography.titleSmall)
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            mapOf(Goal.LOSE to "Lose weight", Goal.MAINTAIN to "Maintain", Goal.GAIN to "Gain muscle").forEach { (g, l) ->
                FilterChip(goal == g, { goal = g }, label = { Text(l) })
            }
        }
        Text("Activity level", style = MaterialTheme.typography.titleSmall)
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            mapOf(Activity.SEDENTARY to "Sedentary", Activity.LIGHT to "Light", Activity.MODERATE to "Moderate",
                Activity.ACTIVE to "Active", Activity.VERY_ACTIVE to "Very active").forEach { (x, l) ->
                FilterChip(act == x, { act = x }, label = { Text(l) })
            }
        }
        if (t != null) ElevatedCard(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(16.dp)) {
                Text("Your daily targets", style = MaterialTheme.typography.titleMedium)
                Text("${t.calories} kcal · protein ${t.proteinG} g · carbs ${t.carbsG} g · fat ${t.fatG} g")
                Text("BMR ${t.bmr} kcal (Mifflin-St Jeor) · maintenance ≈ ${t.tdee} kcal", style = MaterialTheme.typography.bodySmall)
                Text("General guidance only, not medical advice. Ask a doctor before fasting if you are pregnant, diabetic, or have a history of eating disorders.",
                    style = MaterialTheme.typography.bodySmall)
            }
        } else Text("Enter weight 30–300 kg, height 120–230 cm, age 16–100.", color = MaterialTheme.colorScheme.error)
        Button(onClick = { profile?.let(onDone) }, enabled = valid, modifier = Modifier.fillMaxWidth()) { Text("Save targets") }
        onSkip?.let { TextButton(onClick = it, modifier = Modifier.fillMaxWidth()) { Text("Cancel") } }
    }
}
