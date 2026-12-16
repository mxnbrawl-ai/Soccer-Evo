extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player_motor.gd")
const BALL_SCRIPT = preload("res://scripts/ball_controller.gd")
const TOUCH_SCRIPT = preload("res://scripts/touch_controls.gd")

const FIELD_LENGTH: float = 105.0
const FIELD_WIDTH: float = 68.0
const HALF_LENGTH: float = FIELD_LENGTH * 0.5
const HALF_WIDTH: float = FIELD_WIDTH * 0.5
const GOAL_WIDTH: float = 7.32
const GOAL_HEIGHT: float = 2.44

var players: Array[FootballerV1] = []
var ball: MatchBallV1
var controlled_player: FootballerV1
var camera: Camera3D
var touch_controls: TouchControlsV1
var score_home: int = 0
var score_away: int = 0
var match_clock: float = 0.0
var is_paused: bool = false
var _held_actions: Dictionary = {}
var _score_label: Label
var _clock_label: Label
var _charge_label: Label
var _charge_bar: ProgressBar
var _status_label: Label
var _status_timer: float = 0.0

func _ready() -> void:
	_build_environment()
	_build_pitch()
	_build_camera()
	_spawn_players()
	_spawn_ball()
	_build_hud()
	print("Soccer Evo clean rebuild v1: match foundation ready.")

func _process(delta: float) -> void:
	if is_paused:
		return
	match_clock += delta
	_update_user_control()
	_update_ai_decisions(delta)
	_update_camera(delta)
	_update_hud(delta)

func _physics_process(_delta: float) -> void:
	if is_paused or ball == null:
		return
	if ball.global_position.y < -3.0:
		_restart_from_center()
		return
	_check_goal()
	_check_touchlines()
	if ball.carrier == null:
		_attempt_ball_recovery()

func _input(event: InputEvent) -> void:
	if event is not InputEventKey:
		return
	var key: InputEventKey = event
	if key.echo:
		return
	if key.keycode == KEY_ESCAPE and key.pressed:
		is_paused = not is_paused
		Engine.time_scale = 0.0 if is_paused else 1.0
		return
	if is_paused:
		return
	var action: String = _key_to_action(key.keycode)
	if action.is_empty():
		return
	if key.pressed:
		_begin_action(action)
	else:
		_end_action(action)

func get_ai_move_input(player: FootballerV1) -> Vector2:
	if ball == null or not is_instance_valid(player):
		return Vector2.ZERO
	var attack_sign: float = 1.0 if player.team_id == 0 else -1.0
	var ball_position: Vector3 = ball.global_position
	var carrier: FootballerV1 = ball.carrier
	if player.role == "GK":
		var keeper_position := Vector3(-attack_sign * (HALF_LENGTH - 1.5), 0.0, clampf(ball_position.z * 0.25, -3.4, 3.4))
		return _direction_to(player.global_position, keeper_position)
	if carrier == player:
		var goal_delta := Vector3(attack_sign * HALF_LENGTH - player.global_position.x, 0.0, -player.global_position.z * 0.12)
		return Vector2(goal_delta.x, goal_delta.z).normalized()
	if is_instance_valid(carrier):
		if carrier.team_id == player.team_id:
			var support := player.home_position
			support.x = lerpf(support.x, ball_position.x + attack_sign * _role_advance(player.role), 0.28)
			support.z = lerpf(support.z, ball_position.z + _role_width(player.role), 0.22)
			return _direction_to(player.global_position, support)
		if _is_primary_press(player, carrier):
			return _direction_to(player.global_position, carrier.global_position)
		var cover := player.home_position
		cover.x = lerpf(cover.x, ball_position.x - attack_sign * 7.0, 0.18)
		cover.z = lerpf(cover.z, ball_position.z * 0.50, 0.16)
		return _direction_to(player.global_position, cover)
	var nearest: FootballerV1 = _nearest_player(player.team_id, ball_position)
	if nearest == player:
		return _direction_to(player.global_position, ball_position)
	var recovery_position := player.home_position.lerp(ball_position, 0.12)
	return _direction_to(player.global_position, recovery_position)

