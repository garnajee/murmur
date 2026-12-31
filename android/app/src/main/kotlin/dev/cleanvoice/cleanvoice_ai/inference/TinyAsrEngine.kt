package dev.cleanvoice.cleanvoice_ai.inference

import dev.cleanvoice.cleanvoice_ai.audio.SpeechInput
import java.io.File
import java.util.zip.GZIPInputStream
import org.json.JSONArray

class TinyAsrEngine {
    @Synchronized
    fun transcribe(model: File, audio: FloatArray, language: String): String {
        require(language == "fr" || language == "de") {
            "TinyASR Français : sélectionnez French ou German (pas Auto-detect)."
        }
        val vad = File(model.parentFile, "silero_vad.onnx.gz")
        check(vad.isFile) { "Téléchargez aussi le VAD Silero dans Models." }
        System.loadLibrary("cleanvoice_tinyasr")
        val modelFile = unpack(model, 160L * 1024 * 1024)
        val vadFile = unpack(vad, 16L * 1024 * 1024)
        val chunks = JSONArray(transcribeNative(modelFile.path, vadFile.path, SpeechInput.prepare(audio), language))
        val text = StringBuilder()
        for (i in 0 until chunks.length()) {
            val words = chunks.getJSONArray(i)
            for (j in 0 until words.length()) {
                val word = words.getJSONObject(j)
                if (text.isNotEmpty() && !word.optBoolean("join", false)) text.append(' ')
                text.append(word.getString("text"))
            }
        }
        return SpeechInput.requireSpokenText(text.toString().trim())
    }

    private fun unpack(source: File, limit: Long): File {
        // Decompressed files are private, disposable runtime artifacts.
        val result = File(source.path.removeSuffix(".gz"))
        if (result.isFile && result.lastModified() >= source.lastModified()) return result
        val partial = File("${result.path}.part")
        try {
            GZIPInputStream(source.inputStream().buffered()).use { input ->
                partial.outputStream().buffered().use { output ->
                    val buffer = ByteArray(65536)
                    var total = 0L
                    while (true) {
                        val count = input.read(buffer)
                        if (count < 0) break
                        total += count
                        check(total <= limit) { "Archive TinyASR trop volumineuse." }
                        output.write(buffer, 0, count)
                    }
                }
            }
            check(partial.renameTo(result)) { "Impossible de préparer le modèle TinyASR." }
            return result
        } finally {
            partial.delete()
        }
    }

    private external fun transcribeNative(model: String, vad: String, audio: FloatArray, language: String): String
}
