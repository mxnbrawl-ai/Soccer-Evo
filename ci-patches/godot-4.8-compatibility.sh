#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="project"
if [[ "$#" -gt 0 ]]; then PROJECT_DIR="$1"; fi
JOYSTICK_FILE="$PROJECT_DIR/scripts/virtual_joystick.gd"
GAME_FILE="$PROJECT_DIR/scripts/game.gd"
PROJECT_FILE="$PROJECT_DIR/project.godot"

test -s "$JOYSTICK_FILE"
test -s "$GAME_FILE"
test -s "$PROJECT_FILE"

sed -i 's/^class_name VirtualJoystick$/class_name SoccerVirtualJoystick/' "$JOYSTICK_FILE"
sed -i 's/^var joystick: VirtualJoystick$/var joystick: SoccerVirtualJoystick/' "$GAME_FILE"

if grep -q '^textures/vram_compression/import_etc2_astc=' "$PROJECT_FILE"; then
  sed -i 's|^textures/vram_compression/import_etc2_astc=.*$|textures/vram_compression/import_etc2_astc=true|' "$PROJECT_FILE"
else
  sed -i '/^\[rendering\]$/a textures/vram_compression/import_etc2_astc=true' "$PROJECT_FILE"
fi

grep -q '^class_name SoccerVirtualJoystick$' "$JOYSTICK_FILE"
grep -q '^var joystick: SoccerVirtualJoystick$' "$GAME_FILE"
grep -q '^textures/vram_compression/import_etc2_astc=true$' "$PROJECT_FILE"

python3 ci-patches/gameplay-v2.py "$PROJECT_DIR"
python3 ci-patches/gameplay-v3.py "$PROJECT_DIR"
python3 ci-patches/verify-gameplay-v3.py "$PROJECT_DIR"
