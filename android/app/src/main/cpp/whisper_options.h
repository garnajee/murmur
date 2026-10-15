#pragma once

#include <algorithm>
#include <string>
#include <thread>
#include "whisper.h"

// Whisper's default encoder always evaluates a 30-second (1500-token) audio
// window. Dictation clips are usually much shorter, so keep the complete
// recording plus 1.28 seconds of silence and round up for efficient kernels.
// Small needs a 768-token floor to preserve accuracy on real phone captures;
// this still halves the usual 30-second encoder window for short dictations.
// Long recordings retain the model's full context.
inline int dictation_audio_context(int sample_count) {
    if (sample_count <= 0) return 0;
    constexpr int samples_per_context_token = WHISPER_SAMPLE_RATE / 50;
    constexpr int trailing_context_tokens = 64;
    constexpr int context_quantum = 128;
    const int speech_tokens =
        (sample_count + samples_per_context_token - 1) / samples_per_context_token;
    const int rounded =
        ((speech_tokens + trailing_context_tokens + context_quantum - 1) / context_quantum) *
        context_quantum;
    return std::clamp(rounded, 768, 1500);
}

// Shared by Android and the offline native smoke test. The caller keeps the
// language string alive until whisper_full returns.
inline whisper_full_params dictation_params(const std::string &language, int sample_count = 0) {
    whisper_full_params params = whisper_full_default_params(WHISPER_SAMPLING_GREEDY);
    params.n_threads = std::clamp(
        static_cast<int>(std::thread::hardware_concurrency()) - 1, 2, 6);
    params.translate = false;
    params.no_context = true;
    params.no_timestamps = true;
    params.print_progress = false;
    params.print_realtime = false;
    params.print_timestamps = false;
    params.suppress_blank = true;
    params.suppress_nst = true;
    params.temperature = 0.0f;
    // No multi-temperature / multi-decoder retries on the interactive path.
    params.temperature_inc = 0.0f;
    params.greedy.best_of = 1;
    params.audio_ctx = dictation_audio_context(sample_count);
    params.language = language.c_str();
    // true is detection-only and returns without decoding a transcript.
    params.detect_language = false;
    return params;
}
