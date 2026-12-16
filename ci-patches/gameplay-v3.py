#!/usr/bin/env python3
"""Soccer Evo gameplay foundation v3: contextual passing, ball physics and controls."""
from pathlib import Path
import sys

root = Path(sys.argv[1] if len(sys.argv) > 1 else "project")


def replace_function(path: str, name: str, new_function: str) -> None:
    file_path = root / path
    source = file_path.read_text(encoding="utf-8")
    marker = f"func {name}("
    start = source.find(marker)
    if start < 0:
        raise SystemExit(f"Could not find {marker} in {path}")
    next_func = source.find("\nfunc ", start + len(marker))
    end = len(source) if next_func < 0 else next_func + 1
    file_path.write_text(source[:start] + new_function.rstrip() + "\n" + source[end:], encoding="utf-8")


def insert_once(path: str, before: str, content: str, marker: str) -> None:
    file_path = root / path
    source = file_path.read_text(encoding="utf-8")
    if marker in source:
        return
    if before not in source:
        raise SystemExit(f"Insertion point {before!r} missing in {path}")
    file_path.write_text(source.replace(before, content.rstrip() + "\n\n" + before, 1), encoding="utf-8")


def replace_once(path: str, old: str, new: str, marker: str) -> None:
    file_path = root / path
    source = file_path.read_text(encoding="utf-8")
    if marker in source:
        return
    if old not in source:
        raise SystemExit(f"Expected source block not found in {path}; refusing partial patch.")
    file_path.write_text(source.replace(old, new, 1), encoding="utf-8")


replace_once("scripts/football_ball.gd", "var ball_radius: float = 0.32", "var ball_radius: float = 0.115", "var ball_radius: float = 0.115")
replace_function("scripts/football_ball.gd", "_ready", '''func _ready() -> void:
	name = "Ball"
	mass = 0.43
	linear_damp = 0.025
	angular_damp = 0.16
	can_sleep = false
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	collision_layer = 4
	collision_mask = 3
	continuous_cd = true
	var physics_material := PhysicsMaterial.new()
	physics_material.friction = 0.64
	physics_material.bounce = 0.12
	physics_material_override = physics_material
	var collision := CollisionShape3D.new()
	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = ball_radius
	collision.shape = sphere_shape
	add_child(collision)
	var visual := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = ball_radius
	sphere.height = ball_radius * 2.0
	visual.mesh = sphere
	var material := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = "shader_type spatial;\\nvoid fragment() {\\n    vec2 grid = fract(UV * vec2(10.0, 6.0)) - vec2(0.5);\\n    float patch = 1.0 - smoothstep(0.20, 0.27, length(grid));\\n    ALBEDO = mix(vec3(0.94, 0.94, 0.90), vec3(0.035, 0.045, 0.055), patch);\\n    ROUGHNESS = 0.48;\\n}"
	material.shader = shader
	visual.material_override = material
	add_child(visual)''')
replace_function("scripts/football_ball.gd", "release_ball", '''func release_ball(direction: Vector3, speed: float, lift: float = 0.0) -> void:
	if direction.length_squared() < 0.001:
		direction = Vector3.FORWARD
	var launch_direction := direction.normalized()
	launch_direction.y = maxf(launch_direction.y, lift)
	launch_direction = launch_direction.normalized()
	if is_instance_valid(carrier):
		global_position = carrier.global_position + carrier.get_forward_vector() * 0.40 + Vector3.UP * (ball_radius + 0.025)
	carrier = null
	freeze = false
	sleeping = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	apply_central_impulse(launch_direction * speed * mass)
	var rolling_axis := Vector3.UP.cross(Vector3(launch_direction.x, 0.0, launch_direction.z).normalized())
	if rolling_axis.length_squared() > 0.001:
		apply_torque_impulse(rolling_axis.normalized() * speed * mass * 0.035)''')
