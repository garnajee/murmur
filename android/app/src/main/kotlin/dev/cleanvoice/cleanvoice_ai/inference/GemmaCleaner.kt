package dev.cleanvoice.cleanvoice_ai.inference

import android.content.Context
import com.google.ai.edge.litertlm.Backend
import com.google.ai.edge.litertlm.Content
import com.google.ai.edge.litertlm.Contents
import com.google.ai.edge.litertlm.ConversationConfig
import com.google.ai.edge.litertlm.Engine
import com.google.ai.edge.litertlm.EngineConfig
import com.google.ai.edge.litertlm.SamplerConfig
import java.io.File
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.withContext

class GemmaCleaner(private val context: Context) {
    private val mutex = Mutex()
    private var engine: Engine? = null
    private var loadedKey: String? = null

    suspend fun clean(
        model: File,
        transcript: String,
        backendName: String,
    ): String {
        if (transcript.isEmpty()) return transcript

        if (backendName.equals("Auto", ignoreCase = true)) {
            // The guard accepts a model answer only when it exactly matches
            // this transformation. Auto can therefore return the equivalent
            // accepted result immediately, avoiding 4B inference by default.
            return StrictFillerGuard.cleanDeterministically(transcript)
        }
        require(model.exists()) { "Gemma model is not installed." }

        return withContext(Dispatchers.IO) {
            mutex.lock()
            try {
                val activeEngine = ensureEngine(model, backendName)
                val config = ConversationConfig(
                    systemInstruction = Contents.of(SYSTEM_PROMPT),
                    samplerConfig = SamplerConfig(
                        topK = 1,
                        topP = 0.1,
                        temperature = 0.0,
                    ),
                )
                val response = activeEngine.createConversation(config).use { conversation ->
                    conversation.sendMessage(transcript)
                }
                val candidate = response.contents.contents
                    .filterIsInstance<Content.Text>()
                    .joinToString(separator = "") { it.text }
                StrictFillerGuard.acceptOrFallback(transcript, candidate)
            } finally {
                mutex.unlock()
            }
        }
    }

    private suspend fun ensureEngine(model: File, backendName: String): Engine {
        val backend = when (backendName.uppercase()) {
            "GPU" -> Backend.GPU()
            else -> Backend.CPU()
        }
        val key = "${model.absolutePath}:${backendName.uppercase()}"
        engine?.let { existing ->
            if (loadedKey == key) return existing
            engine = null
            loadedKey = null
            existing.close()
        }

        val created = Engine(
            EngineConfig(
                modelPath = model.absolutePath,
                backend = backend,
                cacheDir = File(context.cacheDir, "litert-lm").apply { mkdirs() }.absolutePath,
            ),
        )
        try {
            created.initialize()
        } catch (error: Throwable) {
            created.close()
            throw error
        }
        engine = created
        loadedKey = key
        return created
    }

    fun close() {
        engine?.close()
        engine = null
        loadedKey = null
    }

    companion object {
        const val SYSTEM_PROMPT = """You are a speech disfluency remover.

Your task is ONLY to remove speech filler words and hesitation sounds.

Allowed removals:
- uh
- um
- er
- hmm
- repeated hesitation noises

Do NOT:
- rewrite sentences
- improve grammar
- summarize
- paraphrase
- translate
- change punctuation style
- reorder words

Return only the cleaned transcript.

If no filler words are present,
return the text exactly unchanged."""
    }
}
