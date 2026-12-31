package dev.cleanvoice.cleanvoice_ai.platform

import android.content.Context
import java.text.BreakIterator
import java.util.Locale

/** Local aggregate counters only. No network, identifiers or transcript storage. */
class DictationStats(context: Context) {
    private val prefs = context.getSharedPreferences("murmur_stats", Context.MODE_PRIVATE)

    @Synchronized fun record(text: String, seconds: Double, language: String) {
        if (seconds <= 0) return
        val count = countWords(text, language)
        if (count == 0L) return
        prefs.edit().putLong("words", prefs.getLong("words", 0) + count)
            .putLong("milliseconds", prefs.getLong("milliseconds", 0) + (seconds * 1000).toLong())
            .putLong("sessions", prefs.getLong("sessions", 0) + 1).commit()
    }
    @Synchronized fun snapshot(): Map<String, Any> {
        val words = prefs.getLong("words", 0)
        val milliseconds = prefs.getLong("milliseconds", 0)
        return mapOf("words" to words, "sessions" to prefs.getLong("sessions", 0), "minutes" to milliseconds / 60000.0,
            "wpm" to if (milliseconds > 0) words * 60000.0 / milliseconds else 0.0)
    }
    @Synchronized fun reset() { prefs.edit().clear().commit() }

    companion object {
        fun countWords(text: String, language: String): Long {
            val iterator = BreakIterator.getWordInstance(Locale.forLanguageTag(language))
            iterator.setText(text)
            var start = iterator.first()
            var count = 0L
            while (true) {
                val end = iterator.next()
                if (end == BreakIterator.DONE) break
                if (text.substring(start, end).any(Char::isLetterOrDigit)) count++
                start = end
            }
            return count
        }
    }
}
