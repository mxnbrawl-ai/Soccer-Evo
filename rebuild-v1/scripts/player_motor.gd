extends CharacterBody3D
class_name FootballerV1

const FIELD_HALF_LENGTH: float = 52.5
const FIELD_HALF_WIDTH: float = 34.0
const DEADZONE: float = 0.10

@export var walk_speed: float = 5.4
@export var run_speed: float = 7.6
@export var sprint_multiplier: float = 1.20

var match_controller: Variant
var team_id: int = 0
var role: String = "CM"
var controlled: bool = false
var home_position: Vector3 = Vector3.ZERO
var stamina: float = 100.0
var tackle_cooldown: float = 0.0
var ai_decision_timer: float = 0.0
var move_intent: Vector2 = Vector2.ZERO
var sprint_requested: bool = false
var stride_distance: float = 0.0
var stride_phase: float = 0.0
var facing_direction: Vector3 = Vector3.RIGHT

var _visual_root: Node3D
var _left_foot: Node3D
var _right_foot: Node3D
var _shirt_material: StandardMaterial3D
var _foot_material: StandardMaterial3D

func configure(controller: Variant, side: int, player_role: String, spawn_position: Vector3, is_controlled: bool) -> void:
	match_controller = controller
	team_id = side
	role = player_role
	home_position = spawn_position
	controlled = is_controlled
	global_position = spawn_position
	facing_direction = Vector3.RIGHT if team_id == 0 else Vector3.LEFT
	rotation.y = atan2(-facing_direction.x, -facing_direction.z)
	_build_body()

func set_control_input(raw_input: Vector2, sprint: bool) -> void:
	move_intent = GameplayMathV1.shape_stick(raw_input)
	sprint_requested = sprint

func get_forward_direction() -> Vector3:
	return facing_direction

func get_right_direction() -> Vector3:
	return Vector3(-facing_direction.z, 0.0, facing_direction.x).normalized()

func get_horizontal_velocity() -> Vector3:
	return Vector3(velocity.x, 0.0, velocity.z)

func get_speed() -> float:
	return get_horizontal_velocity().length()

func _ready() -> void:
	floor_snap_length = 0.16
	floor_max_angle = deg_to_rad(48.0)
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED

func _physics_process(delta: float) -> void:
	if match_controller == null:
		return
	tackle_cooldown = maxf(0.0, tackle_cooldown - delta)
	if not controlled:
		move_intent = GameplayMathV1.shape_stick(match_controller.get_ai_move_input(self))
		sprint_requested = match_controller.ai_should_sprint(self)
	_step_movement(delta)
	_update_visual_animation(delta)
	_update_stamina(delta)

