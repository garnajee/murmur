package dev.cleanvoice.cleanvoice_ai.inference

import java.io.File
import java.io.RandomAccessFile
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class WhisperModelsTest {
    @get:Rule
    val temporaryFolder = TemporaryFolder()

    @Test
    fun autoPrefersVerifiedSmallWhenBothModelsAreInstalled() {
        val small = installSmall()
        installTurbo()

        assertEquals(small, WhisperModels.select(temporaryFolder.root, "Auto"))
    }

    @Test
    fun autoPreservesInstalledTurboWhenSmallIsUnavailable() {
        val turbo = installTurbo()

        assertEquals(turbo, WhisperModels.select(temporaryFolder.root, "Auto"))
    }

    @Test
    fun autoUsesVerifiedTurboWhenSmallDownloadIsIncomplete() {
        installSmall(bytes = WhisperModels.FAST_BYTES - 1)
        val turbo = installTurbo()

        assertEquals(turbo, WhisperModels.select(temporaryFolder.root, "Auto"))
    }

    @Test
    fun accuratePreservesTurboEvenWhenSmallIsAvailable() {
        installSmall()
        val turbo = installTurbo()

        assertEquals(turbo, WhisperModels.select(temporaryFolder.root, "Accurate"))
    }

    @Test
    fun fastRequestsSmallWhenOnlyTurboIsInstalled() {
        installTurbo()

        assertSmallRequired()
    }

    @Test
    fun fastRejectsPartialSmallEvenWithMatchingVerificationSidecar() {
        installSmall(bytes = WhisperModels.FAST_BYTES - 1)

        assertSmallRequired()
    }

    @Test
    fun fastRejectsSmallWithoutVerificationSidecar() {
        installSmall(digest = null)

        assertSmallRequired()
    }

    @Test
    fun fastRejectsPartialVerificationSidecar() {
        installSmall(digest = WhisperModels.FAST_SHA256.take(32))

        assertSmallRequired()
    }

    @Test
    fun fastRejectsIncorrectVerificationSidecarWithoutFallingBackToTurbo() {
        installSmall(digest = WhisperModels.ACCURATE_SHA256)
        installTurbo()

        assertSmallRequired()
    }

    @Test
    fun autoRejectsUnverifiedModels() {
        installSmall(digest = null)
        installTurbo(digest = WhisperModels.FAST_SHA256)

        val error = assertThrows(IllegalStateException::class.java) {
            WhisperModels.select(temporaryFolder.root, "Auto")
        }

        assertTrue(error.message.orEmpty().contains("Whisper"))
        assertTrue(error.message.orEmpty().contains("Models"))
    }

    @Test
    fun accurateRejectsIncompleteTurboWithoutFallingBackToSmall() {
        installSmall()
        installTurbo(bytes = WhisperModels.ACCURATE_BYTES - 1)

        val error = assertThrows(IllegalStateException::class.java) {
            WhisperModels.select(temporaryFolder.root, "Accurate")
        }

        assertTrue(error.message.orEmpty().contains("Whisper Turbo"))
    }

    @Test
    fun verifiedSmallSupportsUppercaseDigestAndTrailingNewline() {
        val small = installSmall(digest = WhisperModels.FAST_SHA256.uppercase() + "\n")

        assertEquals(small, WhisperModels.select(temporaryFolder.root, "Fast"))
    }

    private fun assertSmallRequired() {
        val error = assertThrows(IllegalStateException::class.java) {
            WhisperModels.select(temporaryFolder.root, "Fast")
        }
        assertTrue(error.message.orEmpty().contains("Whisper Small"))
        assertTrue(error.message.orEmpty().contains("mode rapide"))
    }

    private fun installSmall(
        bytes: Long = WhisperModels.FAST_BYTES,
        digest: String? = WhisperModels.FAST_SHA256,
    ): File = installModel(WhisperModels.FAST_FILE, bytes, digest)

    private fun installTurbo(
        bytes: Long = WhisperModels.ACCURATE_BYTES,
        digest: String? = WhisperModels.ACCURATE_SHA256,
    ): File = installModel(WhisperModels.ACCURATE_FILE, bytes, digest)

    private fun installModel(name: String, bytes: Long, digest: String?): File {
        val file = File(temporaryFolder.root, "whisper/$name")
        check(file.parentFile!!.isDirectory || file.parentFile!!.mkdirs())
        // Sparse fixtures exercise selection without allocating model weights.
        // Checksum calculation itself belongs to the download verification tests.
        RandomAccessFile(file, "rw").use { it.setLength(bytes) }
        if (digest != null) File("${file.path}.sha256").writeText(digest)
        return file
    }
}
