package com.sakina.sakina_adhan

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {

    private val overlayChannel = "com.sakina.sakina_adhan/floating_overlay"
    private val audioChannel = "com.sakina.sakina_adhan/audio"
    private val pickAudioRequestCode = 9241

    private lateinit var audioHelper: AudioPlayerHelper
    private val ioExecutor = Executors.newSingleThreadExecutor()
    private var pendingPickResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        audioHelper = AudioPlayerHelper(this)

        // 1. Floating Clock Overlay MethodChannel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, overlayChannel)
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

        // 2. Native Audio Playback, Download & Picker MethodChannel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, audioChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "play" -> {
                        val filePath = call.argument<String>("filePath")
                        val toneKey = call.argument<String>("toneKey") ?: "gentle"
                        val volume = (call.argument<Double>("volume") ?: 1.0).toFloat()
                        audioHelper.play(filePath, toneKey, volume)
                        result.success(null)
                    }

                    "stop" -> {
                        audioHelper.stop()
                        result.success(null)
                    }

                    "downloadAudio" -> {
                        val id = call.argument<String>("id") ?: ""
                        val url = call.argument<String>("url") ?: ""
                        if (id.isEmpty() || url.isEmpty()) {
                            result.success(null)
                            return@setMethodCallHandler
                        }
                        ioExecutor.execute {
                            val saved = audioHelper.downloadAudio(id, url)
                            runOnUiThread { result.success(saved) }
                        }
                    }

                    "pickAudioFile" -> {
                        pendingPickResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "audio/*"
                        }
                        startActivityForResult(intent, pickAudioRequestCode)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == pickAudioRequestCode) {
            val cb = pendingPickResult
            pendingPickResult = null
            if (resultCode == Activity.RESULT_OK && data?.data != null) {
                val uri = data.data!!
                ioExecutor.execute {
                    val copied = audioHelper.copyPickedUri(uri)
                    runOnUiThread {
                        if (copied != null) {
                            cb?.success(mapOf("name" to copied.first, "path" to copied.second))
                        } else {
                            cb?.success(null)
                        }
                    }
                }
            } else {
                cb?.success(null)
            }
        }
    }

    override fun onDestroy() {
        if (::audioHelper.isInitialized) {
            audioHelper.stop()
        }
        ioExecutor.shutdownNow()
        super.onDestroy()
    }
}
