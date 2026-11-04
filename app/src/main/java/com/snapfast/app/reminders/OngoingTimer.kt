package com.snapfast.app.reminders

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import androidx.glance.appwidget.updateAll
import androidx.work.*
import com.snapfast.app.MainActivity
import com.snapfast.app.R
import com.snapfast.app.SnapFastApp
import com.snapfast.app.domain.FastingEngine
import com.snapfast.app.widget.FastingWidget
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.concurrent.TimeUnit

/** Ongoing (low-importance) notification with a system countdown chronometer. No foreground service. */
object OngoingTimer {
    private const val CHANNEL = "timer"
    private const val ID = 2

    fun refresh(ctx: Context) {
        val app = ctx.applicationContext as SnapFastApp
        val s = app.settings.state.value
        val nm = NotificationManagerCompat.from(ctx)
        if (!s.ongoingNotification) { nm.cancel(ID); return }
        if (Build.VERSION.SDK_INT >= 33 &&
            ContextCompat.checkSelfPermission(ctx, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return
        if (Build.VERSION.SDK_INT >= 26) ctx.getSystemService(NotificationManager::class.java)
            .createNotificationChannel(NotificationChannel(CHANNEL, ctx.getString(R.string.ongoing_timer), NotificationManager.IMPORTANCE_LOW))
        val st = FastingEngine.status(s)
        val end = st.nextChange ?: return
        val endMs = end.atZone(ZoneId.systemDefault()).toInstant().toEpochMilli()
        val title = ctx.getString(if (st.inEatingWindow) R.string.eating_window_open else R.string.fasting)
        val pi = PendingIntent.getActivity(ctx, 0, Intent(ctx, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE)
        val n = NotificationCompat.Builder(ctx, CHANNEL).setSmallIcon(R.drawable.ic_launcher_foreground)
            .setContentTitle(title)
            .setContentText(ctx.getString(R.string.widget_until, end.format(DateTimeFormatter.ofPattern("HH:mm"))))
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC).setCategory(NotificationCompat.CATEGORY_PROGRESS)
            .setOngoing(true).setOnlyAlertOnce(true).setSilent(true).setContentIntent(pi)
            .setUsesChronometer(true).setChronometerCountDown(true).setWhen(endMs).setShowWhen(true)
            .apply { if (!s.edSafeguard) setProgress(100, (st.progress.coerceIn(0f, 1f) * 100).toInt(), false) }
            .build()
        nm.notify(ID, n)
    }
}

/** Every 15 min (WorkManager minimum): refresh the widget and the ongoing notification. */
class RefreshWorker(ctx: Context, p: WorkerParameters) : CoroutineWorker(ctx, p) {
    override suspend fun doWork(): Result {
        OngoingTimer.refresh(applicationContext)
        runCatching { FastingWidget().updateAll(applicationContext) }
        return Result.success()
    }
    companion object {
        fun schedule(ctx: Context) = WorkManager.getInstance(ctx).enqueueUniquePeriodicWork("refresh",
            ExistingPeriodicWorkPolicy.KEEP, PeriodicWorkRequestBuilder<RefreshWorker>(15, TimeUnit.MINUTES).build())
    }
}
