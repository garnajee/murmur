package dev.murmur.ai.inference

import java.io.File
import org.json.JSONObject

object WhisperModels {
    const val FAST_FILE = "ggml-small.bin"
    const val FAST_BYTES = 487601967L
    const val FAST_SHA256 = "1be3a9b2063867b937e64e2ec7483364a79917e157fa98c5d94b5c1fffea987b"
    const val ACCURATE_FILE = "ggml-large-v3-turbo.bin"
    const val ACCURATE_BYTES = 1624555275L
    const val ACCURATE_SHA256 = "1fc70f774d38eb169993ac391eea357ef47c88757ef72ee5943879b7e8e2bc69"

    fun select(root: File, preference: String): File {
        if (preference == "Auto") {
            val candidates = File(root,"tinyasr").listFiles()?.filter { it.name.endsWith(".tzf.gz") }.orEmpty()
            for (file in candidates.sortedByDescending { it.name.startsWith(java.util.Locale.getDefault().language + "-") }) {
                val selected = runCatching { select(root,"tinyasr:${file.name}:auto") }.getOrNull()
                if(selected != null && TinyAsrAssets.ready(File(root, "tinyasr"))) return selected
            }
        }
        if (preference.startsWith("tinyasr:")) {
            val name = preference.split(':').getOrNull(1).orEmpty()
            require(Regex("[a-zA-Z0-9-]+\\.tzf\\.gz").matches(name)) { "Invalid TinyASR pack" }
            val model = File(root, "tinyasr/$name")
            val metadata = File("${model.path}.json")
            check(model.isFile && metadata.isFile) { "Download the selected TinyASR pack in Models." }
            val info = JSONObject(metadata.readText())
            check(model.length() == info.getLong("bytes") && File("${model.path}.sha256").readText().trim() == info.getString("sha256")) { "Verify the TinyASR pack in Models." }
            TinyAsrAssets.requireReady(File(root, "tinyasr"))
            return model
        }
        if (preference == "TinyASR") {
            val model = File(root, "tinyasr/fr-de.tzf.gz")
            check(model.isFile && model.length() == 32274593L &&
                File("${model.path}.sha256").isFile &&
                File("${model.path}.sha256").readText().trim() ==
                "bad824503ae2250abab9004e36e863746e540209e01200a2294314e185a6b226") {
                "Téléchargez ou importez le modèle officiel TinyASR Français dans Models."
            }
            TinyAsrAssets.requireReady(File(root, "tinyasr"))
            return model
        }
        val fast = File(root, "whisper/$FAST_FILE")
        val accurate = File(root, "whisper/$ACCURATE_FILE")
        val fastReady = verified(fast, FAST_BYTES, FAST_SHA256)
        val accurateReady = verified(accurate, ACCURATE_BYTES, ACCURATE_SHA256)
        return when (preference) {
            "Auto" -> when {
                fastReady -> fast
                accurateReady -> accurate
                else -> error("Téléchargez ou vérifiez un modèle Whisper dans Models.")
            }
            "Fast" -> {
                check(fastReady) { "Téléchargez ou vérifiez Whisper Small (488 Mo) pour le mode rapide." }
                fast
            }
            "Accurate" -> {
                check(accurateReady) { "Téléchargez ou vérifiez Whisper Turbo pour le mode précis." }
                accurate
            }
            else -> error("Unknown speech model preference: $preference")
        }
    }

    // The downloader hashes the complete file before writing its sidecar.
    // Do not re-hash gigabytes on the interactive recording path.
    private fun verified(file: File, expectedBytes: Long, digest: String): Boolean {
        if (!file.isFile || file.length() != expectedBytes) return false
        return runCatching { File("${file.path}.sha256").readText().trim().lowercase() == digest }
            .getOrDefault(false)
    }
}
