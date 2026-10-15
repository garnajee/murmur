package dev.cleanvoice.cleanvoice_ai.overlay

import android.content.Context
import android.graphics.PixelFormat
import android.os.Build
import android.provider.Settings
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.Toast
import dev.cleanvoice.cleanvoice_ai.audio.DictationService
import kotlin.math.abs

class BubbleOverlayManager(private val context: Context) {
    private val windowManager = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    private var bubble: VoiceBubbleView? = null
    private var layoutParams: WindowManager.LayoutParams? = null
    private var currentState = "idle"
    val isDictating: Boolean
        get() = currentState == "listening" || currentState == "processing"

    fun show() {
        if (bubble != null || !Settings.canDrawOverlays(context)) return

        // Leave enough transparent room for the live voice spikes; keeping the
        // window at the former 104 dp clipped the loudest bars at its edges.
        val size = (112 * context.resources.displayMetrics.density).toInt()
        val params = WindowManager.LayoutParams(
            size,
            size,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_PHONE
            },
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = context.resources.displayMetrics.widthPixels - size - (12 * context.resources.displayMetrics.density).toInt()
            y = (context.resources.displayMetrics.heightPixels * 0.62f).toInt()
        }

        val view = VoiceBubbleView(context)
        installTouchHandler(view, params)
        runCatching { windowManager.addView(view, params) }
            .onSuccess {
                bubble = view
                layoutParams = params
                setState(currentState)
            }
    }

    fun hide() {
        val current = bubble ?: return
        runCatching { windowManager.removeView(current) }
        bubble = null
        layoutParams = null
    }

    fun setState(value: String) {
        currentState = value
        bubble?.state = when (value) {
            "listening" -> VoiceBubbleView.State.LISTENING
            "processing" -> VoiceBubbleView.State.PROCESSING
            "error" -> VoiceBubbleView.State.ERROR
            else -> VoiceBubbleView.State.IDLE
        }
    }

    fun setAmplitude(value: Float) {
        bubble?.amplitude = value
    }

    private fun installTouchHandler(
        view: VoiceBubbleView,
        params: WindowManager.LayoutParams,
    ) {
        var startRawX = 0f
        var startRawY = 0f
        var startX = 0
        var startY = 0

        view.setOnTouchListener { touchedView, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    startRawX = event.rawX
                    startRawY = event.rawY
                    startX = params.x
                    startY = params.y
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    params.x = startX + (event.rawX - startRawX).toInt()
                    params.y = startY + (event.rawY - startRawY).toInt()
                    runCatching { windowManager.updateViewLayout(view, params) }
                    true
                }
                MotionEvent.ACTION_UP -> {
                    val moved = abs(event.rawX - startRawX) + abs(event.rawY - startRawY)
                    val canToggle = view.state == VoiceBubbleView.State.IDLE ||
                        view.state == VoiceBubbleView.State.LISTENING
                    if (moved < 12 * context.resources.displayMetrics.density && canToggle) {
                        touchedView.performClick()
                        setState(if (view.state == VoiceBubbleView.State.LISTENING) "processing" else "listening")
                        runCatching { DictationService.toggle(context) }.onFailure {
                            setState("idle")
                            Toast.makeText(context, "Impossible de démarrer le micro. Ouvrez CleanVoice et vérifiez les autorisations.", Toast.LENGTH_LONG).show()
                        }
                    }
                    true
                }
                else -> false
            }
        }
    }
}
