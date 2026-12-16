extends CanvasLayer
## Touch HUD: movement, camera, sprint, jump, shooting, reload and weapon switching.

signal look_dragged(delta: Vector2)
signal jump_pressed
signal fire_pressed
signal fire_released
signal reload_pressed
signal weapon_switch_pressed

var move_vector := Vector2.ZERO
var sprint_pressed := false
var _look_touch_index: int = -1
var _bars: Dictionary = {}
var _ammo_label: Label
var _look_area: Control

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
	_look_area = look_area
	look_area.anchor_left = 0.42
	look_area.anchor_top = 0.0
	look_area.anchor_right = 1.0
	look_area.anchor_bottom = 1.0
	look_area.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(look_area)
	look_area.gui_input.connect(_on_look_input)

	var sprint := _make_button(root, "CORRER", Vector2(-142, -218), Vector2(-24, -148), 16)
	sprint.button_down.connect(func(): sprint_pressed = true)
	sprint.button_up.connect(func(): sprint_pressed = false)
	var jump := _make_button(root, "PULAR", Vector2(-142, -132), Vector2(-24, -24), 19)
	jump.pressed.connect(func(): jump_pressed.emit())

	var fire := _make_button(root, "ATIRAR", Vector2(-270, -142), Vector2(-154, -24), 18)
	fire.button_down.connect(func(): fire_pressed.emit())
	fire.button_up.connect(func(): fire_released.emit())
	var reload := _make_button(root, "RECARREGAR", Vector2(-270, -218), Vector2(-154, -154), 12)
	reload.pressed.connect(func(): reload_pressed.emit())
	var switch := _make_button(root, "TROCAR ARMA", Vector2(-270, -292), Vector2(-154, -228), 12)
	switch.pressed.connect(func(): weapon_switch_pressed.emit())

	_ammo_label = Label.new()
	_ammo_label.text = "PISTOLA  12 / 36"
	_ammo_label.add_theme_font_size_override("font_size", 19)
	_ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ammo_label.anchor_left = 1.0
	_ammo_label.anchor_right = 1.0
	_ammo_label.anchor_top = 0.0
	_ammo_label.anchor_bottom = 0.0
	_ammo_label.offset_left = -280
	_ammo_label.offset_right = -22
	_ammo_label.offset_top = 26
	_ammo_label.offset_bottom = 56
	root.add_child(_ammo_label)

	# Small center reticle makes the firing direction clear.
	var reticle := Label.new()
	reticle.text = "+"
	reticle.add_theme_font_size_override("font_size", 25)
	reticle.add_theme_color_override("font_color", Color(1.0, 0.92, 0.78, 0.9))
	reticle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reticle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	reticle.anchor_left = 0.5
	reticle.anchor_right = 0.5
	reticle.anchor_top = 0.5
	reticle.anchor_bottom = 0.5
	reticle.offset_left = -12
	reticle.offset_right = 12
	reticle.offset_top = -16
	reticle.offset_bottom = 16
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(reticle)

	var status := VBoxContainer.new()
	status.position = Vector2(24, 20)
	status.custom_minimum_size = Vector2(230, 116)
	root.add_child(status)
	_add_status_bar(status, "VIDA", "health", Color(0.82, 0.20, 0.18))
	_add_status_bar(status, "FOME", "hunger", Color(0.90, 0.62, 0.18))
	_add_status_bar(status, "SEDE", "thirst", Color(0.20, 0.58, 0.92))
	_add_status_bar(status, "FÔLEGO", "stamina", Color(0.22, 0.76, 0.38))

func _make_button(parent: Control, caption: String, top_left: Vector2, bottom_right: Vector2, font_size: int) -> Button:
	var b := Button.new()
	b.text = caption
	b.add_theme_font_size_override("font_size", font_size)
	b.modulate = Color(1, 1, 1, 0.90)
	b.focus_mode = Control.FOCUS_NONE
	b.anchor_left = 1.0
	b.anchor_top = 1.0
	b.anchor_right = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = top_left.x
	b.offset_top = top_left.y
	b.offset_right = bottom_right.x
	b.offset_bottom = bottom_right.y
	parent.add_child(b)
	return b

func set_ammo_text(value: String) -> void:
	if is_instance_valid(_ammo_label):
		_ammo_label.text = value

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
		var local_delta := _look_area.get_global_transform_with_canvas().affine_inverse().basis_xform(event.relative)
		look_dragged.emit(local_delta)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		look_dragged.emit(event.relative)