func ai_should_sprint(player: FootballerV1) -> bool:
	if ball == null or not is_instance_valid(player) or player.role == "GK":
		return false
	if is_instance_valid(ball.carrier) and ball.carrier.team_id != player.team_id:
		return player.global_position.distance_to(ball.carrier.global_position) > 3.0 and _is_primary_press(player, ball.carrier)
	return player.get_speed() > 5.0 and player.stamina > 15.0

func _build_environment() -> void:
	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.025, 0.045, 0.065)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.80, 0.88)
	environment.ambient_light_energy = 0.75
	environment_node.environment = environment
	add_child(environment_node)
	var sunlight := DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-54.0, 28.0, 0.0)
	sunlight.light_energy = 1.25
	sunlight.shadow_enabled = true
	add_child(sunlight)

func _build_pitch() -> void:
	var ground := StaticBody3D.new()
	ground.name = "PitchCollision"
	ground.collision_layer = 1
	var ground_shape := CollisionShape3D.new()
	ground_shape.shape = WorldBoundaryShape3D.new()
	ground_shape.position.y = -0.10
	ground.add_child(ground_shape)
	add_child(ground)
	var grass := MeshInstance3D.new()
	var grass_mesh := PlaneMesh.new()
	grass_mesh.size = Vector2(FIELD_LENGTH, FIELD_WIDTH)
	grass.mesh = grass_mesh
	var grass_material := StandardMaterial3D.new()
	grass_material.albedo_color = Color(0.055, 0.27, 0.105)
	grass_material.roughness = 0.96
	grass.material_override = grass_material
	grass.position.y = -0.11
	add_child(grass)
	var line_material := StandardMaterial3D.new()
	line_material.albedo_color = Color(0.92, 0.95, 0.88)
	line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_add_line(Vector3(0.0, 0.015, 0.0), Vector2(0.10, FIELD_WIDTH), line_material)
	_add_line(Vector3(0.0, 0.015, -HALF_WIDTH), Vector2(FIELD_LENGTH, 0.12), line_material)
	_add_line(Vector3(0.0, 0.015, HALF_WIDTH), Vector2(FIELD_LENGTH, 0.12), line_material)
	_add_line(Vector3(-HALF_LENGTH, 0.015, 0.0), Vector2(0.12, FIELD_WIDTH), line_material)
	_add_line(Vector3(HALF_LENGTH, 0.015, 0.0), Vector2(0.12, FIELD_WIDTH), line_material)
	for x_sign in [-1.0, 1.0]:
		_add_line(Vector3(x_sign * (HALF_LENGTH - 16.5), 0.015, 0.0), Vector2(0.12, 40.3), line_material)
		_add_line(Vector3(x_sign * (HALF_LENGTH - 5.5), 0.015, 0.0), Vector2(0.12, 18.32), line_material)
		for z_sign in [-1.0, 1.0]:
			_add_line(Vector3(x_sign * (HALF_LENGTH - 8.25), 0.015, z_sign * 20.15), Vector2(16.5, 0.12), line_material)
			_add_line(Vector3(x_sign * (HALF_LENGTH - 2.75), 0.015, z_sign * 9.16), Vector2(5.5, 0.12), line_material)
		_add_goal(x_sign, line_material)
	var centre_circle := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 9.0
	ring.outer_radius = 9.12
	centre_circle.mesh = ring
	centre_circle.rotation.x = PI * 0.5
	centre_circle.position.y = 0.02
	centre_circle.material_override = line_material
	add_child(centre_circle)
	var centre_spot := MeshInstance3D.new()
	var spot := CylinderMesh.new()
	spot.top_radius = 0.10
	spot.bottom_radius = 0.10
	spot.height = 0.025
	centre_spot.mesh = spot
	centre_spot.position.y = 0.025
	centre_spot.material_override = line_material
	add_child(centre_spot)

