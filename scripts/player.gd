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
var _anim_time := 0.0
var _left_leg: Node3D
var _right_leg: Node3D
var _left_arm: Node3D
var _right_arm: Node3D

func _ready() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.8
	$CollisionShape3D.shape = capsule
	_build_survivor_model()
	# First-person camera: place the view at eye level and hide the third-person body.
	spring_arm.spring_length = 0.0
	visual.visible = false
	var first_person_camera := spring_arm.get_node_or_null("Camera3D") as Camera3D
	if is_instance_valid(first_person_camera):
		first_person_camera.near = 0.05

	var controls_script = load("res://scripts/mobile_controls.gd")
	mobile_controls = controls_script.new()
	add_child(mobile_controls)
	mobile_controls.look_dragged.connect(_on_touch_look)
	mobile_controls.jump_pressed.connect(_on_jump_pressed)
	mobile_controls.update_status(health, hunger, thirst, stamina)
	var weapon_script = load("res://scripts/weapon_system.gd")
	if weapon_script:
		var weapons = weapon_script.new()
		add_child(weapons)
		weapons.setup(self, mobile_controls)
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_survivor_model() -> void:
	visual.mesh = null
	visual.position.y = 0.0
	var skin := _material(Color(0.64, 0.48, 0.37))
	var shirt := _material(Color(0.16, 0.22, 0.24))
	var pants := _material(Color(0.12, 0.16, 0.18))
	var gear := _material(Color(0.10, 0.13, 0.12))
	var boots := _material(Color(0.055, 0.06, 0.055))
	_add_capsule_part(visual, "Torso", Vector3(0, 1.12, 0), Vector3(0.38, 0.48, 0.23), shirt)
	_add_box_part(visual, "Vest", Vector3(0, 1.15, -0.205), Vector3(0.43, 0.48, 0.09), gear)
	_add_capsule_part(visual, "Neck", Vector3(0, 1.53, 0), Vector3(0.12, 0.13, 0.12), skin)
	_add_sphere_part(visual, "Head", Vector3(0, 1.79, 0), Vector3(0.23, 0.27, 0.22), skin)
	_add_sphere_part(visual, "Hair", Vector3(0, 1.98, 0.015), Vector3(0.23, 0.10, 0.22), gear)
	_add_sphere_part(visual, "EarLeft", Vector3(-0.225, 1.79, 0), Vector3(0.045, 0.07, 0.055), skin)
	_add_sphere_part(visual, "EarRight", Vector3(0.225, 1.79, 0), Vector3(0.045, 0.07, 0.055), skin)
	var face_detail := _material(Color(0.075, 0.065, 0.055))
	_add_sphere_part(visual, "EyeLeft", Vector3(-0.085, 1.82, -0.195), Vector3(0.025, 0.028, 0.018), face_detail)
	_add_sphere_part(visual, "EyeRight", Vector3(0.085, 1.82, -0.195), Vector3(0.025, 0.028, 0.018), face_detail)
	_add_box_part(visual, "Backpack", Vector3(0, 1.18, 0.25), Vector3(0.34, 0.48, 0.19), gear)
	# Tactical vest pouches, shoulder pads and waist belt add readable silhouette detail.
	_add_box_part(visual, "VestPouchLeft", Vector3(-0.13, 1.12, -0.265), Vector3(0.12, 0.17, 0.07), gear)
	_add_box_part(visual, "VestPouchRight", Vector3(0.13, 1.12, -0.265), Vector3(0.12, 0.17, 0.07), gear)
	_add_box_part(visual, "ShoulderPadLeft", Vector3(-0.30, 1.48, 0), Vector3(0.20, 0.16, 0.22), gear)
	_add_box_part(visual, "ShoulderPadRight", Vector3(0.30, 1.48, 0), Vector3(0.20, 0.16, 0.22), gear)
	_add_box_part(visual, "UtilityBelt", Vector3(0, 0.87, -0.015), Vector3(0.40, 0.09, 0.27), gear)
	_left_arm = _make_limb("LeftArm", Vector3(-0.28, 1.38, 0), Vector3(0.14, 0.42, 0.15), shirt)
	_right_arm = _make_limb("RightArm", Vector3(0.28, 1.38, 0), Vector3(0.14, 0.42, 0.15), shirt)
	_left_leg = _make_limb("LeftLeg", Vector3(-0.13, 0.58, 0), Vector3(0.17, 0.48, 0.18), pants)
	_right_leg = _make_limb("RightLeg", Vector3(0.13, 0.58, 0), Vector3(0.17, 0.48, 0.18), pants)
	_add_box_part(_left_leg, "Boot", Vector3(0, -0.43, -0.06), Vector3(0.18, 0.13, 0.29), boots)
	_add_box_part(_right_leg, "Boot", Vector3(0, -0.43, -0.06), Vector3(0.18, 0.13, 0.29), boots)
	_add_box_part(_left_leg, "KneePad", Vector3(0, -0.18, -0.105), Vector3(0.19, 0.16, 0.07), gear)
	_add_box_part(_right_leg, "KneePad", Vector3(0, -0.18, -0.105), Vector3(0.19, 0.16, 0.07), gear)
	_add_sphere_part(_left_arm, "Glove", Vector3(0, -0.43, 0), Vector3(0.14, 0.12, 0.14), boots)
	_add_sphere_part(_right_arm, "Glove", Vector3(0, -0.43, 0), Vector3(0.14, 0.12, 0.14), boots)

func _make_limb(part_name: String, pos: Vector3, dimensions: Vector3, mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = part_name
	pivot.position = pos
	visual.add_child(pivot)
	_add_capsule_part(pivot, "Mesh", Vector3(0, -0.22, 0), dimensions, mat)
	return pivot

func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.88
	return mat

func _add_capsule_part(parent: Node3D, part_name: String, pos: Vector3, part_scale: Vector3, mat: Material) -> void:
	var node := MeshInstance3D.new()
	node.name = part_name
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.8
	node.mesh = mesh
	node.position = pos
	node.scale = part_scale
	node.material_override = mat
	parent.add_child(node)

func _add_sphere_part(parent: Node3D, part_name: String, pos: Vector3, part_scale: Vector3, mat: Material) -> void:
	var node := MeshInstance3D.new()
	node.name = part_name
	node.mesh = SphereMesh.new()
	node.position = pos
	node.scale = part_scale
	node.material_override = mat
	parent.add_child(node)

func _add_box_part(parent: Node3D, part_name: String, pos: Vector3, dimensions: Vector3, mat: Material) -> void:
	var node := MeshInstance3D.new()
	node.name = part_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	node.mesh = mesh
	node.position = pos
	node.material_override = mat
	parent.add_child(node)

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
	# Input.get_vector and the touch stick both use negative Y for UP.
	# Godot's 3D forward is -Z, so preserve Y when mapping into Vector3.
	var direction := (transform.basis * Vector3(input_2d.x, 0.0, input_2d.y)).normalized()
	if direction.length() > 0.01:
		velocity.x = move_toward(velocity.x, direction.x * current_speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, direction.z * current_speed, acceleration * delta)
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(direction.x, -direction.z), delta * 10.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)

	_anim_time += delta * (1.7 if is_sprinting else 1.0)
	var stride := sin(_anim_time * 7.0) * (0.65 if input_2d.length() > 0.1 else 0.0)
	if is_instance_valid(_left_leg):
		_left_leg.rotation.x = stride
		_right_leg.rotation.x = -stride
		_left_arm.rotation.x = -stride * 0.65
		_right_arm.rotation.x = stride * 0.65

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
