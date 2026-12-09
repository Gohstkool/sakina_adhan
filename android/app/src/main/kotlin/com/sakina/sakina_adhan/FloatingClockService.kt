package com.sakina.sakina_adhan

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.IBinder
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView
import kotlin.math.abs

/**
 * Native Android system-wide draggable floating countdown clock ("الزر العائم")
 * that stays visible over other apps using SYSTEM_ALERT_WINDOW.
 */
class FloatingClockService : Service() {

    companion object {
        const val ACTION_UPDATE = "com.sakina.sakina_adhan.ACTION_UPDATE_OVERLAY"
        const val EXTRA_PRAYER = "prayerName"
        const val EXTRA_COUNTDOWN = "countdown"
        const val EXTRA_OPACITY = "opacity"
        const val EXTRA_URGENT = "urgent"
        private const val CHANNEL_ID = "sakina_floating_clock_channel"
        private const val NOTIFICATION_ID = 4102
    }

    private lateinit var windowManager: WindowManager
    private var rootView: LinearLayout? = null
    private var prayerLabel: TextView? = null
    private var countdownLabel: TextView? = null
    private var layoutParams: WindowManager.LayoutParams? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        startForegroundNotification()
        attachOverlayView()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent != null) {
            val prayer = intent.getStringExtra(EXTRA_PRAYER) ?: "الصلاة"
            val countdown = intent.getStringExtra(EXTRA_COUNTDOWN) ?: "00:00:00"
            val opacity = intent.getFloatExtra(EXTRA_OPACITY, 0.94f).coerceIn(0.35f, 1.0f)
            val urgent = intent.getBooleanExtra(EXTRA_URGENT, false)
            updateView(prayer, countdown, opacity, urgent)
        }
        return START_STICKY
    }

    private fun startForegroundNotification() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "الزر العائم لمواقيت الصلاة",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "يعرض الوقت المتبقي للأذان فوق التطبيقات"
            }
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }

        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            launchIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        val notification = builder
            .setContentTitle("سكينة — الزر العائم نشط")
            .setContentText("عرض الوقت المتبقي على الأذان")
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .build()

        startForeground(NOTIFICATION_ID, notification)
    }

    private fun attachOverlayView() {
        val density = resources.displayMetrics.density
        val padH = (14 * density).toInt()
        val padV = (8 * density).toInt()

        val bg = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = 999f
            setColor(Color.parseColor("#EE0F172A"))
            setStroke((2 * density).toInt(), Color.parseColor("#14B8A6"))
        }

        val container = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            background = bg
            setPadding(padH, padV, padH, padV)
            elevation = 8 * density
        }

        val pLabel = TextView(this).apply {
            text = "الصلاة القادمة"
            setTextColor(Color.parseColor("#CBD5E1"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f)
            gravity = Gravity.CENTER
        }

        val cLabel = TextView(this).apply {
            text = "00:00:00"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
            gravity = Gravity.CENTER
        }

        container.addView(pLabel)
        container.addView(cLabel)

        val overlayType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            overlayType,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = (18 * density).toInt()
            y = (140 * density).toInt()
        }

        var initialX = 0
        var initialY = 0
        var touchX = 0f
        var touchY = 0f
        var moved = false

        container.setOnTouchListener { _, event ->
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    initialX = params.x
                    initialY = params.y
                    touchX = event.rawX
                    touchY = event.rawY
                    moved = false
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = (event.rawX - touchX).toInt()
                    val dy = (event.rawY - touchY).toInt()
                    if (abs(dx) > 6 || abs(dy) > 6) moved = true
                    params.x = initialX + dx
                    params.y = initialY + dy
                    windowManager.updateViewLayout(container, params)
                    true
                }
                MotionEvent.ACTION_UP -> {
                    if (!moved) {
                        val launch = packageManager.getLaunchIntentForPackage(packageName)
                        launch?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        if (launch != null) startActivity(launch)
                    }
                    true
                }
                else -> false
            }
        }

        rootView = container
        prayerLabel = pLabel
        countdownLabel = cLabel
        layoutParams = params

        windowManager.addView(container, params)
    }

    private fun updateView(
        prayerName: String,
        countdown: String,
        opacity: Float,
        urgent: Boolean
    ) {
        prayerLabel?.text = "$prayerName بعد"
        countdownLabel?.text = countdown
        rootView?.alpha = opacity
        val bg = rootView?.background as? GradientDrawable
        val density = resources.displayMetrics.density
        bg?.setStroke(
            (2 * density).toInt(),
            Color.parseColor(if (urgent) "#F59E0B" else "#14B8A6")
        )
    }

    override fun onDestroy() {
        rootView?.let {
            try {
                windowManager.removeView(it)
            } catch (_: Exception) {
            }
        }
        rootView = null
        super.onDestroy()
    }
}