replace_function("scripts/football_ball.gd", "_physics_process", '''func _physics_process(delta: float) -> void:
	if is_instance_valid(carrier):
		_update_carried_position(delta)
	elif carrier != null:
		carrier = null
		freeze = false
		sleeping = false''')
replace_function("scripts/football_ball.gd", "_update_carried_position", '''func _update_carried_position(delta: float = 0.0) -> void:
	if not is_instance_valid(carrier):
		return
	var forward: Vector3 = carrier.get_forward_vector()
	var carried_speed: float = Vector2(carrier.velocity.x, carrier.velocity.z).length()
	var touch_distance: float = lerpf(0.42, 0.76, clampf(carried_speed / 8.5, 0.0, 1.0))
	var target_position: Vector3 = carrier.global_position + forward * touch_distance + Vector3.UP * (ball_radius + 0.018)
	if delta > 0.0:
		global_position = global_position.lerp(target_position, 1.0 - exp(-delta * 24.0))
	else:
		global_position = target_position
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO''')
insert_once("scripts/football_ball.gd", "func _physics_process(delta: float) -> void:", '''func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if is_instance_valid(carrier):
		return
	var on_pitch: bool = state.transform.origin.y <= ball_radius + 0.035 and state.linear_velocity.y <= 1.0
	var planar_velocity := Vector3(state.linear_velocity.x, 0.0, state.linear_velocity.z)
	if on_pitch and planar_velocity.length_squared() > 0.0004:
		var rolling_resistance: float = 0.20 + planar_velocity.length() * 0.018
		planar_velocity = planar_velocity.move_toward(Vector3.ZERO, rolling_resistance * state.step)
		state.linear_velocity.x = planar_velocity.x
		state.linear_velocity.z = planar_velocity.z
		state.angular_velocity *= maxf(0.0, 1.0 - state.step * 0.10)
	else:
		state.linear_velocity *= maxf(0.0, 1.0 - state.step * 0.012)''', "func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:")

replace_function("scripts/game.gd", "_spawn_ball", '''func _spawn_ball() -> void:
	ball = BallScript.new()
	ball.position = Vector3(0.0, 0.14, -0.70)
	add_child(ball)
	ball.set_carrier(controlled_player)''')
replace_function("scripts/game.gd", "_process_ball_possession", '''func _process_ball_possession() -> void:
	if ball == null or is_instance_valid(ball.carrier):
		return
	if ball.linear_velocity.length() > 8.5 or ball.global_position.y > 1.35:
		return
	var nearest: FootballPlayer = null
	var nearest_distance: float = 0.92
	for player in players:
		if not is_instance_valid(player):
			continue
		var horizontal_distance: float = Vector2(player.global_position.x - ball.global_position.x, player.global_position.z - ball.global_position.z).length()
		if horizontal_distance < nearest_distance:
			nearest_distance = horizontal_distance
			nearest = player
	if nearest != null:
		ball.set_carrier(nearest)''')
replace_function("scripts/game.gd", "_check_goal_and_boundaries", '''func _check_goal_and_boundaries() -> void:
	var position: Vector3 = ball.global_position
	if absf(position.x) <= GOAL_WIDTH * 0.5 and position.y <= GOAL_HEIGHT + 0.10:
		if position.z > HALF_LENGTH + 0.05:
			_score_goal(0)
			return
		if position.z < -HALF_LENGTH - 0.05:
			_score_goal(1)
			return
	if absf(position.x) > HALF_WIDTH + 1.0 or absf(position.z) > HALF_LENGTH + 4.0:
		var restart_position := Vector3(clampf(position.x, -HALF_WIDTH + 1.0, HALF_WIDTH - 1.0), 0.14, clampf(position.z, -HALF_LENGTH + 1.0, HALF_LENGTH - 1.0))
		ball.stop_and_place(restart_position)
		var restart_team: int = 0 if position.x < 0.0 else 1
		var restart_player: FootballPlayer = get_nearest_player(restart_team, restart_position, true)
		if restart_player == null:
			restart_player = get_nearest_player(restart_team, restart_position, false)
		if restart_player != null:
			ball.set_carrier(restart_player)
		_show_message("BOLA EM JOGO", 1.4)''')
