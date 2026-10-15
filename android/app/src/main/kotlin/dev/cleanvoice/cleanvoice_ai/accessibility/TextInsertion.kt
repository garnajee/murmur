package dev.cleanvoice.cleanvoice_ai.accessibility

internal data class TextEdit(
    val text: String,
    val cursor: Int,
)

internal object TextInsertion {
    fun compose(
        existingText: String,
        selectionStart: Int,
        selectionEnd: Int,
        insertion: String,
        showingHint: Boolean,
    ): TextEdit {
        require(insertion.isNotBlank()) { "Insertion text must not be blank." }
        val existing = if (showingHint) "" else existingText
        val start = if (showingHint) 0 else selectionStart
        val end = if (showingHint) 0 else selectionEnd

        if (start in 0..existing.length && end in start..existing.length) {
            val replacement = existing.substring(0, start) + insertion + existing.substring(end)
            return TextEdit(replacement, start + insertion.length)
        }

        val separator = if (existing.isNotEmpty() && !existing.last().isWhitespace()) " " else ""
        val replacement = existing + separator + insertion
        return TextEdit(replacement, replacement.length)
    }
}