func _add_line(position: Vector3, size: Vector2, material: Material) -> void:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size.x, 0.025, size.y)
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	add_child(instance)

func _add_goal(sign: float, material: Material) -> void:
	var goal_x: float = sign * (HALF_LENGTH + 0.22)
	for z_value in [-GOAL_WIDTH * 0.5, GOAL_WIDTH * 0.5]:
		var post := MeshInstance3D.new()
		var post_mesh := BoxMesh.new()
		post_mesh.size = Vector3(0.18, GOAL_HEIGHT, 0.18)
		post.mesh = post_mesh
		post.material_override = material
		post.position = Vector3(goal_x, GOAL_HEIGHT * 0.5, z_value)
		add_child(post)
	var crossbar := MeshInstance3D.new()
	var crossbar_mesh := BoxMesh.new()
	crossbar_mesh.size = Vector3(0.18, 0.18, GOAL_WIDTH)
	crossbar.mesh = crossbar_mesh
	crossbar.material_override = material
	crossbar.position = Vector3(goal_x, GOAL_HEIGHT, 0.0)
	add_child(crossbar)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "BroadcastCamera"
	camera.fov = 46.0
	camera.position = Vector3(0.0, 38.0, -57.0)
	camera.look_at(Vector3(0.0, 0.4, 0.0), Vector3.UP)
	camera.current = true
	add_child(camera)

func _spawn_players() -> void:
	var home_data: Array[Dictionary] = [
		{"role": "GK", "position": Vector3(-48.0, 0.0, 0.0)},
		{"role": "DEF", "position": Vector3(-28.0, 0.0, -16.0)},
		{"role": "DEF", "position": Vector3(-28.0, 0.0, 16.0)},
		{"role": "CM", "position": Vector3(-7.0, 0.0, 0.0)},
		{"role": "ST", "position": Vector3(22.0, 0.0, 0.0)}
	]
	for side in [0, 1]:
		for entry in home_data:
			var role: String = str(entry.role)
			var spawn: Vector3 = entry.position
			if side == 1:
				spawn.x *= -1.0
			var player: FootballerV1 = PLAYER_SCRIPT.new()
			var is_user: bool = side == 0 and role == "CM"
			if is_user:
				spawn = Vector3(-1.65, 0.0, 0.0)
			player.configure(self, side, role, spawn, is_user)
			add_child(player)
			players.append(player)
			if is_user:
				controlled_player = player

func _spawn_ball() -> void:
	ball = BALL_SCRIPT.new()
	ball.name = "MatchBall"
	ball.position = Vector3(-0.95, MatchBallV1.BALL_RADIUS + 0.02, 0.0)
	add_child(ball)
	if controlled_player != null:
		ball.force_claim_at_restart(controlled_player)

func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "HUD"
	add_child(canvas)
	_score_label = Label.new()
	_score_label.position = Vector2(0.0, 16.0)
	_score_label.size = Vector2(1280.0, 38.0)
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_label.add_theme_font_size_override("font_size", 25)
	_score_label.add_theme_color_override("font_color", Color.WHITE)
	canvas.add_child(_score_label)
	_clock_label = Label.new()
	_clock_label.position = Vector2(0.0, 52.0)
	_clock_label.size = Vector2(1280.0, 24.0)
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock_label.add_theme_font_size_override("font_size", 15)
	_clock_label.add_theme_color_override("font_color", Color(0.86, 0.91, 0.92))
	canvas.add_child(_clock_label)
	_status_label = Label.new()
	_status_label.position = Vector2(24.0, 20.0)
	_status_label.size = Vector2(360.0, 28.0)
	_status_label.add_theme_font_size_override("font_size", 16)
	_status_label.add_theme_color_override("font_color", Color(0.92, 0.95, 0.88))
	canvas.add_child(_status_label)
	_charge_label = Label.new()
	_charge_label.position = Vector2(0.0, 84.0)
	_charge_label.size = Vector2(1280.0, 22.0)
	_charge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_charge_label.add_theme_font_size_override("font_size", 14)
	_charge_label.add_theme_color_override("font_color", Color.WHITE)
	canvas.add_child(_charge_label)
	_charge_bar = ProgressBar.new()
	_charge_bar.position = Vector2(535.0, 108.0)
	_charge_bar.size = Vector2(210.0, 10.0)
	_charge_bar.show_percentage = false
	_charge_bar.max_value = 1.0
	canvas.add_child(_charge_bar)
	touch_controls = TOUCH_SCRIPT.new()
	touch_controls.name = "TouchControls"
	touch_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch_controls.action_pressed.connect(_on_touch_action_pressed)
	touch_controls.action_released.connect(_on_touch_action_released)
	touch_controls.visible = DisplayServer.is_touchscreen_available()
	canvas.add_child(touch_controls)
	_update_hud(0.0)

