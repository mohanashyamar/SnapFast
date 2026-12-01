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
    // v1.2: small (2x1) and medium (3x2) layouts in sky colours.
    override val sizeMode: SizeMode = SizeMode.Responsive(setOf(androidx.compose.ui.unit.DpSize(120.dp, 80.dp), androidx.compose.ui.unit.DpSize(250.dp, 140.dp)))

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val s = (context.applicationContext as SnapFastApp).settings.state.value
        val st = FastingEngine.status(s)
        val title = context.getString(if (st.inEatingWindow) R.string.eating_window_open else R.string.fasting)
        val until = st.nextChange?.let { context.getString(R.string.widget_until, it.format(DateTimeFormatter.ofPattern("HH:mm"))) } ?: ""
        val pct = (st.progress.coerceIn(0f, 1f) * 100).toInt()
        // v1.0: static persona stage image (Glance is not an animation surface). Gentle/ED mode: no percentage.
        val persona = com.snapfast.app.domain.Personas.resolve(s, false)
        val bmp = android.graphics.Bitmap.createBitmap(160, 160, android.graphics.Bitmap.Config.ARGB_8888)
        com.snapfast.app.ui.art.PersonaPainter.drawPublic(android.graphics.Canvas(bmp), persona, 160f, 160f,
            com.snapfast.app.ui.art.ArtColors(0xFF9CCC65.toInt(), 0xFF80CBC4.toInt(), 0xFFFFCC80.toInt(), 0xFF263238.toInt(), 0xFFFFFFFF.toInt()),
            if (st.inEatingWindow) 0f else st.progress, resting = false)
        val gentle = s.edSafeguard
        val stageDesc = context.getString(com.snapfast.app.ui.v10StageRes(com.snapfast.app.domain.Personas.stage(st.progress)))
        provideContent { Content(title, until, if (gentle) Protocol.of(s.protocolId).id else "${Protocol.of(s.protocolId).id} · $pct%", st.inEatingWindow, bmp, stageDesc) }
    }

    @Composable
    private fun Content(title: String, until: String, sub: String, eating: Boolean, art: android.graphics.Bitmap, artDesc: String) {
        val medium = LocalSize.current.height >= 140.dp
        val cream = ColorProvider(Color(0xFFFFF7E8))
        val bg = if (eating) ImageProvider(R.drawable.widget_sky_day) else ImageProvider(R.drawable.widget_sky_night)
        Box(GlanceModifier.fillMaxSize().background(bg).cornerRadius(28.dp).clickable(actionStartActivity<MainActivity>())) {
            if (medium) Column(GlanceModifier.fillMaxSize().padding(16.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    androidx.glance.Image(ImageProvider(art), artDesc, GlanceModifier.size(64.dp))
                    Spacer(GlanceModifier.width(12.dp))
                    Column {
                        Text(title, style = TextStyle(color = cream, fontSize = 18.sp, fontWeight = FontWeight.Bold))
                        Text(sub, style = TextStyle(color = ColorProvider(Color(0xCCFFF7E8)), fontSize = 14.sp))
                    }
                }
                Spacer(GlanceModifier.defaultWeight())
                Text(until, style = TextStyle(color = cream, fontSize = 30.sp))
                Text(artDesc, style = TextStyle(color = ColorProvider(Color(0xCCFFF7E8)), fontSize = 14.sp))
            } else Column(GlanceModifier.fillMaxSize().padding(12.dp)) {
                Text(title, style = TextStyle(color = cream, fontSize = 16.sp, fontWeight = FontWeight.Bold))
                Text(until, style = TextStyle(color = cream, fontSize = 22.sp))
                Text(sub, style = TextStyle(color = ColorProvider(Color(0xCCFFF7E8)), fontSize = 12.sp))
            }
        }
    }
}

class FastingWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = FastingWidget()
}
