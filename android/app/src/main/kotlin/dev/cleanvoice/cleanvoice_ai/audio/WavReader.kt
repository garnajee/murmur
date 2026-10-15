package dev.cleanvoice.cleanvoice_ai.audio

import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder

object WavReader {
    fun readMonoPcm16(file: File): FloatArray {
        require(file.exists()) { "Audio file does not exist: ${file.path}" }
        require(file.length() >= HEADER_BYTES) { "Audio file has no valid WAV header." }

        RandomAccessFile(file, "r").use { input ->
            val header = ByteArray(HEADER_BYTES)
            input.readFully(header)
            require(String(header, 0, 4, Charsets.US_ASCII) == "RIFF") {
                "Only RIFF WAV audio is supported."
            }
            require(String(header, 8, 4, Charsets.US_ASCII) == "WAVE") {
                "Only WAV audio is supported."
            }

            val format = ByteBuffer.wrap(header).order(ByteOrder.LITTLE_ENDIAN)
            require(format.getShort(22).toInt() == 1) { "Audio must be mono." }
            require(format.getInt(24) == PcmRecorder.SAMPLE_RATE) { "Audio must be 16 kHz." }
            require(format.getShort(34).toInt() == 16) { "Audio must use signed PCM 16-bit samples." }

            val data = ByteArray((file.length() - HEADER_BYTES).toInt())
            input.readFully(data)
            val samples = FloatArray(data.size / 2)
            val buffer = ByteBuffer.wrap(data).order(ByteOrder.LITTLE_ENDIAN)
            for (index in samples.indices) {
                samples[index] = buffer.short / 32768f
            }
            return samples
        }
    }

    private const val HEADER_BYTES = 44
}

