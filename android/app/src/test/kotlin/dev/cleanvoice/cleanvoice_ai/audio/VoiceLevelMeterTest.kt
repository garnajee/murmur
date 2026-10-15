package dev.cleanvoice.cleanvoice_ai.audio

import org.junit.Assert.assertTrue
import org.junit.Test

class VoiceLevelMeterTest {
    @Test
    fun `steady microphone noise remains visually silent`() {
        val meter = VoiceLevelMeter()

        var level = 1f
        repeat(60) {
            level = meter.update(rms = 0.0003f, peak = 0.001f)
        }

        assertTrue("Expected silence near zero, got $level", level < 0.03f)
    }

    @Test
    fun `voice onset produces a strong attack in one frame`() {
        val meter = calibratedForQuietRoom()

        val level = meter.update(rms = 0.055f, peak = 0.18f)

        assertTrue("Expected an obvious voice attack, got $level", level > 0.55f)
    }

    @Test
    fun `voice envelope decays progressively instead of dropping abruptly`() {
        val meter = calibratedForQuietRoom()
        val loud = meter.update(rms = 0.055f, peak = 0.18f)
        val firstQuietFrame = meter.update(rms = 0.0003f, peak = 0.001f)
        var laterQuietFrame = firstQuietFrame
        repeat(4) {
            laterQuietFrame = meter.update(rms = 0.0003f, peak = 0.001f)
        }

        assertTrue(firstQuietFrame > 0f && firstQuietFrame < loud)
        assertTrue(laterQuietFrame > 0f && laterQuietFrame < firstQuietFrame)

        repeat(40) {
            laterQuietFrame = meter.update(rms = 0.0003f, peak = 0.001f)
        }
        assertTrue("Expected the released envelope to return to zero", laterQuietFrame < 0.03f)
    }

    private fun calibratedForQuietRoom(): VoiceLevelMeter = VoiceLevelMeter().also { meter ->
        repeat(30) {
            meter.update(rms = 0.0003f, peak = 0.001f)
        }
    }
}
