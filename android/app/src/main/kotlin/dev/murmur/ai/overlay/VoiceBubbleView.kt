package dev.murmur.ai.overlay

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.os.SystemClock
import android.view.HapticFeedbackConstants
import android.view.View
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.max
import kotlin.math.sin

class VoiceBubbleView(context: Context) : View(context) {
    enum class State { IDLE, LISTENING, PROCESSING, ERROR }

    private val density = resources.displayMetrics.density
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val ringPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
    }
    private val startedAt = SystemClock.uptimeMillis()
    private val barDirectionsX = FloatArray(SPECTRUM_BAR_COUNT) { index ->
        cos(index / SPECTRUM_BAR_COUNT.toFloat() * TWO_PI - HALF_PI)
    }
    private val barDirectionsY = FloatArray(SPECTRUM_BAR_COUNT) { index ->
        sin(index / SPECTRUM_BAR_COUNT.toFloat() * TWO_PI - HALF_PI)
    }
    private var targetAmplitude = 0f
    private var visualAmplitude = 0f
    private var heldPeak = 0f
    private var lastFrameAt = startedAt

    var state: State = State.IDLE
        set(value) {
            field = value
            if (value != State.LISTENING) {
                targetAmplitude = 0f
                visualAmplitude = 0f
                heldPeak = 0f
            } else {
                lastFrameAt = SystemClock.uptimeMillis()
            }
            contentDescription = when (value) {
                State.IDLE -> "Start Murmur dictation"
                State.LISTENING -> "Stop Murmur dictation"
                State.PROCESSING -> "Murmur is processing"
                State.ERROR -> "Murmur error"
            }
            invalidate()
        }

    var amplitude: Float
        get() = targetAmplitude
        set(value) {
            targetAmplitude = value.coerceIn(0f, 1f)
            if (targetAmplitude > heldPeak) heldPeak = targetAmplitude
            if (state == State.LISTENING) invalidate()
        }

    init {
        isClickable = true
        isFocusable = true
        elevation = 10 * density
        setLayerType(LAYER_TYPE_SOFTWARE, null)
        state = State.IDLE
    }

    override fun performClick(): Boolean {
        super.performClick()
        performHapticFeedback(HapticFeedbackConstants.CONTEXT_CLICK)
        return true
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val centerX = width / 2f
        val centerY = height / 2f
        val bubbleRadius = 30 * density
        val accent = if (state == State.ERROR) ERROR else PRIMARY
        val now = SystemClock.uptimeMillis()
        val time = (now - startedAt) / 1_000f
        val liveLevel = if (state == State.LISTENING) updateVisualLevel(now) else 0f

        val haloAlpha = when (state) {
            State.IDLE -> 28
            State.LISTENING -> (38 + liveLevel * 72).toInt()
            else -> 48
        }
        paint.color = withAlpha(accent, haloAlpha)
        canvas.drawCircle(
            centerX,
            centerY,
            bubbleRadius + (7f + liveLevel * 2.5f) * density,
            paint,
        )

        paint.color = when (state) {
            State.IDLE -> SURFACE
            State.LISTENING -> PRIMARY
            State.PROCESSING -> SURFACE_HIGH
            State.ERROR -> ERROR
        }
        paint.setShadowLayer(16 * density, 0f, 4 * density, withAlpha(accent, 90))
        canvas.drawCircle(centerX, centerY, bubbleRadius, paint)
        paint.clearShadowLayer()

        ringPaint.color = withAlpha(Color.WHITE, 45)
        ringPaint.strokeWidth = density
        canvas.drawCircle(centerX, centerY, bubbleRadius - density, ringPaint)

        when (state) {
            State.IDLE -> drawMicrophone(canvas, centerX, centerY, Color.WHITE)
            State.LISTENING -> {
                drawStop(canvas, centerX, centerY)
                drawSpectrum(canvas, centerX, centerY, bubbleRadius, time, liveLevel)
            }
            State.PROCESSING -> {
                drawMicrophone(canvas, centerX, centerY, Color.WHITE)
                drawProgress(canvas, centerX, centerY, bubbleRadius, time)
            }
            State.ERROR -> drawError(canvas, centerX, centerY)
        }

        if (state == State.LISTENING || state == State.PROCESSING) {
            postInvalidateOnAnimation()
        }
    }

    private fun updateVisualLevel(now: Long): Float {
        val elapsedSeconds = ((now - lastFrameAt).coerceIn(1L, MAX_FRAME_GAP_MS)) / 1_000f
        lastFrameAt = now
        val speed = if (targetAmplitude > visualAmplitude) ATTACK_PER_SECOND else RELEASE_PER_SECOND
        val blend = 1f - exp(-speed * elapsedSeconds)
        visualAmplitude += (targetAmplitude - visualAmplitude) * blend
        if (visualAmplitude < MIN_VISIBLE_LEVEL && targetAmplitude == 0f) visualAmplitude = 0f
        heldPeak = max(targetAmplitude, heldPeak - PEAK_DECAY_PER_SECOND * elapsedSeconds)
        return visualAmplitude.coerceIn(0f, 1f)
    }

    private fun drawSpectrum(
        canvas: Canvas,
        centerX: Float,
        centerY: Float,
        radius: Float,
        time: Float,
        level: Float,
    ) {
        ringPaint.color = withAlpha(PRIMARY_LIGHT, (145 + level * 100).toInt())
        ringPaint.strokeWidth = (1.7f + level * 1.35f) * density
        val inner = radius + 3.5f * density
        repeat(SPECTRUM_BAR_COUNT) { index ->
            // At silence every bar stays short and still. Voice energy drives the
            // harmonic variation and selected peak bars extend farther, producing
            // an unmistakable radial spike for each syllable.
            val harmonic = abs(sin(time * (10f + level * 5f) + index * 1.31f))
            val voiceShape = 0.28f + harmonic * 0.72f
            val peakAccent = if (index % 4 == 0) heldPeak * 2.6f else 0f
            val length = (
                QUIET_BAR_DP +
                    level * MAX_VOICE_BAR_DP * voiceShape +
                    peakAccent
                ) * density
            val directionX = barDirectionsX[index]
            val directionY = barDirectionsY[index]
            canvas.drawLine(
                centerX + directionX * inner,
                centerY + directionY * inner,
                centerX + directionX * (inner + length),
                centerY + directionY * (inner + length),
                ringPaint,
            )
        }
    }

    private fun drawProgress(
        canvas: Canvas,
        centerX: Float,
        centerY: Float,
        radius: Float,
        time: Float,
    ) {
        ringPaint.color = PRIMARY_LIGHT
        ringPaint.strokeWidth = 3 * density
        val box = RectF(
            centerX - radius - 6 * density,
            centerY - radius - 6 * density,
            centerX + radius + 6 * density,
            centerY + radius + 6 * density,
        )
        canvas.drawArc(box, (time * 190) % 360, 245f, false, ringPaint)
    }

    private fun drawMicrophone(canvas: Canvas, x: Float, y: Float, color: Int) {
        // The complete glyph spans -11..18 dp, including its stand. Centre that
        // full outline rather than anchoring the off-centre capsule at y.
        val glyphY = y - 3.5f * density
        ringPaint.color = color
        ringPaint.strokeWidth = 2.6f * density
        ringPaint.style = Paint.Style.STROKE
        val mic = RectF(x - 6 * density, glyphY - 11 * density, x + 6 * density, glyphY + 5 * density)
        canvas.drawRoundRect(mic, 7 * density, 7 * density, ringPaint)
        canvas.drawArc(
            RectF(x - 11 * density, glyphY - 4 * density, x + 11 * density, glyphY + 12 * density),
            0f,
            180f,
            false,
            ringPaint,
        )
        canvas.drawLine(x, glyphY + 12 * density, x, glyphY + 18 * density, ringPaint)
        canvas.drawLine(x - 6 * density, glyphY + 18 * density, x + 6 * density, glyphY + 18 * density, ringPaint)
    }

    private fun drawStop(canvas: Canvas, x: Float, y: Float) {
        paint.color = Color.WHITE
        canvas.drawRoundRect(
            RectF(x - 8 * density, y - 8 * density, x + 8 * density, y + 8 * density),
            3 * density,
            3 * density,
            paint,
        )
    }

    private fun drawError(canvas: Canvas, x: Float, y: Float) {
        paint.color = Color.WHITE
        paint.strokeWidth = 3 * density
        paint.strokeCap = Paint.Cap.ROUND
        canvas.drawLine(x, y - 10 * density, x, y + 4 * density, paint)
        canvas.drawCircle(x, y + 11 * density, 2 * density, paint)
    }

    companion object {
        private const val PRIMARY = 0xFF7C5CFF.toInt()
        private const val PRIMARY_LIGHT = 0xFFA793FF.toInt()
        private const val ERROR = 0xFFFF5A5A.toInt()
        private const val SURFACE = 0xFF17181A.toInt()
        private const val SURFACE_HIGH = 0xFF27282D.toInt()
        private const val SPECTRUM_BAR_COUNT = 28
        private const val QUIET_BAR_DP = 1.7f
        private const val MAX_VOICE_BAR_DP = 14.2f
        private const val ATTACK_PER_SECOND = 25f
        private const val RELEASE_PER_SECOND = 7f
        private const val PEAK_DECAY_PER_SECOND = 2.4f
        private const val MIN_VISIBLE_LEVEL = 0.006f
        private const val MAX_FRAME_GAP_MS = 50L
        private val TWO_PI = (PI * 2).toFloat()
        private val HALF_PI = (PI / 2).toFloat()

        private fun withAlpha(color: Int, alpha: Int): Int =
            Color.argb(alpha, Color.red(color), Color.green(color), Color.blue(color))
    }
}
