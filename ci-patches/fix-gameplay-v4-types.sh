#!/usr/bin/env bash
set -euo pipefail
PROJECT_DIR="${1:-project}"
GAME_FILE="$PROJECT_DIR/scripts/game.gd"
python3 - "$GAME_FILE" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
source = path.read_text(encoding="utf-8")
old = "var to_ball := ball.global_position - player.global_position"
new = "var to_ball: Vector3 = ball.global_position - player.global_position"
count = source.count(old)
if count != 2:
    raise SystemExit(f"Expected 2 loose-ball vectors to type, found {count}")
path.write_text(source.replace(old, new), encoding="utf-8")
print("Applied explicit Vector3 typing to loose-ball checks.")
PY
