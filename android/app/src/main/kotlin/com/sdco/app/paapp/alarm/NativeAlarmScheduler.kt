package com.sdco.app.paapp.alarm

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import com.sdco.app.paapp.MainActivity
import org.json.JSONArray
import org.json.JSONObject

data class NativeAlarmRecord(
    val id: Int,
    val title: String,
    val body: String,
    val triggerAtEpoch: Long,
    val payload: String?,
    val scope: String,
) {
    fun toJson(): JSONObject = JSONObject().apply {
        put("id", id)
        put("title", title)
        put("body", body)
        put("triggerAtEpoch", triggerAtEpoch)
        if (!payload.isNullOrEmpty()) {
            put("payload", payload)
        }
        put("scope", scope)
    }

    fun toMap(): Map<String, Any?> = mapOf(
        "id" to id,
        "title" to title,
        "body" to body,
        "triggerAtEpoch" to triggerAtEpoch,
        "payload" to payload,
        "scope" to scope,
    )

    companion object {
        fun fromJson(obj: JSONObject): NativeAlarmRecord? {
            val id = obj.optInt("id", Int.MIN_VALUE)
            val trigger = obj.optLong("triggerAtEpoch", 0L)
            if (id == Int.MIN_VALUE || trigger <= 0L) return null
            return NativeAlarmRecord(
                id = id,
                title = obj.optString("title", "یادآور حسابداری شخصی"),
                body = obj.optString("body", "موعد یادآوری ثبت‌شده فرا رسید."),
                triggerAtEpoch = trigger,
                payload = if (obj.has("payload") && !obj.isNull("payload")) {
                    obj.optString("payload")
                } else {
                    null
                },
                scope = obj.optString("scope", "default"),
            )
        }
    }
}

object NativeAlarmScheduler {
    const val PREFS_NAME = "paapp_native_alarms"
    const val KEY_ALARMS_JSON = "alarms_json"

    const val ALARM_CHANNEL_ID = "paapp_native_alarm_channel_v1"
    const val ALARM_CHANNEL_NAME = "آلارم‌های سررسید اقساط و چک"
    const val ALARM_CHANNEL_DESC =
        "پخش زنگ آلارم واقعی در زمان سررسید اقساط، قبوض، چک‌ها و بدهی اشخاص"

    const val ACTION_TRIGGER_ALARM = "com.sdco.app.paapp.alarm.ACTION_TRIGGER_ALARM"
    const val ACTION_STOP_ALARM = "com.sdco.app.paapp.alarm.ACTION_STOP_ALARM"
    const val ACTION_SNOOZE_ALARM = "com.sdco.app.paapp.alarm.ACTION_SNOOZE_ALARM"

    const val EXTRA_ALARM_ID = "alarm_id"
    const val EXTRA_ALARM_TITLE = "alarm_title"
    const val EXTRA_ALARM_BODY = "alarm_body"
    const val EXTRA_ALARM_PAYLOAD = "alarm_payload"
    const val EXTRA_ALARM_SCOPE = "alarm_scope"

    const val SNOOZE_MINUTES = 10
    private const val STALE_ALARM_MS = 2L * 60L * 60L * 1000L

