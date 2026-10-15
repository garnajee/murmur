import 'package:cleanvoice_ai/features/models/domain/model_definition.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('built-in models pin complete SHA-256 values and expected sizes', () {
    for (final model in ModelCatalog.builtInModels) {
      expect(model.sha256, hasLength(64));
      expect(RegExp(r'^[a-f0-9]{64}$').hasMatch(model.sha256), isTrue);
      expect(model.expectedBytes, greaterThan(100000000));
      expect(model.downloadUri.scheme, 'https');
    }
  });
  test('fast model is multilingual and uses the verified publisher artifact',
      () {
    expect(ModelCatalog.whisperSmall.fileName, 'ggml-small.bin');
    expect(ModelCatalog.whisperSmall.expectedBytes, 487601967);
    expect(
      ModelCatalog.whisperSmall.sha256,
      '1be3a9b2063867b937e64e2ec7483364a79917e157fa98c5d94b5c1fffea987b',
    );
  });
}
