package dev.cleanvoice.cleanvoice_ai.accessibility

import org.junit.Assert.assertEquals
import org.junit.Test

class TextInsertionTest {
    @Test
    fun visibleHintIsNotInsertedAsExistingText() {
        val edit = TextInsertion.compose(
            existingText = "Que recherchez-vous ?",
            selectionStart = -1,
            selectionEnd = -1,
            insertion = "Bonjour à tous.",
            showingHint = true,
        )

        assertEquals("Bonjour à tous.", edit.text)
        assertEquals(15, edit.cursor)
    }

    @Test
    fun selectedTextIsReplacedAndCursorMovesAfterInsertion() {
        val edit = TextInsertion.compose(
            existingText = "Bonjour ancien monde",
            selectionStart = 8,
            selectionEnd = 14,
            insertion = "nouveau",
            showingHint = false,
        )

        assertEquals("Bonjour nouveau monde", edit.text)
        assertEquals(15, edit.cursor)
    }

    @Test
    fun insertionUsesTheCurrentCursor() {
        val edit = TextInsertion.compose(
            existingText = "Bonjour monde",
            selectionStart = 8,
            selectionEnd = 8,
            insertion = "beau ",
            showingHint = false,
        )

        assertEquals("Bonjour beau monde", edit.text)
        assertEquals(13, edit.cursor)
    }

    @Test
    fun missingSelectionAppendsWithASeparator() {
        val edit = TextInsertion.compose(
            existingText = "Bonjour",
            selectionStart = -1,
            selectionEnd = -1,
            insertion = "le monde",
            showingHint = false,
        )

        assertEquals("Bonjour le monde", edit.text)
        assertEquals(16, edit.cursor)
    }
}
