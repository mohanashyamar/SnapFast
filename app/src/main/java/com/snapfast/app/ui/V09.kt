package com.snapfast.app.ui

import android.graphics.BitmapFactory
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material.icons.outlined.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.core.content.FileProvider
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.snapfast.app.R
import com.snapfast.app.data.Settings
import com.snapfast.app.domain.*
import java.io.File
import java.time.LocalTime
import java.util.Locale

// ---------- string lookups ----------
internal fun whyRes(w: Why) = when (w) {
    Why.EXPERIENCE_NEW -> R.string.why_exp_new; Why.EXPERIENCE_SOME -> R.string.why_exp_some; Why.EXPERIENCE_REGULAR -> R.string.why_exp_regular
    Why.WINDOW_BREAKFAST -> R.string.why_win_breakfast; Why.WINDOW_LUNCH -> R.string.why_win_lunch; Why.WINDOW_DINNER -> R.string.why_win_dinner
    Why.RAMADAN_TIMES -> R.string.why_ramadan; Why.OBSERVANCES -> R.string.why_obs; Why.CYCLE -> R.string.why_cycle
    Why.FOOD -> R.string.why_food; Why.REGION -> R.string.why_region
    Why.ADAPT_SHORTER -> R.string.why_adapt_shorter; Why.ADAPT_LONGER -> R.string.why_adapt_longer; Why.ADAPT_KEEP -> R.string.why_adapt_longer
}
internal fun prefRes(id: String) = when (id) {
    "vegetarian" -> R.string.fp_vegetarian; "vegan" -> R.string.fp_vegan; "jain" -> R.string.fp_jain; "halal" -> R.string.fp_halal
    "no_pork" -> R.string.fp_no_pork; "no_beef" -> R.string.fp_no_beef; "no_alcohol" -> R.string.fp_no_alcohol; "no_egg" -> R.string.fp_no_egg
    "nuts" -> R.string.fp_a_nuts; "gluten" -> R.string.fp_a_gluten; "dairy" -> R.string.fp_a_dairy; "egg" -> R.string.fp_a_egg
    "seafood" -> R.string.fp_a_seafood; "soy" -> R.string.fp_a_soy; else -> R.string.fp_a_sesame
}
internal fun countryName(cc: String): String = Locale("", cc).getDisplayCountry(Locale.getDefault()).ifBlank { cc }
private fun hm(min: Int) = LocalTime.of((min / 60) % 24, min % 60).toString()

/** Small, consistent "Why am I seeing this?" affordance for personalized cards. */
@Composable
internal fun WhyThis(reasons: List<Why>) {
    if (reasons.isEmpty()) return
    var open by rememberSaveable { mutableStateOf(false) }
    TextButton(onClick = { open = !open }, contentPadding = PaddingValues(horizontal = 4.dp)) {
        Icon(Icons.Outlined.HelpOutline, null, Modifier.size(18.dp)); Spacer(Modifier.width(6.dp)); Text(stringResource(R.string.why_title))
    }
    AnimatedVisibility(open) {
        Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
            reasons.distinct().forEach { Text("• " + stringResource(whyRes(it)), style = MaterialTheme.typography.bodySmall) }
            Text(stringResource(R.string.why_private), style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        }
    }
}