func _update_user_control() -> void:
	if controlled_player == null:
		return
	var keyboard := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		keyboard.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		keyboard.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		keyboard.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		keyboard.y += 1.0
	var touch_move: Vector2 = touch_controls.move_vector if touch_controls != null else Vector2.ZERO
	var input_vector: Vector2 = touch_move if touch_move.length() > 0.01 else keyboard
	var sprint: bool = Input.is_key_pressed(KEY_SHIFT)
	if touch_controls != null:
		sprint = sprint or touch_controls.sprint_held
	controlled_player.set_control_input(input_vector, sprint)

func _key_to_action(keycode: int) -> String:
	match keycode:
		KEY_J:
			return "pass"
		KEY_K:
			return "through"
		KEY_L:
			return "shoot"
		KEY_U:
			return "cross"
		KEY_I:
			return "tackle"
		KEY_SPACE:
			return "switch"
	return ""

func _on_touch_action_pressed(action: String) -> void:
	_begin_action(action)

func _on_touch_action_released(action: String) -> void:
	_end_action(action)

func _begin_action(action: String) -> void:
	if action == "switch":
		_switch_player()
	elif action == "tackle":
		_try_tackle()
	elif action in ["pass", "through", "shoot", "cross"]:
		if not _held_actions.has(action):
			_held_actions[action] = Time.get_ticks_msec() / 1000.0

func _end_action(action: String) -> void:
	if not _held_actions.has(action):
		return
	var started: float = float(_held_actions[action])
	_held_actions.erase(action)
	var held_seconds: float = maxf(0.0, Time.get_ticks_msec() / 1000.0 - started)
	_perform_ball_action(action, held_seconds)

