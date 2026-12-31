// Host smoke test: link with TinyASR's Rust c-api static library.
#include "tinyasr.h"
#include "tinylid.h"
#include <cassert>
#include <chrono>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <iterator>
#include <string>
#include <vector>

int main(int argc, char **argv) {
    if (argc != 4 && argc != 5) return 2; // model.tzf vad.onnx mono-16khz-pcm16.wav [tinylid.bin]
    char error[1024] = {};
    auto *models = tinyasr_load_file(argv[1], argv[2], error, sizeof(error));
    if (!models) { std::cerr << error; return 3; }
    tinyasr_set_threads(models, 2);
    std::ifstream input(argv[3], std::ios::binary);
    std::vector<unsigned char> bytes((std::istreambuf_iterator<char>(input)), {});
    std::vector<float> audio;
    for (size_t p = 12; p + 8 <= bytes.size();) {
        uint32_t length = uint32_t(bytes[p+4]) | uint32_t(bytes[p+5]) << 8 |
            uint32_t(bytes[p+6]) << 16 | uint32_t(bytes[p+7]) << 24;
        if (length > bytes.size() - p - 8) return 4;
        if (std::string(bytes.begin()+p, bytes.begin()+p+4) == "data") {
            for (size_t i=p+8; i+1<p+8+length; i+=2)
                audio.push_back(int16_t(uint16_t(bytes[i]) | uint16_t(bytes[i+1]) << 8) / 32768.f);
        }
        p += 8 + length + (length % 2);
    }
    if (audio.empty()) return 5;
    std::string language = "fr";
    if (argc == 5) {
        auto read = [](const char *name) {std::ifstream f(name,std::ios::binary);return std::vector<uint8_t>((std::istreambuf_iterator<char>(f)),{});};
        auto bytes=read(argv[4]), vad=read(argv[2]);
        auto *lid=tinylid_load(bytes.data(),bytes.size());
        if(!lid || tinylid_set_vad(lid,vad.data(),vad.size())!=0)return 7;
        char detected[32]={};
        if(tinylid_detect(lid,audio.data(),audio.size(),"fr,de",detected,sizeof(detected),nullptr)!=1)return 8;
        language=detected;
        std::cout << "Detected language: " << language << '\n';
        tinylid_free(lid);
        if(language!="fr")return 9;
    }
    auto *file = tinyasr_file_new(models, language.c_str(), 4, error, sizeof(error));
    assert(file);
    auto start = std::chrono::steady_clock::now();
    tinyasr_file_push(file, audio.data(), audio.size());
    tinyasr_file_finish(file);
    bool speech = false;
    while (const char *json = tinyasr_file_next(file)) {
        std::cout << json << '\n';
        if (std::string(json).find("Bonjour") != std::string::npos) speech = true;
    }
    std::cout << "Seconds: " << std::chrono::duration<double>(std::chrono::steady_clock::now()-start).count() << '\n';
    tinyasr_file_free(file);
    tinyasr_free(models);
    return speech ? 0 : 6;
}