// ---------- Onboarding: positioning (original wording) ----------
@Composable
internal fun PromiseCards() {
    val c = MaterialTheme.colorScheme
    listOf(Triple(Icons.Outlined.NightsStay, R.string.pos_faith_t, R.string.pos_faith_b),
        Triple(Icons.Outlined.RestaurantMenu, R.string.pos_food_t, R.string.pos_food_b),
        Triple(Icons.Outlined.Lock, R.string.pos_private_t, R.string.pos_private_b)).forEachIndexed { i, (ic, t, b) ->
        val bg = listOf(c.primaryContainer, c.secondaryContainer, c.tertiaryContainer)[i]
        val fg = listOf(c.onPrimaryContainer, c.onSecondaryContainer, c.onTertiaryContainer)[i]
        Surface(shape = RoundedCornerShape(28.dp), color = bg, modifier = Modifier.fillMaxWidth()) {
            Row(Modifier.padding(18.dp), verticalAlignment = Alignment.CenterVertically) {
                Surface(shape = CircleShape, color = c.surface.copy(alpha = .55f)) { Icon(ic, null, Modifier.padding(10.dp).size(24.dp), tint = fg) }
                Spacer(Modifier.width(14.dp))
                Column { Text(stringResource(t), style = MaterialTheme.typography.titleMedium, color = fg); Text(stringResource(b), style = MaterialTheme.typography.bodySmall, color = fg) }
            }
        }
    }
}

