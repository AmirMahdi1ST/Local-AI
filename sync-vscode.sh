#!/usr/bin/env bash
set -e

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
bash "$ROOT/bin/auto_setup.sh"
echo ""
echo "Done! Reload or restart VS Code to see newly added models in Continue."
