#!/bin/sh
# Requires Rust with android std targets (rustup target add
# aarch64-linux-android armv7-linux-androideabi x86_64-linux-android). Homebrew Rust can build std
# from its bundled sources with TINYASR_BUILD_STD=1.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
for pair in arm64-v8a:aarch64-linux-android armeabi-v7a:armv7-linux-androideabi x86_64:x86_64-linux-android; do
    abi=${pair%%:*}
    target=${pair#*:}
    tinyasr_flags=${RUSTFLAGS:-}
    if [ "$abi" = armeabi-v7a ]; then tinyasr_flags="$tinyasr_flags -C target-feature=+neon"; fi
    if [ "${TINYASR_BUILD_STD:-0}" = 1 ]; then
        RUSTFLAGS="$tinyasr_flags" RUSTC_BOOTSTRAP=1 cargo build --manifest-path "$root/android/app/src/main/cpp/tinyasr/Cargo.toml" \
            --target-dir "$root/build/tinyasr-rust" --release --features c-api \
            -Z build-std=std,panic_abort --target "$target"
    else
        RUSTFLAGS="$tinyasr_flags" cargo build --manifest-path "$root/android/app/src/main/cpp/tinyasr/Cargo.toml" \
            --target-dir "$root/build/tinyasr-rust" --release --features c-api --target "$target"
    fi
    mkdir -p "$root/build/tinyasr/$abi"
    cp "$root/build/tinyasr-rust/$target/release/libtinyasr.a" "$root/build/tinyasr/$abi/"
done
