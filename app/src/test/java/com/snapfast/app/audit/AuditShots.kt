package com.snapfast.app.audit

import android.content.Intent
import androidx.activity.ComponentActivity
import androidx.compose.material3.Surface
import androidx.test.core.app.ApplicationProvider
import com.github.takahirom.roborazzi.*
import com.snapfast.app.MainActivity
import com.snapfast.app.SnapFastApp
import com.snapfast.app.ai.MealEstimate
import com.snapfast.app.ai.MealItem
import com.snapfast.app.ui.*
import com.snapfast.app.ui.theme.SnapFastTheme
import androidx.activity.compose.setContent
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import android.os.Looper
import androidx.compose.foundation.layout.padding
import androidx.compose.ui.unit.dp

/** JVM UI audit screenshots (no emulator). Run the AuditShots unit test; PNGs land in docs/audit. */
@OptIn(ExperimentalRoborazziApi::class)
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [34], qualifiers = "w411dp-h891dp-xhdpi", application = AuditApp::class)
class AuditShots {
    private val app get() = ApplicationProvider.getApplicationContext<SnapFastApp>()
    private fun out(n: String) = "../docs/audit/$n.png"
    private fun settle() { repeat(8) { Shadows.shadowOf(Looper.getMainLooper()).idleFor(java.time.Duration.ofMillis(500)) } }

    private fun shot(name: String, route: String?, mode: String, onboarded: Boolean = true, fastH: Double? = 9.5) {
        app.settings.update { it.copy(onboarded = onboarded, medAck = true, quizDone = true, theme = mode,
            activeFastStart = fastH?.let { h -> System.currentTimeMillis() - (h * 3_600_000).toLong() } ?: it.activeFastStart) }
        val i = Intent(app, MainActivity::class.java).apply { route?.let { putExtra("sf_route", it) } }
        com.snapfast.app.debugRoute = route
        val c = Robolectric.buildActivity(MainActivity::class.java, i).setup()
        settle()
        captureScreenRoboImage(out("${name}_$mode"))
        c.pause().stop().destroy()
    }
    private fun compose(name: String, mode: String, pad: Boolean = true, body: @androidx.compose.runtime.Composable (MainViewModel) -> Unit) {
        app.settings.update { it.copy(onboarded = true, medAck = true, quizDone = true, theme = mode, activeFastStart = System.currentTimeMillis() - 34_200_000L) }
        val c = Robolectric.buildActivity(ComponentActivity::class.java).setup()
        val vm = MainViewModel(app)
        c.get().setContent { SnapFastTheme(mode) { Surface { if (pad) androidx.compose.foundation.layout.Column(androidx.compose.ui.Modifier.padding(16.dp)) { body(vm) } else body(vm) } } }
        settle()
        captureScreenRoboImage(out("${name}_$mode"))
        c.pause().stop().destroy()
    }
    private val modes = listOf("light", "dark")

    @Test fun today() = modes.forEach { shot("01_today", null, it) }
    @Test fun timer() = modes.forEach { m -> compose("02_timer", m, pad = false) { vm -> TimerScreen(vm, {}) } }
    @Test fun journal() = modes.forEach { m -> compose("03_journal", m, pad = false) { vm -> SnapScreen(vm, {}) } }
    @Test fun me() = modes.forEach { m -> compose("05_me_garden", m, pad = false) { vm -> ProgressScreen(vm, {}) } }
    @Test fun settings() = modes.forEach { m -> compose("06_settings", m, pad = false) { vm -> SettingsScreen(vm, {}, {}) } }
    @Test fun onboarding() = modes.forEach { shot("07_onboarding", null, it, onboarded = false) }
    @Test fun snapResult() = modes.forEach { m -> compose("04_snap_result", m) { vm ->
        SnapQuick(vm, MealEstimate(listOf(MealItem("Chicken biryani", 350, 610, 28f, 70f, 22f), MealItem("Raita", 100, 70, 4f, 6f, 3f)),
            confidence = 0.62f, labels = listOf("biryani"), source = "on-device"), null, onRetake = {}) } }
    @Test fun paywall() = modes.forEach { m -> compose("08_paywall", m) { vm -> PaywallDialog(vm, {}, {}) } }
}

/** Test app: initialises a test WorkManager before the real app schedules its reminders. */
class AuditApp : SnapFastApp() {
    override fun onCreate() {
        androidx.work.testing.WorkManagerTestInitHelper.initializeTestWorkManager(this,
            androidx.work.Configuration.Builder().setExecutor(androidx.work.testing.SynchronousExecutor()).build())
        super.onCreate()
    }
}