// ---------- Personalization quiz ----------
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun QuizScreen(vm: MainViewModel, onCompare: () -> Unit = {}, onDone: () -> Unit) {
    val s by vm.settings.collectAsStateWithLifecycle()
    val total = 8
    var conds by rememberSaveable { mutableStateOf(s.medConds) }
    var step by rememberSaveable { mutableIntStateOf(0) }
    var exp by rememberSaveable { mutableStateOf("new") }
    var wake by rememberSaveable { mutableIntStateOf(s.quizWake) }
    var main by rememberSaveable { mutableStateOf("lunch") }
    var faith by rememberSaveable { mutableStateOf(setOf<String>()) }
    var food by rememberSaveable { mutableStateOf(if (s.foodPrefsSet) s.foodPrefs else FoodPrefs.suggestedFor(Locale.getDefault())) }
    var regions by rememberSaveable { mutableStateOf(s.regions.ifEmpty { Regions.defaultFor(Locale.getDefault()) }) }
    var cycle by rememberSaveable { mutableStateOf(s.cycleOn) }
    var result by remember { mutableStateOf<QuizPlan?>(null) }
    Column(Modifier.fillMaxSize().systemBarsPadding().padding(24.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        val r = result
        if (r != null) {
            Text(stringResource(R.string.quiz_result_t), style = MaterialTheme.typography.headlineMedium)
            Column(Modifier.weight(1f).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Surface(shape = RoundedCornerShape(28.dp), color = MaterialTheme.colorScheme.primaryContainer, modifier = Modifier.fillMaxWidth()) {
                    Column(Modifier.padding(20.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        Text(Protocol.of(r.protocolId).label, style = MaterialTheme.typography.titleLarge)
                        Text(stringResource(R.string.quiz_window, hm(r.eatingStartMinute), hm(r.eatingStartMinute + r.windowHours * 60)), style = MaterialTheme.typography.bodyLarge)
                    }
                }
                Text(stringResource(R.string.why_title), style = MaterialTheme.typography.titleSmall)
                r.why.forEach { Text("• " + stringResource(whyRes(it)), style = MaterialTheme.typography.bodyMedium) }
                Text(stringResource(R.string.quiz_change_later), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                Text(stringResource(R.string.s_general_guidance_only_not_medical_advice), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                if (!s.premium) QuizPremiumCard(vm, onCompare)
            }
            PillButton(stringResource(R.string.quiz_start), onDone, Modifier.fillMaxWidth())
            return@Column
        }
        LinearProgressIndicator(progress = { (step + 1) / total.toFloat() }, Modifier.fillMaxWidth().height(6.dp), strokeCap = androidx.compose.ui.graphics.StrokeCap.Round)
        Text(stringResource(R.string.step_x, step + 1, total), style = MaterialTheme.typography.labelLarge, color = MaterialTheme.colorScheme.onSurfaceVariant)
        Column(Modifier.weight(1f).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            @Composable fun Q(t: Int, sub: Int? = null) {
                Text(stringResource(t), style = MaterialTheme.typography.headlineSmall)
                sub?.let { Text(stringResource(it), color = MaterialTheme.colorScheme.onSurfaceVariant, style = MaterialTheme.typography.bodyMedium) }
            }
            @Composable fun Choice(label: Int, on: Boolean, f: () -> Unit) {
                Surface(shape = RoundedCornerShape(24.dp), color = if (on) MaterialTheme.colorScheme.primaryContainer else MaterialTheme.colorScheme.surfaceContainerHigh,
                    modifier = Modifier.fillMaxWidth().clip(RoundedCornerShape(24.dp)).selectableRow(on, f)) {
                    Row(Modifier.padding(18.dp), verticalAlignment = Alignment.CenterVertically) {
                        Text(stringResource(label), Modifier.weight(1f), style = MaterialTheme.typography.titleMedium)
                        if (on) Icon(Icons.Filled.CheckCircle, null, tint = MaterialTheme.colorScheme.primary)
                    }
                }
            }
            when (step) {
                0 -> { Q(R.string.quiz_exp_q); listOf("new" to R.string.quiz_exp_new, "some" to R.string.quiz_exp_some, "regular" to R.string.quiz_exp_regular).forEach { (id, l) -> Choice(l, exp == id) { exp = id } } }
                1 -> { Q(R.string.quiz_wake_q)
                    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        (4..10).map { it * 60 }.forEach { m -> FilterChip(wake == m, { wake = m }, label = { Text(hm(m)) }, modifier = Modifier.heightIn(min = 48.dp)) }
                    } }
                2 -> { Q(R.string.quiz_meal_q, R.string.quiz_meal_sub); listOf("breakfast" to R.string.quiz_meal_breakfast, "lunch" to R.string.quiz_meal_lunch, "dinner" to R.string.quiz_meal_dinner).forEach { (id, l) -> Choice(l, main == id) { main = id } } }
                3 -> { Q(R.string.quiz_faith_q, R.string.quiz_faith_sub)
                    listOf("ramadan" to R.string.quiz_faith_ramadan, "navratri" to R.string.obs_navratri, "ekadashi" to R.string.obs_ekadashi,
                        "lent" to R.string.obs_lent, "orthodox_lent" to R.string.obs_orthodox_lent).forEach { (id, l) -> Choice(l, id in faith) { faith = if (id in faith) faith - id else faith + id } }
                    Choice(R.string.quiz_none, faith.isEmpty()) { faith = emptySet() } }
                4 -> { Q(R.string.quiz_food_q, R.string.quiz_food_sub); FoodPrefChips(food) { id, on -> food = if (on) food + id else food - id } }
                5 -> { Q(R.string.quiz_region_q, R.string.quiz_region_sub); RegionChips(regions) { id -> regions = toggleRegionSet(regions, id) } }
                6 -> { Q(R.string.hc_q, R.string.hc_q_sub); HealthConditions(conds) { id -> conds = if (id in conds) conds - id else conds + id } }
                else -> { Q(R.string.quiz_cycle_q, R.string.quiz_cycle_sub)
                    Choice(R.string.quiz_cycle_yes, cycle) { cycle = true }; Choice(R.string.quiz_cycle_no, !cycle) { cycle = false }
                    Text(stringResource(R.string.cy_private), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant) }
            }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            if (step > 0) OutlinedButton(onClick = { step-- }, Modifier.weight(1f).heightIn(min = 56.dp), shape = CircleShape) { Text(stringResource(R.string.back)) }
            PillButton(stringResource(if (step == total - 1) R.string.quiz_see_plan else R.string.next), {
                if (step < total - 1) step++ else result = vm.applyQuiz(conds, QuizAnswers("habit", wake, main, exp, faith, cycle, food, regions))
            }, Modifier.weight(1f))
        }
        TextButton(onClick = { vm.updateSettings { it.copy(quizDone = true) }; onDone() }, Modifier.fillMaxWidth()) { Text(stringResource(R.string.quiz_skip)) }
    }
}

private fun condRes(id: String) = when (id) {
    "diabetes" -> R.string.hc_c_diabetes; "pregnant" -> R.string.hc_c_pregnant; "heart" -> R.string.hc_c_heart
    "kidney" -> R.string.hc_c_kidney; "low_bp" -> R.string.hc_c_low_bp; "eating_disorder" -> R.string.hc_c_eating_disorder
    "medications" -> R.string.hc_c_medications; else -> R.string.hc_c_under18
}

/** Condition chips + gentle note. Shared by the onboarding check and the quiz. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun HealthConditions(sel: Set<String>, onToggle: (String) -> Unit) {
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
        HealthCheck.CONDITIONS.forEach { id -> FilterChip(id in sel, { onToggle(id) }, label = { Text(stringResource(condRes(id))) }, modifier = Modifier.heightIn(min = 48.dp)) }
        FilterChip(sel.isEmpty(), { sel.forEach(onToggle) }, label = { Text(stringResource(R.string.hc_none)) }, modifier = Modifier.heightIn(min = 48.dp))
    }
    if (HealthCheck.shouldWarn(sel)) DoctorNote(R.string.hc_warn)
    Text(stringResource(R.string.hc_private), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
}

@Composable
internal fun DoctorNote(text: Int, modifier: Modifier = Modifier) = DoctorNoteText(stringResource(text), modifier)

@Composable
internal fun DoctorNoteText(text: String, modifier: Modifier = Modifier) {
    Surface(shape = RoundedCornerShape(20.dp), color = MaterialTheme.colorScheme.secondaryContainer, modifier = modifier.fillMaxWidth()) {
        Row(Modifier.padding(16.dp), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Icon(Icons.Outlined.HealthAndSafety, null, tint = MaterialTheme.colorScheme.onSecondaryContainer)
            Text(text, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSecondaryContainer)
        }
    }
}

/** Required once before the first fast: a consult-your-doctor note and an acknowledgement. Never blocks on conditions. */
@Composable
fun HealthCheckScreen(vm: MainViewModel) {
    val s by vm.settings.collectAsStateWithLifecycle()
    var conds by rememberSaveable { mutableStateOf(s.medConds) }
    var ack by rememberSaveable { mutableStateOf(false) }
    var edA by rememberSaveable { mutableStateOf(s.edAnswer) }
    Column(Modifier.fillMaxSize().systemBarsPadding().padding(24.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Column(Modifier.weight(1f).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Text(stringResource(R.string.hc_title), style = MaterialTheme.typography.headlineMedium)
            DoctorNote(R.string.hc_general)
            Text(stringResource(R.string.hc_q), style = MaterialTheme.typography.titleMedium)
            Text(stringResource(R.string.hc_q_sub), style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
            HealthConditions(conds) { id -> conds = if (id in conds) conds - id else conds + id }
            HorizontalDivider()
            EdQuestion(edA) { edA = it }
        }
        Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).selectableRow(ack) { ack = !ack }.padding(vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
            Checkbox(ack, onCheckedChange = null); Spacer(Modifier.width(12.dp))
            Text(stringResource(R.string.hc_ack), style = MaterialTheme.typography.bodyMedium)
        }
        PillButton(stringResource(R.string.hc_continue), {
            if (ack) {
                vm.updateSettings { it.copy(medConds = conds, medAck = true, pregnantOrBf = it.pregnantOrBf || "pregnant" in conds) }
                if (edA.isNotEmpty()) vm.setEdAnswer(edA)
            }
        }, Modifier.fillMaxWidth(), enabled = ack)
    }
}

internal fun Modifier.selectableRow(on: Boolean, f: () -> Unit) =
    this.heightIn(min = 48.dp).selectable(selected = on, role = Role.RadioButton, onClick = f)

internal fun toggleRegionSet(cur: Set<String>, id: String): Set<String> {
    val next = if (id in cur) cur - id else cur + id
    return if ('/' in id && id !in cur) next + id.substringBefore('/') else if ('/' !in id && id in cur) next.filterNot { it.startsWith("$id/") }.toSet() else next
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun FoodPrefChips(sel: Set<String>, onToggle: (String, Boolean) -> Unit) {
    Text(stringResource(R.string.fp_diet), style = MaterialTheme.typography.titleSmall)
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
        FoodPrefs.DIETS.forEach { id -> FilterChip(id in sel, { onToggle(id, id !in sel) }, label = { Text(stringResource(prefRes(id))) }, modifier = Modifier.heightIn(min = 48.dp)) }
    }
    Text(stringResource(R.string.fp_allergies), style = MaterialTheme.typography.titleSmall)
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
        FoodPrefs.ALLERGIES.forEach { id -> FilterChip(id in sel, { onToggle(id, id !in sel) }, label = { Text(stringResource(prefRes(id))) }, modifier = Modifier.heightIn(min = 48.dp)) }
    }
    Text(stringResource(R.string.fp_disclaimer), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun RegionChips(sel: Set<String>, onToggle: (String) -> Unit) {
    val cat = remember(CuisineDb.dishes.size) { Regions.catalog() }
    val sorted = remember(cat) { cat.keys.sortedBy { countryName(it) } }
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
        sorted.forEach { cc -> FilterChip(cc in sel, { onToggle(cc) }, label = { Text(countryName(cc)) }, modifier = Modifier.heightIn(min = 48.dp)) }
    }
    sorted.filter { it in sel && cat[it].orEmpty().size > 1 }.forEach { cc ->
        Text(stringResource(R.string.rg_states_in, countryName(cc)), style = MaterialTheme.typography.titleSmall)
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            cat[cc].orEmpty().forEach { rg -> val id = "$cc/$rg"
                FilterChip(id in sel, { onToggle(id) }, label = { Text(rg) }, modifier = Modifier.heightIn(min = 48.dp)) }
        }
    }
    Text(stringResource(R.string.rg_note), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
}

// ---------- Settings cards ----------
@Composable
internal fun PersonalizeSettings(vm: MainViewModel, s: Settings, onQuiz: () -> Unit) {
    SectionCard(stringResource(R.string.fp_title)) {
        FoodPrefChips(s.foodPrefs) { id, on -> vm.setFoodPref(id, on) }
    }
    SectionCard(stringResource(R.string.rg_title)) {
        RegionChips(s.regions) { vm.toggleRegion(it) }
    }
    SectionCard(stringResource(R.string.quiz_settings_t)) {
        Text(stringResource(R.string.quiz_settings_b), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        OutlinedButton(onClick = onQuiz) { Icon(Icons.Outlined.Tune, null); Spacer(Modifier.width(6.dp)); Text(stringResource(R.string.quiz_retake)) }
    }
}

// ---------- Today: plan + adaptive suggestion ----------
@Composable
internal fun PlanCard(vm: MainViewModel, s: Settings) {
    val plan = vm.quizPlan() ?: return
    if (s.quizExp.isEmpty()) return
    SectionCard(stringResource(R.string.plan_title)) {
        Text(Protocol.of(s.protocolId).label, style = MaterialTheme.typography.titleMedium)
        val win = 24 - FastingEngine.fastHours(s)
        if (Protocol.of(s.protocolId) != Protocol.P5_2)
            Text(stringResource(R.string.quiz_window, hm(s.eatingStartMinute), hm(s.eatingStartMinute + win * 60)), style = MaterialTheme.typography.bodyMedium)
        WhyThis(plan.why)
    }
    vm.adaptation()?.let { a ->
        Surface(shape = RoundedCornerShape(28.dp), color = MaterialTheme.colorScheme.tertiaryContainer, modifier = Modifier.fillMaxWidth()) {
            Column(Modifier.padding(20.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(stringResource(if (a.why == Why.ADAPT_SHORTER) R.string.adapt_shorter_t else R.string.adapt_longer_t), style = MaterialTheme.typography.titleMedium)
                Text(stringResource(R.string.adapt_body, Protocol.of(a.toProtocol ?: s.protocolId).label), style = MaterialTheme.typography.bodyMedium)
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Button(onClick = { vm.acceptAdaptation(a) }) { Text(stringResource(R.string.adapt_yes)) }
                    TextButton(onClick = { vm.snoozeAdaptation() }) { Text(stringResource(R.string.adapt_no)) }
                }
                WhyThis(listOf(a.why))
            }
        }
    }
}

// ---------- Add: My foods ----------
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun MyFoodsTab(vm: MainViewModel) {
    val s by vm.settings.collectAsStateWithLifecycle()
    val meals by vm.meals.collectAsStateWithLifecycle()
    var editing by remember { mutableStateOf<CustomFood?>(null) }
    val list = remember(s.customFoods, meals.size) { vm.customOrdered() }
    val quick = remember(meals) { vm.quickAdd() }
    if (quick.isNotEmpty()) {
        Text(stringResource(R.string.cf_quick), style = MaterialTheme.typography.titleSmall)
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            quick.forEach { m -> AssistChip(onClick = { vm.relog(m) }, leadingIcon = { Icon(Icons.Filled.Bolt, null, Modifier.size(18.dp)) }, label = { Text(m.name, maxLines = 1) }) }
        }
    }
    PillButton(stringResource(R.string.cf_new), { editing = CustomFood("cf" + System.currentTimeMillis(), "", 100, 0, 0f, 0f, 0f) }, Modifier.fillMaxWidth(), icon = { Icon(Icons.Filled.Add, null) })
    if (list.isEmpty()) EmptyState(Illo.PLATE, stringResource(R.string.cf_empty_t), stringResource(R.string.cf_empty_b))
    list.forEach { c ->
        ListItem(headlineContent = { Text(c.name) },
            supportingContent = { if (!com.snapfast.app.ui.theme.LocalGentle.current) Text(stringResource(R.string.food_serving, c.grams, c.kcal)) },
            leadingContent = {
                val bmp = remember(c.photo) { c.photo.takeIf { it.isNotEmpty() }?.let { BitmapFactory.decodeFile(it, BitmapFactory.Options().apply { inSampleSize = 8 })?.asImageBitmap() } }
                if (bmp != null) Image(bmp, null, Modifier.size(48.dp).clip(RoundedCornerShape(12.dp)), contentScale = ContentScale.Crop)
                else Icon(Icons.Outlined.RestaurantMenu, null)
            },
            trailingContent = {
                Row {
                    IconButton(onClick = { vm.saveCustom(c.copy(fav = !c.fav)) }) { Icon(if (c.fav) Icons.Filled.Star else Icons.Outlined.StarOutline, stringResource(if (c.fav) R.string.cf_unfav else R.string.cf_fav)) }
                    IconButton(onClick = { editing = c }) { Icon(Icons.Outlined.Edit, stringResource(R.string.cf_edit) + " " + c.name) }
                    IconButton(onClick = { vm.logCustom(c) }) { Icon(Icons.Filled.Add, stringResource(R.string.add) + " " + c.name) }
                }
            })
    }
    Text(stringResource(R.string.cf_private), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
    editing?.let { e -> CustomFoodDialog(vm, e, isNew = list.none { it.id == e.id }) { editing = null } }
}

@Composable
private fun CustomFoodDialog(vm: MainViewModel, init: CustomFood, isNew: Boolean, close: () -> Unit) {
    val ctx = LocalContext.current
    var name by rememberSaveable { mutableStateOf(init.name) }
    var g by rememberSaveable { mutableStateOf(init.grams.toString()) }
    var k by rememberSaveable { mutableStateOf(if (isNew) "" else init.kcal.toString()) }
    var p by rememberSaveable { mutableStateOf(if (isNew) "" else init.p.toString()) }
    var cb by rememberSaveable { mutableStateOf(if (isNew) "" else init.c.toString()) }
    var f by rememberSaveable { mutableStateOf(if (isNew) "" else init.f.toString()) }
    var photo by rememberSaveable { mutableStateOf(init.photo) }
    var pending by remember { mutableStateOf<File?>(null) }
    var confirmDelete by remember { mutableStateOf(false) }
    val cam = rememberLauncherForActivityResult(ActivityResultContracts.TakePicture()) { ok ->
        val file = pending; if (ok && file != null) { if (photo.isNotEmpty() && photo != init.photo) File(photo).delete(); photo = file.absolutePath } else file?.delete()
    }
    fun num(x: String) = x.replace(',', '.').toFloatOrNull()
    val ok = CustomFoods.valid(name, g.toIntOrNull() ?: 0, k.toIntOrNull() ?: -1)
    AlertDialog(onDismissRequest = close,
        title = { Text(stringResource(if (isNew) R.string.cf_new else R.string.cf_edit)) },
        text = {
            Column(Modifier.verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedTextField(name, { name = it.take(80) }, label = { Text(stringResource(R.string.cf_name)) }, supportingText = { Text(stringResource(R.string.cf_name_hint)) }, singleLine = true, modifier = Modifier.fillMaxWidth())
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlinedTextField(g, { g = it.filter(Char::isDigit).take(4) }, label = { Text(stringResource(R.string.cf_grams)) }, singleLine = true, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number), modifier = Modifier.weight(1f))
                    OutlinedTextField(k, { k = it.filter(Char::isDigit).take(4) }, label = { Text(stringResource(R.string.cf_kcal)) }, singleLine = true, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number), modifier = Modifier.weight(1f))
                }
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) { // full width: macro labels are long in many languages
                    listOf(Triple(p, R.string.cf_p) { v: String -> p = v }, Triple(cb, R.string.cf_c) { v: String -> cb = v }, Triple(f, R.string.cf_f) { v: String -> f = v }).forEach { (v, l, set) ->
                        OutlinedTextField(v, { set(it.filter { ch -> ch.isDigit() || ch == '.' || ch == ',' }.take(5)) }, label = { Text(stringResource(l)) }, singleLine = true,
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal), modifier = Modifier.fillMaxWidth())
                    }
                }
                Row(verticalAlignment = Alignment.CenterVertically) {
                    OutlinedButton(onClick = { val file = vm.newCustomPhotoFile(); pending = file
                        cam.launch(FileProvider.getUriForFile(ctx, "${ctx.packageName}.fileprovider", file)) }) {
                        Icon(Icons.Filled.CameraAlt, null); Spacer(Modifier.width(6.dp)); Text(stringResource(if (photo.isEmpty()) R.string.cf_photo else R.string.cf_photo_change))
                    }
                }
                if (!isNew) TextButton(onClick = { confirmDelete = true }) { Icon(Icons.Outlined.DeleteOutline, null); Spacer(Modifier.width(6.dp)); Text(stringResource(R.string.cf_delete)) }
            }
        },
        confirmButton = { TextButton(enabled = ok, onClick = {
            vm.saveCustom(init.copy(name = name.trim(), grams = g.toInt(), kcal = k.toInt(), p = num(p) ?: 0f, c = num(cb) ?: 0f, f = num(f) ?: 0f, photo = photo)); close()
        }) { Text(stringResource(R.string.cf_save)) } },
        dismissButton = { TextButton(onClick = { if (photo != init.photo && photo.isNotEmpty()) File(photo).delete(); close() }) { Text(stringResource(android.R.string.cancel)) } })
    if (confirmDelete) AlertDialog(onDismissRequest = { confirmDelete = false }, text = { Text(stringResource(R.string.cf_delete_q, init.name)) },
        confirmButton = { TextButton(onClick = { vm.deleteCustom(init); confirmDelete = false; close() }) { Text(stringResource(R.string.cf_delete)) } },
        dismissButton = { TextButton(onClick = { confirmDelete = false }) { Text(stringResource(android.R.string.cancel)) } })
}
