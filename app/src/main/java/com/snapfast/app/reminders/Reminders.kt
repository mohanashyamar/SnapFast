package com.snapfast.app.reminders

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import androidx.work.*
import com.snapfast.app.R
import com.snapfast.app.SnapFastApp
import com.snapfast.app.domain.FastingEngine
import java.time.Duration
import java.time.LocalDateTime
import java.util.concurrent.TimeUnit

private const val CHANNEL = "fasting"

class ReminderWorker(ctx: Context, params: WorkerParameters) : CoroutineWorker(ctx, params) {
    override suspend fun doWork(): Result {
        val app = applicationContext as SnapFastApp
        val s = app.settings.state.value
        if (!s.remindersOn) return Result.success()
        val st = FastingEngine.status(s)
        val text = if (st.inEatingWindow) applicationContext.getString(R.string.notif_open)
                   else applicationContext.getString(R.string.notif_fast)
        notify(applicationContext, applicationContext.getString(R.string.app_name), text)
        Reminders.scheduleNext(applicationContext)
        return Result.success()
    }
}

object Reminders {
    fun ensureChannel(ctx: Context) {
        if (Build.VERSION.SDK_INT >= 26) {
            val nm = ctx.getSystemService(NotificationManager::class.java)
            nm.createNotificationChannel(NotificationChannel(CHANNEL, ctx.getString(R.string.channel_reminders), NotificationManager.IMPORTANCE_DEFAULT))
        }
    }

    /** Schedules a one-off reminder at the next window open/close. */
    fun scheduleNext(ctx: Context) {
        val app = ctx.applicationContext as SnapFastApp
        val s = app.settings.state.value
        val wm = WorkManager.getInstance(ctx)
        if (!s.remindersOn) { wm.cancelUniqueWork("reminder"); return }
        val next = FastingEngine.status(s).nextChange ?: LocalDateTime.now().plusHours(24)
        val delay = Duration.between(LocalDateTime.now(), next).toMillis().coerceAtLeast(60_000)
        val req = OneTimeWorkRequestBuilder<ReminderWorker>().setInitialDelay(delay, TimeUnit.MILLISECONDS).build()
        wm.enqueueUniqueWork("reminder", ExistingWorkPolicy.REPLACE, req)
    }
}

fun notify(ctx: Context, title: String, text: String) {
    if (Build.VERSION.SDK_INT >= 33 &&
        ContextCompat.checkSelfPermission(ctx, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return
    val n = NotificationCompat.Builder(ctx, CHANNEL).setSmallIcon(R.drawable.ic_launcher_foreground)
        .setContentTitle(title).setContentText(text).setAutoCancel(true).build()
    NotificationManagerCompat.from(ctx).notify(1, n)
}
