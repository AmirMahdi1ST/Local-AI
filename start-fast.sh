#!/usr/bin/env bash
set -e

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PORT="${LOCAL_AI_PORT:-8090}"

echo "=============================================================="
echo "  Local Offline AI Hub (Multi-Model Router + VS Code Agent)"
echo "  Web Chat URL: http://127.0.0.1:$PORT"
echo "=============================================================="

# Download engine automatically on first run if missing
if [ ! -x "$ROOT/bin/llama-server" ]; then
    echo "[INFO] llama-server binary not found in ./bin. Running first-time setup..."
    bash "$ROOT/bin/install_engine.sh"
fi

# Stop any previous llama-server instance cleanly
pkill -f "llama-server" >/dev/null 2>&1 || true

# Auto-discover models and sync with VS Code Continue
bash "$ROOT/bin/auto_setup.sh"

# Detect OS threads & Apple Silicon Metal GPU offload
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
echo "[INFO] Starting server on http://127.0.0.1:$PORT (threads=$THREADS, ngl=$NGL)..."
echo "[NOTE] First message loads the chosen model from disk into RAM."
echo "       Press Ctrl+C at any time to stop the server."
echo ""

PRESET_ARGS=()
if [ -s "$ROOT/templates/presets.ini" ]; then
    PRESET_ARGS=(--models-preset "$ROOT/templates/presets.ini")
fi

exec "$ROOT/bin/llama-server" \
    --models-dir "$ROOT/models" \
    "${PRESET_ARGS[@]}" \
    --models-max 1 \
    -t "$THREADS" -ngl "$NGL" -np 1 -c 32768 -n -1 --reasoning-budget -1 -ctk q8_0 -ctv q8_0 --context-shift --jinja \
    --cors-origins "*" --host 127.0.0.1 --port "$PORT"
