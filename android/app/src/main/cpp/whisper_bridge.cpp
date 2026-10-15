#include <jni.h>
#include <android/log.h>

#include <algorithm>
#include <chrono>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

#include "whisper.h"
#include "whisper_options.h"

namespace {

std::mutex g_mutex;
whisper_context *g_context = nullptr;
std::string g_model_path;

void throw_java(JNIEnv *env, const char *message) {
    jclass exception = env->FindClass("java/lang/IllegalStateException");
    if (exception != nullptr) {
        env->ThrowNew(exception, message);
    }
}

whisper_context *load_context(const std::string &model_path) {
    if (g_context != nullptr && g_model_path == model_path) {
        return g_context;
    }
    if (g_context != nullptr) {
        whisper_free(g_context);
        g_context = nullptr;
        g_model_path.clear();
    }

    whisper_context_params context_params = whisper_context_default_params();
    context_params.use_gpu = false;
    g_context = whisper_init_from_file_with_params(model_path.c_str(), context_params);
    if (g_context != nullptr) {
        g_model_path = model_path;
    }
    return g_context;
}

}  // namespace

extern "C" JNIEXPORT jstring JNICALL
Java_dev_cleanvoice_cleanvoice_1ai_inference_WhisperEngine_transcribeNative(
    JNIEnv *env,
    jobject,
    jstring model_path_value,
    jfloatArray pcm_value,
    jstring language_value) {
    if (model_path_value == nullptr || pcm_value == nullptr || language_value == nullptr) {
        throw_java(env, "Whisper received invalid input.");
        return nullptr;
    }

    const char *model_chars = env->GetStringUTFChars(model_path_value, nullptr);
    const char *language_chars = env->GetStringUTFChars(language_value, nullptr);
    const jsize sample_count = env->GetArrayLength(pcm_value);
    std::vector<float> pcm(static_cast<size_t>(sample_count));
    env->GetFloatArrayRegion(pcm_value, 0, sample_count, pcm.data());

    const std::string model_path(model_chars);
    const std::string language(language_chars);
    env->ReleaseStringUTFChars(model_path_value, model_chars);
    env->ReleaseStringUTFChars(language_value, language_chars);

    std::lock_guard<std::mutex> lock(g_mutex);
    whisper_context *context = load_context(model_path);
    if (context == nullptr) {
        throw_java(env, "Unable to load the Whisper model.");
        return nullptr;
    }

    whisper_full_params params = dictation_params(language, static_cast<int>(pcm.size()));
    if (language != "auto" && whisper_lang_id(language.c_str()) < 0) {
        throw_java(env, "Unsupported speech language. Select French or Auto-detect.");
        return nullptr;
    }

    const auto started_at = std::chrono::steady_clock::now();
    const int status = whisper_full(
        context,
        params,
        pcm.data(),
        static_cast<int>(pcm.size()));
    const auto elapsed_ms = std::chrono::duration_cast<std::chrono::milliseconds>(
        std::chrono::steady_clock::now() - started_at).count();
    __android_log_print(
        ANDROID_LOG_INFO,
        "CleanVoiceWhisper",
        "transcribe samples=%d audio_ctx=%d threads=%d status=%d elapsed_ms=%lld",
        static_cast<int>(pcm.size()),
        params.audio_ctx,
        params.n_threads,
        status,
        static_cast<long long>(elapsed_ms));
    if (status != 0) {
        throw_java(env, "whisper.cpp failed to transcribe the recording.");
        return nullptr;
    }

    std::string transcript;
    const int segment_count = whisper_full_n_segments(context);
    for (int index = 0; index < segment_count; ++index) {
        const char *text = whisper_full_get_segment_text(context, index);
        if (text != nullptr) transcript.append(text);
    }
    return env->NewStringUTF(transcript.c_str());
}

extern "C" JNIEXPORT jboolean JNICALL
Java_dev_cleanvoice_cleanvoice_1ai_inference_WhisperEngine_prepareNative(
    JNIEnv *env,
    jobject,
    jstring model_path_value) {
    if (model_path_value == nullptr) {
        return JNI_FALSE;
    }

    const char *model_chars = env->GetStringUTFChars(model_path_value, nullptr);
    if (model_chars == nullptr) {
        return JNI_FALSE;
    }
    const std::string model_path(model_chars);
    env->ReleaseStringUTFChars(model_path_value, model_chars);

    // The same mutex is used by transcription, so a first request can safely
    // wait for an in-flight preload instead of loading a second context.
    std::lock_guard<std::mutex> lock(g_mutex);
    return load_context(model_path) != nullptr ? JNI_TRUE : JNI_FALSE;
}

extern "C" JNIEXPORT void JNICALL JNI_OnUnload(JavaVM *, void *) {
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_context != nullptr) {
        whisper_free(g_context);
        g_context = nullptr;
        g_model_path.clear();
    }
}
