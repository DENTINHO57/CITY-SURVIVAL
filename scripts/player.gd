extends CharacterBody3D

@export var move_speed: float = 5.5
@export var sprint_multiplier: float = 1.65
@export var stamina_drain_per_second: float = 24.0
@export var stamina_regen_per_second: float = 16.0
@export var acceleration: float = 18.0
@export var gravity: float = 20.0
@export var jump_velocity: float = 7.0
@export var mouse_sensitivity: float = 0.003
@export var touch_sensitivity: float = 0.004
@export var hunger_loss_per_second: float = 0.12
@export var thirst_loss_per_second: float = 0.20

@onready var visual: MeshInstance3D = $Visual
@onready var spring_arm: SpringArm3D = $SpringArm3D

var mobile_controls
var _jump_requested := false
var health := 100.0
var hunger := 100.0
var thirst := 100.0
var stamina := 100.0
var _survival_tick := 0.0
var _status_refresh_tick := 0.0

func _ready() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	$CollisionShape3D.shape = capsule
	visual.mesh = null
	_build_player_appearance()

	var controls_script = load("res://scripts/mobile_controls.gd")
	mobile_controls = controls_script.new()
	add_child(mobile_controls)
	mobile_controls.look_dragged.connect(_on_touch_look)
	mobile_controls.jump_pressed.connect(_on_jump_pressed)
	mobile_controls.update_status(health, hunger, thirst, stamina)
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		spring_arm.rotate_x(-event.relative.y * mouse_sensitivity)
		spring_arm.rotation.x = clampf(spring_arm.rotation.x, -0.85, 0.35)
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_touch_look(delta: Vector2) -> void:
	rotate_y(-delta.x * touch_sensitivity)
	spring_arm.rotate_x(-delta.y * touch_sensitivity)
	spring_arm.rotation.x = clampf(spring_arm.rotation.x, -0.85, 0.35)

func _on_jump_pressed() -> void:
	_jump_requested = true

func take_damage(amount: float) -> void:
	health = maxf(0.0, health - amount)
	_update_status()

func collect_supply(kind: String, amount: float) -> void:
	if kind == "food":
		hunger = minf(100.0, hunger + amount)
	elif kind == "water":
		thirst = minf(100.0, thirst + amount)
	_update_status()

func _update_status() -> void:
	if is_instance_valid(mobile_controls):
		mobile_controls.update_status(health, hunger, thirst, stamina)

func _physics_process(delta: float) -> void:
	_survival_tick += delta
	if _survival_tick >= 1.0:
		hunger = maxf(0.0, hunger - hunger_loss_per_second * _survival_tick)
		thirst = maxf(0.0, thirst - thirst_loss_per_second * _survival_tick)
		if hunger <= 0.0:
			health = maxf(0.0, health - 1.0 * _survival_tick)
		if thirst <= 0.0:
			health = maxf(0.0, health - 2.0 * _survival_tick)
		_survival_tick = 0.0

	var input_2d := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if mobile_controls:
		var touch_input: Vector2 = mobile_controls.move_vector
		if touch_input.length() > 0.05:
			input_2d = touch_input

	var wants_sprint := Input.is_key_pressed(KEY_SHIFT)
	if mobile_controls:
		wants_sprint = wants_sprint or mobile_controls.sprint_pressed
	var is_sprinting := wants_sprint and input_2d.length() > 0.1 and stamina > 0.0
	if is_sprinting:
		stamina = maxf(0.0, stamina - stamina_drain_per_second * delta)
	else:
		stamina = minf(100.0, stamina + stamina_regen_per_second * delta)

	var current_speed := move_speed * sprint_multiplier if is_sprinting else move_speed
	var direction := (transform.basis * Vector3(input_2d.x, 0.0, -input_2d.y)).normalized()
	if direction.length() > 0.01:
		velocity.x = move_toward(velocity.x, direction.x * current_speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, direction.z * current_speed, acceleration * delta)
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(direction.x, direction.z), delta * 10.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)

	if not is_on_floor():
		velocity.y -= gravity * delta
	elif _jump_requested or Input.is_action_just_pressed("ui_accept"):
		velocity.y = jump_velocity
	_jump_requested = false
	move_and_slide()

	_status_refresh_tick += delta
	if _status_refresh_tick >= 0.2:
		_status_refresh_tick = 0.0
		_update_status()

