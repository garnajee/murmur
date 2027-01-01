package dev.murmur.ai.accessibility

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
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

        assertEquals("Bonjour à tous.", requireNotNull(edit).text)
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

        assertEquals("Bonjour nouveau monde", requireNotNull(edit).text)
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

        assertEquals("Bonjour beau monde", requireNotNull(edit).text)
        assertEquals(13, edit.cursor)
    }

    @Test
    fun missingSelectionDoesNotAppendUnverifiedAccessibilityText() {
        val edit = TextInsertion.compose(
            existingText = "Bonjour",
            selectionStart = -1,
            selectionEnd = -1,
            insertion = "le monde",
            showingHint = false,
        )

        assertNull(edit)
    }

    @Test
    fun messageAndEmailHintsNeverBecomeEditorContent() {
        for (placeholder in listOf("Message", "email", "Message…", "Adresse e-mail")) {
            for (selection in listOf(-1, 0, placeholder.length)) {
                val edit = TextInsertion.compose(
                    existingText = placeholder,
                    selectionStart = selection,
                    selectionEnd = selection,
                    insertion = "Bonjour",
                    showingHint = true,
                    hintText = placeholder,
                )
                assertEquals("Bonjour", requireNotNull(edit).text)
                assertEquals(7, edit.cursor)
            }
        }
    }

    @Test
    fun unmarkedHintsWithNoRealSelectionAreNotCopiedOrGuessed() {
        for (selection in listOf(-1, 0)) {
            assertNull(TextInsertion.compose(
                existingText = "Message",
                selectionStart = selection,
                selectionEnd = selection,
                insertion = "Bonjour",
                showingHint = false,
                hintText = "Message",
            ))
        }
    }

    @Test
    fun realWordsIdenticalToHintsRemainWhenTheCaretIsInTheirContent() {
        for (word in listOf("Message", "email")) {
            val edit = TextInsertion.compose(
                existingText = word,
                selectionStart = word.length,
                selectionEnd = word.length,
                insertion = " reçu",
                showingHint = false,
                hintText = word,
            )
            assertEquals("$word reçu", requireNotNull(edit).text)
        }
    }

    @Test
    fun emptyEditorAcceptsDictationEvenWithoutASelection() {
        val edit = TextInsertion.compose("", -1, -1, "Bonjour", false, "Message")
        assertEquals("Bonjour", requireNotNull(edit).text)
        assertEquals(7, edit.cursor)
    }

    @Test
    fun hintLikeWordsInsideRealContentArePreserved() {
        val content = "Message : mon email"
        val edit = TextInsertion.compose(
            existingText = content,
            selectionStart = content.length,
            selectionEnd = content.length,
            insertion = " est personnel",
            showingHint = false,
            hintText = "Message",
        )
        assertEquals("Message : mon email est personnel", requireNotNull(edit).text)
    }

    @Test
    fun dictatedWordsMatchingThePlaceholderAreNotFiltered() {
        val dictation = "Mon email contient le mot Message."
        val edit = TextInsertion.compose("Message", 0, 0, dictation, true, "Message")
        assertEquals(dictation, requireNotNull(edit).text)
    }
}
