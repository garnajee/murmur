class FillerCleaner {
  const FillerCleaner._();

  static const _fillers = {
    'uh',
    'um',
    'er',
    'erm',
    'hmm',
    'hm',
    'mm',
    'ah',
    'euh',
  };

  /// Conservative fallback used when Gemma is unavailable or fails validation.
  /// It removes only standalone hesitation tokens and leaves every other token,
  /// its capitalization, and punctuation unchanged.
  static String clean(String input) {
    if (input.isEmpty) return input;

    final fillerPattern = RegExp(
      r'''(?<![\p{L}\p{N}_'’-])(uh|um|er|erm|hmm|hm|mm|ah|euh)(?![\p{L}\p{N}_'’-])''',
      caseSensitive: false,
      unicode: true,
    );
    final matches = fillerPattern.allMatches(input).toList();
    if (matches.isEmpty) return input;

    var cleaned = input;
    for (final match in matches.reversed) {
      final token = input.substring(match.start, match.end).toLowerCase();
      if (!_fillers.contains(token)) continue;

      var start = match.start;
      var end = match.end;
      while (end < cleaned.length && _isHorizontalSpace(cleaned[end])) {
        end++;
      }
      if (end == cleaned.length) {
        while (start > 0 && _isHorizontalSpace(cleaned[start - 1])) {
          start--;
        }
      }
      cleaned = cleaned.replaceRange(start, end, '');
    }
    return cleaned;
  }

  static bool isSafeTransformation(String original, String candidate) {
    if (original == candidate) return true;
    return clean(original) == candidate;
  }

  static bool _isHorizontalSpace(String character) =>
      character == ' ' || character == '\t';
}
