extends RefCounted
class_name GameplayMathV1

const INPUT_DEADZONE: float = 0.12

static func shape_stick(raw: Vector2) -> Vector2:
	var strength: float = raw.length()
	if strength <= INPUT_DEADZONE:
		return Vector2.ZERO
	var capped: float = minf(strength, 1.0)
	var remapped: float = (capped - INPUT_DEADZONE) / (1.0 - INPUT_DEADZONE)
	return raw.normalized() * remapped

static func charge_power(held_seconds: float, minimum: float = 0.32, maximum: float = 1.0) -> float:
	var normalized_charge: float = clampf((held_seconds - 0.08) / 0.95, 0.0, 1.0)
	return lerpf(minimum, maximum, normalized_charge)

static func pass_candidate_score(
	aim_direction: Vector3,
	offset: Vector3,
	open_space: float,
	lane_risk: float,
	forward_progress: float,
	through_ball: bool
) -> float:
	var flat_offset := Vector3(offset.x, 0.0, offset.z)
	var distance: float = flat_offset.length()
	if distance < 2.5:
		return -1000.0
	var direction: Vector3 = flat_offset.normalized()
	var aim: Vector3 = Vector3(aim_direction.x, 0.0, aim_direction.z).normalized()
	if aim.length_squared() < 0.01:
		aim = Vector3.FORWARD
	var alignment: float = direction.dot(aim)
	var preferred_distance: float = 17.0 if through_ball else 10.0
	var max_distance: float = 34.0 if through_ball else 26.0
	if distance > max_distance:
		return -1000.0
	var distance_score: float = 1.0 - clampf(absf(distance - preferred_distance) / max_distance, 0.0, 1.0)
	var space_score: float = clampf(open_space / 8.0, 0.0, 1.0)
	var lane_penalty: float = clampf(lane_risk, 0.0, 1.0)
	var progress_score: float = clampf(forward_progress / (20.0 if through_ball else 14.0), -1.0, 1.0)
	var alignment_weight: float = 2.6 if through_ball else 2.2
	var progress_weight: float = 1.55 if through_ball else 0.7
	return alignment * alignment_weight + distance_score * 0.8 + space_score * 1.15 - lane_penalty * 2.0 + progress_score * progress_weight
