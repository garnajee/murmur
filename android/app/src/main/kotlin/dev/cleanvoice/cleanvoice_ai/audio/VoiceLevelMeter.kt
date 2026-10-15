package dev.cleanvoice.cleanvoice_ai.audio

import kotlin.math.ln
import kotlin.math.max
import kotlin.math.sqrt

/**
 * Turns PCM energy into a stable 0..1 voice activity value for the UI.
 *
 * The adaptive floor keeps microphone self-noise invisible, while the faster
 * attack and slower release make short syllables visible instead of flickering.
 * This class intentionally has no Android dependency so the metering behaviour
 * can be exercised independently of [android.media.AudioRecord].
 */
internal class VoiceLevelMeter {
    private var noiseFloorDb = INITIAL_NOISE_FLOOR_DB
    private var envelope = 0f

    fun update(rms: Float, peak: Float): Float {
        val rmsDb = amplitudeToDb(rms)

        // Follow a quieter room promptly, but learn louder background noise only
        // while it is still close to the current floor. Speech must never become
        // the new noise floor.
        noiseFloorDb = when {
            rmsDb < noiseFloorDb -> lerp(noiseFloorDb, rmsDb, FLOOR_FALL_RATE)
            rmsDb < noiseFloorDb + MAX_NOISE_LEARNING_DISTANCE_DB ->
                lerp(noiseFloorDb, rmsDb, FLOOR_RISE_RATE)
            else -> noiseFloorDb
        }.coerceIn(MIN_NOISE_FLOOR_DB, MAX_NOISE_FLOOR_DB)

        val rmsActivity = normalizeAboveFloor(rmsDb, RMS_GATE_DB, RMS_RANGE_DB)
        val peakActivity = normalizeAboveFloor(
            amplitudeToDb(peak),
            PEAK_GATE_DB,
            PEAK_RANGE_DB,
        )
        var target = max(rmsActivity, peakActivity * PEAK_WEIGHT)

        // Human speech spends much of its time below its loudest vowel. A square
        // root gives those quieter consonants enough visual presence.
        target = sqrt(target.coerceIn(0f, 1f))
        if (target < SILENCE_CUTOFF) target = 0f

        val response = if (target > envelope) ATTACK_RATE else RELEASE_RATE
        envelope = lerp(envelope, target, response)
        if (envelope < SILENCE_CUTOFF && target == 0f) envelope = 0f
        return envelope.coerceIn(0f, 1f)
    }

    private fun normalizeAboveFloor(valueDb: Float, gateDb: Float, rangeDb: Float): Float =
        ((valueDb - noiseFloorDb - gateDb) / rangeDb).coerceIn(0f, 1f)

    private fun amplitudeToDb(amplitude: Float): Float =
        (20f * ln(amplitude.coerceAtLeast(MIN_AMPLITUDE)) / LN_10).coerceAtLeast(MIN_DB)

    private fun lerp(from: Float, to: Float, amount: Float): Float =
        from + (to - from) * amount

    private companion object {
        const val INITIAL_NOISE_FLOOR_DB = -48f
        const val MIN_NOISE_FLOOR_DB = -78f
        const val MAX_NOISE_FLOOR_DB = -34f
        const val MAX_NOISE_LEARNING_DISTANCE_DB = 11f
        const val FLOOR_FALL_RATE = 0.08f
        const val FLOOR_RISE_RATE = 0.012f
        const val RMS_GATE_DB = 5f
        const val RMS_RANGE_DB = 22f
        // Ordinary microphone noise often has a crest factor around 10 dB.
        // Keep the peak gate above that so a calibrated quiet room settles to
        // zero instead of leaving a permanent ring, while speech peaks still
        // clear it by a wide margin.
        const val PEAK_GATE_DB = 12f
        const val PEAK_RANGE_DB = 28f
        const val PEAK_WEIGHT = 0.82f
        const val ATTACK_RATE = 0.72f
        const val RELEASE_RATE = 0.16f
        const val SILENCE_CUTOFF = 0.018f
        const val MIN_AMPLITUDE = 0.000001f
        const val MIN_DB = -120f
        val LN_10 = ln(10f)
    }
}