replace_function("scripts/game.gd", "_score_goal", '''func _score_goal(scoring_team: int) -> void:
	if goal_pause_timer > 0.0:
		return
	if scoring_team == 0:
		home_score += 1
		goal_kickoff_team = 1
		_show_message("GOOOOOOL!  AZUIS", 2.6)
	else:
		away_score += 1
		goal_kickoff_team = 0
		_show_message("GOOOOOOL!  VERMELHOS", 2.6)
	goal_pause_timer = 2.6
	ball.stop_and_place(Vector3(0.0, 0.14, 0.0))
	_update_scoreboard()''')
replace_function("scripts/game.gd", "_restart_after_goal", '''func _restart_after_goal() -> void:
	for player in players:
		player.reset_to_spawn()
	var kickoff_player: FootballPlayer = home_players[9] if goal_kickoff_team == 0 else away_players[9]
	ball.stop_and_place(Vector3(0.0, 0.14, 0.0))
	ball.set_carrier(kickoff_player)
	_show_message("SAÍDA DE BOLA", 1.1)''')
replace_function("scripts/game.gd", "perform_pass", '''func perform_pass(player: FootballPlayer, through: bool = false) -> void:
	if not _ensure_player_can_play_ball(player):
		return
	var target: FootballPlayer = get_best_pass_target(player, through)
	var intended_direction: Vector3 = _get_intended_pass_direction(player)
	var target_position: Vector3
	if target != null:
		target_position = _get_pass_target_point(player, target, through, 14.0 if through else 11.5)
	else:
		target_position = ball.global_position + intended_direction * (19.0 if through else 10.0)
	var difference: Vector3 = target_position - ball.global_position
	var distance: float = Vector2(difference.x, difference.z).length()
	var pass_speed: float = clampf((12.0 if through else 8.8) + distance * (0.30 if through else 0.34), 10.0 if not through else 13.0, 19.5 if through else 17.0)
	var lift: float = 0.018 if through else 0.006
	ball.release_ball(difference + Vector3.UP * lift, pass_speed, lift)
	_show_message("ENFIADA" if through else "PASSE", 0.55)''')
replace_function("scripts/game.gd", "perform_shot", '''func perform_shot(player: FootballPlayer) -> void:
	if not _ensure_player_can_play_ball(player):
		return
	var attack_direction: float = 1.0 if player.team_id == 0 else -1.0
	var distance_to_goal: float = absf(attack_direction * HALF_LENGTH - player.global_position.z)
	var target_x: float = clampf(-player.global_position.x * 0.52, -3.0, 3.0)
	var target_height: float = clampf(0.55 + distance_to_goal * 0.018, 0.55, 1.15)
	var target := Vector3(target_x, target_height, attack_direction * (HALF_LENGTH + 0.9))
	var direction: Vector3 = target - ball.global_position
	var power: float = clampf(20.0 + distance_to_goal * 0.105, 21.0, 26.0)
	ball.release_ball(direction + Vector3.UP * 0.045, power, 0.045)
	_show_message("CHUTE!", 0.65)''')
replace_function("scripts/game.gd", "perform_cross", '''func perform_cross(player: FootballPlayer) -> void:
	if not _ensure_player_can_play_ball(player):
		return
	var target: FootballPlayer = get_best_pass_target(player, true)
	var attack_direction: float = 1.0 if player.team_id == 0 else -1.0
	var target_position: Vector3
	if target != null:
		var arrival_time: float = clampf(player.global_position.distance_to(target.global_position) / 18.0, 0.25, 0.75)
		target_position = target.global_position + target.velocity * arrival_time + Vector3(0.0, 0.45, attack_direction * 1.4)
	else:
		target_position = Vector3(0.0, 1.0, attack_direction * (HALF_LENGTH - 13.0))
	var direction: Vector3 = target_position - ball.global_position
	ball.release_ball(direction + Vector3.UP * 0.18, 18.0, 0.22)
	_show_message("CRUZAMENTO", 0.65)''')
