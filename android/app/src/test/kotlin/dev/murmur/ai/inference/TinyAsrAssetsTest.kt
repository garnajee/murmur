package dev.murmur.ai.inference

import java.io.File
import java.io.RandomAccessFile
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class TinyAsrAssetsTest {
    @Rule @JvmField val temporary = TemporaryFolder()

    private fun asset(name: String, size: Long, hash: String): File {
        val file = File(temporary.root, name)
        RandomAccessFile(file, "rw").use { it.setLength(size) }
        File("${file.path}.sha256").writeText(hash)
        return file
    }

    @Test fun automaticModeRequiresBothVerifiedCompanions() {
        assertFalse(TinyAsrAssets.ready(temporary.root))
        asset(TinyAsrAssets.VAD_FILE, TinyAsrAssets.VAD_BYTES, TinyAsrAssets.VAD_SHA256)
        assertFalse(TinyAsrAssets.ready(temporary.root))
        asset(TinyAsrAssets.LID_FILE, TinyAsrAssets.LID_BYTES, TinyAsrAssets.LID_SHA256)
        assertTrue(TinyAsrAssets.ready(temporary.root))
        TinyAsrAssets.requireReady(temporary.root)
    }

    @Test fun aMissingTinyLidReportsTheRequiredDownloadBeforeRecording() {
        asset(TinyAsrAssets.VAD_FILE, TinyAsrAssets.VAD_BYTES, TinyAsrAssets.VAD_SHA256)
        val error = assertThrows(IllegalStateException::class.java) {
            TinyAsrAssets.requireReady(temporary.root)
        }
        assertTrue(error.message!!.contains("TinyLID"))
    }

    @Test fun incompleteOrUnverifiedCompanionsAreRefused() {
        val vad = asset(TinyAsrAssets.VAD_FILE, TinyAsrAssets.VAD_BYTES, TinyAsrAssets.VAD_SHA256)
        val lid = asset(TinyAsrAssets.LID_FILE, TinyAsrAssets.LID_BYTES, TinyAsrAssets.LID_SHA256)
        RandomAccessFile(vad, "rw").use { it.setLength(1) }
        assertFalse(TinyAsrAssets.ready(temporary.root))
        asset(TinyAsrAssets.VAD_FILE, TinyAsrAssets.VAD_BYTES, TinyAsrAssets.VAD_SHA256)
        File("${lid.path}.sha256").writeText("0".repeat(64))
        assertFalse(TinyAsrAssets.ready(temporary.root))
        File("${lid.path}.sha256").delete()
        assertFalse(TinyAsrAssets.ready(temporary.root))
    }
}
