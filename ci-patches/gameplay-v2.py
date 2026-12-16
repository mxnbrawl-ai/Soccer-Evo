#!/usr/bin/env python3
"""Apply the Soccer Evo lateral-camera and responsive-movement update."""
from pathlib import Path
import sys

root = Path(sys.argv[1] if len(sys.argv) > 1 else "project")

def replace_once(path: str, old: str, new: str, marker: str) -> None:
    file_path = root / path
    text = file_path.read_text(encoding="utf-8")
    if marker in text:
        return
    if old not in text:
        raise SystemExit(f"Expected source block not found in {path}; refusing partial patch.")
    file_path.write_text(text.replace(old, new, 1), encoding="utf-8")

replace_once(
    "scripts/game.gd",
    "var camera_3d: Camera3D\n",
    "var camera_3d: Camera3D\nvar camera_focus_z: float = 0.0\n",
    "var camera_focus_z: float = 0.0",
)

replace_once(
    "scripts/game.gd",
    """func _build_camera() -> void:
\tcamera_3d = Camera3D.new()
\tcamera_3d.name = "BroadcastCamera"
\tcamera_3d.fov = 48.0
\tcamera_3d.near = 0.1
\tcamera_3d.far = 220.0
\tcamera_3d.position = Vector3(0.0, 45.0, -60.0)
\tadd_child(camera_3d)
\tcamera_3d.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
\tcamera_3d.current = true
""",
    """func _build_camera() -> void:
\t# Lateral broadcast camera: pitch length runs horizontally on screen.
\tcamera_3d = Camera3D.new()
\tcamera_3d.name = "LateralBroadcastCamera"
\tcamera_3d.fov = 44.0
\tcamera_3d.near = 0.1
\tcamera_3d.far = 240.0
\tcamera_focus_z = 0.0
\tcamera_3d.position = Vector3(-82.0, 37.0, 5.0)
\tadd_child(camera_3d)
\tcamera_3d.look_at(Vector3(0.0, 0.7, 0.0), Vector3.UP)
\tcamera_3d.current = true
""",
    'camera_3d.name = "LateralBroadcastCamera"',
)

replace_once(
    "scripts/game.gd",
    """func get_player_move_vector() -> Vector2:
\tif mobile_move_vector.length() > 0.03:
\t\treturn mobile_move_vector
\treturn Input.get_vector("move_left", "move_right", "move_forward", "move_back")
""",
    """func get_player_move_vector() -> Vector2:
\tif mobile_move_vector.length() > 0.03:
\t\treturn mobile_move_vector
\treturn Input.get_vector("move_left", "move_right", "move_forward", "move_back")

func get_player_world_direction(move_input: Vector2) -> Vector3:
\t# In the sideline view, left/right follows pitch length (Z); up/down
\t# moves across the pitch width (X).
\treturn Vector3(-move_input.y, 0.0, move_input.x).limit_length(1.0)
""",
    "func get_player_world_direction(",
)

replace_once(
    "scripts/game.gd",
    """func _update_camera(delta: float) -> void:
\tif camera_3d == null:
\t\treturn
\tvar focus := Vector3.ZERO
\tif ball != null:
\t\tfocus = ball.global_position
\tif controlled_player != null:
\t\tfocus = focus.lerp(controlled_player.global_position, 0.28)
\tfocus.y = 0.0
\tvar desired_position := focus + Vector3(0.0, 43.0, -58.0)
\tcamera_3d.global_position = camera_3d.global_position.lerp(desired_position, minf(1.0, delta * 1.8))
\tcamera_3d.look_at(focus + Vector3.UP * 1.4, Vector3.UP)
""",
    """func _update_camera(delta: float) -> void:
\tif camera_3d == null:
\t\treturn
\tvar target_z: float = 0.0
\tif ball != null:
\t\ttarget_z = ball.global_position.z
\t\tif not is_instance_valid(ball.carrier):
\t\t\ttarget_z += clampf(ball.linear_velocity.z * 0.48, -7.0, 7.0)
\tif controlled_player != null:
\t\ttarget_z = lerpf(target_z, controlled_player.global_position.z, 0.20)
\ttarget_z = clampf(target_z, -HALF_LENGTH + 5.0, HALF_LENGTH - 5.0)
\t# Exponential damping creates a smooth TV-style pan without jitter.
\tcamera_focus_z = lerpf(camera_focus_z, target_z, 1.0 - exp(-delta * 2.7))
\tvar desired_position := Vector3(-82.0, 37.0, camera_focus_z + 5.0)
\tcamera_3d.global_position = camera_3d.global_position.lerp(desired_position, 1.0 - exp(-delta * 3.2))
\tcamera_3d.look_at(Vector3(0.0, 0.7, camera_focus_z), Vector3.UP)
""",
    "var target_z: float = 0.0",
)

