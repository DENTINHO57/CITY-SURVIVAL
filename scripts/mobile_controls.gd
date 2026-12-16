extends CanvasLayer
## On-screen movement stick, camera swipe area and jump button.

signal look_dragged(delta: Vector2)
signal jump_pressed

var move_vector := Vector2.ZERO
var _look_touch_index: int = -1
var _look_area: Control

func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(root)

	var stick_script = load("res://scripts/virtual_joystick.gd")
	var stick := Control.new()
	stick.set_script(stick_script)
	stick.name = "VirtualJoystick"
	stick.anchor_left = 0.0
	stick.anchor_top = 1.0
	stick.anchor_right = 0.0
	stick.anchor_bottom = 1.0
	stick.offset_left = 28.0
	stick.offset_top = -205.0
	stick.offset_right = 208.0
	stick.offset_bottom = -25.0
	root.add_child(stick)
	stick.vector_changed.connect(_on_move_changed)

	_look_area = Control.new()
	_look_area.name = "CameraTouchArea"
	_look_area.anchor_left = 0.42
	_look_area.anchor_top = 0.0
	_look_area.anchor_right = 1.0
	_look_area.anchor_bottom = 1.0
	_look_area.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_look_area)
	_look_area.gui_input.connect(_on_look_input)

	var jump := Button.new()
	jump.text = "PULAR"
	jump.add_theme_font_size_override("font_size", 20)
	jump.modulate = Color(1.0, 1.0, 1.0, 0.88)
	jump.anchor_left = 1.0
	jump.anchor_top = 1.0
	jump.anchor_right = 1.0
	jump.anchor_bottom = 1.0
	jump.offset_left = -142.0
	jump.offset_top = -132.0
	jump.offset_right = -24.0
	jump.offset_bottom = -24.0
	root.add_child(jump)
	jump.pressed.connect(func(): jump_pressed.emit())

func _on_move_changed(value: Vector2) -> void:
	move_vector = value

func _on_look_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _look_touch_index == -1:
			_look_touch_index = event.index
		elif not event.pressed and event.index == _look_touch_index:
			_look_touch_index = -1
	elif event is InputEventScreenDrag and event.index == _look_touch_index:
		look_dragged.emit(event.relative)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		look_dragged.emit(event.relative)
