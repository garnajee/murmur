#include "whisper_options.h"
#include <chrono>
#include <cctype>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <iterator>
#include <vector>

std::string normalize(const std::string &text) {
    std::string result;
    bool space = false;
    for (unsigned char c : text) {
        if (c == '.' || c == ',' || c == '?' || c == '!' || c == ':' || c == ';') continue;
        if (std::isspace(c) || c == '-') {
            space = !result.empty();
        } else {
            if (space) result += ' ';
            space = false;
            result += static_cast<char>(c < 128 ? std::tolower(c) : c);
        }
    }
    return result;
}

int main(int argc, char **argv) {
    if (argc != 3 && argc != 4) {
        std::cerr << "Usage: whisper_smoke model.bin mono-16khz-pcm16.wav [expected transcript]\n";
        return 2;
    }
    if (dictation_audio_context(0) != 0 ||
        dictation_audio_context(16'000) != 768 ||
        dictation_audio_context(160'000) != 768 ||
        dictation_audio_context(480'000) != 1500) {
        std::cerr << "FAIL: adaptive audio context bounds changed\n";
        return 2;
    }
    std::ifstream file(argv[2], std::ios::binary);
    std::vector<unsigned char> bytes((std::istreambuf_iterator<char>(file)), {});
    auto u32 = [&](size_t p) {
        return uint32_t(bytes[p]) | uint32_t(bytes[p + 1]) << 8 |
            uint32_t(bytes[p + 2]) << 16 | uint32_t(bytes[p + 3]) << 24;
    };
    if (bytes.size() < 44 || std::string(bytes.begin(), bytes.begin() + 4) != "RIFF") return 2;
    std::vector<float> audio;
    bool valid_format = false;
    for (size_t p = 12; p + 8 <= bytes.size();) {
        const size_t length = u32(p + 4);
        if (length > bytes.size() - p - 8) return 2;
        const std::string tag(bytes.begin() + p, bytes.begin() + p + 4);
        if (tag == "fmt " && length >= 16) {
            valid_format = bytes[p + 8] == 1 && bytes[p + 10] == 1 &&
                u32(p + 12) == 16000 && bytes[p + 22] == 16;
        }
        if (tag == "data") {
            for (size_t i = p + 8; i + 1 < p + 8 + length; i += 2) {
                audio.push_back(static_cast<int16_t>(uint16_t(bytes[i]) |
                    uint16_t(bytes[i + 1]) << 8) / 32768.0f);
            }
        }
        p += 8 + length + (length % 2);
    }
    if (!valid_format || audio.empty()) return 2;
    // Match Android SpeechInput's padding for utterances shorter than 1 s.
    if (audio.size() < 16000) audio.resize(16000, 0.0f);
    auto context_params = whisper_context_default_params();
    context_params.use_gpu = false;
    auto *context = whisper_init_from_file_with_params(argv[1], context_params);
    if (!context) return 3;
    bool passed = true;
    for (const std::string language : {"fr", "auto"}) {
        const auto start = std::chrono::steady_clock::now();
        auto params = dictation_params(language, static_cast<int>(audio.size()));
        if (whisper_full(context, params, audio.data(), static_cast<int>(audio.size())) != 0) {
            passed = false;
            break;
        }
        std::string transcript;
        for (int i = 0; i < whisper_full_n_segments(context); ++i) {
            transcript += whisper_full_get_segment_text(context, i);
        }
        std::cout << language << ": " << transcript << "\n";
        std::cout << "CPU seconds: " << std::chrono::duration<double>(
            std::chrono::steady_clock::now() - start).count() << std::endl;
        const std::string actual = normalize(transcript);
        const bool matches = argc == 4 ? actual == normalize(argv[3]) :
            (actual == normalize("Bonjour, je voudrais réserver une table pour demain soir à 19h.") ||
             actual == normalize("Bonjour, je voudrais réserver une table pour demain soir à dix-neuf heures."));
        if (!matches) std::cerr << "FAIL: transcription changed or repeated the expected words\n";
        passed &= matches;
    }
    whisper_free(context);
    return passed ? 0 : 1;
}
