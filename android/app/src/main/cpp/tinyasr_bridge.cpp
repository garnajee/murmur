#include <jni.h>
#include <algorithm>
#include <mutex>
#include <string>
#include <vector>
#include "tinyasr/include/tinyasr.h"

static std::mutex mutex;
static tinyasr_models *models = nullptr;
static std::string loaded;

extern "C" JNIEXPORT jstring JNICALL
Java_dev_cleanvoice_cleanvoice_1ai_inference_TinyAsrEngine_transcribeNative(
    JNIEnv *env, jobject, jstring modelPath, jstring vadPath, jfloatArray audio, jstring language) {
    std::lock_guard<std::mutex> guard(mutex);
    auto string = [env](jstring value) {
        const char *chars = env->GetStringUTFChars(value, nullptr);
        std::string result(chars);
        env->ReleaseStringUTFChars(value, chars);
        return result;
    };
    auto fail = [env](const char *message) -> jstring {
        env->ThrowNew(env->FindClass("java/lang/IllegalStateException"), message);
        return nullptr;
    };
    const auto path = string(modelPath), vad = string(vadPath), lang = string(language);
    char error[1024] = {};
    if (!models || loaded != path) {
        tinyasr_free(models);
        models = tinyasr_load_file(path.c_str(), vad.c_str(), error, sizeof(error));
        loaded.clear();
        if (!models) return fail(error);
        loaded = path;
        tinyasr_set_threads(models, 2);
    }
    tinyasr_file *file = tinyasr_file_new(models, lang.c_str(), 4, error, sizeof(error));
    if (!file) return fail(error);
    const int size = env->GetArrayLength(audio);
    // Keep JNI copies bounded and drain pieces as the native decoder produces them.
    std::vector<float> pcm(16000);
    std::string result = "[";
    bool first = true;
    auto drain = [&]() {
        while (const char *json = tinyasr_file_next(file)) {
            if (!first) result += ',';
            result += json;
            first = false;
        }
    };
    for (int offset = 0; offset < size; offset += 16000) {
        const int count = std::min(16000, size - offset);
        env->GetFloatArrayRegion(audio, offset, count, pcm.data());
        tinyasr_file_push(file, pcm.data(), count);
        drain();
    }
    tinyasr_file_finish(file);
    drain();
    tinyasr_file_free(file);
    result += ']';
    // NewStringUTF uses modified UTF-8. Return JSON bytes through a Java UTF-8
    // constructor so model output also preserves supplementary characters.
    jbyteArray bytes = env->NewByteArray(result.size());
    env->SetByteArrayRegion(bytes, 0, result.size(), reinterpret_cast<const jbyte *>(result.data()));
    jclass cls = env->FindClass("java/lang/String");
    return static_cast<jstring>(env->NewObject(cls,
        env->GetMethodID(cls, "<init>", "([BLjava/lang/String;)V"), bytes, env->NewStringUTF("UTF-8")));
}
