package com.snapfast.app

import android.app.Application
import com.snapfast.app.ai.GeminiVisionAnalyzer
import com.snapfast.app.ai.GrokVisionAnalyzer
import com.snapfast.app.ai.MealAnalyzer
import com.snapfast.app.ai.MealJpeg
import com.snapfast.app.ai.OnDeviceMealAnalyzer
import com.snapfast.app.ai.RoutingMealAnalyzer
import com.snapfast.app.ai.VisionProxyClient
import com.snapfast.app.ai.HttpVisionTransport
import com.snapfast.app.ai.DeviceNetwork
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

    lateinit var grok: GrokVisionAnalyzer; private set
    val health by lazy { com.snapfast.app.health.HealthSync(this) }

    lateinit var gemini: GeminiVisionAnalyzer; private set
    val analyzer: MealAnalyzer
        get() = RoutingMealAnalyzer(
            mode = { settings.state.value.analyzer },
            grok = grok,
            gemini = gemini,
            geminiDirect = { gemini.directKey },
            onDevice = onDevice,
            allowOnDevice = BuildConfig.DEBUG,
        )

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
        val jpeg: suspend (android.net.Uri) -> ByteArray = { MealJpeg.encode(this, it) }
        val online = { DeviceNetwork.isOnline(this) }
        val proxy = VisionProxyClient(
            url = BuildConfig.NUTRITION_API_URL,
            proxyKey = BuildConfig.NUTRITION_API_KEY,
            extraHeaders = { visionHeaders() },
            transport = HttpVisionTransport(),
            online = online,
            jpeg = jpeg,
            cuisine = { com.snapfast.app.ai.FoodDb.cuisine },
        )
        grok = GrokVisionAnalyzer(proxy)
        gemini = GeminiVisionAnalyzer(
            keyProvider = { settings.state.value.geminiKey.ifBlank { BuildConfig.GEMINI_API_KEY } },
            model = BuildConfig.GEMINI_MODEL,
            cuisine = { com.snapfast.app.ai.FoodDb.cuisine },
            proxy = proxy,
            online = online,
            jpeg = jpeg,
        )
        com.snapfast.app.security.FirebaseGate.init(this)
        if (com.snapfast.app.security.FirebaseGate.configured) appScope.launch { com.snapfast.app.security.FirebaseGate.anonymousUid() }
        Reminders.ensureChannel(this)
        com.snapfast.app.reminders.TrialReminder.schedule(this)
        com.snapfast.app.reminders.RefreshWorker.schedule(this)
        com.snapfast.app.reminders.OngoingTimer.refresh(this)
    }

    /** App Check token plus anonymous id. The vision proxy verifies these; the xAI key never ships in the app. */
    private suspend fun visionHeaders(): Map<String, String> {
        val headers = com.snapfast.app.security.FirebaseGate.requestHeaders().toMutableMap()
        com.snapfast.app.security.FirebaseGate.anonymousUid()?.let { headers["X-SnapFast-Uid"] = it }
        return headers
    }

    /** "" = auto (device locale/region), "all" = no filter, else a cuisine id. */
    fun effectiveCuisine(pref: String): String? = when (pref) {
        "" -> com.snapfast.app.domain.CuisineDb.defaultFor(java.util.Locale.getDefault())
        "all" -> null
        else -> pref
    }
}
