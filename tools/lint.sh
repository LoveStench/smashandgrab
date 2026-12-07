#!/bin/sh
# Validates all content in godot/data/. Usage: GODOT_BIN=/path/to/godot tools/lint.sh
set -e
[ -n "$GODOT_BIN" ] || { echo "Set GODOT_BIN first" >&2; exit 1; }
exec "$GODOT_BIN" --headless --path "$(dirname "$0")/../godot" -s res://scripts/data/data_lint_cli.gd