func _step_movement(delta: float) -> void:
	var direction := Vector3(move_intent.x, 0.0, move_intent.y)
	if direction.length_squared() > 1.0:
		direction = direction.normalized()
	var horizontal := get_horizontal_velocity()
	var has_input: bool = direction.length_squared() > DEADZONE * DEADZONE
	var carrying: bool = match_controller.ball != null and match_controller.ball.carrier == self
	var stamina_factor: float = 0.78 + 0.22 * clampf(stamina / 100.0, 0.0, 1.0)
	var top_speed: float = run_speed * stamina_factor
	if has_input and sprint_requested and stamina > 4.0:
		top_speed *= sprint_multiplier
	if carrying:
		top_speed *= 0.90
	var target_velocity: Vector3 = direction * (top_speed if has_input else 0.0)
	var acceleration: float = 18.0
	if not has_input:
		acceleration = 21.0
	elif horizontal.length_squared() > 0.16:
		var alignment: float = horizontal.normalized().dot(direction)
		if alignment < 0.25:
			acceleration = 22.0
		if alignment < -0.35:
			acceleration = 27.0
	if sprint_requested and has_input:
		acceleration *= 0.94
	horizontal = horizontal.move_toward(target_velocity, acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	else:
		velocity.y = -0.15
	move_and_slide()
	global_position.x = clampf(global_position.x, -FIELD_HALF_LENGTH + 0.5, FIELD_HALF_LENGTH - 0.5)
	global_position.z = clampf(global_position.z, -FIELD_HALF_WIDTH + 0.5, FIELD_HALF_WIDTH - 0.5)
	if has_input:
		facing_direction = direction.normalized()
		var target_yaw: float = atan2(-facing_direction.x, -facing_direction.z)
		var speed_ratio: float = clampf(horizontal.length() / run_speed, 0.0, 1.0)
		var turn_speed: float = lerpf(12.5, 7.0, speed_ratio)
		if sprint_requested:
			turn_speed *= 0.84
		if carrying:
			turn_speed *= 0.90
		rotation.y = rotate_toward(rotation.y, target_yaw, turn_speed * delta)
	elif horizontal.length_squared() > 0.20:
		facing_direction = horizontal.normalized()
		var drift_yaw: float = atan2(-facing_direction.x, -facing_direction.z)
		rotation.y = rotate_toward(rotation.y, drift_yaw, 4.0 * delta)
	if horizontal.length() > 0.35:
		stride_distance += horizontal.length() * delta
		stride_phase = stride_distance * 1.55

func _update_stamina(delta: float) -> void:
	if sprint_requested and move_intent.length() > 0.25 and stamina > 0.0:
		stamina = maxf(0.0, stamina - delta * 9.0)
	else:
		stamina = minf(100.0, stamina + delta * 4.5)

func _build_body() -> void:
	collision_layer = 1
	collision_mask = 3
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.65
	collider.shape = capsule
	collider.position.y = 0.83
	add_child(collider)
	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)
	_shirt_material = StandardMaterial3D.new()
	_shirt_material.albedo_color = Color(0.07, 0.34, 0.88) if team_id == 0 else Color(0.88, 0.12, 0.09)
	_shirt_material.roughness = 0.78
	var body_mesh := MeshInstance3D.new()
	var capsule_mesh := CapsuleMesh.new()
	capsule_mesh.radius = 0.34
	capsule_mesh.height = 1.65
	body_mesh.mesh = capsule_mesh
	body_mesh.material_override = _shirt_material
	body_mesh.position.y = 0.83
	_visual_root.add_child(body_mesh)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.19
	head_mesh.height = 0.38
	head.mesh = head_mesh
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.72, 0.50, 0.36)
	head.material_override = skin
	head.position.y = 1.77
	_visual_root.add_child(head)
	_foot_material = StandardMaterial3D.new()
	_foot_material.albedo_color = Color(0.035, 0.04, 0.055)
	for side in [-1, 1]:
		var foot_pivot := Node3D.new()
		foot_pivot.position = Vector3(0.16 * float(side), 0.14, -0.03)
		_visual_root.add_child(foot_pivot)
		var shoe := MeshInstance3D.new()
		var shoe_mesh := BoxMesh.new()
		shoe_mesh.size = Vector3(0.18, 0.12, 0.34)
		shoe.mesh = shoe_mesh
		shoe.material_override = _foot_material
		foot_pivot.add_child(shoe)
		if side == -1:
			_left_foot = foot_pivot
		else:
			_right_foot = foot_pivot

func _update_visual_animation(delta: float) -> void:
	if _visual_root == null:
		return
	var speed_ratio: float = clampf(get_speed() / run_speed, 0.0, 1.25)
	var gait: float = sin(stride_phase) * speed_ratio
	if _left_foot != null:
		_left_foot.rotation.x = gait * 0.52
	if _right_foot != null:
		_right_foot.rotation.x = -gait * 0.52
	var target_bob: float = absf(cos(stride_phase)) * speed_ratio * 0.045
	_visual_root.position.y = lerpf(_visual_root.position.y, target_bob, minf(1.0, delta * 12.0))