replace_function("scripts/game.gd", "get_best_pass_target", '''func get_best_pass_target(player: FootballPlayer, through: bool = false) -> FootballPlayer:
	if player == null:
		return null
	var teammates: Array = home_players if player.team_id == 0 else away_players
	var best: FootballPlayer = null
	var best_score: float = -INF
	var intended: Vector3 = _get_intended_pass_direction(player)
	var attack_direction: float = 1.0 if player.team_id == 0 else -1.0
	var preferred_distance: float = 18.0 if through else 10.5
	var maximum_distance: float = 34.0 if through else 27.0
	for teammate in teammates:
		if teammate == player or teammate.role == "GK":
			continue
		var offset: Vector3 = teammate.global_position - player.global_position
		var distance: float = Vector2(offset.x, offset.z).length()
		if distance < 3.0 or distance > maximum_distance:
			continue
		var candidate_direction := Vector3(offset.x, 0.0, offset.z).normalized()
		var alignment: float = candidate_direction.dot(intended)
		var forward_progress: float = offset.z * attack_direction
		var distance_score: float = 1.0 - clampf(absf(distance - preferred_distance) / preferred_distance, 0.0, 1.0)
		var open_space: float = _get_open_space_distance(teammate, player.team_id)
		var space_score: float = clampf(open_space / 8.0, 0.0, 1.0)
		var lane_pressure: float = _get_pass_lane_pressure(player.global_position, teammate.global_position, player.team_id)
		var progress_score: float = clampf(forward_progress / 18.0, -1.0, 1.0)
		var score: float = alignment * 3.0 + distance_score + space_score * 1.15 + progress_score * 0.60 - lane_pressure * 1.70
		if through and forward_progress < 1.5:
			score -= 1.8
		if alignment < -0.20:
			score -= 1.2
		if distance < 5.0:
			score -= 0.8
		if score > best_score:
			best_score = score
			best = teammate
	return best''')
insert_once("scripts/game.gd", "func get_ai_target(player: FootballPlayer) -> Vector3:", '''func _get_intended_pass_direction(player: FootballPlayer) -> Vector3:
	if player.is_controlled:
		var move_direction: Vector3 = get_player_world_direction(get_player_move_vector())
		if move_direction.length_squared() > 0.08:
			return move_direction.normalized()
	return player.get_forward_vector()

func _get_open_space_distance(receiver: FootballPlayer, team_id: int) -> float:
	var opponents: Array = away_players if team_id == 0 else home_players
	var nearest_distance: float = 30.0
	for opponent in opponents:
		var distance: float = Vector2(opponent.global_position.x - receiver.global_position.x, opponent.global_position.z - receiver.global_position.z).length()
		nearest_distance = minf(nearest_distance, distance)
	return nearest_distance

func _get_pass_lane_pressure(start: Vector3, finish: Vector3, team_id: int) -> float:
	var opponents: Array = away_players if team_id == 0 else home_players
	var segment := Vector3(finish.x - start.x, 0.0, finish.z - start.z)
	var segment_length_squared: float = segment.length_squared()
	if segment_length_squared < 0.01:
		return 1.0
	var pressure: float = 0.0
	for opponent in opponents:
		var relative := Vector3(opponent.global_position.x - start.x, 0.0, opponent.global_position.z - start.z)
		var along: float = clampf(relative.dot(segment) / segment_length_squared, 0.08, 0.92)
		var nearest_point: Vector3 = start + segment * along
		var lane_distance: float = Vector2(opponent.global_position.x - nearest_point.x, opponent.global_position.z - nearest_point.z).length()
		if lane_distance < 2.2:
			pressure += (2.2 - lane_distance) / 2.2
	return minf(pressure, 2.0)

func _get_pass_target_point(passer: FootballPlayer, receiver: FootballPlayer, through: bool, estimated_speed: float) -> Vector3:
	var horizontal_distance: float = Vector2(receiver.global_position.x - ball.global_position.x, receiver.global_position.z - ball.global_position.z).length()
	var arrival_time: float = clampf(horizontal_distance / maxf(estimated_speed, 8.0), 0.12, 0.82)
	var receive_point: Vector3 = receiver.global_position + receiver.velocity * arrival_time * 0.78
	if through:
		var attack_direction: float = 1.0 if passer.team_id == 0 else -1.0
		receive_point.z += attack_direction * clampf(2.0 + horizontal_distance * 0.07, 2.0, 4.8)
	receive_point.y = ball.global_position.y
	return receive_point

func _ensure_player_can_play_ball(player: FootballPlayer) -> bool:
	if player == null or ball == null:
		return false
	if ball.carrier == player:
		return true
	if not is_instance_valid(ball.carrier):
		var distance: float = Vector2(player.global_position.x - ball.global_position.x, player.global_position.z - ball.global_position.z).length()
		if distance <= 0.78 and ball.linear_velocity.length() <= 3.5:
			ball.set_carrier(player)
			return true
	return false''', "func _get_intended_pass_direction(player: FootballPlayer):")
