package com.sakina.sakina_adhan

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.provider.OpenableColumns
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import java.net.HttpURLConnection
import java.net.URL
import kotlin.math.PI
import kotlin.math.exp
import kotlin.math.sin

/**
 * Native Android audio engine supporting:
 * - Real local MP3/WAV playback via MediaPlayer with volume control
 * - Built-in offline harmonic chime WAV synthesis (works immediately without internet)
 * - Direct MP3 downloading into app private storage
 * - Copying user-picked audio files into persistent app storage
 */
class AudioPlayerHelper(private val context: Context) {

    private var player: MediaPlayer? = null

    private fun audioDir(): File {
        val dir = File(context.filesDir, "sakina_audio")
        if (!dir.exists()) dir.mkdirs()
        return dir
    }

    fun play(filePath: String?, toneKey: String, volume: Float) {
        stop()
        val targetFile = if (!filePath.isNullOrEmpty() && File(filePath).exists()) {
            File(filePath)
        } else {
            ensureBuiltInToneWav(toneKey)
        }

        try {
            val mp = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build()
                )
                setDataSource(targetFile.absolutePath)
                val v = volume.coerceIn(0.05f, 1.0f)
                setVolume(v, v)
                setOnCompletionListener { stop() }
                prepare()
                start()
            }
            player = mp
        } catch (_: Exception) {
            stop()
        }
    }

    fun stop() {
        player?.let { mp ->
            try {
                if (mp.isPlaying) mp.stop()
            } catch (_: Exception) {
            }
            try {
                mp.release()
            } catch (_: Exception) {
            }
        }
        player = null
    }

    fun downloadAudio(trackId: String, urlStr: String): String? {
        return try {
            val url = URL(urlStr)
            val conn = (url.openConnection() as HttpURLConnection).apply {
                connectTimeout = 15000
                readTimeout = 25000
                setRequestProperty("User-Agent", "SakinaAdhanAndroid/2.0.0")
            }
            if (conn.responseCode != HttpURLConnection.HTTP_OK) return null
            val outFile = File(audioDir(), "$trackId.mp3")
            conn.inputStream.use { input ->
                FileOutputStream(outFile).use { output ->
                    input.copyTo(output)
                }
            }
            if (outFile.length() > 512) outFile.absolutePath else null
        } catch (_: Exception) {
            null
        }
    }

    fun copyPickedUri(uri: Uri): Pair<String, String>? {
        return try {
            var displayName = "ملف صوتي مخصص.mp3"
            context.contentResolver.query(uri, null, null, null, null)?.use { cursor ->
                val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (idx >= 0 && cursor.moveToFirst()) {
                    displayName = cursor.getString(idx) ?: displayName
                }
            }
            val safeExt = if (displayName.lowercase().endsWith(".wav")) "wav" else "mp3"
            val outFile = File(audioDir(), "custom_${System.currentTimeMillis()}.$safeExt")
            context.contentResolver.openInputStream(uri)?.use { input ->
                FileOutputStream(outFile).use { output ->
                    input.copyTo(output)
                }
            }
            val cleanTitle = displayName.substringBeforeLast('.')
            Pair(cleanTitle, outFile.absolutePath)
        } catch (_: Exception) {
            null
        }
    }

    /**
     * Synthesizes a calm, serene harmonic WAV chime file once and caches it locally
     * so offline alerts always play pleasant real audio even without downloaded MP3s.
     */
    private fun ensureBuiltInToneWav(toneKey: String): File {
        val file = File(audioDir(), "builtin_$toneKey.wav")
        if (file.exists() && file.length() > 1000) return file

        val sampleRate = 22050
        val notes = when (toneKey) {
            "adhan_chime" -> listOf(
                Pair(440.0, 0.45),
                Pair(554.37, 0.45),
                Pair(659.25, 0.55),
                Pair(880.0, 0.90)
            )
            "prayer_dhikr" -> listOf(
                Pair(523.25, 0.35),
                Pair(659.25, 0.40),
                Pair(783.99, 0.70)
            )
            else -> listOf(
                Pair(587.33, 0.30),
                Pair(783.99, 0.55)
            )
        }

        val pcm = ByteArrayOutputStream()
        for ((freq, durationSec) in notes) {
            val count = (sampleRate * durationSec).toInt()
            for (i in 0 until count) {
                val t = i.toDouble() / sampleRate
                val attack = (t / 0.02).coerceAtMost(1.0)
                val decay = exp(-3.2 * t)
                val wave = (0.72 * sin(2.0 * PI * freq * t) +
                    0.28 * sin(2.0 * PI * freq * 2.0 * t)) * attack * decay
                val sample = (wave * 24000.0).toInt().coerceIn(-32767, 32767)
                pcm.write(sample and 0xFF)
                pcm.write((sample shr 8) and 0xFF)
            }
        }

        val data = pcm.toByteArray()
        FileOutputStream(file).use { out ->
            out.write(buildWavHeader(data.size, sampleRate))
            out.write(data)
        }
        return file
    }

    private fun buildWavHeader(dataSize: Int, sampleRate: Int): ByteArray {
        val totalDataLen = dataSize + 36
        val byteRate = sampleRate * 2
        val header = ByteArray(44)
        fun writeStr(offset: Int, s: String) {
            for (i in s.indices) header[offset + i] = s[i].code.toByte()
        }
        fun writeInt(offset: Int, v: Int) {
            header[offset] = (v and 0xFF).toByte()
            header[offset + 1] = ((v shr 8) and 0xFF).toByte()
            header[offset + 2] = ((v shr 16) and 0xFF).toByte()
            header[offset + 3] = ((v shr 24) and 0xFF).toByte()
        }
        fun writeShort(offset: Int, v: Int) {
            header[offset] = (v and 0xFF).toByte()
            header[offset + 1] = ((v shr 8) and 0xFF).toByte()
        }

        writeStr(0, "RIFF")
        writeInt(4, totalDataLen)
        writeStr(8, "WAVE")
        writeStr(12, "fmt ")
        writeInt(16, 16)
        writeShort(20, 1) // PCM
        writeShort(22, 1) // Mono
        writeInt(24, sampleRate)
        writeInt(28, byteRate)
        writeShort(32, 2) // Block align
        writeShort(34, 16) // Bits per sample
        writeStr(36, "data")
        writeInt(40, dataSize)
        return header
    }
}
