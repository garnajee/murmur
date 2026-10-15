import 'package:cleanvoice_ai/features/cleaning/domain/filler_cleaner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FillerCleaner', () {
    test('removes French hesitation without rewriting French speech', () {
      expect(
        FillerCleaner.clean('Euh je voudrais euh réserver pour demain.'),
        'je voudrais réserver pour demain.',
      );
      const unchanged = 'Je je veux le mot euh-là, meuh et l’euh cité.';
      expect(FillerCleaner.clean(unchanged), unchanged);
      expect(
        FillerCleaner.isSafeTransformation(
          'Bonjour à tous.',
          'Hello everyone.',
        ),
        isFalse,
      );
    });
    test('removes only supported standalone hesitation words', () {
      expect(
        FillerCleaner.clean(
          'uh hello I wanted to ask uh if tomorrow you are open',
        ),
        'hello I wanted to ask if tomorrow you are open',
      );
      expect(
        FillerCleaner.clean('well uh I would like to book a table'),
        'well I would like to book a table',
      );
    });

    test('does not remove repeated meaningful phrases', () {
      const transcript = 'I think I think we should go there';
      expect(FillerCleaner.clean(transcript), transcript);
    });

    test('does not remove filler-like fragments inside words', () {
      const transcript = 'The summer hermit said uh-huh';
      expect(FillerCleaner.clean(transcript), transcript);
    });

    test('handles adjacent hesitations and trailing spaces conservatively', () {
      expect(FillerCleaner.clean('um   er  hello'), 'hello');
      expect(FillerCleaner.clean('hello hmm   '), 'hello');
    });

    test('rejects rewriting as an unsafe transformation', () {
      const original = 'uh I can meet tomorrow at five';
      expect(
        FillerCleaner.isSafeTransformation(
          original,
          'I am available tomorrow at 5 PM.',
        ),
        isFalse,
      );
      expect(
        FillerCleaner.isSafeTransformation(
          original,
          'I can meet tomorrow at five',
        ),
        isTrue,
      );
    });
  });
}
