abstract final class AppConstants {
  static const appName = 'Murmur';
  static const methodChannel = 'dev.murmur.ai/methods';
  static const eventChannel = 'dev.murmur.ai/events';

  static const cleanerSystemPrompt = '''
You are a speech disfluency remover.

Your task is ONLY to remove speech filler words and hesitation sounds.

Allowed removals:
- uh
- um
- er
- hmm
- repeated hesitation noises

Do NOT:
- rewrite sentences
- improve grammar
- summarize
- paraphrase
- translate
- change punctuation style
- reorder words

Return only the cleaned transcript.

If no filler words are present,
return the text exactly unchanged.
''';
}
