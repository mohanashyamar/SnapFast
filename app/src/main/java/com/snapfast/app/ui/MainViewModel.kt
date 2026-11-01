package com.snapfast.app.ui

import android.net.Uri
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.snapfast.app.SnapFastApp
import com.snapfast.app.ai.MealEstimate
import com.snapfast.app.billing.FREE_SCANS_PER_DAY
import com.snapfast.app.ai.Food
import com.snapfast.app.data.FastEntity
import com.snapfast.app.data.MealEntity
import com.snapfast.app.data.Profile
import com.snapfast.app.data.Settings
import com.snapfast.app.domain.FastingEngine
import com.snapfast.app.domain.TargetCalculator
import com.snapfast.app.reminders.Reminders
import kotlinx.coroutines.flow.*
import kotlinx.coroutines.launch
import java.io.File
import java.time.*

data class ScanState(
    val photo: Uri? = null, val photoPath: String? = null,
    val analyzing: Boolean = false, val estimate: MealEstimate? = null,
    val fitsWindow: Boolean = true, val fitsCalories: Boolean = true,
)

class MainViewModel(private val app: SnapFastApp) : ViewModel() {
    val settings: StateFlow<Settings> = app.settings.state
    private val since = LocalDate.now().minusDays(60).atStartOfDay(ZoneId.systemDefault()).toInstant().toEpochMilli()
    val meals: StateFlow<List<MealEntity>> = app.db.mealDao().mealsSince(since)
        .stateIn(viewModelScope, SharingStarted.Eagerly, emptyList())

    val fasts: StateFlow<List<FastEntity>> = app.db.fastDao().recent()
        .stateIn(viewModelScope, SharingStarted.Eagerly, emptyList())
    val billing get() = app.billing
    val cloudConfigured get() = app.cloud.configured

    private val _scan = MutableStateFlow(ScanState())
    val scan: StateFlow<ScanState> = _scan
    private val _scansToday = MutableStateFlow(app.settings.scansToday())
    val scansToday: StateFlow<Int> = _scansToday

    fun canScan() = settings.value.premium || app.settings.scansToday() < FREE_SCANS_PER_DAY

    fun newPhotoFile(): File = File(app.filesDir, "meals").apply { mkdirs() }
        .let { File(it, "meal_${System.currentTimeMillis()}.jpg") }

    fun todayMeals(list: List<MealEntity> = meals.value): List<MealEntity> {
        val d = LocalDate.now()
        return list.filter { Instant.ofEpochMilli(it.timestamp).atZone(ZoneId.systemDefault()).toLocalDate() == d }
    }

    fun onPhotoTaken(uri: Uri, path: String, hint: String? = null) {
        app.settings.incrementScans(); _scansToday.value = app.settings.scansToday()
        _scan.value = ScanState(photo = uri, photoPath = path, analyzing = true)
        viewModelScope.launch {
            val est = app.analyzer.analyze(uri, hint)
            val s = settings.value
            val st = FastingEngine.status(s)
            val eaten = todayMeals().sumOf { it.calories }
            _scan.value = _scan.value.copy(analyzing = false, estimate = est,
                fitsWindow = st.inEatingWindow, fitsCalories = eaten + est.calories <= st.calorieTarget)
        }
    }

    fun setPortion(x: Float) = _scan.value.estimate?.let { updateEstimate(it.copy(portion = x)) }
    fun replaceItem(i: Int, f: Food) = _scan.value.estimate?.let { updateEstimate(it.replaceItem(i, f)) }
    fun addItem(f: Food) = _scan.value.estimate?.let { updateEstimate(it.addItem(f)) }
    fun removeItem(i: Int) = _scan.value.estimate?.let { if (it.items.size > 1) updateEstimate(it.removeItem(i)) }

    // ---- Manual fasting ----
    fun startFast() = updateSettings { it.copy(activeFastStart = System.currentTimeMillis()) }
    fun endFast() {
        val s = settings.value; if (s.activeFastStart <= 0) return
        viewModelScope.launch {
            app.db.fastDao().insert(FastEntity(startMs = s.activeFastStart, endMs = System.currentTimeMillis(),
                targetHours = FastingEngine.manualTargetHours(s), protocolId = s.protocolId))
        }
        updateSettings { it.copy(activeFastStart = 0L) }
    }
    fun deleteFast(f: FastEntity) = viewModelScope.launch { app.db.fastDao().delete(f) }

    // ---- Onboarding ----
    fun completeOnboarding(p: Profile) {
        val t = TargetCalculator.compute(p)
        updateSettings { it.copy(profile = p, onboarded = true, calorieTarget = t.calories,
            proteinTarget = t.proteinG, carbsTarget = t.carbsG, fatTarget = t.fatG) }
    }

    fun updateEstimate(e: MealEstimate) {
        val st = FastingEngine.status(settings.value)
        val eaten = todayMeals().sumOf { it.calories }
        _scan.value = _scan.value.copy(estimate = e, fitsCalories = eaten + e.calories <= st.calorieTarget)
    }

    fun saveScan() {
        val sc = _scan.value; val e = sc.estimate ?: return
        viewModelScope.launch {
            app.db.mealDao().insert(MealEntity(timestamp = System.currentTimeMillis(), name = e.name,
                calories = e.calories, proteinG = e.proteinG, carbsG = e.carbsG, fatG = e.fatG,
                photoPath = sc.photoPath, withinWindow = sc.fitsWindow, source = e.source))
            _scan.value = ScanState()
        }
    }

    fun discardScan() { _scan.value.photoPath?.let { File(it).delete() }; _scan.value = ScanState() }

    fun deleteMeal(m: MealEntity) = viewModelScope.launch { m.photoPath?.let { File(it).delete() }; app.db.mealDao().delete(m) }

    fun deleteAllData() = viewModelScope.launch {
        app.db.mealDao().deleteAll(); app.db.fastDao().deleteAll(); File(app.filesDir, "meals").deleteRecursively()
    }

    fun updateSettings(f: (Settings) -> Settings) { app.settings.update(f); Reminders.scheduleNext(app) }

    fun streak() = FastingEngine.streak(settings.value, meals.value)

    /** Calories per day for the last [days] days, oldest first. */
    fun dailyTotals(days: Int, pick: (MealEntity) -> Float = { it.calories.toFloat() }): List<Pair<LocalDate, Float>> {
        val byDay = meals.value.groupBy { Instant.ofEpochMilli(it.timestamp).atZone(ZoneId.systemDefault()).toLocalDate() }
        val today = LocalDate.now()
        return (days - 1 downTo 0).map { i -> val d = today.minusDays(i.toLong()); d to (byDay[d]?.sumOf { pick(it).toDouble() }?.toFloat() ?: 0f) }
    }
}
