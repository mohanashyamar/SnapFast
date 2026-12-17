package com.snapfast.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.res.ColorStateList
import android.content.res.Configuration
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Small 2x1 card. The chronometer ticks on its own. A one-shot alarm refreshes
 * the stage word at the next window or stage boundary.
 */
class FastingWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val views = WidgetRender.bind(context, widgetData, R.layout.fasting_widget, wide = false)
        appWidgetIds.forEach { appWidgetManager.updateAppWidget(it, views) }
    }
}

/** Medium 4x2 card. Same data, more room for the stage and the action. */
class FastingWidgetMedium : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val views = WidgetRender.bind(context, widgetData, R.layout.fasting_widget_medium, wide = true)
        appWidgetIds.forEach { appWidgetManager.updateAppWidget(it, views) }
    }
}

class WidgetRefresh : android.content.BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        WidgetRender.refresh(context)
    }
}

internal object WidgetMath {
    /** Must match WidgetBoard.chronometerBase in Dart. */
    fun chronometerBase(nowElapsed: Long, nowWall: Long, anchorWall: Long, countDown: Boolean): Long {
        return if (countDown) nowElapsed + (anchorWall - nowWall) else nowElapsed - (nowWall - anchorWall)
    }
}

private object WidgetRender {
    private const val slate = 0xFF6B7785.toInt()

    fun bind(context: Context, prefs: SharedPreferences, layout: Int, wide: Boolean): RemoteViews {
        val views = RemoteViews(context.packageName, layout)
        val state = prefs.string("state", "Fasting")
        val stage = prefs.string("stage", "")
        val clock = prefs.string("clock", "")
        val showClock = prefs.flag("showClock")
        val countDown = prefs.flag("countDown")
        val anchor = prefs.long("anchorMs")
        val action = prefs.string("action", "start")
        val label = if (wide) prefs.string("actionLabel", "Start fast") else prefs.string("actionShort", "Start")
        val tone = prefs.string("tone", "live")
        val spoken = prefs.string("spoken", state)
        val slateTone = tone == "missed" || tone == "locked"

        views.setTextViewText(R.id.widget_state, state)
        views.setTextViewText(R.id.widget_stage, stage)
        views.setViewVisibility(R.id.widget_stage, if (stage.isEmpty()) View.GONE else View.VISIBLE)
        views.setTextViewText(R.id.widget_action, label)
        views.setContentDescription(R.id.widget_root, spoken)

        val night = context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
        val accent = prefs.color(if (night) "accentDark" else "accentLight")
        val accentInk = prefs.color(if (night) "inkDark" else "inkLight")
        if (slateTone) {
            views.setTextColor(R.id.widget_state, slate)
            views.setTextColor(R.id.widget_stage, slate)
            views.setTextColor(R.id.widget_action, slate)
            views.setTextColor(R.id.widget_clock, slate)
        } else {
            val ink = ink(context)
            views.setTextColor(R.id.widget_state, ink)
            views.setTextColor(R.id.widget_stage, ink)
            views.setTextColor(R.id.widget_clock, ink)
            views.setTextColor(R.id.widget_action, if (accentInk != 0) accentInk else ink)
            if (accent != 0 && Build.VERSION.SDK_INT >= 31) {
                views.setColorStateList(R.id.widget_action, "setBackgroundTintList", ColorStateList.valueOf(accent))
            }
        }

        if (showClock && anchor > 0L) {
            val base = WidgetMath.chronometerBase(
                SystemClock.elapsedRealtime(),
                System.currentTimeMillis(),
                anchor,
                countDown,
            )
            views.setViewVisibility(R.id.widget_clock, View.VISIBLE)
            views.setChronometer(R.id.widget_clock, base, "%s", true)
            views.setChronometerCountDown(R.id.widget_clock, countDown)
        } else {
            views.setChronometer(R.id.widget_clock, SystemClock.elapsedRealtime(), "%s", false)
            views.setViewVisibility(R.id.widget_clock, View.GONE)
        }

        val uri = if (action == "open") null else Uri.parse("snapfast://confirm?action=$action")
        views.setOnClickPendingIntent(R.id.widget_action, open(context, uri, if (action == "end") 2 else 1))
        views.setOnClickPendingIntent(R.id.widget_root, open(context, null, 0))
        schedule(context, prefs.long("refreshAtMs"))
        return views
    }

    fun refresh(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        for (type in listOf(FastingWidget::class.java, FastingWidgetMedium::class.java)) {
            val component = ComponentName(context, type)
            val ids = manager.getAppWidgetIds(component)
            if (ids.isEmpty()) continue
            val intent = Intent(context, type).apply {
                action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
            }
            context.sendBroadcast(intent)
        }
    }

    private fun ink(context: Context): Int {
        val night = context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
        return if (night) 0xFFF2F5F7.toInt() else 0xFF12161C.toInt()
    }

    private fun open(context: Context, uri: Uri?, request: Int): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            if (uri != null) data = uri
        }
        return PendingIntent.getActivity(
            context,
            request,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun schedule(context: Context, atWallMs: Long) {
        val alarm = context.getSystemService(AlarmManager::class.java) ?: return
        val intent = Intent(context, WidgetRefresh::class.java).setAction("com.snapfast.app.WIDGET_REFRESH")
        val pending = PendingIntent.getBroadcast(
            context,
            41,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        if (atWallMs <= System.currentTimeMillis() + 15_000L) {
            alarm.cancel(pending)
            return
        }
        alarm.setAndAllowWhileIdle(AlarmManager.RTC, atWallMs, pending)
    }
}

private fun SharedPreferences.string(key: String, fallback: String): String {
    return try {
        getString(key, null) ?: fallback
    } catch (_: ClassCastException) {
        fallback
    }
}

private fun SharedPreferences.flag(key: String): Boolean {
    if (!contains(key)) return false
    return try {
        getBoolean(key, false)
    } catch (_: ClassCastException) {
        getString(key, "false") == "true"
    }
}

private fun SharedPreferences.color(key: String): Int {
    if (!contains(key)) return 0
    return try {
        getInt(key, 0)
    } catch (_: ClassCastException) {
        try {
            getLong(key, 0L).toInt()
        } catch (_: ClassCastException) {
            getString(key, "0")?.toLongOrNull()?.toInt() ?: 0
        }
    }
}

private fun SharedPreferences.long(key: String): Long {
    if (!contains(key)) return 0L
    return try {
        getLong(key, 0L)
    } catch (_: ClassCastException) {
        try {
            getInt(key, 0).toLong()
        } catch (_: ClassCastException) {
            getString(key, "0")?.toLongOrNull() ?: 0L
        }
    }
}
