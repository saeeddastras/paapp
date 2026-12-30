package com.sdco.app.paapp.alarm

import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.core.app.NotificationCompat
import com.sdco.app.paapp.R

class NativeAlarmService : Service() {
    companion object {
        private const val AUTO_STOP_MS = 120_000L
        private const val WAKE_LOCK_TIMEOUT_MS = 180_000L
        private const val DEFAULT_FOREGROUND_ID = 42001
        const val ACTION_ALARM_STOPPED_UI = "com.sdco.app.paapp.alarm.ACTION_ALARM_STOPPED_UI"
    }

    private var mediaPlayer: MediaPlayer? = null
    private var vibrator: Vibrator? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private val handler = Handler(Looper.getMainLooper())
    private var currentAlarmId: Int = DEFAULT_FOREGROUND_ID

    private val autoStopRunnable = Runnable {
        stopAlarmAndSelf()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val action = intent?.action ?: NativeAlarmScheduler.ACTION_TRIGGER_ALARM
        if (action == NativeAlarmScheduler.ACTION_STOP_ALARM) {
            stopAlarmAndSelf()
            return START_NOT_STICKY
        }

        val alarmId = intent?.getIntExtra(
            NativeAlarmScheduler.EXTRA_ALARM_ID,
            DEFAULT_FOREGROUND_ID,
        ) ?: DEFAULT_FOREGROUND_ID
        val title = intent?.getStringExtra(NativeAlarmScheduler.EXTRA_ALARM_TITLE)
            ?: "یادآور حسابداری شخصی"
        val body = intent?.getStringExtra(NativeAlarmScheduler.EXTRA_ALARM_BODY)
            ?: "موعد یادآوری ثبت‌شده فرا رسید."
        val payload = intent?.getStringExtra(NativeAlarmScheduler.EXTRA_ALARM_PAYLOAD)

        currentAlarmId = if (alarmId > 0) alarmId else DEFAULT_FOREGROUND_ID
        NativeAlarmScheduler.ensureAlarmChannel(applicationContext)

        val fullScreenIntent = Intent(this, AlarmActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP,
            )
            putExtra(NativeAlarmScheduler.EXTRA_ALARM_ID, currentAlarmId)
            putExtra(NativeAlarmScheduler.EXTRA_ALARM_TITLE, title)
            putExtra(NativeAlarmScheduler.EXTRA_ALARM_BODY, body)
            putExtra(NativeAlarmScheduler.EXTRA_ALARM_PAYLOAD, payload)
        }
        val piFlags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val fullScreenPi = PendingIntent.getActivity(
            this,
            901,
            fullScreenIntent,
            piFlags,
        )

        val stopIntent = Intent(this, NativeAlarmReceiver::class.java).apply {
            this.action = NativeAlarmScheduler.ACTION_STOP_ALARM
            putExtra(NativeAlarmScheduler.EXTRA_ALARM_ID, currentAlarmId)
        }
        val stopPi = PendingIntent.getBroadcast(
            this,
            902,
            stopIntent,
            piFlags,
        )

        val snoozeIntent = Intent(this, NativeAlarmReceiver::class.java).apply {
            this.action = NativeAlarmScheduler.ACTION_SNOOZE_ALARM
            putExtra(NativeAlarmScheduler.EXTRA_ALARM_ID, currentAlarmId)
            putExtra(NativeAlarmScheduler.EXTRA_ALARM_TITLE, title)
            putExtra(NativeAlarmScheduler.EXTRA_ALARM_BODY, body)
            putExtra(NativeAlarmScheduler.EXTRA_ALARM_PAYLOAD, payload)
        }
        val snoozePi = PendingIntent.getBroadcast(
            this,
            903,
            snoozeIntent,
            piFlags,
        )

        val notification = NotificationCompat.Builder(this, NativeAlarmScheduler.ALARM_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(fullScreenPi)
            .setFullScreenIntent(fullScreenPi, true)
            .addAction(0, "توقف آلارم", stopPi)
            .addAction(0, "تعویق ۱۰ دقیقه", snoozePi)
            .build()

        startForeground(currentAlarmId, notification)

        acquireWakeLock()
        startRinging()
        startVibrating()

        handler.removeCallbacks(autoStopRunnable)
        handler.postDelayed(autoStopRunnable, AUTO_STOP_MS)

        // Attempt to bring up the full-screen alarm immediately on unlocked screens.
        try {
            startActivity(fullScreenIntent)
        } catch (_: Exception) {
        }

        return START_NOT_STICKY
    }

    private fun acquireWakeLock() {
        try {
            if (wakeLock == null) {
                val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                wakeLock = pm.newWakeLock(
                    PowerManager.PARTIAL_WAKE_LOCK,
                    "paapp:alarm_ringing_wakelock",
                )
            }
            if (wakeLock?.isHeld == false) {
                wakeLock?.acquire(WAKE_LOCK_TIMEOUT_MS)
            }
        } catch (_: Exception) {
        }
    }

    private fun resolveAlarmUri(): Uri? {
        return RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
    }

    private fun startRinging() {
        stopRinging()
        val uri = resolveAlarmUri() ?: return
        try {
            val attributes = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            mediaPlayer = MediaPlayer().apply {
                setAudioAttributes(attributes)
                setDataSource(applicationContext, uri)
                isLooping = true
                prepare()
                start()
            }
        } catch (_: Exception) {
            stopRinging()
        }
    }

    private fun stopRinging() {
        try {
            mediaPlayer?.let { mp ->
                if (mp.isPlaying) {
                    mp.stop()
                }
                mp.reset()
                mp.release()
            }
        } catch (_: Exception) {
        } finally {
            mediaPlayer = null
        }
    }

    private fun startVibrating() {
        stopVibrating()
        val pattern = longArrayOf(0, 750, 450, 750, 450)
        try {
            vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                vm.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }

            if (vibrator?.hasVibrator() != true) return

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val effect = VibrationEffect.createWaveform(pattern, 0)
                val attrs = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
                @Suppress("DEPRECATION")
                vibrator?.vibrate(effect, attrs)
            } else {
                @Suppress("DEPRECATION")
                vibrator?.vibrate(pattern, 0)
            }
        } catch (_: Exception) {
        }
    }

    private fun stopVibrating() {
        try {
            vibrator?.cancel()
        } catch (_: Exception) {
        } finally {
            vibrator = null
        }
    }

    private fun stopAlarmAndSelf() {
        handler.removeCallbacks(autoStopRunnable)
        stopRinging()
        stopVibrating()
        try {
            if (wakeLock?.isHeld == true) {
                wakeLock?.release()
            }
        } catch (_: Exception) {
        }
        sendBroadcast(Intent(ACTION_ALARM_STOPPED_UI).setPackage(packageName))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        stopSelf()
    }

    override fun onDestroy() {
        handler.removeCallbacks(autoStopRunnable)
        stopRinging()
        stopVibrating()
        try {
            if (wakeLock?.isHeld == true) {
                wakeLock?.release()
            }
        } catch (_: Exception) {
        }
        super.onDestroy()
    }
}
