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

fun notify(ctx: Context, title: String, text: String, id: Int = 1, url: String? = null) {
    if (Build.VERSION.SDK_INT >= 33 &&
        ContextCompat.checkSelfPermission(ctx, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return
    val n = NotificationCompat.Builder(ctx, CHANNEL).setSmallIcon(R.drawable.ic_launcher_foreground)
        .setContentTitle(title).setContentText(text).setStyle(NotificationCompat.BigTextStyle().bigText(text)).setAutoCancel(true)
        .apply { url?.let { setContentIntent(android.app.PendingIntent.getActivity(ctx, id,
            android.content.Intent(android.content.Intent.ACTION_VIEW, android.net.Uri.parse(it)), android.app.PendingIntent.FLAG_IMMUTABLE)) } }
        .build()
    NotificationManagerCompat.from(ctx).notify(id, n)
}

/** v0.9.1: local reminder two days before a free trial ends (user can opt out in Settings). */
class TrialReminderWorker(ctx: Context, params: WorkerParameters) : CoroutineWorker(ctx, params) {
    override suspend fun doWork(): Result {
        val s = (applicationContext as SnapFastApp).settings.state.value
        if (!s.trialReminderOn || s.trialEndMs <= System.currentTimeMillis()) return Result.success()
        val date = com.snapfast.app.domain.Trust.dateLabel(s.trialEndMs)
        notify(applicationContext, applicationContext.getString(R.string.tr_notif_t), applicationContext.getString(R.string.tr_notif_b, date), id = 2,
            url = com.snapfast.app.domain.Trust.manageUrl(applicationContext.packageName, com.snapfast.app.billing.PREMIUM_SUB_ID))
        return Result.success()
    }
}

object TrialReminder {
    private const val NAME = "trial_reminder"
    fun schedule(ctx: Context) {
        val s = (ctx.applicationContext as SnapFastApp).settings.state.value
        val wm = WorkManager.getInstance(ctx)
        val delay = if (s.trialReminderOn) com.snapfast.app.domain.Trust.reminderDelay(s.trialEndMs, System.currentTimeMillis()) else null
        if (delay == null) { wm.cancelUniqueWork(NAME); return }
        wm.enqueueUniqueWork(NAME, ExistingWorkPolicy.REPLACE,
            OneTimeWorkRequestBuilder<TrialReminderWorker>().setInitialDelay(delay, TimeUnit.MILLISECONDS).build())
    }
}
