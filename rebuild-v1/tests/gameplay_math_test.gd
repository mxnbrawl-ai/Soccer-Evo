extends SceneTree

const MathV1 = preload("res://scripts/gameplay_math.gd")
const BallScript = preload("res://scripts/ball_controller.gd")
const PlayerScript = preload("res://scripts/player_motor.gd")

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	_check(MathV1.shape_stick(Vector2(0.04, 0.0)) == Vector2.ZERO, "deadzone removes stick drift")
	var diagonal: Vector2 = MathV1.shape_stick(Vector2.ONE)
	_check(is_equal_approx(diagonal.length(), 1.0), "diagonal input is normalized")
	var tap_power: float = MathV1.charge_power(0.10)
	var held_power: float = MathV1.charge_power(0.80)
	_check(tap_power >= 0.32 and tap_power < held_power, "hold charging is monotonic")
	_check(is_equal_approx(MathV1.charge_power(4.0), 1.0), "charge is capped")
	var forward_score: float = MathV1.pass_candidate_score(Vector3.RIGHT, Vector3(12, 0, 0), 8.0, 0.0, 12.0, false)
	var backward_score: float = MathV1.pass_candidate_score(Vector3.RIGHT, Vector3(-12, 0, 0), 8.0, 0.0, -12.0, false)
	var blocked_score: float = MathV1.pass_candidate_score(Vector3.RIGHT, Vector3(12, 0, 0), 8.0, 1.0, 12.0, false)
	_check(forward_score > backward_score, "pass selection rewards the requested direction")
	_check(forward_score > blocked_score, "pass selection penalizes an obstructed lane")

	var player: FootballerV1 = PlayerScript.new()
	player.configure(null, 0, "CM", Vector3(0.3, 0.0, 0.0), true)
	root.add_child(player)
	var test_ball: MatchBallV1 = BallScript.new()
	root.add_child(test_ball)
	await physics_frame
	test_ball.global_position = Vector3.ZERO
	test_ball.linear_velocity = Vector3.ZERO
	player.global_position = Vector3(0.3, 0.0, 0.0)
	_check(test_ball.can_be_claimed_by(player), "close grounded ball can be claimed")
	player.global_position = Vector3(3.0, 0.0, 0.0)
	_check(not test_ball.can_be_claimed_by(player), "distant ball cannot be claimed")
	player.global_position = Vector3(0.3, 0.0, 0.0)
	test_ball.global_position = Vector3(0.0, 1.0, 0.0)
	_check(not test_ball.can_be_claimed_by(player), "high ball cannot be magnetically claimed")
	test_ball.global_position = Vector3.ZERO
	test_ball.linear_velocity = Vector3(13.0, 0.0, 0.0)
	_check(not test_ball.can_be_claimed_by(player), "fast ball cannot be magnetically claimed")
	test_ball.linear_velocity = Vector3.ZERO
	_check(test_ball.try_claim(player), "nearby player can gain controlled possession")
	_check(test_ball.carrier == player, "ball records the carrier")
	test_ball.kick(Vector3.RIGHT, 12.0, 0.02, player)
	await physics_frame
	_check(test_ball.carrier == null, "kick returns ball to free physics")
	_check(test_ball.linear_velocity.x > 0.1, "kick transfers momentum to the ball")
	_check(not test_ball.freeze, "ball remains a live rigid body")

	if failures == 0:
		print("REBUILD V1 gameplay tests passed.")
		quit(0)
	else:
		push_error("REBUILD V1 gameplay tests failed: %d" % failures)
		quit(1)

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: " + label)
	else:
		failures += 1
		push_error("FAIL: " + label)
