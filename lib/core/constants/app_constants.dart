abstract final class AppConstants {
  static const appName = 'CleanVoice AI';
  static const methodChannel = 'dev.cleanvoice.ai/methods';
  static const eventChannel = 'dev.cleanvoice.ai/events';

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