replace_once(
    "scripts/football_player.gd",
    "var right_leg: MeshInstance3D\nvar body_mesh: MeshInstance3D\n",
    "var right_leg: MeshInstance3D\nvar arms: Array[MeshInstance3D] = []\nvar body_mesh: MeshInstance3D\n",
    "var arms: Array[MeshInstance3D] = []",
)

replace_once(
    "scripts/football_player.gd",
    """\t\tarm.rotation.z = deg_to_rad(-12.0 * side)
\t\tadd_child(arm)
""",
    """\t\tarm.rotation.z = deg_to_rad(-12.0 * side)
\t\tadd_child(arm)
\t\tarms.append(arm)
""",
    "\t\tarms.append(arm)",
)

replace_once(
    "scripts/football_player.gd",
    """func _update_human(delta: float) -> void:
\tvar move_input: Vector2 = game.get_player_move_vector()
\tvar direction := Vector3(move_input.x, 0.0, -move_input.y)
\tif direction.length_squared() > 1.0:
\t\tdirection = direction.normalized()
\tvar sprinting: bool = game.is_sprint_pressed() and stamina > 1.0 and direction.length_squared() > 0.05
\tvar speed: float = max_speed
\tif sprinting:
\t\tspeed *= 1.32
\t\tstamina = maxf(0.0, stamina - delta * 13.0)
\telse:
\t\tstamina = minf(100.0, stamina + delta * 5.5)
\tif game.ball != null and game.ball.carrier == self:
\t\tspeed *= 0.86
\t_move_in_direction(direction, speed, delta)
""",
    """func _update_human(delta: float) -> void:
\tvar move_input: Vector2 = game.get_player_move_vector()
\tvar direction: Vector3 = game.get_player_world_direction(move_input)
\tvar has_input: bool = direction.length_squared() > 0.035
\tvar sprinting: bool = game.is_sprint_pressed() and stamina > 1.0 and has_input
\tvar speed: float = max_speed
\tif sprinting:
\t\tspeed *= 1.28
\t\tstamina = maxf(0.0, stamina - delta * 12.0)
\telse:
\t\tstamina = minf(100.0, stamina + delta * 6.5)
\tif game.ball != null and game.ball.carrier == self:
\t\t# Keep good acceleration while slightly reducing top speed with the ball.
\t\tspeed *= 0.91
\t_move_in_direction(direction, speed, delta, sprinting)
""",
    "game.get_player_world_direction(move_input)",
)

replace_once(
    "scripts/football_player.gd",
    """\tif offset.length() > 0.55:
\t\tdirection = offset.normalized()
\tvar speed: float = max_speed * 0.77
\tif game.ball != null and game.ball.carrier == self:
\t\tspeed *= 0.88
\tif role == "GK":
\t\tspeed *= 0.82
\t_move_in_direction(direction, speed, delta)
""",
    """\tif offset.length() > 0.48:
\t\tdirection = offset.normalized()
\tvar speed: float = max_speed * 0.80
\tif game.ball != null and game.ball.carrier == self:
\t\tspeed *= 0.90
\tif role == "GK":
\t\tspeed *= 0.82
\t_move_in_direction(direction, speed, delta, false)
""",
    "max_speed * 0.80",
)

