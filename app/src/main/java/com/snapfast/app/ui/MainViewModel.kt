package com.snapfast.app.ui

import com.snapfast.app.L10n
import com.snapfast.app.R

import android.net.Uri
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.snapfast.app.SnapFastApp
import com.snapfast.app.ai.MealEstimate
import com.snapfast.app.billing.FREE_SCANS_PER_DAY
import com.snapfast.app.ai.BarcodeReader
import com.snapfast.app.ai.Food
import com.snapfast.app.ai.FoodDb
import com.snapfast.app.ai.MealItem
import com.snapfast.app.data.OpenFoodFacts
import com.snapfast.app.data.Product
import com.snapfast.app.data.WaterEntity
import com.snapfast.app.data.WeightEntity
import com.snapfast.app.domain.InsightsEngine
import com.snapfast.app.reminders.OngoingTimer
import com.snapfast.app.widget.FastingWidget
import androidx.glance.appwidget.updateAll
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
    /** Set when blur, darkness, or glare should be confirmed before the paid request. */
    val qualityHold: Set<com.snapfast.app.domain.PhotoIssue> = emptySet(),
    val pendingHint: String? = null,
    /** Non-null when the result screen is editing a meal already in the journal. */
    val editingId: Long? = null,
)

class MainViewModel(private val app: SnapFastApp) : ViewModel() {
    val settings: StateFlow<Settings> = app.settings.state
    private val since = LocalDate.now().minusDays(60).atStartOfDay(ZoneId.systemDefault()).toInstant().toEpochMilli()
    val meals: StateFlow<List<MealEntity>> = app.db.mealDao().mealsSince(since)
        .stateIn(viewModelScope, SharingStarted.Eagerly, emptyList())

    val fasts: StateFlow<List<FastEntity>> = app.db.fastDao().recent()
        .stateIn(viewModelScope, SharingStarted.Eagerly, emptyList())
    val billing get() = app.billing
    val appearance get() = app.appearance
    val cloudConfigured get() = app.grok.configured
    val geminiConfigured get() = app.gemini.directKey

