#!/usr/bin/env sh
set -eu

WGPU_VERSION="${WGPU_VERSION:-v29.0.1.1}"
PREFIX="${PREFIX:-/usr/local}"

if [ "$(uname -s)" != "Linux" ]; then
    echo "error: this script supports Linux only (detected: $(uname -s))" >&2
    exit 1
fi

case "$(uname -m)" in
    x86_64) arch="x86_64" ;;
    aarch64|arm64) arch="aarch64" ;;
    *)
        echo "error: unsupported Linux architecture: $(uname -m)" >&2
        exit 1
        ;;
esac

url="https://github.com/gfx-rs/wgpu-native/releases/download/${WGPU_VERSION}/wgpu-linux-${arch}-release.zip"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT INT TERM
archive="${tmp}/wgpu-native.zip"

echo "Downloading ${url}..."
if command -v curl >/dev/null 2>&1; then
    curl -fsSL "$url" -o "$archive"
elif command -v wget >/dev/null 2>&1; then
    wget -qO "$archive" "$url"
else
    echo "error: need curl or wget to download wgpu-native" >&2
    exit 1
fi

echo "Extracting wgpu-native ${WGPU_VERSION}..."
if command -v unzip >/dev/null 2>&1; then
    unzip -q "$archive" -d "$tmp"
elif command -v busybox >/dev/null 2>&1; then
    busybox unzip -q "$archive" -d "$tmp"
elif command -v bsdtar >/dev/null 2>&1; then
    bsdtar -xf "$archive" -C "$tmp"
else
    echo "error: need unzip, busybox, or bsdtar to extract ${archive}" >&2
    exit 1
fi

if [ -f "${tmp}/include/webgpu/webgpu.h" ] && [ -f "${tmp}/include/webgpu/wgpu.h" ]; then
    hdr_dir="${tmp}/include/webgpu"
elif [ -f "${tmp}/include/webgpu.h" ] && [ -f "${tmp}/include/wgpu.h" ]; then
    hdr_dir="${tmp}/include"
else
    echo "error: could not find webgpu.h and wgpu.h in release archive" >&2
    exit 1
fi

lib_file="${tmp}/lib/libwgpu_native.so"
if [ ! -f "$lib_file" ]; then
    echo "error: could not find lib/libwgpu_native.so in release archive" >&2
    exit 1
fi

if [ "$(id -u)" -eq 0 ] || { [ -d "$PREFIX" ] && [ -w "$PREFIX" ]; }; then
    SUDO=""
else
    SUDO="sudo"
fi

echo "Installing into ${PREFIX}..."
${SUDO:+$SUDO }install -d "${PREFIX}/include/webgpu" "${PREFIX}/lib"
${SUDO:+$SUDO }install -m 0644 "${hdr_dir}/webgpu.h" "${hdr_dir}/wgpu.h" "${PREFIX}/include/webgpu/"
${SUDO:+$SUDO }install -m 0755 "$lib_file" "${PREFIX}/lib/libwgpu_native.so"

if [ "$PREFIX" = "/usr/local" ] && command -v ldconfig >/dev/null 2>&1; then
    ${SUDO:+$SUDO }ldconfig
fi

echo "Installed wgpu-native ${WGPU_VERSION}:"
echo "  headers: ${PREFIX}/include/webgpu/{webgpu.h,wgpu.h}"
echo "  library: ${PREFIX}/lib/libwgpu_native.so"
echo "You can now run 'blood run' and 'blood build' directly."