func _perform_ball_action(action: String, held_seconds: float, actor: FootballerV1 = null) -> void:
	var player: FootballerV1 = controlled_player if actor == null else actor
	if player == null or ball == null or ball.carrier != player:
		_show_status("SEM POSSE DE BOLA")
		return
	var power: float = GameplayMathV1.charge_power(held_seconds)
	var aim: Vector3 = _get_aim_direction(player)
	match action:
		"pass", "through":
			var through_ball: bool = action == "through"
			var receiver: FootballerV1 = _find_best_pass_receiver(player, aim, through_ball)
			var target: Vector3
			if receiver != null:
				var base_speed: float = lerpf(7.2, 15.5, power)
				var arrival: float = clampf(player.global_position.distance_to(receiver.global_position) / base_speed * 0.55, 0.12, 0.72)
				target = receiver.global_position + receiver.get_horizontal_velocity() * arrival
			else:
				target = ball.global_position + aim * (12.0 if not through_ball else 24.0)
			var pass_direction: Vector3 = target - ball.global_position
			var distance: float = Vector2(pass_direction.x, pass_direction.z).length()
			var speed: float = clampf(6.6 + power * 8.9 + distance * 0.055, 7.0, 17.5 if not through_ball else 20.0)
			ball.kick(pass_direction + Vector3.UP * (0.015 if not through_ball else 0.035), speed, 0.015 if not through_ball else 0.035, player)
			_show_status("PASSE" if not through_ball else "ENFIADA")
		"shoot":
			var attack_sign: float = 1.0 if player.team_id == 0 else -1.0
			var target_z: float = clampf(ball.global_position.z + aim.z * 4.5, -GOAL_WIDTH * 0.34, GOAL_WIDTH * 0.34)
			var target_goal := Vector3(attack_sign * (HALF_LENGTH + 1.0), 0.65 + power * 0.35, target_z)
			var pressure: float = _nearest_opponent_distance(player)
			var controlled_error: float = clampf(player.get_horizontal_velocity().z * 0.025 + (2.3 - pressure) * 0.035, -0.30, 0.30)
			var shot_direction: Vector3 = target_goal - ball.global_position + Vector3(0.0, 0.0, controlled_error)
			ball.kick(shot_direction, 17.0 + power * 12.5, 0.08 + power * 0.08, player)
			_show_status("CHUTE")
		"cross":
			var attack_vector := Vector3(1.0 if player.team_id == 0 else -1.0, 0.0, aim.z)
			var target_player: FootballerV1 = _find_best_pass_receiver(player, attack_vector, true, true)
			var target_cross: Vector3
			if target_player != null:
				var arrival_time: float = clampf(player.global_position.distance_to(target_player.global_position) / 17.0, 0.25, 0.85)
				target_cross = target_player.global_position + target_player.get_horizontal_velocity() * arrival_time + Vector3.UP * 0.8
			else:
				target_cross = Vector3((1.0 if player.team_id == 0 else -1.0) * (HALF_LENGTH - 12.0), 2.0, 0.0)
			ball.kick(target_cross - ball.global_position, 13.0 + power * 6.0, 0.24, player)
			_show_status("CRUZAMENTO")

func _get_aim_direction(player: FootballerV1) -> Vector3:
	if player.controlled and player.move_intent.length() > 0.18:
		return Vector3(player.move_intent.x, 0.0, player.move_intent.y).normalized()
	var horizontal_velocity: Vector3 = player.get_horizontal_velocity()
	if player.controlled and horizontal_velocity.length() > 1.2:
		return horizontal_velocity.normalized()
	return player.get_forward_direction()

func _find_best_pass_receiver(
	passer: FootballerV1,
	aim_direction: Vector3,
	through_ball: bool,
	attacking_only: bool = false
) -> FootballerV1:
	var best: FootballerV1
	var best_score: float = -INF
	var attack_sign: float = 1.0 if passer.team_id == 0 else -1.0
	for candidate in players:
		if candidate == passer or candidate.team_id != passer.team_id:
			continue
		var offset: Vector3 = candidate.global_position - passer.global_position
		var forward_progress: float = offset.x * attack_sign
		if attacking_only and forward_progress < 2.0:
			continue
		var open_space: float = _open_space_around(candidate, passer.team_id)
		var lane_risk: float = _pass_lane_risk(passer.global_position, candidate.global_position, passer.team_id)
		var score: float = GameplayMathV1.pass_candidate_score(aim_direction, offset, open_space, lane_risk, forward_progress, through_ball)
		if through_ball and forward_progress < -2.0:
			score -= 1.8
		if candidate.role == "GK" and through_ball:
			score -= 1.2
		if score > best_score:
			best_score = score
			best = candidate
	return best

func _open_space_around(player: FootballerV1, team_id: int) -> float:
	var nearest: float = 30.0
	for opponent in players:
		if opponent.team_id == team_id:
			continue
		var distance: float = Vector2(opponent.global_position.x - player.global_position.x, opponent.global_position.z - player.global_position.z).length()
		nearest = minf(nearest, distance)
	return nearest

