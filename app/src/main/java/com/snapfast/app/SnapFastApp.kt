package com.snapfast.app

import android.app.Application
import com.snapfast.app.ai.CloudMealAnalyzerStub
import com.snapfast.app.ai.MealAnalyzer
import com.snapfast.app.ai.OnDeviceMealAnalyzer
import com.snapfast.app.billing.BillingManager
import com.snapfast.app.data.SettingsStore
import com.snapfast.app.data.SnapFastDb
import com.snapfast.app.reminders.Reminders

/** Manual DI container. */
class SnapFastApp : Application() {
    lateinit var db: SnapFastDb; private set
    lateinit var settings: SettingsStore; private set
    lateinit var billing: BillingManager; private set
    private lateinit var onDevice: OnDeviceMealAnalyzer

    val analyzer: MealAnalyzer
        get() = if (settings.state.value.analyzer == "cloud_stub") CloudMealAnalyzerStub(onDevice) else onDevice

    override fun onCreate() {
        super.onCreate()
        db = SnapFastDb.create(this)
        settings = SettingsStore(this)
        if (!BuildConfig.MOCK_BILLING) settings.update { it.copy(mockBilling = false) }
        billing = BillingManager(this, settings).also { it.connect() }
        onDevice = OnDeviceMealAnalyzer(this)
        Reminders.ensureChannel(this)
    }
}
