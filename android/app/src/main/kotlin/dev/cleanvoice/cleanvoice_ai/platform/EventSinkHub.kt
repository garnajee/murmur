package dev.cleanvoice.cleanvoice_ai.platform

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel

object EventSinkHub {
    private val mainHandler = Handler(Looper.getMainLooper())

    @Volatile
    private var sink: EventChannel.EventSink? = null

    fun attach(eventSink: EventChannel.EventSink?) {
        sink = eventSink
    }

    fun emit(type: String, values: Map<String, Any?> = emptyMap()) {
        val payload = mutableMapOf<String, Any?>("type" to type)
        payload.putAll(values)
        mainHandler.post { sink?.success(payload) }
    }

    fun error(message: String) {
        emit("error", mapOf("message" to message))
    }
}