    val water: StateFlow<List<WaterEntity>> = app.db.bodyDao().waterSince(since)
        .stateIn(viewModelScope, SharingStarted.Eagerly, emptyList())
    val weights: StateFlow<List<WeightEntity>> = app.db.bodyDao().weights()
        .stateIn(viewModelScope, SharingStarted.Eagerly, emptyList())
    val health get() = app.health
    private val _steps = MutableStateFlow<Long?>(null)
    val steps: StateFlow<Long?> = _steps
    private val _message = MutableStateFlow<String?>(null)
    val message: StateFlow<String?> = _message
    fun clearMessage() { _message.value = null }
    private val _products = MutableStateFlow<List<Product>>(emptyList())
    val products: StateFlow<List<Product>> = _products
    private val _busy = MutableStateFlow(false)
    val busy: StateFlow<Boolean> = _busy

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
        if (!canScan()) {
            _scan.value = ScanState(photo = uri, photoPath = path, estimate = MealEstimate.problem("quota", "client"))
            return
        }
        viewModelScope.launch {
            val issues = kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.Default) { photoIssues(path) }
            if (com.snapfast.app.domain.PhotoQuality.holdUpload(issues)) {
                _scan.value = ScanState(photo = uri, photoPath = path, qualityHold = issues, pendingHint = hint)
            } else analyzeHeld(uri, path, hint)
        }
    }

    /** User chose to analyze a photo that failed the on-device quality check. */
    fun proceedAfterQuality() {
        val s = _scan.value
        val uri = s.photo ?: return
        val path = s.photoPath ?: return
        analyzeHeld(uri, path, s.pendingHint)
    }

    private fun analyzeHeld(uri: Uri, path: String, hint: String?) {
        _scan.value = ScanState(photo = uri, photoPath = path, analyzing = true)
        viewModelScope.launch {
            val est = runCatching { app.analyzer.analyze(uri, hint) }.getOrElse {
                MealEstimate.problem(com.snapfast.app.ai.visionErrorCode(it), "client")
            }
            if (com.snapfast.app.ai.ScanAccounting.countsTowardQuota(est)) {
                app.settings.incrementScans(); _scansToday.value = app.settings.scansToday()
            }
            val s = settings.value
            val st = FastingEngine.status(s)
            val eaten = todayMeals().sumOf { it.calories }
            _scan.value = _scan.value.copy(analyzing = false, estimate = est, qualityHold = emptySet(),
                fitsWindow = st.inEatingWindow, fitsCalories = eaten + est.calories <= st.calorieTarget)
        }
    }

    private val _coach = MutableStateFlow<List<com.snapfast.app.domain.Tip>>(emptyList())
    val coach: StateFlow<List<com.snapfast.app.domain.Tip>> = _coach
    fun dismissCoach() { _coach.value = emptyList() }
    private fun ramadanNow() = com.snapfast.app.ui.ramadanActive(settings.value.ramadanMode, LocalDate.now())
    fun previewTips(e: MealEstimate): List<com.snapfast.app.domain.Tip> {
        val s = settings.value; val st = FastingEngine.status(s)
        val lastMeal = todayMeals().maxOfOrNull { it.timestamp } ?: meals.value.maxOfOrNull { it.timestamp }
        val hrs = lastMeal?.let { (System.currentTimeMillis() - it) / 3_600_000.0 } ?: 0.0
        val ram = ramadanNow()
        val pm = LocalTime.now().hour >= 12
        return com.snapfast.app.domain.Coach.afterMeal(com.snapfast.app.domain.MealCtx(e.calories, e.proteinG, e.carbsG, st.inEatingWindow, hrs,
            todayMeals().sumOf { it.calories } + e.calories, st.calorieTarget, e.name, ram, iftarMeal = ram && pm, suhoorMeal = ram && !pm))
    }
    fun setPortion(x: Float) = _scan.value.estimate?.let { updateEstimate(it.copy(portion = x)) }
    fun replaceItem(i: Int, f: Food) = _scan.value.estimate?.let { updateEstimate(it.replaceItem(i, f)) }
    fun addItem(f: Food) = _scan.value.estimate?.let { updateEstimate(it.addItem(f)) }
    fun removeItem(i: Int) = _scan.value.estimate?.let { updateEstimate(it.removeItem(i)) }
    fun setItemGrams(i: Int, grams: Int) = _scan.value.estimate?.let { updateEstimate(it.withGrams(i, grams)) }

    // ---- Manual fasting ----
    fun startFast() { updateSettings { it.copy(activeFastStart = System.currentTimeMillis()) }; _moment.value = com.snapfast.app.domain.Moment.FAST_START }
    fun endFast() {
        val s = settings.value; if (s.activeFastStart <= 0) return
        viewModelScope.launch {
            app.db.fastDao().insert(FastEntity(startMs = s.activeFastStart, endMs = System.currentTimeMillis(),
                targetHours = FastingEngine.manualTargetHours(s), protocolId = s.protocolId))
        }
        val hrs = (System.currentTimeMillis() - s.activeFastStart) / 3_600_000.0
        _coach.value = listOf(com.snapfast.app.domain.Coach.afterFast(hrs, FastingEngine.manualTargetHours(s)))
        _moment.value = if (hrs >= FastingEngine.manualTargetHours(s)) com.snapfast.app.domain.Moment.GOAL else com.snapfast.app.domain.Moment.EARLY_END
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
        if (!e.canLog) return
        viewModelScope.launch {
            val itemsJson = com.snapfast.app.ai.MealItems.encode(e.forLog())
            val editing = sc.editingId
            if (editing != null) {
                val prev = app.db.mealDao().byId(editing) ?: return@launch
                app.db.mealDao().update(prev.copy(name = e.name, calories = e.calories, proteinG = e.proteinG,
                    carbsG = e.carbsG, fatG = e.fatG, itemsJson = itemsJson, source = e.source))
            } else {
                val m = MealEntity(timestamp = System.currentTimeMillis(), name = e.name,
                    calories = e.calories, proteinG = e.proteinG, carbsG = e.carbsG, fatG = e.fatG,
                    photoPath = sc.photoPath, withinWindow = sc.fitsWindow, source = e.source, itemsJson = itemsJson)
                app.db.mealDao().insert(m); pushMeal(m)
            }
            _coach.value = previewTips(e)
            _scan.value = ScanState()
        }
    }

    /** Open a saved meal on the result screen with its item rows, when they were stored. */
    fun editLoggedMeal(m: MealEntity) {
        val stored = com.snapfast.app.ai.MealItems.decode(m.itemsJson)
        val items = stored.ifEmpty { listOf(com.snapfast.app.ai.MealItem(m.name, 0, m.calories, m.proteinG, m.carbsG, m.fatG)) }
        val e = MealEstimate(items, 1f, 0.9f, items.map { it.name }, m.source.ifBlank { "edit" }, isFood = true)
        _scan.value = ScanState(photoPath = m.photoPath, estimate = e, fitsWindow = m.withinWindow, editingId = m.id)
    }

    // ---- Barcode / search / re-log ----
    private fun showItem(item: MealItem, source: String, conf: Float) {
        val st = FastingEngine.status(settings.value)
        val e = MealEstimate(listOf(item), 1f, conf, emptyList(), source)
        _scan.value = ScanState(estimate = e, fitsWindow = st.inEatingWindow,
            fitsCalories = todayMeals().sumOf { it.calories } + e.calories <= st.calorieTarget)
    }
    fun showProduct(p: Product) = showItem(p.item(), "barcode", 0.9f)
    fun showFood(f: Food) = showItem(f.item(), "search", 0.6f)

    fun onBarcodePhoto(uri: Uri, path: String) = viewModelScope.launch {
        _busy.value = true
        val code = runCatching { BarcodeReader.read(app, uri) }.getOrNull()
        File(path).delete()
        if (code == null) { _message.value = L10n.f(R.string.msg_no_barcode, "No barcode found. Try again closer, in good light, or type the number."); _busy.value = false }
        else lookupBarcode(code)
    }

    fun lookupBarcode(code: String) = viewModelScope.launch {
        _busy.value = true
        runCatching { OpenFoodFacts.byBarcode(code.trim()) }
            .onSuccess { p -> if (p == null) _message.value = L10n.f(R.string.msg_not_found, "Product %1\$s not found in Open Food Facts.", code) else showProduct(p) }
            .onFailure { _message.value = L10n.f(R.string.msg_lookup_failed, "Lookup failed: %1\$s", it.message ?: it.javaClass.simpleName) }
        _busy.value = false
    }

    fun localSearch(q: String, cuisine: String?): List<Food> { refreshLogFreq(); return customFoods().filter { q.isNotBlank() && it.name.contains(q.trim(), ignoreCase = true) }
            .map { c -> Food("custom:${c.id}", 0, c.grams, c.kcal, c.p, c.c, c.f, emptyList(), label = "★ " + c.name) } +
        FoodDb.search(q) + com.snapfast.app.domain.CuisineDb.search(q, cuisine).take(60).map { it.toFood() } }
    fun cuisineFor(pref: String) = app.effectiveCuisine(pref)
    fun setCuisine(id: String?) { app.appearance.setCuisine(id ?: "all") }
    fun onlineSearch(q: String) = viewModelScope.launch {
        if (q.isBlank()) return@launch
        _busy.value = true
        runCatching { OpenFoodFacts.search(q) }
            .onSuccess { _products.value = it; if (it.isEmpty()) _message.value = L10n.f(R.string.msg_no_results, "No online results for \"%1\$s\".", q) }
            .onFailure { _message.value = L10n.f(R.string.msg_search_failed, "Search failed: %1\$s", it.message ?: it.javaClass.simpleName) }
        _busy.value = false
    }

    /** Distinct recent meals (by name) for one-tap re-logging. */
    fun recentDistinct(list: List<MealEntity> = meals.value) = list.distinctBy { it.name.lowercase() }.take(20)

    fun relog(m: MealEntity) = viewModelScope.launch {
        val s = settings.value
        val now = LocalDateTime.now()
        val e = m.copy(id = 0, timestamp = System.currentTimeMillis(), photoPath = null,
            withinWindow = FastingEngine.isWithinWindow(s, now), source = "relog")
        app.db.mealDao().insert(e); pushMeal(e)
        _message.value = L10n.f(R.string.msg_logged_again, "Logged again: %1\$s", m.name)
    }

    private fun pushMeal(m: MealEntity) {
        if (!settings.value.healthSync) return
        viewModelScope.launch { runCatching { if (app.health.hasAll()) app.health.writeMeal(m) } }
    }

    // ---- Water / weight / Health Connect ----
    fun addWater(ml: Int) = viewModelScope.launch { app.db.bodyDao().insertWater(WaterEntity(timestamp = System.currentTimeMillis(), ml = ml)) }
    fun deleteWater(w: WaterEntity) = viewModelScope.launch { app.db.bodyDao().deleteWater(w) }
    fun waterToday(list: List<WaterEntity> = water.value): Int {
        val d = LocalDate.now()
        return list.filter { Instant.ofEpochMilli(it.timestamp).atZone(ZoneId.systemDefault()).toLocalDate() == d }.sumOf { it.ml }
    }
    fun addWeight(kg: Float) = viewModelScope.launch {
        val now = Instant.now()
        app.db.bodyDao().insertWeight(WeightEntity(timestamp = now.toEpochMilli(), kg = kg))
        if (settings.value.healthSync) runCatching { if (app.health.hasAll()) app.health.writeWeight(kg, now) }
    }
    fun deleteWeight(w: WeightEntity) = viewModelScope.launch { app.db.bodyDao().deleteWeight(w) }

    fun syncHealth() = viewModelScope.launch {
        if (!app.health.available) { _message.value = L10n.f(R.string.msg_hc_unavailable, "Health Connect is not available on this device."); return@launch }
        if (!app.health.hasAll()) { _message.value = L10n.f(R.string.msg_hc_perms, "Health Connect permissions not granted."); return@launch }
        runCatching {
            _steps.value = app.health.stepsToday()
            var n = 0
            app.health.recentWeights().forEach { (t, kg) ->
                if (app.db.bodyDao().weightCountAt(t.toEpochMilli()) == 0) {
                    app.db.bodyDao().insertWeight(WeightEntity(timestamp = t.toEpochMilli(), kg = kg, source = "health_connect")); n++
                }
            }
            _message.value = L10n.f(R.string.msg_synced, "Synced: %1\$s steps today, %2\$d new weight entries imported.", _steps.value ?: 0, n)
        }.onFailure { _message.value = L10n.f(R.string.msg_sync_failed, "Sync failed: %1\$s", it.message ?: it.javaClass.simpleName) }
    }

    fun insights() = InsightsEngine.weekly(settings.value, meals.value, fasts.value, water.value, weights.value)

    /** Debug builds only: fills two weeks of sample data (used for screenshots). */
    fun loadDemoData() = viewModelScope.launch {
        val names = listOf(FoodDb.byName("Grilled chicken")!!, FoodDb.byName("Rice")!!, FoodDb.byName("Salad")!!, FoodDb.byName("Eggs (2)")!!, FoodDb.byName("Yogurt")!!)
        val zone = ZoneId.systemDefault()
        for (d in 1..13) {
            val day = LocalDate.now().minusDays(d.toLong())
            listOf(12 to 0, 15 to 1, 19 to 2).forEach { (h, i) ->
                val f = names[(d + i) % names.size]
                app.db.mealDao().insert(MealEntity(timestamp = day.atTime(h, 15).atZone(zone).toInstant().toEpochMilli(), name = f.name,
                    calories = f.kcal * (2 + d % 2), proteinG = f.p * 2, carbsG = f.c * 2, fatG = f.f * 2, photoPath = null, withinWindow = d % 5 != 0, source = "demo"))
            }
            app.db.fastDao().insert(FastEntity(startMs = day.minusDays(1).atTime(20, 0).atZone(zone).toInstant().toEpochMilli(),
                endMs = day.atTime(12, 0).atZone(zone).toInstant().toEpochMilli() - (d % 3) * 3_600_000L, targetHours = 16, protocolId = "16:8"))
            app.db.bodyDao().insertWeight(WeightEntity(timestamp = day.atTime(7, 30).atZone(zone).toInstant().toEpochMilli(), kg = 78f + d * 0.12f + (d % 3) * 0.1f))
            repeat(6 + d % 4) { app.db.bodyDao().insertWater(WaterEntity(timestamp = day.atTime(9 + it, 0).atZone(zone).toInstant().toEpochMilli(), ml = 250)) }
        }
        // Today: a finished overnight fast, one meal and some water, so Today/streak screens show real content.
        val today = LocalDate.now(); val noon = today.atTime(12, 0).atZone(zone).toInstant().toEpochMilli()
        val endToday = minOf(noon, System.currentTimeMillis() - 60_000L)
        app.db.fastDao().insert(FastEntity(startMs = endToday - 16 * 3_600_000L, endMs = endToday, targetHours = 16, protocolId = "16:8"))
        app.db.mealDao().insert(MealEntity(timestamp = endToday + 30_000L, name = names[0].name, calories = names[0].kcal * 2,
            proteinG = names[0].p * 2, carbsG = names[0].c * 2, fatG = names[0].f * 2, photoPath = null, withinWindow = true, source = "demo"))
        repeat(4) { app.db.bodyDao().insertWater(WaterEntity(timestamp = endToday - it * 600_000L, ml = 250)) }
        _message.value = L10n.f(R.string.msg_demo, "Demo data loaded")
    }

    // ---- v0.7: programs, meal plans, achievements, backup ----
    val mealCount: StateFlow<Int> = app.db.mealDao().count().stateIn(viewModelScope, SharingStarted.Eagerly, 0)
    fun startProgram(id: String) = updateSettings { it.copy(programId = id, programStart = LocalDate.now().toEpochDay()) }
    fun quitProgram() = updateSettings { it.copy(programId = "", programStart = 0L) }
    private fun epochDay(ms: Long) = Instant.ofEpochMilli(ms).atZone(ZoneId.systemDefault()).toLocalDate().toEpochDay()
    fun programDone(): Set<Int> {
        val s = settings.value; val p = com.snapfast.app.domain.Programs.byId(s.programId) ?: return emptySet()
        return com.snapfast.app.domain.Programs.completedDays(p, s.programStart, fasts.value.map { epochDay(it.endMs) to it.hours })
    }
    /** Closes a program whose last day has passed; counts it as finished if at least half the days were met. */
    fun closeFinishedProgram() {
        val s = settings.value; val p = com.snapfast.app.domain.Programs.byId(s.programId) ?: return
        val day = com.snapfast.app.domain.Programs.dayOf(p, s.programStart, LocalDate.now().toEpochDay()) ?: return
        if (day > p.days) { val ok = programDone().size * 2 >= p.days
            updateSettings { it.copy(programId = "", programStart = 0L, programsDone = it.programsDone + if (ok) 1 else 0) } }
    }
    fun mealPlan(seed: Int): List<com.snapfast.app.domain.PlannedMeal> {
        val s = settings.value; val cuisine = app.effectiveCuisine(app.appearance.state.value.cuisine)
        val pool = com.snapfast.app.domain.CuisineDb.dishes.filter { cuisine == null || it.cuisine == cuisine }
        val st = FastingEngine.status(s)
        val windowH = (24 - FastingEngine.fastHours(s)).coerceIn(1, 16)
        return com.snapfast.app.domain.MealPlanner.plan(pool, st.calorieTarget, s.proteinTarget, s.eatingStartMinute, windowH, seed)
    }
    fun logPlanned(m: com.snapfast.app.domain.PlannedMeal) = showFood(m.dish.toFood().let { f ->
        f.copy(grams = (f.grams * m.portion).toInt(), kcal = m.kcal, p = f.p * m.portion, c = f.c * m.portion, f = f.f * m.portion) })
    fun achievements(): List<com.snapfast.app.domain.BadgeState> {
        val s = settings.value
        val fastDays = fastDays()
        val waterDays = water.value.groupBy { epochDay(it.timestamp) }.count { (_, l) -> l.sumOf { it.ml } >= s.waterTargetMl }
        return com.snapfast.app.domain.Achievements.compute(com.snapfast.app.domain.ActivityStats(
            fasts.value.map { it.hours }, com.snapfast.app.domain.Achievements.bestStreak(fastDays), mealCount.value, waterDays, s.programsDone))
    }
    private suspend fun backupJson(): String = com.snapfast.app.data.Backup.toJson(com.snapfast.app.data.BackupData(
        app.db.mealDao().all(), app.db.fastDao().all(), app.db.bodyDao().allWater(), app.db.bodyDao().allWeights(), app.settings.exportPrefs()))
    fun writeBackup(uri: Uri, pw: CharArray) = viewModelScope.launch(kotlinx.coroutines.Dispatchers.IO) {
        runCatching {
            val bytes = com.snapfast.app.data.Backup.encrypt(backupJson(), pw); java.util.Arrays.fill(pw, ' ')
            app.contentResolver.openOutputStream(uri, "wt")!!.use { it.write(bytes) }
        }.onSuccess { _message.value = L10n.f(R.string.bk_ok, "Backup saved") }
            .onFailure { _message.value = it.message ?: it.javaClass.simpleName }
    }
    fun restoreBackup(uri: Uri, pw: CharArray) = restoreBytes(pw) { app.contentResolver.openInputStream(uri)!!.use { it.readBytes() } }
    // ---- v1.1 optional account: end-to-end encrypted cloud backup ----
    fun cloudBackup(pw: CharArray) = viewModelScope.launch(kotlinx.coroutines.Dispatchers.IO) {
        runCatching { val b = com.snapfast.app.data.Backup.encrypt(backupJson(), pw); java.util.Arrays.fill(pw, ' '); com.snapfast.app.security.Account.upload(app, b) }
            .onSuccess { _message.value = L10n.f(R.string.v11_cloud_saved, "Safe copy saved") }
            .onFailure { _message.value = L10n.f(R.string.v11_cloud_error, "Could not reach your safe copy. Check your internet and try again.") }
    }
    fun cloudRestore(pw: CharArray) = restoreBytes(pw) { com.snapfast.app.security.Account.download(app) ?: error("none") }
    private fun restoreBytes(pw: CharArray, read: suspend () -> ByteArray) = viewModelScope.launch(kotlinx.coroutines.Dispatchers.IO) {
        runCatching {
            val bytes = read()
            val json = if (com.snapfast.app.data.Backup.isEncrypted(bytes)) com.snapfast.app.data.Backup.decrypt(bytes, pw) else String(bytes)
            java.util.Arrays.fill(pw, ' ')
            val d = com.snapfast.app.data.Backup.fromJson(json)
            var m = 0; var f = 0
            d.meals.forEach { if (app.db.mealDao().countAt(it.timestamp, it.name) == 0) { app.db.mealDao().insert(it); m++ } }
            d.fasts.forEach { if (app.db.fastDao().countAt(it.startMs) == 0) { app.db.fastDao().insert(it); f++ } }
            val haveW = app.db.bodyDao().allWater().map { it.timestamp to it.ml }.toSet()
            d.water.forEach { if ((it.timestamp to it.ml) !in haveW) app.db.bodyDao().insertWater(it) }
            d.weights.forEach { if (app.db.bodyDao().weightCountAt(it.timestamp) == 0) app.db.bodyDao().insertWeight(it) }
            app.settings.importPrefs(d.prefs)
            m to f
        }.onSuccess { (m, f) -> _message.value = L10n.f(R.string.bk_restored, "Restored %1\$d meals and %2\$d fasts", m, f) }
            .onFailure { _message.value = L10n.f(R.string.bk_failed, "Could not open the backup: wrong password or damaged file") }
    }
    fun writeCsvZip(uri: Uri) = viewModelScope.launch(kotlinx.coroutines.Dispatchers.IO) {
        runCatching {
            app.contentResolver.openOutputStream(uri, "wt")!!.use { os -> java.util.zip.ZipOutputStream(os).use { z ->
                z.putNextEntry(java.util.zip.ZipEntry("meals.csv")); z.write(com.snapfast.app.data.Backup.mealsCsv(app.db.mealDao().all()).toByteArray()); z.closeEntry()
                z.putNextEntry(java.util.zip.ZipEntry("fasts.csv")); z.write(com.snapfast.app.data.Backup.fastsCsv(app.db.fastDao().all()).toByteArray()); z.closeEntry()
            } }
        }.onSuccess { _message.value = L10n.f(R.string.bk_csv_ok, "CSV exported") }.onFailure { _message.value = it.message ?: it.javaClass.simpleName }
    }

    fun discardScan() { _scan.value.photoPath?.let { File(it).delete() }; _scan.value = ScanState() }

    fun deleteMeal(m: MealEntity) = viewModelScope.launch { m.photoPath?.let { File(it).delete() }; app.db.mealDao().delete(m) }

    fun deleteAllData() = viewModelScope.launch {
        app.db.mealDao().deleteAll(); app.db.fastDao().deleteAll(); app.db.bodyDao().deleteAllWater(); app.db.bodyDao().deleteAllWeights(); File(app.filesDir, "meals").deleteRecursively()
    }

    /** v0.9.1: optional ED answer. yes/unsure → gentle mode, no calorie targets, fasts capped. */
    fun setEdAnswer(a: String) = updateSettings { s ->
        val on = com.snapfast.app.domain.EdSafeguard.isOn(a)
        val p = com.snapfast.app.domain.Protocol.of(s.protocolId)
        val ok = p != com.snapfast.app.domain.Protocol.P5_2 && com.snapfast.app.domain.EdSafeguard.allowed(p.fastHours, on)
        s.copy(edAnswer = a, protocolId = if (on && !ok) "14:10" else s.protocolId,
            customFastHours = com.snapfast.app.domain.EdSafeguard.cap(s.customFastHours, on))
    }

    fun updateSettings(f: (Settings) -> Settings) {
        app.settings.update(f); Reminders.scheduleNext(app); OngoingTimer.refresh(app)
        viewModelScope.launch { runCatching { FastingWidget().updateAll(app) } }
        com.snapfast.app.wear.WearSync.push(app, settings.value)
    }

    /** Single streak definition used by Today, Progress, badges and the share card:
     *  consecutive calendar days with at least one completed fast of 12 h or more. */
    private fun fastDays() = fasts.value.filter { it.hours >= 12f }.map { epochDay(it.endMs) }
    fun streak() = com.snapfast.app.domain.Achievements.currentStreak(fastDays(), LocalDate.now().toEpochDay())
    // ---------- v0.8: cycle log (on-device only) ----------
    fun logPeriodStart(day: Long) = updateSettings { s ->
        val starts = (s.periodStarts + day).distinct().sorted().filter { it <= LocalDate.now().toEpochDay() }.takeLast(12)
        s.copy(lastPeriodDay = starts.last(), periodStarts = starts,
            cycleLength = com.snapfast.app.domain.Cycle.averageLength(starts) ?: s.cycleLength)
    }
    fun clearCycleData() = updateSettings { it.copy(lastPeriodDay = 0L, periodStarts = emptyList(), cycleLength = 28) }
    // ---------- v1.0 themes and gentle gamification ----------
    private val _moment = MutableStateFlow(com.snapfast.app.domain.Moment.IDLE)
    /** Last one-shot moment (fast start, goal, early end, repair…), consumed by the persona art. */
    val moment: StateFlow<com.snapfast.app.domain.Moment> = _moment
    fun consumeMoment() { _moment.value = com.snapfast.app.domain.Moment.IDLE }
    init {
        viewModelScope.launch { fasts.collect { syncCollection() } }
    }
    fun persona(s: Settings = settings.value) = com.snapfast.app.domain.Personas.resolve(s, ramadanActive(s.ramadanMode, LocalDate.now()))
    private fun season(s: Settings) = com.snapfast.app.domain.Seasons.current(LocalDate.now(), ramadanActive(s.ramadanMode, LocalDate.now()), s.observances)
    /** Adds one item per fast day (≥12 h). Also migrates the v0.8 streak history once. Items are never removed. */
    private fun syncCollection() {
        val s = settings.value; val days = fastDays()
        if (days.isEmpty() && s.collectionMigrated) return
        val items = com.snapfast.app.domain.Collections.decode(s.collection)
        val today = LocalDate.now().toEpochDay(); val p = persona(s).id; val se = season(s)?.id ?: ""
        var out = items
        days.distinct().sorted().forEach { d -> out = com.snapfast.app.domain.Collections.add(out, d, p, if (d == today) se else "") }
        if (out.size != items.size || !s.collectionMigrated) app.settings.update { it.copy(collection = com.snapfast.app.domain.Collections.encode(out), collectionMigrated = true) }
    }
    fun collection() = com.snapfast.app.domain.Collections.decode(settings.value.collection)
    private fun restSet(s: Settings): Set<Long> { val t = LocalDate.now().toEpochDay(); return com.snapfast.app.domain.RestDays.all(s, t - 7, t) }
    fun fastsThisWeek(s: Settings = settings.value) = com.snapfast.app.domain.Weekly.fastsThisWeek(fastDays().toSet(), restSet(s), s.repairedDays, LocalDate.now())
    fun paused(s: Settings = settings.value) = com.snapfast.app.domain.Weekly.paused(fastDays().toSet(), restSet(s), s.repairedDays, LocalDate.now())
    /** v1.2 week dots, Monday first: 2 = fast kept, 1 = rest day (counts), 0 = open. Never negative, never "missed". */
    fun weekDots(s: Settings = settings.value): List<Int> {
        val start = com.snapfast.app.domain.Weekly.weekStart(LocalDate.now()); val kept = fastDays().toSet() + s.repairedDays; val rest = restSet(s)
        return (0..6).map { d -> val day = start + d; if (day in kept) 2 else if (day in rest) 1 else 0 }
    }
    /** Leaves, flowers and stars in the scene: grows with every kept fast, never shrinks. */
    fun sceneCount(): Int = maxOf(collection().size, fastDays().toSet().size)
    fun restToday(s: Settings = settings.value) = LocalDate.now().toEpochDay().let { it in s.restDays || com.snapfast.app.domain.RestDays.cycleRest(s, it) }
    fun repairsLeft(s: Settings = settings.value) = com.snapfast.app.domain.Weekly.repairsLeft(s.repairWeek, s.repairsUsed, LocalDate.now())
    /** Free weekly repair (never sold): marks yesterday as kept. */
    fun repair() {
        val s = settings.value; if (repairsLeft(s) <= 0 || !paused(s)) return
        val ws = com.snapfast.app.domain.Weekly.weekStart(LocalDate.now())
        val used = if (s.repairWeek == ws) s.repairsUsed + 1 else 1
        updateSettings { it.copy(repairedDays = (it.repairedDays + (LocalDate.now().toEpochDay() - 1)).filter { d -> d > LocalDate.now().toEpochDay() - 60 }.toSet(), repairWeek = ws, repairsUsed = used) }
        _moment.value = com.snapfast.app.domain.Moment.REPAIRED
    }
    fun toggleRestToday() = updateSettings { val t = LocalDate.now().toEpochDay(); it.copy(restDays = (if (t in it.restDays) it.restDays - t else it.restDays + t).filter { d -> d > t - 60 }.toSet()) }
    /** Seasonal intro card, shown once per season id. */
    fun seasonToIntroduce(s: Settings = settings.value) = season(s)?.takeIf { it.id !in s.seenSeasons }
    fun markSeasonSeen(id: String) { updateSettings { it.copy(seenSeasons = it.seenSeasons + id) }; _moment.value = com.snapfast.app.domain.Moment.SEASON }

    fun bestStreak() = com.snapfast.app.domain.Achievements.bestStreak(fastDays())

    /** Calories per day for the last [days] days, oldest first. */
    fun dailyTotals(days: Int, pick: (MealEntity) -> Float = { it.calories.toFloat() }): List<Pair<LocalDate, Float>> {
        val byDay = meals.value.groupBy { Instant.ofEpochMilli(it.timestamp).atZone(ZoneId.systemDefault()).toLocalDate() }
        val today = LocalDate.now()
        return (days - 1 downTo 0).map { i -> val d = today.minusDays(i.toLong()); d to (byDay[d]?.sumOf { pick(it).toDouble() }?.toFloat() ?: 0f) }
    }

    // ---------- v0.9 personalization ----------
    fun setFoodPref(id: String, on: Boolean) = updateSettings { it.copy(foodPrefs = if (on) it.foodPrefs + id else it.foodPrefs - id, foodPrefsSet = true) }
    fun toggleRegion(id: String) = updateSettings { s ->
        val cur = s.regions
        val next = if (id in cur) cur - id else cur + id
        // picking a state keeps its country picked; unpicking a country drops its states
        val fixed = if ('/' in id && id !in cur) next + id.substringBefore('/') else if ('/' !in id && id in cur) next.filterNot { it.startsWith("$id/") }.toSet() else next
        s.copy(regions = fixed)
    }
    fun customFoods() = com.snapfast.app.domain.CustomFoods.fromJson(settings.value.customFoods)
    private fun logFreq(): Map<String, Int> = meals.value.groupingBy { it.name.lowercase().trim() }.eachCount()
    fun customOrdered() = com.snapfast.app.domain.CustomFoods.ordered(customFoods(), logFreq())
    fun saveCustom(c: com.snapfast.app.domain.CustomFood) = updateSettings { s ->
        val l = com.snapfast.app.domain.CustomFoods.fromJson(s.customFoods)
        s.copy(customFoods = com.snapfast.app.domain.CustomFoods.toJson(if (l.any { it.id == c.id }) l.map { if (it.id == c.id) c else it } else l + c))
    }
    fun deleteCustom(c: com.snapfast.app.domain.CustomFood) {
        if (c.photo.isNotEmpty()) File(c.photo).delete()
        updateSettings { s -> s.copy(customFoods = com.snapfast.app.domain.CustomFoods.toJson(com.snapfast.app.domain.CustomFoods.fromJson(s.customFoods).filterNot { it.id == c.id })) }
    }
    fun newCustomPhotoFile(): File = File(app.filesDir, "custom").apply { mkdirs() }.let { File(it, "cf_${System.currentTimeMillis()}.jpg") }
    fun logCustom(c: com.snapfast.app.domain.CustomFood) = showFood(com.snapfast.app.ai.Food("custom:${c.id}", 0, c.grams, c.kcal, c.p, c.c, c.f, emptyList(), label = c.name))
    /** Quick-add: most frequently logged meal names (at least twice), newest entry used for values. */
    fun quickAdd(): List<MealEntity> = com.snapfast.app.domain.CustomFoods.frequent(meals.value.map { it.name })
        .mapNotNull { n -> meals.value.firstOrNull { it.name.lowercase().trim() == n } }
    fun refreshLogFreq() { com.snapfast.app.domain.CuisineDb.logFreq = logFreq() }

    fun applyQuiz(conds: Set<String>, a: com.snapfast.app.domain.QuizAnswers): com.snapfast.app.domain.QuizPlan {
        val plan = com.snapfast.app.domain.QuizPlanner.plan(a)
        updateSettings { s -> s.copy(medConds = conds, pregnantOrBf = s.pregnantOrBf || "pregnant" in conds, protocolId = plan.protocolId, eatingStartMinute = plan.eatingStartMinute,
            observances = a.faith - "ramadan", ramadanMode = if ("ramadan" in a.faith) "auto" else s.ramadanMode,
            cycleOn = a.cycle, foodPrefs = a.food, foodPrefsSet = true, regions = a.regions,
            quizGoal = a.goal, quizMain = a.mainMeal, quizExp = a.experience, quizWake = a.wakeMinute) }
        return plan
    }
    fun quizPlan(): com.snapfast.app.domain.QuizPlan? = settings.value.takeIf { it.quizDone }?.let { s ->
        com.snapfast.app.domain.QuizPlanner.plan(com.snapfast.app.domain.QuizAnswers(s.quizGoal, s.quizWake, s.quizMain, s.quizExp,
            s.observances + (if (s.ramadanMode != "off") setOf("ramadan") else emptySet()), s.cycleOn, s.foodPrefs, s.regions)) }

    fun adaptation(): com.snapfast.app.domain.Adaptation? {
        val s = settings.value
        if (s.adaptSnoozeDay >= LocalDate.now().toEpochDay() - 6) return null
        val phase = if (s.cycleOn && s.lastPeriodDay > 0) com.snapfast.app.domain.Cycle.phase((LocalDate.now().toEpochDay() - s.lastPeriodDay).toInt() + 1, s.cycleLength) else null
        val gentle = phase == com.snapfast.app.domain.CyclePhase.MENSTRUAL || phase == com.snapfast.app.domain.CyclePhase.LUTEAL
        return com.snapfast.app.domain.Adaptive.suggest(s.protocolId, fasts.value.sortedBy { it.endMs }.map { com.snapfast.app.domain.FastResult(it.targetHours, it.hours) }, s.pregnantOrBf, gentle)
    }
    fun acceptAdaptation(a: com.snapfast.app.domain.Adaptation) = updateSettings { it.copy(protocolId = a.toProtocol ?: it.protocolId, adaptSnoozeDay = LocalDate.now().toEpochDay()) }
    fun snoozeAdaptation() = updateSettings { it.copy(adaptSnoozeDay = LocalDate.now().toEpochDay()) }
}
