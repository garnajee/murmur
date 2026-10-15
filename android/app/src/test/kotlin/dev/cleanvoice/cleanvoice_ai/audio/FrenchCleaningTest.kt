package dev.cleanvoice.cleanvoice_ai.audio

import dev.cleanvoice.cleanvoice_ai.inference.StrictFillerGuard
import org.junit.Assert.assertEquals
import org.junit.Test

class FrenchCleaningTest {
    @Test
    fun removesOnlyStandaloneFrenchHesitation() {
        assertEquals("bonjour à tous", StrictFillerGuard.cleanDeterministically("euh bonjour euh à tous"))
        val text = "Je je veux euh-là, meuh et l’euh cité."
        assertEquals(text, StrictFillerGuard.cleanDeterministically(text))
    }

    @Test
    fun rejectsTranslation() {
        assertEquals("Bonjour à tous.", StrictFillerGuard.acceptOrFallback("Bonjour à tous.", "Hello everyone."))
    }
}