replace_function("scripts/game.gd", "try_tackle", '''func try_tackle(player: FootballPlayer, user_input: bool) -> void:
	if player == null or ball == null or player.tackle_cooldown > 0.0:
		return
	player.tackle_cooldown = 0.78 if user_input else 1.0
	if is_instance_valid(ball.carrier) and ball.carrier.team_id != player.team_id:
		var opponent: FootballPlayer = ball.carrier
		var to_opponent: Vector3 = opponent.global_position - player.global_position
		to_opponent.y = 0.0
		var distance: float = to_opponent.length()
		var reach: float = 1.95 if user_input else 1.65
		if distance > reach:
			return
		var facing_alignment: float = player.get_forward_vector().dot(to_opponent.normalized()) if distance > 0.01 else 1.0
		var closing_speed: float = player.velocity.dot(to_opponent.normalized()) - opponent.velocity.dot(to_opponent.normalized())
		var distance_quality: float = clampf((reach - distance) / reach, 0.0, 1.0)
		var approach_quality: float = clampf((facing_alignment + 0.2) / 1.2, 0.0, 1.0)
		var momentum_quality: float = clampf(closing_speed / 5.0, -0.25, 0.25)
		var success_chance: float = clampf(0.18 + distance_quality * 0.34 + approach_quality * 0.28 + momentum_quality + (player.stamina - 50.0) * 0.0015, 0.08, 0.88)
		if facing_alignment < -0.15:
			success_chance *= 0.45
		if randf() < success_chance:
			ball.set_carrier(player)
			opponent.velocity *= 0.78
			_show_message("DESARME!", 0.75)
		else:
			var loose_direction: Vector3 = to_opponent.normalized() + Vector3.UP * 0.10
			ball.release_ball(loose_direction, 5.8, 0.08)
			_show_message("DISPUTA DE BOLA", 0.65)
	elif not is_instance_valid(ball.carrier) and player.global_position.distance_to(ball.global_position) < 1.15:
		ball.set_carrier(player)
		_show_message("RECUPEROU A BOLA", 0.55)''')
replace_function("scripts/game.gd", "get_player_move_vector", '''func get_player_move_vector() -> Vector2:
	var input_value: Vector2 = mobile_move_vector if mobile_move_vector.length() > 0.03 else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var input_length: float = input_value.length()
	if input_length < 0.10:
		return Vector2.ZERO
	var remapped_strength: float = clampf((input_length - 0.10) / 0.90, 0.0, 1.0)
	return input_value.normalized() * remapped_strength''')

