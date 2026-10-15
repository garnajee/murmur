#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPOSITORY_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
TARGET="${REPOSITORY_ROOT}/android/app/src/main/cpp/whisper.cpp"

if [[ -f "${TARGET}/CMakeLists.txt" ]]; then
  echo "whisper.cpp is already present at ${TARGET}"
  exit 0
fi

git clone --depth 1 --branch v1.8.2 \
  https://github.com/ggml-org/whisper.cpp.git "${TARGET}"

echo "Pinned whisper.cpp v1.8.2 at ${TARGET}"