func _pass_lane_risk(from: Vector3, to: Vector3, team_id: int) -> float:
	var segment := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var length_squared: float = segment.length_squared()
	if length_squared < 0.01:
		return 1.0
	var risk: float = 0.0
	for opponent in players:
		if opponent.team_id == team_id:
			continue
		var relative := Vector3(opponent.global_position.x - from.x, 0.0, opponent.global_position.z - from.z)
		var t: float = clampf(relative.dot(segment) / length_squared, 0.08, 0.92)
		var closest: Vector3 = from + segment * t
		var distance: float = Vector2(opponent.global_position.x - closest.x, opponent.global_position.z - closest.z).length()
		if distance < 2.5:
			risk += (2.5 - distance) / 2.5 * 0.55
	return clampf(risk, 0.0, 1.0)

func _nearest_opponent_distance(player: FootballerV1) -> float:
	var nearest: float = 100.0
	for opponent in players:
		if opponent.team_id != player.team_id:
			var distance: float = Vector2(opponent.global_position.x - player.global_position.x, opponent.global_position.z - player.global_position.z).length()
			nearest = minf(nearest, distance)
	return nearest

func _try_tackle() -> void:
	if controlled_player == null or ball == null:
		return
	var player: FootballerV1 = controlled_player
	if player.tackle_cooldown > 0.0:
		return
	player.tackle_cooldown = 0.72
	if is_instance_valid(ball.carrier) and ball.carrier.team_id != player.team_id:
		var opponent: FootballerV1 = ball.carrier
		var to_opponent: Vector3 = opponent.global_position - player.global_position
		to_opponent.y = 0.0
		var distance: float = to_opponent.length()
		if distance > 1.35:
			_show_status("DESARME FORA DE ALCANCE")
			return
		var alignment: float = player.get_forward_direction().dot(to_opponent.normalized())
		var closing: float = player.get_horizontal_velocity().dot(to_opponent.normalized()) - opponent.get_horizontal_velocity().dot(to_opponent.normalized())
		if alignment < 0.18 or closing < -1.0:
			_show_status("DESARME MAL POSICIONADO")
			return
		ball.jar_loose(player.get_forward_direction() + Vector3.UP * 0.05, clampf(4.2 + closing * 0.25, 3.5, 6.0), player)
		opponent.velocity *= 0.78
		_show_status("DESARME")
	elif ball.carrier == null and ball.can_be_claimed_by(player):
		if ball.try_claim(player):
			_show_status("RECUPEROU A BOLA")

func _switch_player() -> void:
	if ball == null:
		return
	if is_instance_valid(ball.carrier) and ball.carrier.team_id == 0:
		_set_controlled_player(ball.carrier)
		return
	var best: FootballerV1
	var best_arrival: float = INF
	for candidate in players:
		if candidate.team_id != 0 or candidate == controlled_player:
			continue
		var distance: float = Vector2(candidate.global_position.x - ball.global_position.x, candidate.global_position.z - ball.global_position.z).length()
		var direction := Vector3(ball.global_position.x - candidate.global_position.x, 0.0, ball.global_position.z - candidate.global_position.z).normalized()
		var alignment: float = candidate.get_forward_direction().dot(direction)
		var arrival: float = distance / maxf(candidate.run_speed, 1.0) + (1.0 - alignment) * 0.18
		if candidate.role == "GK":
			arrival += 0.55
		if arrival < best_arrival:
			best_arrival = arrival
			best = candidate
	if best != null:
		_set_controlled_player(best)

func _set_controlled_player(new_player: FootballerV1) -> void:
	if new_player == null or new_player.team_id != 0:
		return
	if controlled_player != null:
		controlled_player.controlled = false
	controlled_player = new_player
	controlled_player.controlled = true
	_show_status("CONTROLANDO: " + controlled_player.role)

