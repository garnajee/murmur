package dev.cleanvoice.cleanvoice_ai.audio

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import androidx.core.content.ContextCompat
import java.io.BufferedOutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread
import kotlin.math.abs
import kotlin.math.sqrt

class PcmRecorder(private val context: Context) {
    private val recording = AtomicBoolean(false)
    private var audioRecord: AudioRecord? = null
    private var writerThread: Thread? = null
    private var outputFile: File? = null
    @Volatile private var captureError: Exception? = null

    val isRecording: Boolean
        get() = recording.get()

    @Synchronized
    fun start(onAmplitude: (Float) -> Unit): File {
        check(!recording.get()) { "A recording is already in progress." }
        check(
            ContextCompat.checkSelfPermission(context, Manifest.permission.RECORD_AUDIO) ==
                PackageManager.PERMISSION_GRANTED,
        ) { "Microphone permission is required." }

        val minimumBuffer = AudioRecord.getMinBufferSize(
            SAMPLE_RATE,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT,
        )
        check(minimumBuffer > 0) { "This device cannot capture 16 kHz PCM audio." }

        val recorder = AudioRecord(
            MediaRecorder.AudioSource.VOICE_RECOGNITION,
            SAMPLE_RATE,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT,
            maxOf(minimumBuffer * 2, SAMPLE_RATE),
        )
        check(recorder.state == AudioRecord.STATE_INITIALIZED) {
            recorder.release()
            "Unable to initialize the microphone."
        }

        val directory = File(context.cacheDir, "recordings").apply { mkdirs() }
        val file = File(directory, "cleanvoice-${System.currentTimeMillis()}.wav")
        FileOutputStream(file).use { it.write(ByteArray(WAV_HEADER_BYTES)) }

        outputFile = file
        audioRecord = recorder
        captureError = null
        try {
            recorder.startRecording()
            check(recorder.recordingState == AudioRecord.RECORDSTATE_RECORDING) {
                "Unable to start the microphone."
            }
        } catch (error: Exception) {
            recorder.release()
            audioRecord = null
            outputFile = null
            file.delete()
            throw error
        }
        recording.set(true)

        writerThread = thread(name = "CleanVoicePcmWriter", start = true) {
            try {
                writePcm(recorder, file, onAmplitude)
            } catch (error: Exception) {
                captureError = error
            }
        }
        return file
    }

    @Synchronized
    fun stop(): File {
        check(recording.get()) { "No recording is in progress." }
        recording.set(false)
        runCatching { audioRecord?.stop() }
        writerThread?.join(3_000)
        val writerStopped = writerThread?.isAlive != true
        audioRecord?.release()
        audioRecord = null
        writerThread = null

        val file = checkNotNull(outputFile) { "Recording output was lost." }
        outputFile = null
        if (!writerStopped || captureError != null) {
            file.delete()
            throw IllegalStateException("Microphone capture failed. Please try again.", captureError)
        }
        writeWavHeader(file)
        return file
    }

    private fun writePcm(
        recorder: AudioRecord,
        file: File,
        onAmplitude: (Float) -> Unit,
    ) {
        // 512 samples at 16 kHz gives the UI a fresh value every 32 ms. The
        // AudioRecord's own buffer remains large enough to absorb scheduler jitter.
        val samples = ShortArray(METER_FRAME_SAMPLES)
        val pcmBytes = ByteArray(METER_FRAME_SAMPLES * BYTES_PER_SAMPLE)
        val meter = VoiceLevelMeter()
        BufferedOutputStream(FileOutputStream(file, true)).use { output ->
            while (recording.get()) {
                val count = recorder.read(samples, 0, samples.size, AudioRecord.READ_BLOCKING)
                if (count < 0) {
                    if (recording.get()) error("Microphone read failed ($count).")
                    break
                }
                if (count == 0) continue

                var sumSquares = 0.0
                var peak = 0
                for (index in 0 until count) {
                    val sample = samples[index].toInt()
                    val byteIndex = index * BYTES_PER_SAMPLE
                    pcmBytes[byteIndex] = (sample and 0xff).toByte()
                    pcmBytes[byteIndex + 1] = ((sample ushr 8) and 0xff).toByte()
                    val magnitude = abs(sample)
                    if (magnitude > peak) peak = magnitude
                    val normalized = sample / PCM_FULL_SCALE
                    sumSquares += normalized * normalized
                }
                output.write(pcmBytes, 0, count * BYTES_PER_SAMPLE)
                val rms = sqrt(sumSquares / count).toFloat()
                onAmplitude(meter.update(rms, peak / PCM_FULL_SCALE.toFloat()))
            }
            output.flush()
        }
    }

    private fun writeWavHeader(file: File) {
        val dataSize = (file.length() - WAV_HEADER_BYTES).coerceAtLeast(0)
        val header = ByteBuffer.allocate(WAV_HEADER_BYTES).order(ByteOrder.LITTLE_ENDIAN)
        header.put("RIFF".toByteArray(Charsets.US_ASCII))
        header.putInt((dataSize + 36).toInt())
        header.put("WAVE".toByteArray(Charsets.US_ASCII))
        header.put("fmt ".toByteArray(Charsets.US_ASCII))
        header.putInt(16)
        header.putShort(1)
        header.putShort(CHANNELS.toShort())
        header.putInt(SAMPLE_RATE)
        header.putInt(SAMPLE_RATE * CHANNELS * BYTES_PER_SAMPLE)
        header.putShort((CHANNELS * BYTES_PER_SAMPLE).toShort())
        header.putShort(BITS_PER_SAMPLE.toShort())
        header.put("data".toByteArray(Charsets.US_ASCII))
        header.putInt(dataSize.toInt())

        RandomAccessFile(file, "rw").use { output ->
            output.seek(0)
            output.write(header.array())
        }
    }

    companion object {
        const val SAMPLE_RATE = 16_000
        private const val CHANNELS = 1
        private const val BITS_PER_SAMPLE = 16
        private const val BYTES_PER_SAMPLE = BITS_PER_SAMPLE / 8
        private const val WAV_HEADER_BYTES = 44
        private const val METER_FRAME_SAMPLES = 512
        private const val PCM_FULL_SCALE = 32_768.0
    }
}
