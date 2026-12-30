package com.sdco.app.paapp.backup

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.PowerManager
import java.util.concurrent.Executors

private val backupExecutor = Executors.newSingleThreadExecutor()

class DailyBackupReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val appContext = context.applicationContext
        if (!BackupManager.isAutoBackupEnabled(appContext)) {
            BackupManager.cancelScheduledBackup(appContext)
            return
        }

        // Immediately schedule tomorrow's 23:30 run before doing work so a
        // failure or process kill can never break the daily chain.
        BackupManager.scheduleNextDailyBackup(appContext)

        val pendingResult = goAsync()
        val pm = appContext.getSystemService(Context.POWER_SERVICE) as PowerManager
        val wakeLock = pm.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "paapp:daily_backup_wakelock",
        )
        wakeLock.acquire(120_000L)

        backupExecutor.execute {
            try {
                BackupManager.performBackup(appContext, trigger = "auto")
            } finally {
                try {
                    if (wakeLock.isHeld) {
                        wakeLock.release()
                    }
                } catch (_: Exception) {
                }
                pendingResult.finish()
            }
        }
    }
}

class BackupBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED ||
            action == Intent.ACTION_TIME_CHANGED ||
            action == Intent.ACTION_TIMEZONE_CHANGED ||
            action == "android.intent.action.QUICKBOOT_POWERON" ||
            action == "com.htc.intent.action.QUICKBOOT_POWERON"
        ) {
            val appContext = context.applicationContext
            if (BackupManager.isAutoBackupEnabled(appContext)) {
                BackupManager.scheduleNextDailyBackup(appContext)
            }
        }
    }
}
