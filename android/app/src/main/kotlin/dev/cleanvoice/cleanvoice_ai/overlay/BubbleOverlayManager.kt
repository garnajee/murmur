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
import android.widget.TextView
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.os.Handler
import android.os.Looper
import android.view.HapticFeedbackConstants
import dev.cleanvoice.cleanvoice_ai.audio.DictationService
import kotlin.math.abs

class BubbleOverlayManager(private val context: Context) {
    private val windowManager = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    private var bubble: VoiceBubbleView? = null
    private var layoutParams: WindowManager.LayoutParams? = null
    private var currentState = "idle"
    private var dismissed = false
    private var dismissTarget: TextView? = null
    fun resetDismissal() { dismissed = false }
    val isDictating: Boolean
        get() = currentState == "listening" || currentState == "processing"

    fun show() {
        if (dismissed || bubble != null || !Settings.canDrawOverlays(context)) return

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
        hideDismissTarget()
        val current = bubble ?: return
        runCatching { windowManager.removeView(current) }
        bubble = null
        layoutParams = null
    }

    private fun showDismissTarget() {
        if (dismissTarget != null || isDictating) return
        val density = context.resources.displayMetrics.density
        val target = TextView(context).apply {
            text = "×"; textSize = 42f; gravity = Gravity.CENTER; setTextColor(Color.WHITE)
            contentDescription = if(context.resources.configuration.locales[0].language == "fr") "Retirer la bulle" else "Dismiss bubble"
            background = GradientDrawable().apply { shape = GradientDrawable.OVAL; setColor(0xDD30303A.toInt()) }
        }
        val p = WindowManager.LayoutParams((96*density).toInt(), (96*density).toInt(),
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT).apply { gravity = Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL; y = (32*density).toInt() }
        runCatching { windowManager.addView(target,p) }.onSuccess { dismissTarget=target }
    }
    private fun hideDismissTarget() {
        dismissTarget?.let { runCatching { windowManager.removeView(it) } }
        dismissTarget = null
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
        var dragging = false
        val handler = Handler(Looper.getMainLooper())
        val longPress = Runnable { if(!isDictating) { dragging=true; showDismissTarget(); view.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS) } }

        view.setOnTouchListener { touchedView, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    dragging = false
                    handler.postDelayed(longPress, 450)
                    startRawX = event.rawX
                    startRawY = event.rawY
                    startX = params.x
                    startY = params.y
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    if(abs(event.rawX-startRawX)+abs(event.rawY-startRawY) > 12*context.resources.displayMetrics.density && !isDictating) {
                        dragging = true; showDismissTarget()
                    }
                    val metrics = context.resources.displayMetrics
                    val over = BubbleDismissPolicy.inTarget(event.rawX,event.rawY,metrics.widthPixels,metrics.heightPixels,metrics.density)
                    dismissTarget?.alpha = if(over) 1f else 0.6f
                    dismissTarget?.scaleX = if(over) 1.15f else 1f
                    dismissTarget?.scaleY = if(over) 1.15f else 1f
                    params.x = startX + (event.rawX - startRawX).toInt()
                    params.y = startY + (event.rawY - startRawY).toInt()
                    runCatching { windowManager.updateViewLayout(view, params) }
                    true
                }
                MotionEvent.ACTION_UP -> {
                    handler.removeCallbacks(longPress)
                    val metrics = context.resources.displayMetrics
                    val remove = dragging && !isDictating && BubbleDismissPolicy.inTarget(event.rawX,event.rawY,metrics.widthPixels,metrics.heightPixels,metrics.density)
                    hideDismissTarget()
                    if(remove) { dismissed = true; hide(); return@setOnTouchListener true }
                    params.x = params.x.coerceIn(0, (metrics.widthPixels-params.width).coerceAtLeast(0))
                    params.y = params.y.coerceIn(0, (metrics.heightPixels-params.height).coerceAtLeast(0))
                    runCatching { windowManager.updateViewLayout(view,params) }
                    val moved = abs(event.rawX - startRawX) + abs(event.rawY - startRawY)
                    val canToggle = view.state == VoiceBubbleView.State.IDLE ||
                        view.state == VoiceBubbleView.State.LISTENING
                    if (!dragging && moved < 12 * context.resources.displayMetrics.density && canToggle) {
                        touchedView.performClick()
                        setState(if (view.state == VoiceBubbleView.State.LISTENING) "processing" else "listening")
                        runCatching { DictationService.toggle(context) }.onFailure {
                            setState("idle")
                            Toast.makeText(context, "Impossible de démarrer le micro. Ouvrez Murmur et vérifiez les autorisations.", Toast.LENGTH_LONG).show()
                        }
                    }
                    true
                }
                MotionEvent.ACTION_CANCEL -> { handler.removeCallbacks(longPress); hideDismissTarget(); true }
                else -> false
            }
        }
    }
}

object BubbleDismissPolicy {
    fun inTarget(x: Float, y: Float, width: Int, height: Int, density: Float): Boolean =
        abs(x-width/2f) <= 100*density && y >= height-160*density
}
