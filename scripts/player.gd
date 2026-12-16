extends CharacterBody3D

@export var move_speed: float = 5.5
@export var acceleration: float = 18.0
@export var gravity: float = 20.0
@export var jump_velocity: float = 7.0
@export var mouse_sensitivity: float = 0.003
@export var touch_sensitivity: float = 0.004

@onready var visual: MeshInstance3D = $Visual
@onready var spring_arm: SpringArm3D = $SpringArm3D

var mobile_controls: CanvasLayer
var _jump_requested := false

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

	var controls_script = load("res://scripts/mobile_controls.gd")
	mobile_controls = controls_script.new()
	add_child(mobile_controls)
	mobile_controls.look_dragged.connect(_on_touch_look)
	mobile_controls.jump_pressed.connect(_on_jump_pressed)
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

func _physics_process(delta: float) -> void:
	var input_2d := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if mobile_controls:
		var touch_input: Vector2 = mobile_controls.move_vector
		if touch_input.length() > 0.05:
			input_2d = touch_input

	var direction := (transform.basis * Vector3(input_2d.x, 0.0, input_2d.y)).normalized()
	if direction.length() > 0.01:
		velocity.x = move_toward(velocity.x, direction.x * move_speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, direction.z * move_speed, acceleration * delta)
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
