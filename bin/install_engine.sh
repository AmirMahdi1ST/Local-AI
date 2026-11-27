#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$SCRIPT_DIR"

OS_NAME="$(uname -s)"
ARCH_NAME="$(uname -m)"

case "$OS_NAME" in
    Darwin)
        if [ "$ARCH_NAME" = "arm64" ]; then
            ASSET_PATTERN="bin-macos-arm64.tar.gz"
        else
            ASSET_PATTERN="bin-macos-x64.tar.gz"
        fi
        ;;
    Linux)
        if [ "$ARCH_NAME" = "x86_64" ] || [ "$ARCH_NAME" = "amd64" ]; then
            ASSET_PATTERN="bin-ubuntu-x64.tar.gz"
        elif [ "$ARCH_NAME" = "aarch64" ] || [ "$ARCH_NAME" = "arm64" ]; then
            ASSET_PATTERN="bin-ubuntu-arm64.tar.gz"
        else
            echo "[ERROR] Unsupported Linux architecture: $ARCH_NAME"
            exit 1
        fi
        ;;
    *)
        echo "[ERROR] Unsupported OS: $OS_NAME (Use install_engine.ps1 on Windows)"
        exit 1
        ;;
esac

echo "[Local-AI] Detecting latest llama.cpp release for $OS_NAME ($ARCH_NAME)..."

API_URL="https://api.github.com/repos/ggml-org/llama.cpp/releases?per_page=1"
DOWNLOAD_URL="$(curl -fsSL "$API_URL" | grep -Eo "https://[^\"]*${ASSET_PATTERN}" | head -n 1)"

if [ -z "$DOWNLOAD_URL" ]; then
    echo "[ERROR] Could not find matching release asset ($ASSET_PATTERN) from GitHub."
    exit 1
fi

TMP_DIR="$(mktemp -d)"
ARCHIVE="$TMP_DIR/llama-engine.tar.gz"

echo "[Local-AI] Downloading: $DOWNLOAD_URL"
curl -fL --progress-bar "$DOWNLOAD_URL" -o "$ARCHIVE"

echo "[Local-AI] Extracting engine into $BIN_DIR ..."
tar -xzf "$ARCHIVE" -C "$TMP_DIR"

SERVER_PATH="$(find "$TMP_DIR" -name "llama-server" -type f | head -n 1)"
if [ -z "$SERVER_PATH" ]; then
    echo "[ERROR] llama-server binary not found inside downloaded archive."
    rm -rf "$TMP_DIR"
    exit 1
fi

EXTRACTED_BIN_DIR="$(dirname "$SERVER_PATH")"
cp -Rf "$EXTRACTED_BIN_DIR"/* "$BIN_DIR"/
chmod +x "$BIN_DIR"/llama* 2>/dev/null || true
chmod +x "$BIN_DIR"/*.sh 2>/dev/null || true

if [ "$OS_NAME" = "Darwin" ]; then
    xattr -dr com.apple.quarantine "$BIN_DIR" 2>/dev/null || true
fi

rm -rf "$TMP_DIR"
echo "[Local-AI] Engine installed successfully in $BIN_DIR ! It now works 100% offline."
