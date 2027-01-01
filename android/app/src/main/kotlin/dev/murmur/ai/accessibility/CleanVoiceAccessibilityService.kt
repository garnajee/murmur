package dev.murmur.ai.accessibility

import android.accessibilityservice.AccessibilityService
import android.os.Bundle
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import dev.murmur.ai.overlay.BubbleOverlayManager
import dev.murmur.ai.platform.EventSinkHub
import dev.murmur.ai.platform.NativePreferences
import java.lang.ref.WeakReference
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

class CleanVoiceAccessibilityService : AccessibilityService() {
    private lateinit var overlay: BubbleOverlayManager
    private lateinit var preferences: NativePreferences
    private var currentTarget: AccessibilityNodeInfo? = null

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = WeakReference(this)
        overlay = BubbleOverlayManager(this)
        preferences = NativePreferences(this)
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null || !::overlay.isInitialized) return
        val source = event.source
        val editable = when {
            source?.isEditable == true -> source
            else -> rootInActiveWindow?.findFocus(AccessibilityNodeInfo.FOCUS_INPUT)
                ?.takeIf { it.isEditable }
        }

        if (editable != null) {
            if(currentTarget != editable || event.eventType == AccessibilityEvent.TYPE_VIEW_FOCUSED) overlay.resetDismissal()
            replaceTarget(editable)
            if (preferences.bubbleEnabled) overlay.show() else overlay.hide()
            EventSinkHub.emit("focusChanged", mapOf("value" to 1.0))
        } else if (
            event.eventType == AccessibilityEvent.TYPE_VIEW_FOCUSED ||
            event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED
        ) {
            // The overlay and microphone notification can briefly change the
            // active window. Keep a live editor target while dictation runs.
            if (!overlay.isDictating) {
                currentTarget?.recycle()
                currentTarget = null
                overlay.hide()
            }
            EventSinkHub.emit("focusChanged", mapOf("value" to 0.0))
        }
    }

    override fun onInterrupt() = Unit

    override fun onDestroy() {
        overlay.hide()
        currentTarget?.recycle()
        currentTarget = null
        instance = null
        super.onDestroy()
    }

    private fun replaceTarget(node: AccessibilityNodeInfo) {
        if (currentTarget !== node) currentTarget?.recycle()
        currentTarget = AccessibilityNodeInfo.obtain(node)
    }

    private fun inject(text: String): Boolean {
        if (text.isBlank()) return false
        var node = currentTarget
        if (node == null || !node.refresh() || !node.isEditable || !node.isFocused) {
            node = rootInActiveWindow?.findFocus(AccessibilityNodeInfo.FOCUS_INPUT)
                ?.takeIf { it.isEditable }
            if (node != null) replaceTarget(node)
        }
        val target = node ?: return false

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val method = inputMethod
            val connection = method?.currentInputConnection
            val editor = method?.currentInputEditorInfo
            val targetPackage = target.packageName?.toString()
            if (method?.currentInputStarted == true && connection != null &&
                target.isFocused && targetPackage != null && editor?.packageName == targetPackage
            ) {
                // Commit into the editor itself, like a keyboard. Accessibility
                // text may contain a placeholder even when its hint flag is false.
                // Never fall back after dispatch: that could insert the text twice.
                return runCatching {
                    connection.commitText(text, 1, null)
                    true
                }.getOrDefault(false)
            }
        }

        val edit = TextInsertion.compose(
            existingText = target.text?.toString().orEmpty(),
            selectionStart = target.textSelectionStart,
            selectionEnd = target.textSelectionEnd,
            insertion = text,
            showingHint = target.isShowingHintText,
            hintText = target.hintText?.toString(),
        ) ?: return false

        val setText = Bundle().apply {
            putCharSequence(
                AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE,
                edit.text,
            )
        }
        val changed = target.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, setText)
        if (changed) {
            val selection = Bundle().apply {
                putInt(AccessibilityNodeInfo.ACTION_ARGUMENT_SELECTION_START_INT, edit.cursor)
                putInt(AccessibilityNodeInfo.ACTION_ARGUMENT_SELECTION_END_INT, edit.cursor)
            }
            target.performAction(AccessibilityNodeInfo.ACTION_SET_SELECTION, selection)
        }
        return changed
    }

    companion object {
        private val mainHandler = Handler(Looper.getMainLooper())

        @Volatile
        private var instance: WeakReference<CleanVoiceAccessibilityService>? = null

        @Volatile
        private var pendingAmplitude = 0f
        private val amplitudeDispatchPending = AtomicBoolean(false)
        private val amplitudeDispatch = Runnable {
            // Clear first so an update racing this dispatch schedules one more
            // frame instead of getting stranded behind a stale value.
            amplitudeDispatchPending.set(false)
            instance?.get()?.overlay?.setAmplitude(pendingAmplitude)
        }

        fun injectIntoFocusedField(text: String): Boolean {
            val service = instance?.get() ?: return false
            if (Looper.myLooper() == Looper.getMainLooper()) return service.inject(text)

            val result = AtomicBoolean(false)
            val latch = CountDownLatch(1)
            mainHandler.post {
                try {
                    result.set(service.inject(text))
                } finally {
                    latch.countDown()
                }
            }
            latch.await(2, TimeUnit.SECONDS)
            return result.get()
        }

        fun updateBubbleState(state: String) {
            mainHandler.post { instance?.get()?.overlay?.setState(state) }
        }

        fun updateAmplitude(value: Float) {
            pendingAmplitude = value.coerceIn(0f, 1f)
            if (amplitudeDispatchPending.compareAndSet(false, true)) {
                mainHandler.post(amplitudeDispatch)
            }
        }

        fun refreshBubbleVisibility() {
            mainHandler.post {
                val service = instance?.get() ?: return@post
                if (service.preferences.bubbleEnabled && service.currentTarget?.isEditable == true) {
                    service.overlay.show()
                } else {
                    service.overlay.hide()
                }
            }
        }
    }
}
