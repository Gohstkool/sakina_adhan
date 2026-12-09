package com.sakina.sakina_adhan

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val channelName = "com.sakina.sakina_adhan/floating_overlay"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasPermission" -> {
                        val granted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            Settings.canDrawOverlays(this)
                        } else {
                            true
                        }
                        result.success(granted)
                    }

                    "requestPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
                            !Settings.canDrawOverlays(this)
                        ) {
                            val intent = Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName")
                            )
                            startActivity(intent)
                        }
                        result.success(null)
                    }

                    "showOverlay", "updateOverlay" -> {
                        val granted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            Settings.canDrawOverlays(this)
                        } else {
                            true
                        }
                        if (!granted) {
                            result.success(false)
                            return@setMethodCallHandler
                        }

                        val prayer = call.argument<String>("prayerName") ?: "الصلاة"
                        val countdown = call.argument<String>("countdown") ?: "00:00:00"
                        val opacity = (call.argument<Double>("opacity") ?: 0.94).toFloat()
                        val urgent = call.argument<Boolean>("urgent") ?: false

                        val serviceIntent = Intent(this, FloatingClockService::class.java).apply {
                            action = FloatingClockService.ACTION_UPDATE
                            putExtra(FloatingClockService.EXTRA_PRAYER, prayer)
                            putExtra(FloatingClockService.EXTRA_COUNTDOWN, countdown)
                            putExtra(FloatingClockService.EXTRA_OPACITY, opacity)
                            putExtra(FloatingClockService.EXTRA_URGENT, urgent)
                        }

                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(serviceIntent)
                        } else {
                            startService(serviceIntent)
                        }
                        result.success(true)
                    }

                    "hideOverlay" -> {
                        stopService(Intent(this, FloatingClockService::class.java))
                        result.success(null)
                    }

                    else -> result.notImplemented()
                }
            }
    }
}
