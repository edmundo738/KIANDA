#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="$(printenv GODOT_BIN || true)"
if [[ -z "$GODOT_BIN" ]]; then
  GODOT_BIN="$ROOT/.local-tools/godot/godot"
fi
if [[ ! -x "$GODOT_BIN" ]]; then
  GODOT_BIN="$(command -v godot || true)"
fi
if [[ -z "$GODOT_BIN" || ! -x "$GODOT_BIN" ]]; then
  echo "Godot 4.7.2 executable not found. Set GODOT_BIN to its path." >&2
  exit 2
fi

"$GODOT_BIN" --headless --editor --path "$ROOT" --quit
"$GODOT_BIN" --headless --path "$ROOT" --script res://tests/direction8_test.gd
"$GODOT_BIN" --headless --path "$ROOT" --script res://tests/player_scene_test.gd
"$GODOT_BIN" --headless --path "$ROOT" --script res://tests/gameplay_smoke_test.gd
"$GODOT_BIN" --headless --path "$ROOT" --script res://tests/training_runtime_smoke.gd
"$GODOT_BIN" --headless --path "$ROOT" --script res://tests/central_square_smoke_test.gd