    private val lock = Any()

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun ensureAlarmChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val channel = NotificationChannel(
            ALARM_CHANNEL_ID,
            ALARM_CHANNEL_NAME,
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = ALARM_CHANNEL_DESC
            // Audio is played continuously by NativeAlarmService on STREAM_ALARM
            // so Stop/Snooze silences it immediately with no double-sound.
            setSound(null, null)
            enableVibration(false)
            enableLights(true)
            setShowBadge(true)
            lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
            setBypassDnd(true)
        }
        manager.createNotificationChannel(channel)
    }

    fun canScheduleExactAlarms(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        return alarmManager.canScheduleExactAlarms()
    }

    fun canUseFullScreenIntent(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return true
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return manager.canUseFullScreenIntent()
    }

    fun scheduleAlarm(
        context: Context,
        record: NativeAlarmRecord,
    ): Boolean {
        val appContext = context.applicationContext
        val now = System.currentTimeMillis()
        if (record.triggerAtEpoch <= now) return false

        ensureAlarmChannel(appContext)
        val ok = registerWithAlarmManager(appContext, record)
        if (ok) {
            synchronized(lock) {
                val map = loadAllLocked(appContext)
                map[record.id] = record
                saveAllLocked(appContext, map)
            }
        }
        return ok
    }

    fun replaceScopedAlarms(
        context: Context,
        scope: String,
        newRecords: List<NativeAlarmRecord>,
    ): Int {
        val appContext = context.applicationContext
        ensureAlarmChannel(appContext)
        val now = System.currentTimeMillis()
        var scheduledCount = 0

        synchronized(lock) {
            val map = loadAllLocked(appContext)
            val toCancel = map.values.filter { it.scope == scope }.map { it.id }
            for (oldId in toCancel) {
                cancelWithAlarmManager(appContext, oldId)
                map.remove(oldId)
            }

            for (record in newRecords) {
                if (record.triggerAtEpoch <= now) continue
                val scoped = record.copy(scope = scope)
                if (registerWithAlarmManager(appContext, scoped)) {
                    map[scoped.id] = scoped
                    scheduledCount++
                }
            }
            saveAllLocked(appContext, map)
        }
        return scheduledCount
    }

    fun cancelAlarm(context: Context, id: Int): Boolean {
        val appContext = context.applicationContext
        cancelWithAlarmManager(appContext, id)
        synchronized(lock) {
            val map = loadAllLocked(appContext)
            val removed = map.remove(id) != null
            if (removed) {
                saveAllLocked(appContext, map)
            }
            return removed
        }
    }

    fun cancelAll(context: Context) {
        val appContext = context.applicationContext
        synchronized(lock) {
            val map = loadAllLocked(appContext)
            for (id in map.keys) {
                cancelWithAlarmManager(appContext, id)
            }
            map.clear()
            saveAllLocked(appContext, map)
        }
    }

    fun removeFromStore(context: Context, id: Int) {
        val appContext = context.applicationContext
        synchronized(lock) {
            val map = loadAllLocked(appContext)
            if (map.remove(id) != null) {
                saveAllLocked(appContext, map)
            }
        }
    }

    fun getScheduledAlarms(context: Context): List<NativeAlarmRecord> {
        val appContext = context.applicationContext
        val now = System.currentTimeMillis()
        synchronized(lock) {
            val map = loadAllLocked(appContext)
            val expiredIds = map.values
                .filter { it.triggerAtEpoch <= now - 10_000L }
                .map { it.id }
            if (expiredIds.isNotEmpty()) {
                for (id in expiredIds) {
                    map.remove(id)
                }
                saveAllLocked(appContext, map)
            }
            return map.values.sortedBy { it.triggerAtEpoch }
        }
    }

    fun rescheduleAll(context: Context) {
        val appContext = context.applicationContext
        ensureAlarmChannel(appContext)
        val now = System.currentTimeMillis()
        synchronized(lock) {
            val map = loadAllLocked(appContext)
            val updated = mutableMapOf<Int, NativeAlarmRecord>()
            for (record in map.values) {
                if (record.triggerAtEpoch <= now - STALE_ALARM_MS) {
                    continue
                }
                val target = if (record.triggerAtEpoch <= now) {
                    record.copy(triggerAtEpoch = now + 5_000L)
                } else {
                    record
                }
                if (registerWithAlarmManager(appContext, target)) {
                    updated[target.id] = target
                }
            }
            saveAllLocked(appContext, updated)
        }
    }

    fun scheduleSnooze(
        context: Context,
        originalId: Int,
        title: String,
        body: String,
        payload: String?,
        minutes: Int = SNOOZE_MINUTES,
    ): Boolean {
        val snoozeAt = System.currentTimeMillis() + minutes * 60_000L
        return scheduleAlarm(
            context,
            NativeAlarmRecord(
                id = originalId,
                title = title,
                body = body,
                triggerAtEpoch = snoozeAt,
                payload = payload,
                scope = "snooze",
            ),
        )
    }

    private fun registerWithAlarmManager(
        context: Context,
        record: NativeAlarmRecord,
    ): Boolean {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val triggerIntent = Intent(context, NativeAlarmReceiver::class.java).apply {
            action = ACTION_TRIGGER_ALARM
            putExtra(EXTRA_ALARM_ID, record.id)
            putExtra(EXTRA_ALARM_TITLE, record.title)
            putExtra(EXTRA_ALARM_BODY, record.body)
            putExtra(EXTRA_ALARM_PAYLOAD, record.payload)
            putExtra(EXTRA_ALARM_SCOPE, record.scope)
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            record.id,
            triggerIntent,
            flags,
        )

        val showIntent = Intent(context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val showPendingIntent = PendingIntent.getActivity(
            context,
            record.id,
            showIntent,
            flags,
        )

        return try {
            // setAlarmClock wakes device from deep Doze, bypasses OEM throttling,
            // shows alarm icon in status bar, and triggers reliably when app is closed.
            val info = AlarmManager.AlarmClockInfo(record.triggerAtEpoch, showPendingIntent)
            alarmManager.setAlarmClock(info, pendingIntent)
            true
        } catch (_: SecurityException) {
            try {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    record.triggerAtEpoch,
                    pendingIntent,
                )
                true
            } catch (_: SecurityException) {
                try {
                    alarmManager.setAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        record.triggerAtEpoch,
                        pendingIntent,
                    )
                    true
                } catch (_: Exception) {
                    false
                }
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun cancelWithAlarmManager(context: Context, id: Int) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val triggerIntent = Intent(context, NativeAlarmReceiver::class.java).apply {
            action = ACTION_TRIGGER_ALARM
        }
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            id,
            triggerIntent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
        ) ?: return
        try {
            alarmManager.cancel(pendingIntent)
            pendingIntent.cancel()
        } catch (_: Exception) {
        }
    }

    private fun loadAllLocked(context: Context): MutableMap<Int, NativeAlarmRecord> {
        val raw = prefs(context).getString(KEY_ALARMS_JSON, null) ?: return mutableMapOf()
        val result = mutableMapOf<Int, NativeAlarmRecord>()
        try {
            val array = JSONArray(raw)
            for (i in 0 until array.length()) {
                val obj = array.optJSONObject(i) ?: continue
                val record = NativeAlarmRecord.fromJson(obj) ?: continue
                result[record.id] = record
            }
        } catch (_: Exception) {
        }
        return result
    }

    private fun saveAllLocked(context: Context, map: Map<Int, NativeAlarmRecord>) {
        val array = JSONArray()
        for (record in map.values) {
            array.put(record.toJson())
        }
        prefs(context).edit().putString(KEY_ALARMS_JSON, array.toString()).apply()
    }
}
