package dev.cleanvoice.cleanvoice_ai.audio

import kotlin.math.abs
import kotlin.math.sqrt

object SpeechInput {
    // Reject empty captures / digital silence before loading or running the
    // model. This is deliberately not a noise gate for quiet speech.
    fun prepare(samples: FloatArray): FloatArray {
        require(samples.size >= 1_600) { "Enregistrement trop court. Maintenez le micro pendant votre phrase." }
        var energy = 0.0
        var peak = 0f
        for (sample in samples) {
            require(sample.isFinite()) { "Invalid microphone samples." }
            energy += sample.toDouble() * sample
            peak = maxOf(peak, abs(sample))
        }
        require(peak > 0.0001f && sqrt(energy / samples.size) > 0.00001) {
            "Le microphone n’a capté aucun son. Vérifiez son autorisation et réessayez."
        }
        // Give short utterances enough trailing context without modifying
        // the recorded speech or trimming quiet consonants.
        return if (samples.size < 16_000) samples.copyOf(16_000) else samples
    }

    // Whisper can emit punctuation-only placeholders such as "..." for
    // ambient noise. They are not speech and must never become a RAW result.
    fun requireSpokenText(transcript: String): String {
        val trimmed = transcript.trim()
        require(trimmed.any(Char::isLetterOrDigit)) {
            "Aucune parole détectée. Vérifiez le microphone et la langue."
        }
        return trimmed
    }
}
