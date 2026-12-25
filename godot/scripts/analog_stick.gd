extends Control

var finger_id := -1
var stick := Vector2.ZERO
var knob_radius := 25.0
var base_radius := 66.0

func _ready() -> void:
	custom_minimum_size = Vector2(150, 150)
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, base_radius, Color(0.02, 0.06, 0.09, 0.48))
	draw_arc(center, base_radius, 0.0, TAU, 64, Color(0.85, 0.92, 0.9, 0.75), 3.0)
	draw_circle(center + stick * 48.0, knob_radius, Color(0.18, 0.72, 0.38, 0.95))
	draw_arc(center + stick * 48.0, knob_radius, 0.0, TAU, 32, Color.WHITE, 2.0)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and finger_id == -1:
			finger_id = event.index
			_update_stick(event.position)
		elif not event.pressed and event.index == finger_id:
			finger_id = -1
			_set_stick(Vector2.ZERO)
	elif event is InputEventScreenDrag and event.index == finger_id:
		_update_stick(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			finger_id = 0
			_update_stick(event.position)
		else:
			finger_id = -1
			_set_stick(Vector2.ZERO)
	elif event is InputEventMouseMotion and finger_id == 0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_update_stick(event.position)

func _update_stick(point: Vector2) -> void:
	var delta := point - size * 0.5
	_set_stick(delta.limit_length(base_radius) / base_radius)

func _set_stick(value: Vector2) -> void:
	stick = value
	Input.action_press("move_left", maxf(0.0, -stick.x))
	Input.action_press("move_right", maxf(0.0, stick.x))
	Input.action_press("move_forward", maxf(0.0, -stick.y))
	Input.action_press("move_back", maxf(0.0, stick.y))
	queue_redraw()

func _exit_tree() -> void:
	for action in ["move_left", "move_right", "move_forward", "move_back"]:
		Input.action_release(action)