func _build_player_appearance() -> void:
	var skin := _player_material(Color(0.66, 0.48, 0.36))
	var shirt := _player_material(Color(0.12, 0.22, 0.30))
	var pants := _player_material(Color(0.12, 0.14, 0.16))
	var boots := _player_material(Color(0.055, 0.06, 0.065))
	var vest := _player_material(Color(0.22, 0.25, 0.19))
	_add_player_capsule("Pelvis", Vector3(0, -0.02, 0), Vector3(0.38, 0.28, 0.34), pants)
	_add_player_capsule("Torso", Vector3(0, 0.38, 0), Vector3(0.48, 0.52, 0.30), shirt)
	_add_player_sphere("Shoulders", Vector3(0, 0.67, 0), Vector3(0.55, 0.20, 0.31), shirt)
	_add_player_capsule("Neck", Vector3(0, 0.82, 0), Vector3(0.14, 0.16, 0.14), skin)
	_add_player_sphere("Head", Vector3(0, 1.08, -0.015), Vector3(0.235, 0.29, 0.23), skin)
	_add_player_sphere("Hair", Vector3(0, 1.28, 0.025), Vector3(0.24, 0.12, 0.24), boots)
	_add_player_limb("LeftArm", Vector3(-0.48, 0.65, 0), Vector3(-0.53, 0.12, -0.02), 0.13, shirt)
	_add_player_limb("RightArm", Vector3(0.48, 0.65, 0), Vector3(0.53, 0.12, -0.02), 0.13, shirt)
	_add_player_sphere("LeftHand", Vector3(-0.53, 0.08, -0.02), Vector3(0.12, 0.13, 0.12), skin)
	_add_player_sphere("RightHand", Vector3(0.53, 0.08, -0.02), Vector3(0.12, 0.13, 0.12), skin)
	_add_player_limb("LeftLeg", Vector3(-0.20, -0.08, 0), Vector3(-0.21, -0.72, 0), 0.15, pants)
	_add_player_limb("RightLeg", Vector3(0.20, -0.08, 0), Vector3(0.21, -0.72, 0), 0.15, pants)
	_add_player_box("ChestVest", Vector3(0, 0.43, -0.255), Vector3(0.42, 0.48, 0.07), vest)
	_add_player_box("Belt", Vector3(0, 0.12, -0.205), Vector3(0.43, 0.10, 0.08), boots)
	_add_player_box("VestStrapLeft", Vector3(-0.16, 0.45, -0.30), Vector3(0.055, 0.52, 0.035), boots)
	_add_player_box("VestStrapRight", Vector3(0.16, 0.45, -0.30), Vector3(0.055, 0.52, 0.035), boots)
	_add_player_box("ChestPocketLeft", Vector3(-0.12, 0.42, -0.302), Vector3(0.12, 0.13, 0.035), vest)
	_add_player_box("ChestPocketRight", Vector3(0.12, 0.42, -0.302), Vector3(0.12, 0.13, 0.035), vest)
	_add_player_box("Backpack", Vector3(0, 0.48, 0.22), Vector3(0.38, 0.52, 0.20), boots)
	_add_player_box("LeftKneePad", Vector3(-0.21, -0.48, -0.12), Vector3(0.22, 0.20, 0.08), vest)
	_add_player_box("RightKneePad", Vector3(0.21, -0.48, -0.12), Vector3(0.22, 0.20, 0.08), vest)
	_add_player_box("LeftGlove", Vector3(-0.53, 0.08, -0.02), Vector3(0.13, 0.10, 0.13), boots)
	_add_player_box("RightGlove", Vector3(0.53, 0.08, -0.02), Vector3(0.13, 0.10, 0.13), boots)
	_add_player_box("LeftBoot", Vector3(-0.21, -0.79, -0.07), Vector3(0.22, 0.14, 0.34), boots)
	_add_player_box("RightBoot", Vector3(0.21, -0.79, -0.07), Vector3(0.22, 0.14, 0.34), boots)

func _player_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	return mat

func _add_player_capsule(part_name: String, pos: Vector3, part_scale: Vector3, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.name = part_name
	node.mesh = CapsuleMesh.new()
	node.position = pos
	node.scale = part_scale
	node.material_override = material
	visual.add_child(node)

func _add_player_sphere(part_name: String, pos: Vector3, part_scale: Vector3, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.name = part_name
	node.mesh = SphereMesh.new()
	node.position = pos
	node.scale = part_scale
	node.material_override = material
	visual.add_child(node)

func _add_player_box(part_name: String, pos: Vector3, dimensions: Vector3, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.name = part_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	node.mesh = mesh
	node.position = pos
	node.material_override = material
	visual.add_child(node)

func _add_player_limb(part_name: String, start: Vector3, finish: Vector3, radius: float, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.name = part_name
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = start.distance_to(finish) + radius * 2.0
	node.mesh = mesh
	node.position = (start + finish) * 0.5
	node.quaternion = Quaternion(Vector3.UP, (finish - start).normalized())
	node.material_override = material
	visual.add_child(node)
