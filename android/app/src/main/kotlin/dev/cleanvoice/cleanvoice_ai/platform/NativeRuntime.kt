package dev.cleanvoice.cleanvoice_ai.platform

import android.content.Context
import dev.cleanvoice.cleanvoice_ai.accessibility.CleanVoiceAccessibilityService
import dev.cleanvoice.cleanvoice_ai.audio.PcmRecorder
import dev.cleanvoice.cleanvoice_ai.audio.WavReader
import dev.cleanvoice.cleanvoice_ai.inference.GemmaCleaner
import dev.cleanvoice.cleanvoice_ai.inference.StrictFillerGuard
import dev.cleanvoice.cleanvoice_ai.inference.WhisperEngine
import dev.cleanvoice.cleanvoice_ai.inference.WhisperModels
import dev.cleanvoice.cleanvoice_ai.inference.TinyAsrEngine
import java.io.File
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicReference
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class NativeRuntime private constructor(context: Context) {
    private val appContext = context.applicationContext
    private val preferences = NativePreferences(appContext)
    private val recorder = PcmRecorder(appContext)
    private val whisper = WhisperEngine()
    private val tinyAsr = TinyAsrEngine()
    private val gemma = GemmaCleaner(appContext)
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Default)
    private val feedback = DictationFeedback(appContext)
    val stats = DictationStats(appContext)
    private enum class Session { IDLE, PLAYGROUND, GLOBAL, PLAYGROUND_PROCESSING, GLOBAL_PROCESSING }
    private val session = AtomicReference(Session.IDLE)
    private val globalFinishing = AtomicBoolean(false)
    private var globalLanguage = "French"
    private var globalSpeechModel = "Auto"

    @Volatile
    private var playgroundRecording: File? = null

    val modelRoot: File = File(appContext.filesDir, "models").apply {
        mkdirs()
        listOf("whisper", "gemma", "custom").forEach { File(this, it).mkdirs() }
    }

    init {
        // Existing installations already have this large model on disk. Load
        // its context while the user navigates the app so the first dictation
        // does not pay that startup cost after recording stops.
        scope.launch(Dispatchers.IO) {
            runCatching {
                val model = WhisperModels.select(modelRoot, preferences.speechModel)
                if (!model.name.endsWith(".gz")) whisper.prepare(model)
            }
        }
    }

    val isRecording: Boolean
        get() = recorder.isRecording
    val isGlobalRecording: Boolean
        get() = session.get() == Session.GLOBAL

    fun startRecording(speechModel: String = preferences.speechModel) = beginRecording(Session.PLAYGROUND, speechModel)

    private fun beginRecording(owner: Session, speechModel: String) {
        val model = WhisperModels.select(modelRoot, speechModel)
        check(session.compareAndSet(Session.IDLE, owner)) { "A dictation is already in progress." }
        try {
            recorder.start { amplitude ->
                EventSinkHub.emit("amplitude", mapOf("value" to amplitude.toDouble()))
                if (owner == Session.GLOBAL) CleanVoiceAccessibilityService.updateAmplitude(amplitude)
            }
            feedback.vibrate(preferences.haptics)
        } catch (error: Exception) {
            session.set(Session.IDLE)
            throw error
        }
        EventSinkHub.emit("listening")
        if (owner == Session.GLOBAL) CleanVoiceAccessibilityService.updateBubbleState("listening")
        // Warm the selected model while the user speaks; no inference blocks
        // the main thread or delays stopping the AudioRecord capture.
        scope.launch(Dispatchers.IO) { runCatching {
            if (!model.name.endsWith(".gz")) whisper.prepare(model)
        } }
    }

    suspend fun stopRecordingOnly(trackForPlayground: Boolean = true): File = withContext(Dispatchers.IO) {
        val owner = if (trackForPlayground) Session.PLAYGROUND else Session.GLOBAL
        val processing = if (trackForPlayground) Session.PLAYGROUND_PROCESSING else Session.GLOBAL_PROCESSING
        check(session.compareAndSet(owner, processing)) { "This recording cannot be stopped twice." }
        val file = recorder.stop()
        feedback.vibrate(preferences.haptics)
        if (trackForPlayground) playgroundRecording = file
        EventSinkHub.emit("processing")
        if (!trackForPlayground) CleanVoiceAccessibilityService.updateBubbleState("processing")
        file
    }

    suspend fun transcribeAudio(
        audioPath: String,
        requestedLanguage: String,
        requestedModel: String = preferences.speechModel,
    ): String =
        withContext(Dispatchers.Default) {
            val model = WhisperModels.select(modelRoot, requestedModel)
            val samples = WavReader.readMonoPcm16(File(audioPath))
            val raw = if (model.name.endsWith(".tzf.gz")) {
                tinyAsr.transcribe(model, samples, languageCode(requestedLanguage))
            } else whisper.transcribe(model, samples, languageCode(requestedLanguage)).trim()
            if (raw.isNotBlank()) stats.record(raw, samples.size / 16000.0, languageCode(requestedLanguage))
            raw
        }

    suspend fun cleanTranscript(transcript: String): String {
        val model = File(modelRoot, "gemma/$GEMMA_FILE")
        return try {
            gemma.clean(model, transcript, preferences.backend)
        } catch (_: Exception) {
            StrictFillerGuard.cleanDeterministically(transcript)
        }
    }

    fun finishPlayground() {
        if (session.compareAndSet(Session.PLAYGROUND, Session.PLAYGROUND_PROCESSING)) {
            discardActivePlaygroundRecording()
            return
        }
        playgroundRecording?.delete()
        playgroundRecording = null
        session.compareAndSet(Session.PLAYGROUND_PROCESSING, Session.IDLE)
        EventSinkHub.emit("idle")
    }

    fun cancelPlayground() {
        if (!session.compareAndSet(Session.PLAYGROUND, Session.PLAYGROUND_PROCESSING)) return
        discardActivePlaygroundRecording()
    }

    private fun discardActivePlaygroundRecording() {
        scope.launch(Dispatchers.IO) {
            try {
                runCatching { recorder.stop().delete() }
            } finally {
                playgroundRecording?.delete()
                playgroundRecording = null
                session.set(Session.IDLE)
                EventSinkHub.emit("idle")
            }
        }
    }

    fun toggleGlobalDictation(onFinished: () -> Unit) {
        if (session.get() == Session.IDLE) {
            globalLanguage = preferences.language
            globalSpeechModel = preferences.speechModel
            runCatching { beginRecording(Session.GLOBAL, globalSpeechModel) }.onFailure { error ->
                reportError(error)
                onFinished()
            }
            return
        }
        if (session.get() != Session.GLOBAL) {
            CleanVoiceAccessibilityService.updateBubbleState(
                if (session.get() == Session.GLOBAL_PROCESSING) "processing" else "idle",
            )
            onFinished()
            return
        }
        if (!globalFinishing.compareAndSet(false, true)) return

        scope.launch {
            var recording: File? = null
            try {
                val completedRecording = stopRecordingOnly(trackForPlayground = false)
                recording = completedRecording
                val raw = transcribeAudio(completedRecording.absolutePath, globalLanguage, globalSpeechModel)
                check(raw.isNotBlank()) { "Aucune parole détectée. Vérifiez le microphone et la langue." }
                val cleaned = cleanTranscript(raw)
                val injected = withContext(Dispatchers.Main) {
                    TranscriptDelivery.deliver(
                        cleaned,
                        preferences.autoInsert,
                        CleanVoiceAccessibilityService::injectIntoFocusedField,
                        feedback::copyAndNotify,
                    )
                }
                feedback.vibrate(preferences.haptics, completed = true)
                EventSinkHub.emit(
                    "transcript",
                    mapOf(
                        "rawTranscript" to raw,
                        "cleanedTranscript" to cleaned,
                        "injected" to injected,
                    ),
                )
                if (injected) EventSinkHub.emit("injected")
                CleanVoiceAccessibilityService.updateBubbleState("idle")
            } catch (error: Exception) {
                reportError(error)
            } finally {
                recording?.delete()
                session.set(Session.IDLE)
                globalFinishing.set(false)
                withContext(Dispatchers.Main) { onFinished() }
            }
        }
    }

    private fun reportError(error: Throwable) {
        EventSinkHub.error(error.message ?: "Local inference failed.")
        CleanVoiceAccessibilityService.updateBubbleState("error")
        scope.launch {
            delay(1_800)
            CleanVoiceAccessibilityService.updateBubbleState("idle")
        }
    }

    private fun languageCode(requested: String): String {
        return when (requested.trim().lowercase()) {
            "english" -> "en"
            "french" -> "fr"
            "spanish" -> "es"
            "german" -> "de"
            "italian" -> "it"
            "auto", "auto-detect", "auto detect" -> "auto"
            else -> requested.trim().lowercase()
        }
    }

    companion object {
        const val WHISPER_FILE = "ggml-large-v3-turbo.bin"
        const val GEMMA_FILE = "gemma-4-E4B-it.litertlm"

        @Volatile
        private var instance: NativeRuntime? = null

        fun get(context: Context): NativeRuntime {
            return instance ?: synchronized(this) {
                instance ?: NativeRuntime(context).also { instance = it }
            }
        }
    }
}
