package com.snapfast.app.widget

import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.*
import androidx.glance.action.clickable
import androidx.glance.appwidget.*
import androidx.glance.action.actionStartActivity
import androidx.glance.layout.*
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import androidx.glance.unit.ColorProvider
import com.snapfast.app.MainActivity
import com.snapfast.app.R
import com.snapfast.app.SnapFastApp
import com.snapfast.app.domain.FastingEngine
import com.snapfast.app.domain.Protocol
import java.time.format.DateTimeFormatter

/**
 * Home-screen widget: current phase and when it changes. Glance widgets cannot tick every second,
 * so it shows the end time ("until 20:00") and refreshes on state changes + periodically.
 */
class FastingWidget : GlanceAppWidget() {
    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val s = (context.applicationContext as SnapFastApp).settings.state.value
        val st = FastingEngine.status(s)
        val title = context.getString(if (st.inEatingWindow) R.string.eating_window_open else R.string.fasting)
        val until = st.nextChange?.let { context.getString(R.string.widget_until, it.format(DateTimeFormatter.ofPattern("HH:mm"))) } ?: ""
        val pct = (st.progress.coerceIn(0f, 1f) * 100).toInt()
        provideContent { Content(title, until, "${Protocol.of(s.protocolId).id} · $pct%", st.inEatingWindow) }
    }

    @Composable
    private fun Content(title: String, until: String, sub: String, eating: Boolean) {
        val bg = if (eating) Color(0xFF0E7C66) else Color(0xFF263238)
        Column(GlanceModifier.fillMaxSize().background(bg).cornerRadius(16.dp).padding(12.dp)
            .clickable(actionStartActivity<MainActivity>())) {
            Text(title, style = TextStyle(color = ColorProvider(Color.White), fontSize = 16.sp, fontWeight = FontWeight.Bold))
            Text(until, style = TextStyle(color = ColorProvider(Color.White), fontSize = 22.sp))
            Text(sub, style = TextStyle(color = ColorProvider(Color(0xCCFFFFFF)), fontSize = 12.sp))
        }
    }
}

class FastingWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = FastingWidget()
}