replace_once(
    "scripts/football_player.gd",
    """func _move_in_direction(direction: Vector3, speed: float, delta: float) -> void:
\tvar horizontal := Vector3(velocity.x, 0.0, velocity.z)
\tvar target_velocity := direction * speed
\tvar acceleration: float = 18.0 if direction.length_squared() > 0.01 else 23.0
\thorizontal = horizontal.move_toward(target_velocity, acceleration * delta)
\tvelocity.x = horizontal.x
\tvelocity.z = horizontal.z
\t_apply_gravity(delta)
\tmove_and_slide()
\tglobal_position.x = clampf(global_position.x, -HALF_FIELD_LIMIT_X, HALF_FIELD_LIMIT_X)
\tglobal_position.z = clampf(global_position.z, -HALF_FIELD_LIMIT_Z, HALF_FIELD_LIMIT_Z)
\tif direction.length_squared() > 0.01:
\t\tvar desired_yaw := atan2(-direction.x, -direction.z)
\t\trotation.y = lerp_angle(rotation.y, desired_yaw, minf(1.0, delta * 10.0))
""",
    """func _move_in_direction(direction: Vector3, speed: float, delta: float, sprinting: bool = false) -> void:
\tvar horizontal := Vector3(velocity.x, 0.0, velocity.z)
\tvar has_direction: bool = direction.length_squared() > 0.01
\tvar acceleration: float = 13.5 if has_direction else 16.5
\tif sprinting and has_direction:
\t\tacceleration = 15.5
\tif has_direction and horizontal.length_squared() > 0.4:
\t\tvar movement_alignment: float = horizontal.normalized().dot(direction)
\t\tif movement_alignment < -0.15:
\t\t\t# Brake before a sharp reversal instead of instantly snapping around.
\t\t\tacceleration = 21.0
\tvar target_velocity := direction * speed
\thorizontal = horizontal.move_toward(target_velocity, acceleration * delta)
\tvelocity.x = horizontal.x
\tvelocity.z = horizontal.z
\t_apply_gravity(delta)
\tmove_and_slide()
\tglobal_position.x = clampf(global_position.x, -HALF_FIELD_LIMIT_X, HALF_FIELD_LIMIT_X)
\tglobal_position.z = clampf(global_position.z, -HALF_FIELD_LIMIT_Z, HALF_FIELD_LIMIT_Z)
\tif has_direction:
\t\tvar desired_yaw := atan2(-direction.x, -direction.z)
\t\tvar turn_rate: float = 7.0 if sprinting else 9.5
\t\trotation.y = rotate_toward(rotation.y, desired_yaw, turn_rate * delta)
""",
    "var turn_rate: float = 7.0 if sprinting else 9.5",
)

replace_once(
    "scripts/football_player.gd",
    """func _animate_model(delta: float) -> void:
\tvar horizontal_speed := Vector2(velocity.x, velocity.z).length()
\tvar amount := clampf(horizontal_speed / max_speed, 0.0, 1.0)
\tanimation_clock += delta * (5.0 + amount * 10.0)
\tif left_leg != null:
\t\tleft_leg.rotation.x = sin(animation_clock) * 0.62 * amount
\tif right_leg != null:
\t\tright_leg.rotation.x = sin(animation_clock + PI) * 0.62 * amount
""",
    """func _animate_model(delta: float) -> void:
\tvar horizontal_speed := Vector2(velocity.x, velocity.z).length()
\tvar amount := clampf(horizontal_speed / max_speed, 0.0, 1.25)
\tanimation_clock += delta * (4.5 + amount * 10.5)
\tvar stride: float = sin(animation_clock) * amount
\tif left_leg != null:
\t\tleft_leg.rotation.x = stride * 0.72
\tif right_leg != null:
\t\tright_leg.rotation.x = sin(animation_clock + PI) * 0.72 * amount
\tif arms.size() >= 2:
\t\t# Counter-swing arms so sprinting reads better from the broadcast view.
\t\tarms[0].rotation.x = sin(animation_clock + PI) * 0.42 * amount
\t\tarms[1].rotation.x = stride * 0.42
\tif body_mesh != null:
\t\tvar forward_lean: float = -0.08 * amount
\t\tbody_mesh.rotation.x = lerpf(body_mesh.rotation.x, forward_lean, minf(1.0, delta * 9.0))
""",
    "var forward_lean: float = -0.08 * amount",
)

replace_once(
    "scripts/football_ball.gd",
    """func _update_carried_position() -> void:
\tif not is_instance_valid(carrier):
\t\treturn
\tvar forward: Vector3 = carrier.get_forward_vector()
\tglobal_position = carrier.global_position + forward * 0.90 + Vector3.UP * 0.38
\tlinear_velocity = Vector3.ZERO
\tangular_velocity = Vector3.ZERO
""",
    """func _update_carried_position() -> void:
\tif not is_instance_valid(carrier):
\t\treturn
\tvar forward: Vector3 = carrier.get_forward_vector()
\tvar carried_speed: float = Vector2(carrier.velocity.x, carrier.velocity.z).length()
\tvar touch_distance: float = lerpf(0.68, 1.02, clampf(carried_speed / 9.0, 0.0, 1.0))
\tglobal_position = carrier.global_position + forward * touch_distance + Vector3.UP * 0.36
\tlinear_velocity = Vector3.ZERO
\tangular_velocity = Vector3.ZERO
""",
    "var touch_distance: float = lerpf(0.68, 1.02",
)

print("Applied lateral camera and responsive gameplay update.")
