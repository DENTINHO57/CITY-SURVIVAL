extends Control
## Virtual joystick. Screen-touch positions are viewport-relative; mouse GUI positions are local.

signal vector_changed(value: Vector2)

@export var deadzone: float = 0.12
@export var knob_limit: float = 58.0

var _touch_index: int = -1
var _mouse_active := false
var _vector := Vector2.ZERO

func _ready() -> void:
	custom_minimum_size = Vector2(180, 180)
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	# Touch positions are viewport-relative; mouse GUI positions are local to this Control.
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
			_update_stick(_screen_to_local(event.position))
			accept_event()
		elif not event.pressed and event.index == _touch_index:
			_touch_index = -1
			_set_vector(Vector2.ZERO)
			accept_event()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_update_stick(_screen_to_local(event.position))
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_mouse_active = true
			_update_stick(event.position)
		else:
			_mouse_active = false
			_set_vector(Vector2.ZERO)
		accept_event()
	elif event is InputEventMouseMotion and _mouse_active:
		_update_stick(event.position)
		accept_event()

func _screen_to_local(viewport_position: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * viewport_position

func _update_stick(local_position: Vector2) -> void:
	var offset := local_position - size * 0.5
	var limited := offset.limit_length(knob_limit)
	var value := Vector2(limited.x / knob_limit, limited.y / knob_limit)
	if value.length() < deadzone:
		value = Vector2.ZERO
	_set_vector(value)
	queue_redraw()

func _set_vector(value: Vector2) -> void:
	_vector = value
	vector_changed.emit(_vector)
	queue_redraw()

func get_value() -> Vector2:
	return _vector

func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, 78.0, Color(0.04, 0.07, 0.08, 0.48))
	draw_arc(center, 78.0, 0.0, TAU, 64, Color(0.75, 0.85, 0.86, 0.45), 3.0)
	var knob_center := center + _vector * knob_limit
	draw_circle(knob_center, 34.0, Color(0.72, 0.82, 0.83, 0.78))
	draw_arc(knob_center, 34.0, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.8), 2.0)
