package dev.cleanvoice.cleanvoice_ai.inference

object StrictFillerGuard {
    private val filler = Regex(
        "(?<![\\p{L}\\p{N}_'’\\-])(?:uh|um|er|erm|hmm|hm|mm|ah|euh)(?![\\p{L}\\p{N}_'’\\-])",
        RegexOption.IGNORE_CASE,
    )

    fun cleanDeterministically(input: String): String {
        if (!filler.containsMatchIn(input)) return input

        var cleaned = input
        filler.findAll(input).toList().asReversed().forEach { match ->
            var start = match.range.first
            var end = match.range.last + 1
            while (end < cleaned.length && cleaned[end].isHorizontalSpace()) end++
            if (end == cleaned.length) {
                while (start > 0 && cleaned[start - 1].isHorizontalSpace()) start--
            }
            cleaned = cleaned.removeRange(start, end)
        }
        return cleaned
    }

    fun acceptOrFallback(original: String, candidate: String): String {
        if (candidate == original) return original
        val allowedResult = cleanDeterministically(original)
        return if (candidate == allowedResult) candidate else allowedResult
    }

    private fun Char.isHorizontalSpace(): Boolean = this == ' ' || this == '\t'
}
