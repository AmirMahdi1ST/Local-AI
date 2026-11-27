#!/usr/bin/env bash
set -e

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PORT="${LOCAL_AI_PORT:-8090}"

echo "=============================================================="
echo "  Local Offline AI Hub - Browser Agent Mode (File Read/Write)"
echo "  Web Agent URL: http://127.0.0.1:$PORT"
echo "=============================================================="

if [ ! -x "$ROOT/bin/llama-server" ]; then
    echo "[INFO] llama-server binary not found in ./bin. Running first-time setup..."
    bash "$ROOT/bin/install_engine.sh"
fi

pkill -f "llama-server" >/dev/null 2>&1 || true

bash "$ROOT/bin/auto_setup.sh"

OS_NAME="$(uname -s)"
ARCH_NAME="$(uname -m)"
THREADS=4
NGL="${LLAMA_NGL:-0}"

if [ "$OS_NAME" = "Darwin" ]; then
    THREADS="$(sysctl -n hw.physicalcpu 2>/dev/null || echo 4)"
    if [ "$ARCH_NAME" = "arm64" ] && [ -z "${LLAMA_NGL:-}" ]; then
        NGL=99
    fi
    export DYLD_LIBRARY_PATH="$ROOT/bin:${DYLD_LIBRARY_PATH:-}"
    (sleep 2 && open "http://127.0.0.1:$PORT" >/dev/null 2>&1) &
else
    THREADS="$(nproc 2>/dev/null || echo 4)"
    if [ "$THREADS" -gt 8 ]; then THREADS=8; fi
    export LD_LIBRARY_PATH="$ROOT/bin:${LD_LIBRARY_PATH:-}"
    if command -v xdg-open >/dev/null 2>&1; then
        (sleep 2 && xdg-open "http://127.0.0.1:$PORT" >/dev/null 2>&1) &
    fi
fi

echo ""
echo "[INFO] All Browser Agent tools enabled (list folders, search, read/write/edit files, shell)"
echo "[INFO] Listening on http://127.0.0.1:$PORT (threads=$THREADS, ngl=$NGL)..."
echo ""

PRESET_ARGS=()
if [ -s "$ROOT/templates/presets.ini" ]; then
    PRESET_ARGS=(--models-preset "$ROOT/templates/presets.ini")
fi

exec "$ROOT/bin/llama-server" \
    --models-dir "$ROOT/models" \
    "${PRESET_ARGS[@]}" \
    --models-max 1 \
    -t "$THREADS" -ngl "$NGL" -np 1 -c 32768 -ctk q8_0 -ctv q8_0 --context-shift --jinja \
    --tools file_glob_search,read_file,write_file,edit_file \
    --host 127.0.0.1 --port "$PORT"
