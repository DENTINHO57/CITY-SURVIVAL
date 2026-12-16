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
var _fire_cooldown := 0.0
var _torch_mode := false
var _weapon_root: Node3D
var _torch_light: OmniLight3D

func _ready() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	$CollisionShape3D.shape = capsule
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.42
	body_mesh.height = 1.8
	visual.mesh = body_mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.16, 0.28, 0.38)
	visual.material_override = material
	visual.mesh = null
	visual.visible = false # First-person view: hide the full body to prevent camera clipping.
	_build_human_visual()
	_build_weapon_visual()

	var controls_script = load("res://scripts/mobile_controls.gd")
	mobile_controls = controls_script.new()
	add_child(mobile_controls)
	mobile_controls.look_dragged.connect(_on_touch_look)
	mobile_controls.jump_pressed.connect(_on_jump_pressed)
	mobile_controls.fire_pressed.connect(_fire_weapon)
	mobile_controls.weapon_toggle_pressed.connect(_toggle_weapon)
	mobile_controls.update_status(health, hunger, thirst, stamina)
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_fire_weapon()
	if event is InputEventKey and event.pressed and event.keycode == KEY_Q:
		_toggle_weapon()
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

func _make_part(parent: Node3D, part_name: String, mesh: PrimitiveMesh, pos: Vector3, scale_value: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	part.position = pos
	part.scale = scale_value
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.82
	part.material_override = mat
	parent.add_child(part)
	return part

func _build_human_visual() -> void:
	var clothes := Color(0.10, 0.16, 0.20)
	var pants := Color(0.12, 0.14, 0.15)
	var skin := Color(0.56, 0.39, 0.29)
	_make_part(visual, "Jacket", CapsuleMesh.new(), Vector3(0, 0.05, 0), Vector3(0.72, 0.62, 0.42), clothes)
	_make_part(visual, "ChestVest", BoxMesh.new(), Vector3(0, 0.12, -0.20), Vector3(0.48, 0.46, 0.12), Color(0.20, 0.23, 0.20))
	_make_part(visual, "Head", SphereMesh.new(), Vector3(0, 0.65, 0), Vector3(0.25, 0.30, 0.25), skin)
	_make_part(visual, "Hair", SphereMesh.new(), Vector3(0, 0.79, 0.02), Vector3(0.26, 0.13, 0.26), Color(0.10, 0.08, 0.07))
	_make_part(visual, "LeftArm", CapsuleMesh.new(), Vector3(-0.43, 0.08, -0.02), Vector3(0.18, 0.48, 0.18), clothes)
	_make_part(visual, "RightArm", CapsuleMesh.new(), Vector3(0.43, 0.08, -0.02), Vector3(0.18, 0.48, 0.18), clothes)
	_make_part(visual, "LeftHand", SphereMesh.new(), Vector3(-0.43, -0.32, -0.04), Vector3(0.12, 0.12, 0.12), skin)
	_make_part(visual, "RightHand", SphereMesh.new(), Vector3(0.43, -0.32, -0.04), Vector3(0.12, 0.12, 0.12), skin)
	_make_part(visual, "LeftLeg", CapsuleMesh.new(), Vector3(-0.19, -0.55, 0), Vector3(0.20, 0.42, 0.20), pants)
	_make_part(visual, "RightLeg", CapsuleMesh.new(), Vector3(0.19, -0.55, 0), Vector3(0.20, 0.42, 0.20), pants)

func _build_weapon_visual() -> void:
	var camera: Camera3D = $SpringArm3D/Camera3D
	_weapon_root = Node3D.new()
	_weapon_root.name = "WeaponView"
	_weapon_root.position = Vector3(0.34, -0.30, -0.58)
	camera.add_child(_weapon_root)
	var metal := Color(0.075, 0.085, 0.09)
	_make_part(_weapon_root, "PistolSlide", BoxMesh.new(), Vector3(0, 0.03, 0), Vector3(0.12, 0.10, 0.34), metal)
	_make_part(_weapon_root, "PistolGrip", BoxMesh.new(), Vector3(0, -0.09, 0.09), Vector3(0.10, 0.19, 0.12), Color(0.12, 0.10, 0.08))
	_make_part(_weapon_root, "PistolBarrel", BoxMesh.new(), Vector3(0, 0.03, -0.20), Vector3(0.035, 0.035, 0.18), metal)
	var torch := Node3D.new()
	torch.name = "TorchView"
	torch.position = Vector3(-0.30, -0.28, -0.55)
	camera.add_child(torch)
	_make_part(torch, "Handle", CylinderMesh.new(), Vector3(0, 0, 0), Vector3(0.045, 0.045, 0.32), Color(0.24, 0.14, 0.07))
	_make_part(torch, "Flame", SphereMesh.new(), Vector3(0, 0.17, 0), Vector3(0.09, 0.16, 0.09), Color(1.0, 0.42, 0.08))
	_torch_light = OmniLight3D.new()
	_torch_light.position = Vector3(0, 0.22, 0)
	_torch_light.light_color = Color(1.0, 0.55, 0.22)
	_torch_light.light_energy = 1.8
	_torch_light.omni_range = 10.0
	torch.add_child(_torch_light)
	torch.visible = false
	_weapon_root.set_meta("torch_node", torch)

func _toggle_weapon() -> void:
	_torch_mode = not _torch_mode
	_weapon_root.visible = not _torch_mode
	var torch = _weapon_root.get_meta("torch_node")
	if is_instance_valid(torch):
		torch.visible = _torch_mode

func _fire_weapon() -> void:
	if _torch_mode or _fire_cooldown > 0.0:
		return
	_fire_cooldown = 0.28
	var camera: Camera3D = $SpringArm3D/Camera3D
	var origin := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(origin, origin + -camera.global_transform.basis.z * 65.0)
	query.collision_mask = 2
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var target_node = hit.get("collider")
		if is_instance_valid(target_node) and target_node.has_method("take_damage"):
			target_node.take_damage(34.0)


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
	_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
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
	var direction := (transform.basis * Vector3(input_2d.x, 0.0, input_2d.y)).normalized()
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
