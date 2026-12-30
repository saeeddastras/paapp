package com.sdco.app.paapp.alarm

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.PowerManager
import androidx.core.content.ContextCompat

class NativeAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val appContext = context.applicationContext
        val action = intent?.action ?: return

        val alarmId = intent.getIntExtra(NativeAlarmScheduler.EXTRA_ALARM_ID, 0)
        val title = intent.getStringExtra(NativeAlarmScheduler.EXTRA_ALARM_TITLE)
            ?: "یادآور حسابداری شخصی"
        val body = intent.getStringExtra(NativeAlarmScheduler.EXTRA_ALARM_BODY)
            ?: "موعد یادآوری ثبت‌شده فرا رسید."
        val payload = intent.getStringExtra(NativeAlarmScheduler.EXTRA_ALARM_PAYLOAD)

        when (action) {
            NativeAlarmScheduler.ACTION_STOP_ALARM -> {
                val stopIntent = Intent(appContext, NativeAlarmService::class.java).apply {
                    this.action = NativeAlarmScheduler.ACTION_STOP_ALARM
                    putExtra(NativeAlarmScheduler.EXTRA_ALARM_ID, alarmId)
                }
                appContext.startService(stopIntent)
            }

            NativeAlarmScheduler.ACTION_SNOOZE_ALARM -> {
                NativeAlarmScheduler.scheduleSnooze(
                    context = appContext,
                    originalId = alarmId,
                    title = title,
                    body = body,
                    payload = payload,
                )
                val stopIntent = Intent(appContext, NativeAlarmService::class.java).apply {
                    this.action = NativeAlarmScheduler.ACTION_STOP_ALARM
                    putExtra(NativeAlarmScheduler.EXTRA_ALARM_ID, alarmId)
                }
                appContext.startService(stopIntent)
            }

            NativeAlarmScheduler.ACTION_TRIGGER_ALARM -> {
                val pm = appContext.getSystemService(Context.POWER_SERVICE) as PowerManager
                val wakeLock = pm.newWakeLock(
                    PowerManager.PARTIAL_WAKE_LOCK,
                    "paapp:alarm_receiver_wakelock",
                )
                wakeLock.acquire(15_000L)

                try {
                    NativeAlarmScheduler.removeFromStore(appContext, alarmId)
                    val serviceIntent = Intent(appContext, NativeAlarmService::class.java).apply {
                        this.action = NativeAlarmScheduler.ACTION_TRIGGER_ALARM
                        putExtra(NativeAlarmScheduler.EXTRA_ALARM_ID, alarmId)
                        putExtra(NativeAlarmScheduler.EXTRA_ALARM_TITLE, title)
                        putExtra(NativeAlarmScheduler.EXTRA_ALARM_BODY, body)
                        putExtra(NativeAlarmScheduler.EXTRA_ALARM_PAYLOAD, payload)
                    }
                    ContextCompat.startForegroundService(appContext, serviceIntent)
                } finally {
                    try {
                        if (wakeLock.isHeld) {
                            wakeLock.release()
                        }
                    } catch (_: Exception) {
                    }
                }
            }
        }
    }
}
