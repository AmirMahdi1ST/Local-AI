#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
MODELS_DIR="$BASE_DIR/models"
TEMPLATES_DIR="$BASE_DIR/templates"
QWEN_JINJA="$TEMPLATES_DIR/qwen-coder-tools.jinja"
PRESETS_INI="$TEMPLATES_DIR/presets.ini"
MCP_JSON="$TEMPLATES_DIR/mcp-servers.json"
MCP_SCRIPT="$SCRIPT_DIR/mcp_super_tools.sh"
PORT="${LOCAL_AI_PORT:-8090}"

mkdir -p "$MODELS_DIR" "$TEMPLATES_DIR"

shopt -s nullglob
GGUF_FILES=("$MODELS_DIR"/*.gguf)
COUNT="${#GGUF_FILES[@]}"

echo "[Local-AI] Found $COUNT GGUF model(s) in $MODELS_DIR :"

: > "$PRESETS_INI"

YAML_TMP="$(mktemp)"
cat <<EOF > "$YAML_TMP"
name: Local Offline AI Hub
version: 1.0.0
schema: v1

models:
EOF

INDEX=0
for FILE in "${GGUF_FILES[@]}"; do
    INDEX=$((INDEX + 1))
    FILENAME="$(basename "$FILE")"
    STEM="${FILENAME%.gguf}"
    BYTES="$(wc -c < "$FILE" | tr -d ' ')"
    SIZE_GB="$(awk -v b="$BYTES" 'BEGIN { printf "%.2f", b / (1024*1024*1024) }')"
    echo "  $INDEX. $STEM (${SIZE_GB} GB)"

    LOWER_STEM="$(printf '%s' "$STEM" | tr '[:upper:]' '[:lower:]')"
    case "$LOWER_STEM" in
        *qwen2.5-coder*|*qwen2_5-coder*|*qwen25-coder*)
            {
                echo "[$STEM]"
                echo "chat-template-file = $QWEN_JINJA"
                echo ""
            } >> "$PRESETS_INI"
            ;;
    esac

    {
        echo "  - name: \"$STEM (Local)\""
        echo "    provider: openai"
        echo "    model: \"$STEM\""
        echo "    apiBase: http://127.0.0.1:$PORT/v1"
        echo "    apiKey: local"
        echo "    contextLength: 32768"
        echo "    roles:"
        echo "      - chat"
        echo "      - edit"
        echo "      - apply"
        echo "      - summarize"
        if [ "$INDEX" -eq 1 ] || [[ "$LOWER_STEM" == *coder* ]]; then
            echo "      - autocomplete"
        fi
        echo "    capabilities:"
        echo "      - tool_use"
        echo "    defaultCompletionOptions:"
        echo "      contextLength: 32768"
        echo "      maxTokens: 2048"
        echo "      temperature: 0.2"
        echo ""
    } >> "$YAML_TMP"
done

cat <<EOF > "$MCP_JSON"
{
  "mcpServers": {
    "local-super-tools": {
      "command": "bash",
      "args": ["$MCP_SCRIPT"]
    }
  }
}
EOF

cat <<EOF >> "$YAML_TMP"
mcpServers:
  - name: Local Super Tools
    type: stdio
    command: bash
    args:
      - "$MCP_SCRIPT"
EOF

if [ "$COUNT" -gt 0 ]; then
    CONTINUE_DIR="$HOME/.continue"
    mkdir -p "$CONTINUE_DIR"
    cp "$YAML_TMP" "$CONTINUE_DIR/config.yaml"
    echo "[Local-AI] Synced $COUNT model(s) + Super-Tools MCP to VS Code Continue ($CONTINUE_DIR/config.yaml)"
else
    echo "[Local-AI] WARNING: No .gguf models found in $MODELS_DIR"
    echo "           Drop any .gguf model into $MODELS_DIR and re-run!"
fi

rm -f "$YAML_TMP"
