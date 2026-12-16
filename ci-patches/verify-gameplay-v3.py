#!/usr/bin/env python3
"""Static regression checks for the Soccer Evo gameplay foundation v3."""
from pathlib import Path
import re
import sys

root = Path(sys.argv[1] if len(sys.argv) > 1 else "project")
game = (root / "scripts/game.gd").read_text(encoding="utf-8")
ball = (root / "scripts/football_ball.gd").read_text(encoding="utf-8")
player = (root / "scripts/football_player.gd").read_text(encoding="utf-8")

required = {
    "contextual pass selection": "func get_best_pass_target(player: FootballPlayer, through: bool = false)",
    "pass-lane evaluation": "func _get_pass_lane_pressure(",
    "receiver-space evaluation": "func _get_open_space_distance(",
    "receiver prediction": "func _get_pass_target_point(",
    "ball action ownership gate": "func _ensure_player_can_play_ball(",
    "contextual tackle": "var facing_alignment: float",
    "team support movement": "var advance: float = 1.0",
    "mobile tackle button": '_add_mobile_button("DESARME", "tackle"',
}
for label, snippet in required.items():
    if snippet not in game:
        raise SystemExit(f"Missing gameplay requirement: {label}")

if "var ball_radius: float = 0.115" not in ball:
    raise SystemExit("Ball radius must match the updated 23 cm diameter scale.")
if "rolling_resistance" not in ball or "apply_torque_impulse" not in ball:
    raise SystemExit("Ball rolling resistance and spin impulse are required.")
if "physics_material.bounce = 0.12" not in ball:
    raise SystemExit("Unexpected ball bounce setting.")
if "turn_rate: float = lerpf(11.5, 7.0, speed_ratio)" not in player:
    raise SystemExit("Player turn rate must adapt to current speed.")
if "var alignment: float = horizontal.normalized().dot(direction)" not in player:
    raise SystemExit("Movement acceleration must account for direction changes.")

for path, source in [("game.gd", game), ("football_ball.gd", ball), ("football_player.gd", player)]:
    names = re.findall(r"^func\s+([A-Za-z0-9_]+)\s*\(", source, re.MULTILINE)
    duplicates = sorted({name for name in names if names.count(name) > 1})
    if duplicates:
        raise SystemExit(f"Duplicate function declarations in {path}: {duplicates}")

print("Gameplay v3 static regression checks passed.")
