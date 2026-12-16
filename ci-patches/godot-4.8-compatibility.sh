#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="${1:-project}"
JOYSTICK_FILE="$PROJECT_DIR/scripts/virtual_joystick.gd"
GAME_FILE="$PROJECT_DIR/scripts/game.gd"
PROJECT_FILE="$PROJECT_DIR/project.godot"

test -s "$JOYSTICK_FILE"
test -s "$GAME_FILE"
test -s "$PROJECT_FILE"

# Godot 4.8 already has a native class named VirtualJoystick.
# Give the project's GDScript class a unique name and keep the typed
# reference in game.gd synchronized with it.
sed -i 's/^class_name VirtualJoystick$/class_name SoccerVirtualJoystick/' "$JOYSTICK_FILE"
sed -i 's/^var joystick: VirtualJoystick$/var joystick: SoccerVirtualJoystick/' "$GAME_FILE"

grep -q '^class_name SoccerVirtualJoystick$' "$JOYSTICK_FILE"
grep -q '^var joystick: SoccerVirtualJoystick$' "$GAME_FILE"

# Godot requires ETC2/ASTC import support to produce Android exports.
# This is the Project Settings key for Rendering > Textures > VRAM Compression
# > Import ETC2 ASTC. Keep the patch idempotent for local and CI use.
if grep -q '^textures/vram_compression/import_etc2_astc=' "$PROJECT_FILE"; then
  sed -i 's|^textures/vram_compression/import_etc2_astc=.*$|textures/vram_compression/import_etc2_astc=true|' "$PROJECT_FILE"
else
  sed -i '/^\[rendering\]$/a textures/vram_compression/import_etc2_astc=true' "$PROJECT_FILE"
fi

grep -q '^textures/vram_compression/import_etc2_astc=true$' "$PROJECT_FILE"

echo "Applied Godot 4.8 compatibility and Android ETC2/ASTC export settings."
