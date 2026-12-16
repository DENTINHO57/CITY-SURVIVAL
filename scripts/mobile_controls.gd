extends CanvasLayer
## Touch HUD: movement, camera, sprint, jump and survival status.

signal look_dragged(delta: Vector2)
signal jump_pressed
signal fire_pressed
signal weapon_toggle_pressed

var move_vector := Vector2.ZERO
var sprint_pressed := false
var _look_touch_index: int = -1
var _bars: Dictionary = {}

func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(root)

	var stick = Control.new()
	stick.set_script(load("res://scripts/virtual_joystick.gd"))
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

	var look_area := Control.new()
	look_area.name = "CameraTouchArea"
	look_area.anchor_left = 0.42
	look_area.anchor_top = 0.0
	look_area.anchor_right = 1.0
	look_area.anchor_bottom = 1.0
	look_area.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(look_area)
	look_area.gui_input.connect(_on_look_input)

	# Fixed center reticle for first-person aiming.
	var reticle := Label.new()
	reticle.name = "AimReticle"
	reticle.text = "+"
	reticle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reticle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	reticle.add_theme_font_size_override("font_size", 28)
	reticle.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.95))
	reticle.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.95))
	reticle.add_theme_constant_override("outline_size", 3)
	reticle.anchor_left = 0.5
	reticle.anchor_top = 0.5
	reticle.anchor_right = 0.5
	reticle.anchor_bottom = 0.5
	reticle.offset_left = -16.0
	reticle.offset_top = -16.0
	reticle.offset_right = 16.0
	reticle.offset_bottom = 16.0
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(reticle)

	var sprint := Button.new()
	sprint.text = "CORRER"
	sprint.add_theme_font_size_override("font_size", 16)
	sprint.modulate = Color(1.0, 1.0, 1.0, 0.88)
	sprint.anchor_left = 1.0
	sprint.anchor_top = 1.0
	sprint.anchor_right = 1.0
	sprint.anchor_bottom = 1.0
	sprint.offset_left = -142.0
	sprint.offset_top = -218.0
	sprint.offset_right = -24.0
	sprint.offset_bottom = -148.0
	root.add_child(sprint)
	sprint.button_down.connect(func(): sprint_pressed = true)
	sprint.button_up.connect(func(): sprint_pressed = false)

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

	var fire := Button.new()
	fire.text = "ATIRAR"
	fire.add_theme_font_size_override("font_size", 16)
	fire.modulate = Color(1.0, 0.72, 0.62, 0.94)
	fire.anchor_left = 1.0
	fire.anchor_top = 1.0
	fire.anchor_right = 1.0
	fire.anchor_bottom = 1.0
	fire.offset_left = -270.0
	fire.offset_top = -132.0
	fire.offset_right = -154.0
	fire.offset_bottom = -24.0
	root.add_child(fire)
	fire.pressed.connect(func(): fire_pressed.emit())

	var switch := Button.new()
	switch.text = "ARMA"
	switch.add_theme_font_size_override("font_size", 13)
	switch.anchor_left = 1.0
	switch.anchor_top = 1.0
	switch.anchor_right = 1.0
	switch.anchor_bottom = 1.0
	switch.offset_left = -270.0
	switch.offset_top = -218.0
	switch.offset_right = -154.0
	switch.offset_bottom = -148.0
	root.add_child(switch)
	switch.pressed.connect(func(): weapon_toggle_pressed.emit())

	var status := VBoxContainer.new()
	status.position = Vector2(24, 20)
	status.custom_minimum_size = Vector2(230, 116)
	root.add_child(status)
	_add_status_bar(status, "VIDA", "health", Color(0.82, 0.20, 0.18))
	_add_status_bar(status, "FOME", "hunger", Color(0.90, 0.62, 0.18))
	_add_status_bar(status, "SEDE", "thirst", Color(0.20, 0.58, 0.92))
	_add_status_bar(status, "FÔLEGO", "stamina", Color(0.22, 0.76, 0.38))

func _add_status_bar(parent: VBoxContainer, title: String, key: String, tint: Color) -> void:
	var line := HBoxContainer.new()
	parent.add_child(line)
	var label := Label.new()
	label.text = title
	label.custom_minimum_size.x = 64
	label.add_theme_font_size_override("font_size", 13)
	line.add_child(label)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(150, 17)
	bar.min_value = 0
	bar.max_value = 100
	bar.value = 100
	bar.show_percentage = false
	bar.modulate = tint
	line.add_child(bar)
	_bars[key] = bar

func update_status(health: float, hunger: float, thirst: float, stamina: float) -> void:
	if not is_node_ready():
		return
	_set_bar_value("health", health)
	_set_bar_value("hunger", hunger)
	_set_bar_value("thirst", thirst)
	_set_bar_value("stamina", stamina)

func _set_bar_value(key: String, amount: float) -> void:
	var bar: ProgressBar = _bars.get(key)
	if is_instance_valid(bar):
		bar.value = clampf(amount, 0.0, 100.0)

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
