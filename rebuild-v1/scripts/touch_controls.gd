extends Control
class_name TouchControlsV1

signal move_changed(value: Vector2)
signal action_pressed(action: String)
signal action_released(action: String)
signal sprint_changed(value: bool)

var move_vector: Vector2 = Vector2.ZERO
var sprint_held: bool = false
var _roles: Dictionary = {}
var _joystick_pointer: int = -1
var _joystick_value: Vector2 = Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(true)

func _process(_delta: float) -> void:
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			_begin_pointer(touch.index, touch.position)
		else:
			_end_pointer(touch.index)
		accept_event()
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if str(_roles.get(drag.index, "")) == "move":
			_update_joystick(drag.position)
			accept_event()

func _begin_pointer(pointer_id: int, position: Vector2) -> void:
	if _roles.has(pointer_id):
		return
	if position.x < size.x * 0.46 and position.y > size.y * 0.43 and _joystick_pointer == -1:
		_joystick_pointer = pointer_id
		_roles[pointer_id] = "move"
		_update_joystick(position)
		return
	var button_name: String = _button_at(position)
	if button_name.is_empty():
		return
	_roles[pointer_id] = button_name
	if button_name == "sprint":
		sprint_held = true
		sprint_changed.emit(true)
	else:
		action_pressed.emit(button_name)

func _end_pointer(pointer_id: int) -> void:
	if not _roles.has(pointer_id):
		return
	var role: String = str(_roles[pointer_id])
	_roles.erase(pointer_id)
	if role == "move":
		_joystick_pointer = -1
		_joystick_value = Vector2.ZERO
		move_vector = Vector2.ZERO
		move_changed.emit(move_vector)
	elif role == "sprint":
		sprint_held = false
		sprint_changed.emit(false)
	else:
		action_released.emit(role)

func _update_joystick(position: Vector2) -> void:
	var displacement: Vector2 = position - _joystick_center()
	var radius: float = _joystick_radius()
	if displacement.length() > radius:
		displacement = displacement.normalized() * radius
	_joystick_value = displacement / radius
	move_vector = GameplayMathV1.shape_stick(_joystick_value)
	move_changed.emit(move_vector)

func _button_at(position: Vector2) -> String:
	var positions: Dictionary = _get_button_layout()
	for action in positions:
		var data: Dictionary = positions[action]
		var center: Vector2 = data["center"]
		var radius: float = float(data["radius"])
		if position.distance_to(center) <= radius * 1.22:
			return str(action)
	return ""

func _get_button_layout() -> Dictionary:
	var scale_factor: float = clampf(size.y / 720.0, 0.52, 1.0)
	var bottom: float = size.y - 86.0 * scale_factor
	var right: float = size.x - 76.0 * scale_factor
	return {
		"shoot": {"center": Vector2(right, bottom), "radius": 43.0 * scale_factor},
		"pass": {"center": Vector2(right - 104.0 * scale_factor, bottom + 5.0 * scale_factor), "radius": 36.0 * scale_factor},
		"through": {"center": Vector2(right, bottom - 102.0 * scale_factor), "radius": 34.0 * scale_factor},
		"cross": {"center": Vector2(right - 103.0 * scale_factor, bottom - 98.0 * scale_factor), "radius": 33.0 * scale_factor},
		"tackle": {"center": Vector2(right - 212.0 * scale_factor, bottom + 5.0 * scale_factor), "radius": 30.0 * scale_factor},
		"switch": {"center": Vector2(right - 208.0 * scale_factor, bottom - 94.0 * scale_factor), "radius": 30.0 * scale_factor},
		"sprint": {"center": Vector2(right - 108.0 * scale_factor, bottom - 195.0 * scale_factor), "radius": 29.0 * scale_factor}
	}

func _joystick_center() -> Vector2:
	var scale_factor: float = clampf(size.y / 720.0, 0.52, 1.0)
	return Vector2(112.0 * scale_factor, size.y - 112.0 * scale_factor)

func _joystick_radius() -> float:
	return 72.0 * clampf(size.y / 720.0, 0.52, 1.0)

func _draw() -> void:
	var scale_factor: float = clampf(size.y / 720.0, 0.52, 1.0)
	var center: Vector2 = _joystick_center()
	var radius: float = _joystick_radius()
	draw_circle(center, radius, Color(0.04, 0.07, 0.09, 0.22))
	draw_arc(center, radius, 0.0, TAU, 64, Color(0.88, 0.94, 1.0, 0.45), 2.0 * scale_factor)
	draw_circle(center + _joystick_value * radius, 31.0 * scale_factor, Color(0.82, 0.90, 1.0, 0.42))
	var positions: Dictionary = _get_button_layout()
	for action in positions:
		var data: Dictionary = positions[action]
		var button_center: Vector2 = data["center"]
		var button_radius: float = float(data["radius"])
		var pressed: bool = _roles.values().has(action)
		var fill: Color = Color(0.07, 0.10, 0.14, 0.50) if not pressed else Color(0.13, 0.56, 0.92, 0.74)
		draw_circle(button_center, button_radius, fill)
		draw_arc(button_center, button_radius, 0.0, TAU, 48, Color(0.92, 0.96, 1.0, 0.72), 2.0 * scale_factor)
		var label: String = str(action).to_upper()
		draw_string(ThemeDB.fallback_font, button_center + Vector2(-button_radius * 0.66, 5.0 * scale_factor), label, HORIZONTAL_ALIGNMENT_CENTER, button_radius * 1.32, int(13.0 * scale_factor), Color.WHITE)
