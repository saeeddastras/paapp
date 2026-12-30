package com.sdco.app.paapp.alarm

import android.app.Activity
import android.app.KeyguardManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.content.ContextCompat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class AlarmActivity : Activity() {
    private var alarmId: Int = 0
    private var alarmTitle: String = "یادآور حسابداری شخصی"
    private var alarmBody: String = "موعد یادآوری ثبت‌شده فرا رسید."
    private var alarmPayload: String? = null

    private val stopUiReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            finish()
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableShowOverLockscreen()
        readExtras(intent)
        buildContentView()

        val filter = IntentFilter(NativeAlarmService.ACTION_ALARM_STOPPED_UI)
        ContextCompat.registerReceiver(
            this,
            stopUiReceiver,
            filter,
            ContextCompat.RECEIVER_NOT_EXPORTED,
        )
    }

    override fun onNewIntent(intent: Intent?) {
        super.onNewIntent(intent)
        if (intent != null) {
            readExtras(intent)
            buildContentView()
        }
    }

    override fun onDestroy() {
        try {
            unregisterReceiver(stopUiReceiver)
        } catch (_: Exception) {
        }
        super.onDestroy()
    }

    private fun readExtras(intent: Intent) {
        alarmId = intent.getIntExtra(NativeAlarmScheduler.EXTRA_ALARM_ID, 0)
        alarmTitle = intent.getStringExtra(NativeAlarmScheduler.EXTRA_ALARM_TITLE)
            ?: "یادآور حسابداری شخصی"
        alarmBody = intent.getStringExtra(NativeAlarmScheduler.EXTRA_ALARM_BODY)
            ?: "موعد یادآوری ثبت‌شده فرا رسید."
        alarmPayload = intent.getStringExtra(NativeAlarmScheduler.EXTRA_ALARM_PAYLOAD)
    }

    private fun enableShowOverLockscreen() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
            val km = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
            km.requestDismissKeyguard(this, null)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD,
            )
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    private fun dp(value: Int): Int = TypedValue.applyDimension(
        TypedValue.COMPLEX_UNIT_DIP,
        value.toFloat(),
        resources.displayMetrics,
    ).toInt()

    private fun buildContentView() {
        val bgGradient = GradientDrawable(
            GradientDrawable.Orientation.TOP_BOTTOM,
            intArrayOf(
                Color.parseColor("#182E24"),
                Color.parseColor("#111D18"),
            ),
        )

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            background = bgGradient
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            setPadding(dp(24), dp(56), dp(24), dp(40))
        }

        val timeText = SimpleDateFormat("HH:mm", Locale.US).format(Date())
        val clockView = TextView(this).apply {
            text = timeText
            setTextColor(Color.parseColor("#D5EADF"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 52f)
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            gravity = Gravity.CENTER
        }
        root.addView(clockView)

        val iconBg = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setColor(Color.parseColor("#2A4D3E"))
        }
        val iconView = ImageView(this).apply {
            setImageResource(android.R.drawable.ic_lock_idle_alarm)
            setColorFilter(Color.parseColor("#88D4AE"))
            background = iconBg
            setPadding(dp(22), dp(22), dp(22), dp(22))
        }
        val iconParams = LinearLayout.LayoutParams(dp(96), dp(96)).apply {
            topMargin = dp(28)
            bottomMargin = dp(24)
        }
        root.addView(iconView, iconParams)

        val badgeView = TextView(this).apply {
            text = "آلارم سررسید"
            setTextColor(Color.parseColor("#88D4AE"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            gravity = Gravity.CENTER
        }
        root.addView(badgeView)

        val titleView = TextView(this).apply {
            text = alarmTitle
            setTextColor(Color.parseColor("#F3F8F5"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 22f)
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            gravity = Gravity.CENTER
        }
        val titleParams = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT,
        ).apply {
            topMargin = dp(10)
        }
        root.addView(titleView, titleParams)

        val bodyView = TextView(this).apply {
            text = alarmBody
            setTextColor(Color.parseColor("#B9CBC0"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            gravity = Gravity.CENTER
            setLineSpacing(dp(4).toFloat(), 1.1f)
        }
        val bodyParams = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT,
        ).apply {
            topMargin = dp(12)
        }
        root.addView(bodyView, bodyParams)

        val spacer = View(this)
        root.addView(
            spacer,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                0,
                1f,
            ),
        )

        val snoozeBg = GradientDrawable().apply {
            cornerRadius = dp(16).toFloat()
            setColor(Color.parseColor("#243A31"))
            setStroke(dp(1), Color.parseColor("#4D7563"))
        }
        val snoozeButton = Button(this).apply {
            text = "تعویق ۱۰ دقیقه"
            isAllCaps = false
            setTextColor(Color.parseColor("#E6F2EC"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            background = snoozeBg
            setOnClickListener {
                NativeAlarmScheduler.scheduleSnooze(
                    context = applicationContext,
                    originalId = alarmId,
                    title = alarmTitle,
                    body = alarmBody,
                    payload = alarmPayload,
                )
                stopAlarmAndFinish()
            }
        }
        val snoozeParams = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            dp(54),
        ).apply {
            bottomMargin = dp(12)
        }
        root.addView(snoozeButton, snoozeParams)

        val stopBg = GradientDrawable().apply {
            cornerRadius = dp(16).toFloat()
            setColor(Color.parseColor("#73B894"))
        }
        val stopButton = Button(this).apply {
            text = "توقف آلارم"
            isAllCaps = false
            setTextColor(Color.parseColor("#0F2117"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            background = stopBg
            setOnClickListener {
                stopAlarmAndFinish()
            }
        }
        val stopParams = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            dp(56),
        )
        root.addView(stopButton, stopParams)

        setContentView(root)
    }

    private fun stopAlarmAndFinish() {
        val stopIntent = Intent(applicationContext, NativeAlarmService::class.java).apply {
            action = NativeAlarmScheduler.ACTION_STOP_ALARM
            putExtra(NativeAlarmScheduler.EXTRA_ALARM_ID, alarmId)
        }
        startService(stopIntent)
        finish()
    }
}
