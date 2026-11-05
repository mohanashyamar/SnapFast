package com.snapfast.app.audit

import android.content.Intent
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.material3.Surface
import androidx.test.core.app.ApplicationProvider
import com.github.takahirom.roborazzi.*
import com.snapfast.app.MainActivity
import com.snapfast.app.SnapFastApp
import com.snapfast.app.ai.MealEstimate
import com.snapfast.app.ai.MealItem
import com.snapfast.app.ui.*
import com.snapfast.app.ui.theme.SnapFastTheme
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import android.os.Looper

/** Play Store phone screenshots, 1080x1920 (w360dp-h640dp at xxhdpi). Output: docs/store/phone/. */
@OptIn(ExperimentalRoborazziApi::class)
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [34], qualifiers = "w360dp-h640dp-xxhdpi", application = AuditApp::class)
class StoreShots {
    private val app get() = ApplicationProvider.getApplicationContext<SnapFastApp>()
    private fun out(n: String) = "../docs/store/phone/$n.png"
    private fun settle() { repeat(8) { Shadows.shadowOf(Looper.getMainLooper()).idleFor(java.time.Duration.ofMillis(500)) } }
    private fun screen(name: String, onboarded: Boolean) {
        app.settings.update { it.copy(onboarded = onboarded, medAck = true, quizDone = true, theme = "light", activeFastStart = System.currentTimeMillis() - 34_200_000L) }
        val c = Robolectric.buildActivity(MainActivity::class.java, Intent(app, MainActivity::class.java)).setup()
        settle(); captureScreenRoboImage(out(name)); c.pause().stop().destroy()
    }
    private fun compose(name: String, body: @androidx.compose.runtime.Composable (MainViewModel) -> Unit) {
        app.settings.update { it.copy(onboarded = true, medAck = true, quizDone = true, theme = "light", activeFastStart = System.currentTimeMillis() - 34_200_000L) }
        val c = Robolectric.buildActivity(ComponentActivity::class.java).setup()
        val vm = MainViewModel(app)
        c.get().setContent { SnapFastTheme("light") { Surface { body(vm) } } }
        settle(); captureScreenRoboImage(out(name)); c.pause().stop().destroy()
    }
    @Test fun s1() = screen("1_welcome", false)
    @Test fun s2() = screen("2_today", true)
    @Test fun s3() = compose("3_timer") { vm -> TimerV12(vm, {}, {}) }
    @Test fun s4() = compose("4_meal") { vm -> MealResultV12(vm, MealEstimate(listOf(MealItem("Rice and lentils", 300, 420, 16f, 70f, 8f), MealItem("Green salad", 80, 30, 1f, 5f, 0f)),
        confidence = 0.62f, labels = listOf("rice"), source = "on-device"), null, false, true, {}, {}, {}) }
    @Test fun s5() = compose("5_journey") { vm -> StagesJourneyV12(vm) {} }
    @Test fun s6() = compose("6_fast_done") { _ -> FastEndMoment(16.2, false, true) {} }
}
