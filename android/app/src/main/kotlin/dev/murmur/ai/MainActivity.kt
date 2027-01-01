package dev.murmur.ai

import android.Manifest
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import dev.murmur.ai.accessibility.CleanVoiceAccessibilityService
import dev.murmur.ai.inference.WhisperEngine
import dev.murmur.ai.platform.EventSinkHub
import dev.murmur.ai.platform.NativePreferences
import dev.murmur.ai.platform.NativeRuntime
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import dev.murmur.ai.platform.AppUpdates
import dev.murmur.ai.platform.UpdateFailure

class MainActivity : FlutterActivity() {
    private val activityScope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private var pendingMicrophoneResult: MethodChannel.Result? = null
    private lateinit var runtime: NativeRuntime
    private lateinit var preferences: NativePreferences

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        runtime = NativeRuntime.get(this)
        preferences = NativePreferences(this)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            METHOD_CHANNEL,
        ).setMethodCallHandler(::handleMethodCall)

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            EVENT_CHANNEL,
        ).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    EventSinkHub.attach(events)
                }

                override fun onCancel(arguments: Any?) {
                    EventSinkHub.attach(null)
                }
            },
        )
    }

    override fun onDestroy() {
        if (::runtime.isInitialized) runtime.cancelPlayground()
        activityScope.cancel()
        EventSinkHub.attach(null)
        super.onDestroy()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == MICROPHONE_REQUEST) {
            val granted = grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED
            pendingMicrophoneResult?.success(granted)
            pendingMicrophoneResult = null
        }
    }

    private fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getDictationStats" -> result.success(runtime.stats.snapshot())
            "resetDictationStats" -> { runtime.stats.reset(); result.success(null) }
            "checkUpdates", "downloadUpdate" -> activityScope.launch {
                runCatching { withContext(Dispatchers.IO) {
                    val updates = AppUpdates(this@MainActivity)
                    if(call.method == "downloadUpdate") updates.download() else updates.check(call.argument<Boolean>("force") == true)
                } }.onSuccess(result::success).onFailure {
                    val failure = it as? UpdateFailure
                    result.error(failure?.code ?: "update", it.message,
                        failure?.httpStatus?.let { status -> mapOf("httpStatus" to status) })
                }
            }
            "installUpdate" -> runCatching { AppUpdates(this).install() }
                .onSuccess { result.success(null) }.onFailure {
                    result.error((it as? UpdateFailure)?.code ?: "update", it.message, null)
                }
            "getCapabilities" -> result.success(
                mapOf(
                    "isAndroid" to true,
                    "whisperAvailable" to WhisperEngine.isAvailable,
                    "liteRtAvailable" to runCatching {
                        Class.forName("com.google.ai.edge.litertlm.Engine")
                    }.isSuccess,
                    "androidSdk" to Build.VERSION.SDK_INT,
                ),
            )
            "getModelRoot" -> result.success(runtime.modelRoot.absolutePath)
            "isAccessibilityEnabled" -> result.success(isAccessibilityServiceEnabled())
            "hasOverlayPermission" -> result.success(Settings.canDrawOverlays(this))
            "hasMicrophonePermission" -> result.success(hasMicrophonePermission())
            "openAccessibilitySettings" -> {
                startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                result.success(null)
            }
            "requestOverlayPermission" -> {
                startActivity(
                    Intent(
                        Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                        Uri.parse("package:$packageName"),
                    ),
                )
                result.success(null)
            }
            "requestMicrophonePermission" -> requestMicrophonePermission(result)
            "setBubbleEnabled" -> {
                preferences.bubbleEnabled = call.argument<Boolean>("enabled") ?: true
                CleanVoiceAccessibilityService.refreshBubbleVisibility()
                result.success(null)
            }
            "updateConfiguration" -> {
                updateConfiguration(call)
                result.success(null)
            }
            "startRecording" -> runCatching {
                runtime.startRecording(call.argument<String>("speechModel") ?: preferences.speechModel)
            }
                .onSuccess { result.success(null) }
                .onFailure { result.error("recording_start", it.message, null) }
            "stopRecording" -> activityScope.launch {
                runCatching { runtime.stopRecordingOnly().absolutePath }
                    .onSuccess(result::success)
                    .onFailure { result.error("recording_stop", it.message, null) }
            }.invokeOnCompletion { cause ->
                if (cause is CancellationException) runtime.finishPlayground()
            }
            "finishRecording" -> activityScope.launch {
                runtime.finishPlayground()
                result.success(null)
            }
            "cancelRecording" -> {
                runtime.cancelPlayground()
                result.success(null)
            }
            "transcribeFile" -> {
                val audioPath = call.argument<String>("audioPath")
                val language = call.argument<String>("language") ?: "auto"
                val speechModel = call.argument<String>("speechModel") ?: preferences.speechModel
                if (audioPath == null) {
                    result.error("invalid_audio", "audioPath is required", null)
                } else {
                    activityScope.launch {
                        runCatching { runtime.transcribeAudio(audioPath, language, speechModel) }
                            .onSuccess(result::success)
                            .onFailure {
                                result.error("transcription", it.message, null)
                            }
                    }.invokeOnCompletion { cause ->
                        if (cause is CancellationException) runtime.finishPlayground()
                    }
                }
            }
            "cleanTranscript" -> {
                val transcript = call.argument<String>("transcript")
                if (transcript == null) {
                    result.error("invalid_transcript", "transcript is required", null)
                } else {
                    activityScope.launch {
                        runCatching { runtime.cleanTranscript(transcript) }
                            .onSuccess {
                                result.success(it)
                            }
                            .onFailure {
                                result.error("cleaning", it.message, null)
                            }
                    }.invokeOnCompletion { cause ->
                        if (cause is CancellationException) runtime.finishPlayground()
                    }
                }
            }
            "injectText" -> {
                val text = call.argument<String>("text").orEmpty()
                result.success(CleanVoiceAccessibilityService.injectIntoFocusedField(text))
            }
            else -> result.notImplemented()
        }
    }

    private fun requestMicrophonePermission(result: MethodChannel.Result) {
        if (hasMicrophonePermission()) {
            result.success(true)
            return
        }
        if (pendingMicrophoneResult != null) {
            result.error("permission_pending", "A microphone request is already open.", null)
            return
        }
        pendingMicrophoneResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.RECORD_AUDIO),
            MICROPHONE_REQUEST,
        )
    }

    private fun hasMicrophonePermission(): Boolean {
        return ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) ==
            PackageManager.PERMISSION_GRANTED
    }

    private fun isAccessibilityServiceEnabled(): Boolean {
        val expected = ComponentName(this, CleanVoiceAccessibilityService::class.java)
            .flattenToString()
        val enabled = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
        ).orEmpty()
        return enabled.split(':').any { it.equals(expected, ignoreCase = true) }
    }

    private fun updateConfiguration(call: MethodCall) {
        call.argument<Boolean>("autoInsert")?.let { preferences.autoInsert = it }
        if (preferences.autoInsert) getSystemService(NotificationManager::class.java).cancel(2402)
        call.argument<Boolean>("haptics")?.let { preferences.haptics = it }
        call.argument<Boolean>("bubbleEnabled")?.let { preferences.bubbleEnabled = it }
        call.argument<String>("language")?.let { preferences.language = it }
        call.argument<String>("backend")?.let { preferences.backend = it }
        call.argument<String>("speechModel")?.let { preferences.speechModel = it }
        if (call.argument<Boolean>("autoInsert") == false && Build.VERSION.SDK_INT >= 33 &&
            ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.POST_NOTIFICATIONS), 4103)
        }
        CleanVoiceAccessibilityService.refreshBubbleVisibility()
    }

    companion object {
        private const val METHOD_CHANNEL = "dev.murmur.ai/methods"
        private const val EVENT_CHANNEL = "dev.murmur.ai/events"
        private const val MICROPHONE_REQUEST = 4102
    }
}
