package dev.murmur.ai.accessibility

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
        hintText: String? = null,
    ): TextEdit? {
        require(insertion.isNotBlank()) { "Insertion text must not be blank." }
        if (showingHint || existingText.isEmpty()) {
            return TextEdit(insertion, insertion.length)
        }

        // A missing hint flag does not prove that the accessibility text is
        // real content. Refuse an ambiguous label rather than copy it into the
        // field or erase an identically spelled word the user actually typed.
        if (!hintText.isNullOrEmpty() && existingText == hintText &&
            selectionStart <= 0 && selectionEnd <= 0
        ) return null

        if (selectionStart in 0..existingText.length &&
            selectionEnd in selectionStart..existingText.length
        ) {
            val replacement = existingText.substring(0, selectionStart) +
                insertion + existingText.substring(selectionEnd)
            return TextEdit(replacement, selectionStart + insertion.length)
        }

        // Without a usable editor connection or selection, a node may expose
        // only its label. Appending it would turn the placeholder into content.
        return null
    }
}
