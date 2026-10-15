package dev.cleanvoice.cleanvoice_ai.platform

import android.content.Context

class NativePreferences(context: Context) {
    private val preferences = context.getSharedPreferences(FILE_NAME, Context.MODE_PRIVATE)

    var autoInsert: Boolean
        get() = preferences.getBoolean(KEY_AUTO_INSERT, true)
        set(value) = preferences.edit().putBoolean(KEY_AUTO_INSERT, value).apply()

    var haptics: Boolean
        get() = preferences.getBoolean(KEY_HAPTICS, true)
        set(value) = preferences.edit().putBoolean(KEY_HAPTICS, value).apply()

    var bubbleEnabled: Boolean
        get() = preferences.getBoolean(KEY_BUBBLE_ENABLED, true)
        set(value) = preferences.edit().putBoolean(KEY_BUBBLE_ENABLED, value).apply()

    var language: String
        get() = preferences.getString(KEY_LANGUAGE, "French") ?: "French"
        set(value) = preferences.edit().putString(KEY_LANGUAGE, value).apply()

    var backend: String
        get() = preferences.getString(KEY_BACKEND, "Auto") ?: "Auto"
        set(value) = preferences.edit().putString(KEY_BACKEND, value).apply()

    var speechModel: String
        get() = preferences.getString(KEY_SPEECH_MODEL, "Auto") ?: "Auto"
        set(value) = preferences.edit().putString(KEY_SPEECH_MODEL, value).apply()

    companion object {
        private const val FILE_NAME = "cleanvoice_native"
        private const val KEY_AUTO_INSERT = "auto_insert"
        private const val KEY_HAPTICS = "haptics"
        private const val KEY_BUBBLE_ENABLED = "bubble_enabled"
        private const val KEY_LANGUAGE = "language"
        private const val KEY_BACKEND = "backend"
        private const val KEY_SPEECH_MODEL = "speech_model"
    }
}
