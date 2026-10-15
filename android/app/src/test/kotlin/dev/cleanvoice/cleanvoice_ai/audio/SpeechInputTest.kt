package dev.cleanvoice.cleanvoice_ai.audio

import org.junit.Assert.*
import org.junit.Test

class SpeechInputTest {
    @Test(expected = IllegalArgumentException::class)
    fun silenceIsNotSentToWhisper() {
        SpeechInput.prepare(FloatArray(16_000))
    }

    @Test(expected = IllegalArgumentException::class)
    fun accidentalTapDoesNotProduceATranscript() {
        SpeechInput.prepare(FloatArray(100) { 0.1f })
    }

    @Test
    fun shortSpeechIsPreservedAndPadded() {
        val samples = FloatArray(8_000) { if (it % 2 == 0) 0.01f else -0.01f }
        val prepared = SpeechInput.prepare(samples)
        assertEquals(16_000, prepared.size)
        assertArrayEquals(samples, prepared.copyOfRange(0, samples.size), 0f)
        assertTrue(prepared.drop(samples.size).all { it == 0f })
    }

    @Test
    fun longQuietSpeechIsUnchanged() {
        val samples = FloatArray(32_000) { if (it % 2 == 0) 0.0002f else -0.0002f }
        assertSame(samples, SpeechInput.prepare(samples))
    }

    @Test(expected = IllegalArgumentException::class)
    fun punctuationOnlyWhisperPlaceholderIsRejected() {
        SpeechInput.requireSpokenText("  ...  ")
    }

    @Test
    fun frenchSpeechIsTrimmedAndPreserved() {
        assertEquals(
            "Écoutez-moi : j’ai 2 questions.",
            SpeechInput.requireSpokenText("  Écoutez-moi : j’ai 2 questions.  "),
        )
    }
}