func _update_ai_decisions(delta: float) -> void:
	if ball == null or not is_instance_valid(ball.carrier):
		return
	var carrier: FootballerV1 = ball.carrier
	if carrier.controlled:
		return
	carrier.ai_decision_timer -= delta
	if carrier.ai_decision_timer > 0.0:
		return
	carrier.ai_decision_timer = 0.72 + randf() * 0.32
	var attack_sign: float = 1.0 if carrier.team_id == 0 else -1.0
	var distance_to_goal: float = absf(attack_sign * HALF_LENGTH - carrier.global_position.x)
	var pressure: float = _nearest_opponent_distance(carrier)
	if carrier.role == "GK":
		_perform_ball_action("pass", 0.5, carrier)
	elif distance_to_goal < 19.0 and pressure > 2.2:
		_perform_ball_action("shoot", 0.95, carrier)
	elif pressure < 3.1:
		var receiver := _find_best_pass_receiver(carrier, carrier.get_forward_direction(), false)
		if receiver != null:
			_perform_ball_action("pass", 0.38, carrier)

func _attempt_ball_recovery() -> void:
	var nearest: FootballerV1
	var nearest_distance: float = INF
	for player in players:
		if not ball.can_be_claimed_by(player):
			continue
		var distance: float = player.global_position.distance_to(ball.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = player
	if nearest != null and ball.try_claim(nearest) and nearest.team_id == 0:
		_set_controlled_player(nearest)

func _is_primary_press(player: FootballerV1, carrier: FootballerV1) -> bool:
	var nearest: FootballerV1 = _nearest_player(player.team_id, carrier.global_position)
	if nearest == player:
		return true
	var second_distance: float = INF
	for candidate in players:
		if candidate.team_id != player.team_id or candidate == nearest or candidate == player:
			continue
		second_distance = minf(second_distance, candidate.global_position.distance_to(carrier.global_position))
	return player.global_position.distance_to(carrier.global_position) <= second_distance + 1.0

func _nearest_player(team_id: int, position: Vector3) -> FootballerV1:
	var nearest: FootballerV1
	var best_distance: float = INF
	for candidate in players:
		if candidate.team_id != team_id:
			continue
		var distance: float = Vector2(candidate.global_position.x - position.x, candidate.global_position.z - position.z).length()
		if distance < best_distance:
			best_distance = distance
			nearest = candidate
	return nearest

func _role_advance(role: String) -> float:
	match role:
		"GK":
			return 0.0
		"DEF":
			return 3.0
		"CM":
			return 7.5
		"ST":
			return 13.0
	return 4.0

func _role_width(role: String) -> float:
	match role:
		"DEF":
			return 5.0
		"CM":
			return 8.0
		"ST":
			return -2.0
	return 0.0

func _direction_to(from: Vector3, to: Vector3) -> Vector2:
	var offset := to - from
	var flat := Vector2(offset.x, offset.z)
	return flat.normalized() if flat.length() > 0.5 else Vector2.ZERO

func _check_goal() -> void:
	if absf(ball.global_position.z) > GOAL_WIDTH * 0.5 - 0.08:
		return
	if ball.global_position.y > GOAL_HEIGHT or absf(ball.global_position.x) < HALF_LENGTH + 0.15:
		return
	if ball.global_position.x > 0.0:
		score_home += 1
		_restart_from_center(1)
	else:
		score_away += 1
		_restart_from_center(0)
	_show_status("GOL!")

func _check_touchlines() -> void:
	var position: Vector3 = ball.global_position
	if absf(position.z) > HALF_WIDTH:
		var restart_team: int = 1 - maxi(ball.last_touch_team, 0)
		_restart_from_side(restart_team, clampf(position.x, -HALF_LENGTH + 1.0, HALF_LENGTH - 1.0), signf(position.z))
	elif absf(position.x) > HALF_LENGTH:
		var defending_team: int = 1 if position.x > 0.0 else 0
		var attacking_team: int = 1 - defending_team
		if ball.last_touch_team == defending_team:
			_restart_from_corner(attacking_team, signf(position.x), signf(position.z))
		else:
			_restart_goal_kick(defending_team, signf(position.x))

func _restart_from_side(team_id: int, x_position: float, z_sign: float) -> void:
	var taker := _nearest_player(team_id, Vector3(x_position, 0.0, z_sign * HALF_WIDTH))
	_place_restart_ball(Vector3(x_position, MatchBallV1.BALL_RADIUS + 0.02, z_sign * (HALF_WIDTH - 0.5)), taker)
	_show_status("LATERAL")

func _restart_from_corner(team_id: int, x_sign: float, z_sign: float) -> void:
	var taker := _nearest_player(team_id, Vector3(x_sign * HALF_LENGTH, 0.0, z_sign * HALF_WIDTH))
	_place_restart_ball(Vector3(x_sign * (HALF_LENGTH - 0.5), MatchBallV1.BALL_RADIUS + 0.02, z_sign * (HALF_WIDTH - 0.5)), taker)
	_show_status("ESCANTEIO")

func _restart_goal_kick(team_id: int, x_sign: float) -> void:
	var taker := _nearest_player(team_id, Vector3(x_sign * (HALF_LENGTH - 7.0), 0.0, 0.0))
	_place_restart_ball(Vector3(x_sign * (HALF_LENGTH - 7.0), MatchBallV1.BALL_RADIUS + 0.02, 0.0), taker)
	_show_status("TIRO DE META")

func _restart_from_center(kickoff_team: int = 0) -> void:
	for player in players:
		player.global_position = player.home_position
		player.velocity = Vector3.ZERO
	var taker := _nearest_player(kickoff_team, Vector3.ZERO)
	_place_restart_ball(Vector3(0.0, MatchBallV1.BALL_RADIUS + 0.02, 0.0), taker)
	_show_status("SAÍDA DE BOLA")

func _place_restart_ball(position: Vector3, taker: FootballerV1) -> void:
	ball.carrier = null
	ball.global_position = position
	ball.linear_velocity = Vector3.ZERO
	ball.angular_velocity = Vector3.ZERO
	if taker != null:
		taker.global_position = position + Vector3(-0.52 if taker.team_id == 0 else 0.52, 0.0, 0.0)
		taker.velocity = Vector3.ZERO
		ball.force_claim_at_restart(taker)
		if taker.team_id == 0:
			_set_controlled_player(taker)

func _show_status(message: String) -> void:
	if _status_label != null:
		_status_label.text = message
	_status_timer = 1.25

func _update_camera(delta: float) -> void:
	if camera == null or ball == null:
		return
	var focus_x: float = clampf(ball.global_position.x * 0.28, -12.0, 12.0)
	var target_position := Vector3(focus_x, 38.0, -57.0)
	camera.position = camera.position.lerp(target_position, 1.0 - exp(-delta * 1.35))
	camera.look_at(Vector3(focus_x, 0.3, 0.0), Vector3.UP)

func _update_hud(delta: float) -> void:
	if _score_label != null:
		_score_label.text = "%d  —  %d" % [score_home, score_away]
	if _clock_label != null:
		var minutes: int = int(match_clock) / 60
		var seconds: int = int(match_clock) % 60
		_clock_label.text = "%02d:%02d" % [minutes, seconds]
	if _status_label != null:
		_status_timer = maxf(0.0, _status_timer - delta)
		if _status_timer <= 0.0:
			_status_label.text = "BOLA: SUA EQUIPE" if ball != null and is_instance_valid(ball.carrier) and ball.carrier.team_id == 0 else "BOLA: ADVERSÁRIO"
	if _charge_label != null and _held_actions.size() > 0:
		var action_name: String = str(_held_actions.keys()[0])
		var elapsed: float = Time.get_ticks_msec() / 1000.0 - float(_held_actions[action_name])
		_charge_label.text = action_name.to_upper()
		_charge_bar.value = GameplayMathV1.charge_power(elapsed)
	else:
		if _charge_label != null:
			_charge_label.text = ""
		if _charge_bar != null:
			_charge_bar.value = 0.0
