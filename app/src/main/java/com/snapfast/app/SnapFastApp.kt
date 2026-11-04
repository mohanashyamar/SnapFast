package com.snapfast.app

import android.app.Application
import com.snapfast.app.ai.CloudNutritionAnalyzer
import com.snapfast.app.ai.MealAnalyzer
import com.snapfast.app.ai.OnDeviceMealAnalyzer
import com.snapfast.app.billing.BillingManager
import com.snapfast.app.billing.ClientTrustVerifier
import com.snapfast.app.billing.HttpPurchaseVerifier
import com.snapfast.app.data.SettingsStore
import com.snapfast.app.data.SnapFastDb
import com.snapfast.app.reminders.Reminders
import kotlinx.coroutines.launch

/** Manual DI container. */
open class SnapFastApp : Application() {
    lateinit var db: SnapFastDb; private set
    lateinit var settings: SettingsStore; private set
    lateinit var billing: BillingManager; private set
    lateinit var appearance: com.snapfast.app.data.AppearanceStore; private set
    val appScope = kotlinx.coroutines.CoroutineScope(kotlinx.coroutines.SupervisorJob() + kotlinx.coroutines.Dispatchers.Default)
    private lateinit var onDevice: OnDeviceMealAnalyzer

    lateinit var cloud: CloudNutritionAnalyzer; private set
    val health by lazy { com.snapfast.app.health.HealthSync(this) }

    lateinit var gemini: com.snapfast.app.ai.GeminiVisionAnalyzer; private set
    val analyzer: MealAnalyzer
        get() = when (settings.state.value.analyzer) { "cloud" -> cloud; "gemini" -> gemini; else -> onDevice }

    override fun onCreate() {
        super.onCreate()
        L10n.ctx = L10n.wrap(this)
        db = SnapFastDb.create(this)
        settings = SettingsStore(this)
        appearance = com.snapfast.app.data.AppearanceStore(this, appScope)
        appScope.launch {
            runCatching { com.snapfast.app.domain.CuisineDb.load(assets.open("dishes.json").bufferedReader().use { it.readText() },
                runCatching { assets.open("regional_dishes.json").bufferedReader().use { it.readText() } }.getOrNull()) }
            launch { settings.state.collect { s ->
                com.snapfast.app.domain.FoodPrefs.selected = s.foodPrefs; com.snapfast.app.domain.FoodPrefs.custom = s.foodPrefsSet
                com.snapfast.app.domain.CuisineDb.regionPicks = s.regions } }
            appearance.state.collect { com.snapfast.app.ai.FoodDb.cuisine = effectiveCuisine(it.cuisine) }
        }
        if (!BuildConfig.MOCK_BILLING) settings.update { it.copy(mockBilling = false) }
        val verifier = if (BuildConfig.VERIFY_URL.startsWith("https://")) HttpPurchaseVerifier(BuildConfig.VERIFY_URL) else ClientTrustVerifier
        billing = BillingManager(this, settings, verifier).also { it.connect() }
        onDevice = OnDeviceMealAnalyzer(this)
        cloud = CloudNutritionAnalyzer(this, BuildConfig.NUTRITION_API_URL, BuildConfig.NUTRITION_API_KEY, onDevice)
        gemini = com.snapfast.app.ai.GeminiVisionAnalyzer(this, { settings.state.value.geminiKey.ifBlank { BuildConfig.GEMINI_API_KEY } },
            BuildConfig.GEMINI_MODEL, onDevice) { com.snapfast.app.ai.FoodDb.cuisine }
        com.snapfast.app.security.FirebaseGate.init(this)
        if (com.snapfast.app.security.FirebaseGate.configured) appScope.launch { com.snapfast.app.security.FirebaseGate.anonymousUid() }
        Reminders.ensureChannel(this)
        com.snapfast.app.reminders.TrialReminder.schedule(this)
        com.snapfast.app.reminders.RefreshWorker.schedule(this)
        com.snapfast.app.reminders.OngoingTimer.refresh(this)
    }

    /** "" = auto (device locale/region), "all" = no filter, else a cuisine id. */
    fun effectiveCuisine(pref: String): String? = when (pref) {
        "" -> com.snapfast.app.domain.CuisineDb.defaultFor(java.util.Locale.getDefault())
        "all" -> null
        else -> pref
    }
}
