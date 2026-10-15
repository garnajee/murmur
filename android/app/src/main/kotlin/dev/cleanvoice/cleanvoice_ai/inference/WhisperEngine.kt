package dev.cleanvoice.cleanvoice_ai.inference

import java.io.File
import dev.cleanvoice.cleanvoice_ai.audio.SpeechInput

class WhisperEngine {
    fun prepare(model: File): Boolean {
        if (!isAvailable || !model.isFile) return false
        return prepareNative(model.absolutePath)
    }

    fun transcribe(model: File, audio: FloatArray, language: String): String {
        check(isAvailable) { "The whisper.cpp native runtime is unavailable." }
        require(model.exists()) { "Whisper model is not installed." }
        require(audio.isNotEmpty()) { "The recording contains no audio." }
        return SpeechInput.requireSpokenText(
            transcribeNative(model.absolutePath, SpeechInput.prepare(audio), language),
        )
    }

    private external fun prepareNative(modelPath: String): Boolean

    private external fun transcribeNative(
        modelPath: String,
        pcm: FloatArray,
        language: String,
    ): String

    companion object {
        val isAvailable: Boolean by lazy {
            runCatching {
                System.loadLibrary("cleanvoice_whisper")
                true
            }.getOrDefault(false)
        }
    }
}
