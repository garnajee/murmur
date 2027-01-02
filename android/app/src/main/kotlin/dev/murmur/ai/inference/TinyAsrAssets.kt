package dev.murmur.ai.inference

import java.io.File

/** Shared, verified companions for every user-selected TinyASR language pack. */
internal object TinyAsrAssets {
    const val VAD_FILE = "silero_vad.onnx.gz"
    const val VAD_BYTES = 1936861L
    const val VAD_SHA256 = "4f4fd094f7d05a852d037c5c190c91fd2c0b87047f4f788da63ad7322e7fbc13"
    const val LID_FILE = "tinylid.bin.gz"
    const val LID_BYTES = 3877996L
    const val LID_SHA256 = "40237963d6012b31ac8a62a3efe887f0a1a1a07ed6dd99bf0b3e48b739029876"

    fun ready(directory: File): Boolean =
        verified(File(directory, VAD_FILE), VAD_BYTES, VAD_SHA256) &&
            verified(File(directory, LID_FILE), LID_BYTES, LID_SHA256)

    fun requireReady(directory: File) {
        check(verified(File(directory, VAD_FILE), VAD_BYTES, VAD_SHA256)) {
            "Download or verify Silero VAD in Models."
        }
        check(verified(File(directory, LID_FILE), LID_BYTES, LID_SHA256)) {
            "Download or verify TinyLID in Models for automatic language detection."
        }
    }

    private fun verified(file: File, bytes: Long, digest: String): Boolean =
        file.isFile && file.length() == bytes && runCatching {
            File("${file.path}.sha256").readText().trim().lowercase() == digest
        }.getOrDefault(false)
}
