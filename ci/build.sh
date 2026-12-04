#!/usr/bin/env bash
# Cross-compiles lobomfz/VIctory-xmem for x86_64-pc-windows-msvc on Linux.
#
# This mirrors upstream build.sh (env.sh + cargo invocation), minus the parts
# that only make sense on a developer machine (systemd-run --user, memory caps,
# Proton/Wine detection). Upstream source is expected in $root/src, fetched by
# the workflow; the Windows SDK is fetched here with xwin, exactly as
# `./setup.sh sdk` does.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
src=$root/src
deps=$src/deps
sdk=$deps/msvc

XWIN_URL=https://github.com/Jake-Shadle/xwin/releases/download/0.10.0/xwin-0.10.0-x86_64-unknown-linux-musl.tar.gz
XWIN_SHA=d870eb4b2f390878af6da1ccd3cf321d22fcb72720984853b4be732ae597fc88

if [ ! -d "$src" ]; then
  echo "no upstream checkout at $src" >&2
  exit 1
fi

# lld-link splits RUSTFLAGS/CFLAGS on whitespace, so the winsysroot path must
# not contain spaces. GitHub runners are fine, but check loudly.
if [[ "$sdk" == *[[:space:]]* ]]; then
  echo "the checkout path contains spaces, which breaks /winsysroot: $sdk" >&2
  exit 1
fi

if [ ! -d "$sdk/VC" ]; then
  echo "fetching the Windows SDK (xwin 0.10.0)"
  mkdir -p "$deps"
  curl -fL --retry 3 -sS -o "$deps/xwin.tar.gz" "$XWIN_URL"
  echo "$XWIN_SHA  $deps/xwin.tar.gz" | sha256sum -c --status
  tar -xzf "$deps/xwin.tar.gz" -C "$deps" --strip-components 1 --wildcards '*/xwin'
  "$deps/xwin" --accept-license --cache-dir "$deps/xwin-cache" splat \
    --use-winsysroot-style --preserve-ms-arch-notation --output "$sdk"
  rm -rf "$deps/xwin-cache" "$deps/xwin.tar.gz" "$deps/xwin"
fi

export CARGO_BUILD_TARGET=x86_64-pc-windows-msvc
export CARGO_TARGET_DIR=${CARGO_TARGET_DIR:-$src/target}
export CARGO_TARGET_X86_64_PC_WINDOWS_MSVC_LINKER=lld-link
export CARGO_TARGET_X86_64_PC_WINDOWS_MSVC_RUSTFLAGS="-C target-cpu=x86-64-v3 -Clink-arg=/winsysroot:$sdk"
export CC_x86_64_pc_windows_msvc=clang-cl
export CXX_x86_64_pc_windows_msvc=clang-cl
export AR_x86_64_pc_windows_msvc=llvm-lib
export CFLAGS_x86_64_pc_windows_msvc="--target=x86_64-pc-windows-msvc -Wno-unused-command-line-argument -fuse-ld=lld-link -winsysroot $sdk"
export CXXFLAGS_x86_64_pc_windows_msvc="$CFLAGS_x86_64_pc_windows_msvc"

cd "$src"
exec cargo build --locked --release -j "$(nproc)" -p "${PKG:-victory}"
