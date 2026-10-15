import 'package:cleanvoice_ai/core/native/cleanvoice_bridge.dart';
import 'package:cleanvoice_ai/features/cleaning/domain/filler_cleaner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final transcriptionPipelineProvider = Provider<TranscriptionPipeline>((ref) {
  return TranscriptionPipeline(ref.watch(cleanVoiceBridgeProvider));
});

class TranscriptResult {
  const TranscriptResult({
    required this.raw,
    required this.cleaned,
  });

  final String raw;
  final String cleaned;
}

class TranscriptionPipeline {
  const TranscriptionPipeline(this._bridge);

  final CleanVoiceBridge _bridge;

  Future<TranscriptResult> processAudio(
    String audioPath, {
    String language = 'auto',
    String speechModel = 'Auto',
  }) async {
    final raw = await _bridge.transcribeFile(
      audioPath,
      language: language,
      speechModel: speechModel,
    );
    return clean(raw);
  }

  Future<TranscriptResult> clean(String raw) async {
    if (raw.isEmpty) {
      return const TranscriptResult(
        raw: '',
        cleaned: '',
      );
    }

    try {
      final candidate = await _bridge.cleanTranscript(raw);
      if (FillerCleaner.isSafeTransformation(raw, candidate)) {
        return TranscriptResult(
          raw: raw,
          cleaned: candidate,
        );
      }
    } catch (_) {
      // The deterministic guard below is the privacy-safe, meaning-preserving
      // fallback. Native errors are surfaced by the recording controller.
    }

    return TranscriptResult(
      raw: raw,
      cleaned: FillerCleaner.clean(raw),
    );
  }
}