replace_function("scripts/game.gd", "get_ai_target", '''func get_ai_target(player: FootballPlayer) -> Vector3:
	if ball == null:
		return player.home_position
	var own_direction: float = 1.0 if player.team_id == 0 else -1.0
	var ball_position: Vector3 = ball.global_position
	if player.role == "GK":
		var goal_z: float = -49.7 if player.team_id == 0 else 49.7
		var keeper_x: float = clampf(ball_position.x * 0.30, -4.2, 4.2)
		if absf(ball_position.z - goal_z) < 18.0:
			goal_z += own_direction * 1.8
		return Vector3(keeper_x, 0.0, goal_z)
	if ball.carrier == player:
		var carry_lane: float = clampf(-ball_position.x * 0.18, -5.0, 5.0)
		return Vector3(carry_lane, 0.0, own_direction * 47.0)
	if is_instance_valid(ball.carrier):
		if ball.carrier.team_id == player.team_id:
			var advance: float = 1.0
			if player.role in ["ST", "RW", "LW"]:
				advance = 7.0
			elif player.role in ["RCM", "LCM", "CDM"]:
				advance = 3.5
			var support_x: float = lerpf(player.home_position.x, ball_position.x, 0.18)
			var support_z: float = clampf(player.home_position.z + own_direction * advance, -46.0, 46.0)
			return Vector3(support_x, 0.0, support_z)
		var presser: FootballPlayer = get_nearest_player(player.team_id, ball_position, true)
		if presser == player:
			return ball_position
		var compact_x: float = lerpf(player.home_position.x, ball_position.x, 0.12)
		var compact_z: float = lerpf(player.home_position.z, ball_position.z - own_direction * 4.0, 0.13)
		return Vector3(compact_x, 0.0, clampf(compact_z, -47.0, 47.0))
	var nearest: FootballPlayer = get_nearest_player(player.team_id, ball_position, true)
	if nearest == player:
		return ball_position
	return Vector3(lerpf(player.home_position.x, ball_position.x, 0.10), 0.0, lerpf(player.home_position.z, ball_position.z, 0.10))''')
replace_function("scripts/game.gd", "ai_decide_with_ball", '''func ai_decide_with_ball(player: FootballPlayer) -> void:
	if player == null or ball == null or ball.carrier != player:
		return
	var attack_direction: float = 1.0 if player.team_id == 0 else -1.0
	var distance_to_goal: float = absf(attack_direction * HALF_LENGTH - player.global_position.z)
	var nearest_pressure: float = _get_open_space_distance(player, player.team_id)
	var passing_option: FootballPlayer = get_best_pass_target(player, distance_to_goal > 30.0)
	if player.role == "GK":
		perform_pass(player, true)
	elif distance_to_goal < 22.0 and (nearest_pressure > 2.8 or randf() < 0.62):
		perform_shot(player)
	elif passing_option != null and (nearest_pressure < 4.0 or randf() < 0.66):
		perform_pass(player, distance_to_goal > 34.0)''')

replace_once("scripts/game.gd", '\t_add_mobile_button("CHUTE", "shoot", 0.89, 0.70, 76.0)\n', '\t_add_mobile_button("CHUTE", "shoot", 0.89, 0.70, 76.0)\n\t_add_mobile_button("DESARME", "tackle", 0.78, 0.70, 66.0)\n', '_add_mobile_button("DESARME", "tackle"')
replace_once("scripts/game.gd", '\t\t"switch":\n\t\t\tswitch_controlled_player()\n', '\t\t"switch":\n\t\t\tswitch_controlled_player()\n\t\t"tackle":\n\t\t\ttry_tackle(controlled_player, true)\n', '\t\t"tackle":\n\t\t\ttry_tackle(controlled_player, true)')

