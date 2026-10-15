cmake_minimum_required(VERSION 3.22.1)
project(cleanvoice_native LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
set(WHISPER_BUILD_TESTS OFF CACHE BOOL "" FORCE)
set(WHISPER_BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
set(WHISPER_BUILD_SERVER OFF CACHE BOOL "" FORCE)
set(GGML_OPENMP OFF CACHE BOOL "" FORCE)
set(GGML_CCACHE OFF CACHE BOOL "" FORCE)

if(NOT EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/whisper.cpp/CMakeLists.txt")
    message(FATAL_ERROR "Vendored whisper.cpp source is missing. Run scripts/bootstrap-whisper.sh.")
endif()

add_subdirectory(whisper.cpp EXCLUDE_FROM_ALL)

add_library(cleanvoice_whisper SHARED whisper_bridge.cpp)

target_include_directories(
    cleanvoice_whisper
    PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/whisper.cpp/include"
    "${CMAKE_CURRENT_SOURCE_DIR}/whisper.cpp/ggml/include"
)

target_compile_options(
    cleanvoice_whisper
    PRIVATE
    -O3
    -fno-finite-math-only
    -fvisibility=hidden
)

target_link_libraries(
    cleanvoice_whisper
    PRIVATE
    whisper
    android
    log
)
