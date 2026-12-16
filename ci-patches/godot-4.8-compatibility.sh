#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="${1:-project}"
JOYSTICK_FILE="$PROJECT_DIR/scripts/virtual_joystick.gd"
GAME_FILE="$PROJECT_DIR/scripts/game.gd"

test -s "$JOYSTICK_FILE"
test -s "$GAME_FILE"

# Godot 4.8 already has a native class named VirtualJoystick.
# Give the project's GDScript class a unique name and keep the typed
# reference in game.gd synchronized with it.
sed -i 's/^class_name VirtualJoystick$/class_name SoccerVirtualJoystick/' "$JOYSTICK_FILE"
sed -i 's/^var joystick: VirtualJoystick$/var joystick: SoccerVirtualJoystick/' "$GAME_FILE"

grep -q '^class_name SoccerVirtualJoystick$' "$JOYSTICK_FILE"
grep -q '^var joystick: SoccerVirtualJoystick$' "$GAME_FILE"

echo "Applied Godot 4.8 VirtualJoystick naming compatibility patch."
