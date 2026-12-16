extends RigidBody3D
class_name MatchBallV1

const BALL_RADIUS: float = 0.115
const CLAIM_RADIUS: float = 0.64

var carrier: FootballerV1
var last_touch_team: int = -1
var last_touch_player: FootballerV1
var possession_lock: float = 0.0
var _foot_touch_timer: float = 0.0
var _touch_side: float = 1.0

func _ready() -> void:
	mass = 0.43
	linear_damp = 0.045
	angular_damp = 0.20
	continuous_cd = true
	can_sleep = false
	collision_layer = 2
	collision_mask = 1
	var turf_material := PhysicsMaterial.new()
	turf_material.friction = 0.92
	turf_material.bounce = 0.13
	physics_material_override = turf_material
	var collider := CollisionShape3D.new()
	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = BALL_RADIUS
	collider.shape = sphere_shape
	add_child(collider)
	var visual := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = BALL_RADIUS
	sphere.height = BALL_RADIUS * 2.0
	visual.mesh = sphere
	var surface := StandardMaterial3D.new()
	surface.albedo_color = Color(0.94, 0.94, 0.90)
	surface.roughness = 0.38
	visual.material_override = surface
	add_child(visual)

func _physics_process(delta: float) -> void:
	possession_lock = maxf(0.0, possession_lock - delta)
	if not is_instance_valid(carrier):
		carrier = null
		return
	_foot_touch_timer -= delta
	_apply_soft_carry_control()

func can_be_claimed_by(player: Node3D) -> bool:
	if not is_instance_valid(player) or carrier != null:
		return false
	if possession_lock > 0.0 and player is FootballerV1 and player.team_id == last_touch_team:
		return false
	var offset: Vector3 = player.global_position - global_position
	var planar_distance: float = Vector2(offset.x, offset.z).length()
	if planar_distance > CLAIM_RADIUS or global_position.y > 0.62:
		return false
	if linear_velocity.length() > 11.5:
		return false
	return true

func try_claim(player: FootballerV1) -> bool:
	if not can_be_claimed_by(player):
		return false
	carrier = player
	last_touch_player = player
	last_touch_team = player.team_id
	possession_lock = 0.10
	_foot_touch_timer = 0.18
	linear_velocity *= 0.35
	angular_velocity *= 0.55
	return true

func force_claim_at_restart(player: FootballerV1) -> void:
	carrier = player
	last_touch_player = player
	last_touch_team = player.team_id
	possession_lock = 0.0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_foot_touch_timer = 0.18

func kick(direction: Vector3, launch_speed: float, loft: float, kicker: FootballerV1) -> void:
	if kicker == null or carrier != kicker:
		return
	last_touch_player = kicker
	last_touch_team = kicker.team_id
	carrier = null
	possession_lock = 0.18
	sleeping = false
	var shot_direction := direction.normalized()
	shot_direction.y = maxf(shot_direction.y, loft)
	shot_direction = shot_direction.normalized()
	var impulse: Vector3 = shot_direction * launch_speed * mass
	var inherited: Vector3 = kicker.get_horizontal_velocity() * mass * 0.22
	apply_central_impulse(impulse + inherited)
	var flat := Vector3(shot_direction.x, 0.0, shot_direction.z)
	if flat.length_squared() > 0.001:
		apply_torque_impulse(Vector3.UP.cross(flat.normalized()) * launch_speed * mass * 0.035)

func jar_loose(direction: Vector3, speed: float, tackler: FootballerV1) -> void:
	if carrier == null:
		return
	last_touch_player = tackler
	last_touch_team = tackler.team_id
	carrier = null
	possession_lock = 0.14
	sleeping = false
	apply_central_impulse(direction.normalized() * speed * mass)

func _apply_soft_carry_control() -> void:
	if not is_instance_valid(carrier):
		carrier = null
		return
	if global_position.y > 0.95:
		carrier = null
		possession_lock = 0.16
		return
	var forward: Vector3 = carrier.get_forward_direction()
	var lateral: Vector3 = carrier.get_right_direction()
	var speed: float = carrier.get_speed()
	var touch_distance: float = lerpf(0.46, 0.92, clampf(speed / carrier.run_speed, 0.0, 1.0))
	var side_offset: float = 0.16 * _touch_side
	var target: Vector3 = carrier.global_position + forward * touch_distance + lateral * side_offset
	target.y = BALL_RADIUS + 0.015
	var error: Vector3 = target - global_position
	var planar_error := Vector3(error.x, 0.0, error.z)
	if planar_error.length() > 1.55:
		carrier = null
		possession_lock = 0.16
		return
	var planar_velocity := Vector3(linear_velocity.x, 0.0, linear_velocity.z)
	var correction: Vector3 = planar_error * 38.0 - planar_velocity * 8.5
	apply_central_force(correction.limit_length(26.0))
	if _foot_touch_timer <= 0.0 and speed > 0.65:
		_touch_side *= -1.0
		_foot_touch_timer = clampf(0.58 - speed * 0.025, 0.32, 0.55)
		var nudge: Vector3 = forward * 0.55 + lateral * _touch_side * 0.12 + carrier.get_horizontal_velocity() * 0.10
		apply_central_impulse(nudge.normalized() * mass * clampf(speed * 0.42, 1.0, 3.8))