replace_function("scripts/football_player.gd", "_update_ai", '''func _update_ai(delta: float) -> void:
	var target: Vector3 = game.get_ai_target(self)
	var offset := target - global_position
	offset.y = 0.0
	var direction := Vector3.ZERO
	if offset.length() > 0.42:
		direction = offset.normalized()
	var speed: float = max_speed * 0.86
	if game.ball != null and game.ball.carrier == self:
		speed *= 0.92
	if role == "GK":
		speed *= 0.82
	_move_in_direction(direction, speed, delta, false)
	stamina = minf(100.0, stamina + delta * 3.0)
	if game.ball != null and game.ball.carrier == self:
		ai_action_timer -= delta
		if ai_action_timer <= 0.0:
			game.ai_decide_with_ball(self)
			ai_action_timer = randf_range(0.85, 1.65)
	elif game.ball != null and is_instance_valid(game.ball.carrier) and game.ball.carrier.team_id != team_id:
		if global_position.distance_to(game.ball.carrier.global_position) < 1.75 and tackle_cooldown <= 0.0:
			game.try_tackle(self, false)
			tackle_cooldown = 1.1''')
replace_function("scripts/football_player.gd", "_move_in_direction", '''func _move_in_direction(direction: Vector3, speed: float, delta: float, sprinting: bool = false) -> void:
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var has_direction: bool = direction.length_squared() > 0.01
	var acceleration: float = 16.5
	if has_direction:
		var alignment: float = horizontal.normalized().dot(direction) if horizontal.length_squared() > 0.16 else 1.0
		acceleration = 14.0
		if alignment < 0.25:
			acceleration = 18.5
		if alignment < -0.35:
			acceleration = 23.0
		if sprinting:
			acceleration *= 1.04
		if game.ball != null and game.ball.carrier == self:
			acceleration *= 0.94
	var target_velocity: Vector3 = direction * speed if has_direction else Vector3.ZERO
	horizontal = horizontal.move_toward(target_velocity, acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	_apply_gravity(delta)
	move_and_slide()
	global_position.x = clampf(global_position.x, -HALF_FIELD_LIMIT_X, HALF_FIELD_LIMIT_X)
	global_position.z = clampf(global_position.z, -HALF_FIELD_LIMIT_Z, HALF_FIELD_LIMIT_Z)
	if has_direction:
		var desired_yaw: float = atan2(-direction.x, -direction.z)
		var speed_ratio: float = clampf(horizontal.length() / max_speed, 0.0, 1.0)
		var turn_rate: float = lerpf(11.5, 7.0, speed_ratio)
		if sprinting:
			turn_rate *= 0.88
		if game.ball != null and game.ball.carrier == self:
			turn_rate *= 0.90
		rotation.y = rotate_toward(rotation.y, desired_yaw, turn_rate * delta)''')
replace_function("scripts/football_player.gd", "_animate_model", '''func _animate_model(delta: float) -> void:
	var horizontal_velocity := Vector3(velocity.x, 0.0, velocity.z)
	var horizontal_speed: float = horizontal_velocity.length()
	var amount: float = clampf(horizontal_speed / max_speed, 0.0, 1.25)
	animation_clock += delta * (4.5 + amount * 10.5)
	var stride: float = sin(animation_clock) * amount
	if left_leg != null:
		left_leg.rotation.x = stride * 0.72
	if right_leg != null:
		right_leg.rotation.x = sin(animation_clock + PI) * 0.72 * amount
	if arms.size() >= 2:
		arms[0].rotation.x = sin(animation_clock + PI) * 0.42 * amount
		arms[1].rotation.x = stride * 0.42
	if body_mesh != null:
		var forward_lean: float = -0.08 * amount
		var local_lateral_speed: float = global_transform.basis.x.dot(horizontal_velocity)
		var turn_lean: float = clampf(-local_lateral_speed * 0.018, -0.12, 0.12)
		body_mesh.rotation.x = lerpf(body_mesh.rotation.x, forward_lean, minf(1.0, delta * 9.0))
		body_mesh.rotation.z = lerpf(body_mesh.rotation.z, turn_lean, minf(1.0, delta * 7.0))''')

print("Applied Soccer Evo gameplay foundation v3.")
