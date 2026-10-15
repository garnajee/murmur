package dev.cleanvoice.cleanvoice_ai.platform

object TranscriptDelivery {
    fun deliver(
        text: String,
        autoInsert: Boolean,
        insert: (String) -> Boolean,
        copyAndNotify: (String) -> Unit,
    ): Boolean {
        require(text.isNotBlank()) { "Aucune parole détectée." }
        if (!autoInsert) {
            copyAndNotify(text)
            return false
        }
        check(insert(text)) { "Impossible d’insérer le texte dans le champ sélectionné." }
        return true
    }
}
