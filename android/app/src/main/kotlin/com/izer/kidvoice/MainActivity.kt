package com.izer.kidvoice

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.AudioTrack
import android.media.PlaybackParams
import android.media.MediaRecorder
import android.media.AudioManager
import android.os.Build
import android.os.Process
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.max

class MainActivity : FlutterActivity() {
    private val channelName = "com.izer.kidvoice/audio"
    private var engine: LiveVoiceEngine? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "start" -> {
                            val pitch = (call.argument<Double>("pitch") ?: 1.35).toFloat()
                            if (engine?.isRunning() == true) {
                                result.success(null)
                            } else {
                                val newEngine = LiveVoiceEngine()
                                newEngine.start(pitch)
                                engine = newEngine
                                result.success(null)
                            }
                        }
                        "setPitch" -> {
                            val pitch = (call.argument<Double>("pitch") ?: 1.35).toFloat()
                            engine?.setPitch(pitch)
                            result.success(null)
                        }
                        "stop" -> {
                            engine?.stop()
                            engine = null
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: SecurityException) {
                    result.error("MIC_PERMISSION", "إذن الميكروفون غير متاح.", null)
                } catch (e: Exception) {
                    result.error("AUDIO_ENGINE", e.localizedMessage ?: "تعذر تشغيل الصوت.", null)
                }
            }
    }

    override fun onDestroy() {
        engine?.stop()
        engine = null
        super.onDestroy()
    }

    private inner class LiveVoiceEngine {
        private val sampleRate = 48000
        private val running = AtomicBoolean(false)
        @Volatile private var pitchFactor = 1.35f
        private var recorder: AudioRecord? = null
        private var player: AudioTrack? = null
        private var worker: Thread? = null
        private val audioManager = getSystemService(AUDIO_SERVICE) as AudioManager
        private var previousMode = AudioManager.MODE_NORMAL

        fun isRunning(): Boolean = running.get()

        fun start(initialPitch: Float) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
                throw IllegalStateException("يتطلب التطبيق Android 6.0 أو أحدث.")
            }
            pitchFactor = initialPitch.coerceIn(1.0f, 1.65f)

            val inputMin = AudioRecord.getMinBufferSize(
                sampleRate,
                AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_16BIT
            )
            val outputMin = AudioTrack.getMinBufferSize(
                sampleRate,
                AudioFormat.CHANNEL_OUT_MONO,
                AudioFormat.ENCODING_PCM_16BIT
            )
            if (inputMin <= 0 || outputMin <= 0) {
                throw IllegalStateException("هذا الجهاز لا يوفر إعدادات صوت متوافقة.")
            }

            val inputBufferSize = max(inputMin * 2, 8192)
            val outputBufferSize = max(outputMin * 3, 12288)

            val inputFormat = AudioFormat.Builder()
                .setSampleRate(sampleRate)
                .setChannelMask(AudioFormat.CHANNEL_IN_MONO)
                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                .build()

            val outputFormat = AudioFormat.Builder()
                .setSampleRate(sampleRate)
                .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                .build()

            val newRecorder = AudioRecord.Builder()
                .setAudioSource(MediaRecorder.AudioSource.MIC)
                .setAudioFormat(inputFormat)
                .setBufferSizeInBytes(inputBufferSize)
                .build()

            val newPlayer = AudioTrack.Builder()
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_VOICE_COMMUNICATION)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build()
                )
                .setAudioFormat(outputFormat)
                .setBufferSizeInBytes(outputBufferSize)
                .setTransferMode(AudioTrack.MODE_STREAM)
                .build()

            if (newRecorder.state != AudioRecord.STATE_INITIALIZED ||
                newPlayer.state != AudioTrack.STATE_INITIALIZED) {
                newRecorder.release()
                newPlayer.release()
                throw IllegalStateException("تعذر تهيئة الميكروفون أو مخرج الصوت.")
            }

            recorder = newRecorder
            player = newPlayer

            try {
                previousMode = audioManager.mode
                audioManager.mode = AudioManager.MODE_IN_COMMUNICATION
                audioManager.isSpeakerphoneOn = false

                applyPitch()
                newRecorder.startRecording()
                newPlayer.play()
                running.set(true)

                worker = Thread({
                    Process.setThreadPriority(Process.THREAD_PRIORITY_AUDIO)
                    val buffer = ShortArray(2048)
                    while (running.get()) {
                        val count = newRecorder.read(buffer, 0, buffer.size)
                        if (count > 0 && running.get()) {
                            try {
                                applyPitch()
                                newPlayer.write(buffer, 0, count, AudioTrack.WRITE_BLOCKING)
                            } catch (_: IllegalStateException) {
                                running.set(false)
                            }
                        } else if (count < 0) {
                            running.set(false)
                        }
                    }
                }, "IzerLiveAudio").also { it.start() }
            } catch (e: Exception) {
                stop()
                throw e
            }
        }

        @Synchronized
        fun setPitch(value: Float) {
            pitchFactor = value.coerceIn(1.0f, 1.65f)
            applyPitch()
        }

        @Synchronized
        private fun applyPitch() {
            val track = player ?: return
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                track.playbackParams = PlaybackParams()
                    .setSpeed(1.0f)
                    .setPitch(pitchFactor)
                    .setAudioFallbackMode(PlaybackParams.AUDIO_FALLBACK_MODE_DEFAULT)
            }
        }

        fun stop() {
            running.set(false)
            try { recorder?.stop() } catch (_: Exception) {}
            try { player?.pause() } catch (_: Exception) {}
            try { player?.flush() } catch (_: Exception) {}

            try { worker?.join(700) } catch (_: InterruptedException) {
                Thread.currentThread().interrupt()
            }
            worker = null

            try { recorder?.release() } catch (_: Exception) {}
            try { player?.release() } catch (_: Exception) {}
            recorder = null
            player = null

            try {
                audioManager.isSpeakerphoneOn = false
                audioManager.mode = previousMode
            } catch (_: Exception) {}
        }
    }
}
