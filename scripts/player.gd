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
	visual.material_override = null
	var humanoid := Node3D.new()
	humanoid.name = "HumanoidVisual"
	humanoid.set_script(load("res://scripts/humanoid_visual.gd"))
	humanoid.set("infected", false)
	visual.add_child(humanoid)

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
