extends CharacterBody3D
## Procedural infected with a limited alert radius so hordes do not chase forever.

@export_enum("walker", "crawler", "mutant", "runner") var zombie_type: String = "walker"
@export var alert_radius: float = 20.0
var target: Node3D
var health := 60.0
var move_speed := 1.8
var attack_damage := 8.0
var attack_range := 1.45
var attack_cooldown := 0.0
var gravity := 20.0
var _walk_time := 0.0
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D

func _ready() -> void:
	name = "Infected_" + zombie_type
	collision_layer = 2
	collision_mask = 1
	var crawler := zombie_type == "crawler"
	var mutant := zombie_type == "mutant"
	var runner := zombie_type == "runner"
	if crawler:
		move_speed = 1.35
		attack_damage = 7.0
		health = 45.0
	elif mutant:
		move_speed = 1.25
		attack_damage = 20.0
		health = 180.0
		attack_range = 1.8
		alert_radius = 24.0
	elif runner:
		move_speed = 3.5
		attack_damage = 11.0
		health = 55.0
	else:
		move_speed = 1.65
		attack_damage = 8.0
		health = 70.0
	_build_body(crawler, mutant)

func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.96
	return m

func _part(parent: Node3D, kind: String, part_name: String, pos: Vector3, dims: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part_name
	if kind == "sphere":
		node.mesh = SphereMesh.new()
	elif kind == "capsule":
		node.mesh = CapsuleMesh.new()
	else:
		var box := BoxMesh.new()
		box.size = dims
		node.mesh = box
	node.position = pos
	if kind != "box":
		node.scale = dims
	node.material_override = mat
	parent.add_child(node)
	return node

func _limb(part_name: String, pos: Vector3, dims: Vector3, mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = part_name
	pivot.position = pos
	add_child(pivot)
	_part(pivot, "capsule", "Mesh", Vector3(0, -0.22, 0), dims, mat)
	return pivot

func _build_body(crawler: bool, mutant: bool) -> void:
	var skin := _mat(Color(0.27, 0.32, 0.24) if not mutant else Color(0.34, 0.16, 0.15))
	var torn_clothes := _mat(Color(0.13, 0.16, 0.15) if not mutant else Color(0.22, 0.08, 0.09))
	var eye := _mat(Color(0.55, 0.025, 0.01))
	if crawler:
		_part(self, "box", "RaggedTorso", Vector3(0, 0.47, 0), Vector3(0.9, 0.38, 0.48), torn_clothes)
		_part(self, "sphere", "Head", Vector3(0, 0.48, -0.55), Vector3(0.31, 0.31, 0.31), skin)
		_part(self, "box", "LeftArm", Vector3(-0.42, 0.20, -0.18), Vector3(0.17, 0.17, 0.68), skin)
		_part(self, "box", "RightArm", Vector3(0.42, 0.20, -0.18), Vector3(0.17, 0.17, 0.68), skin)
		_part(self, "box", "LeftLeg", Vector3(-0.28, 0.18, 0.43), Vector3(0.18, 0.17, 0.64), skin)
		_part(self, "box", "RightLeg", Vector3(0.28, 0.18, 0.43), Vector3(0.18, 0.17, 0.64), skin)
	else:
		var s := 1.25 if mutant else (0.92 if zombie_type == "runner" else 1.0)
		_part(self, "capsule", "TornShirt", Vector3(0, 1.02 * s, 0), Vector3(0.34 * s, 0.50 * s, 0.24 * s), torn_clothes)
		_part(self, "sphere", "Head", Vector3(0, 1.76 * s, -0.02), Vector3(0.22 * s, 0.25 * s, 0.21 * s), skin)
		_part(self, "box", "Jaw", Vector3(0, 1.60 * s, -0.19), Vector3(0.25 * s, 0.09 * s, 0.12 * s), skin)
		_arm_l = _limb("LeftArm", Vector3(-0.43 * s, 1.28 * s, 0), Vector3(0.13 * s, 0.40 * s, 0.13 * s), skin)
		_arm_r = _limb("RightArm", Vector3(0.43 * s, 1.28 * s, 0), Vector3(0.13 * s, 0.40 * s, 0.13 * s), skin)
		_leg_l = _limb("LeftLeg", Vector3(-0.18 * s, 0.56 * s, 0), Vector3(0.16 * s, 0.43 * s, 0.16 * s), torn_clothes)
		_leg_r = _limb("RightLeg", Vector3(0.18 * s, 0.56 * s, 0), Vector3(0.16 * s, 0.43 * s, 0.16 * s), torn_clothes)
	_part(self, "sphere", "EyeLeft", Vector3(-0.105, 1.79 if not crawler else 0.53, -0.22 if not crawler else -0.80), Vector3(0.045, 0.045, 0.035), eye)
	_part(self, "sphere", "EyeRight", Vector3(0.105, 1.79 if not crawler else 0.53, -0.22 if not crawler else -0.80), Vector3(0.045, 0.045, 0.035), eye)
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35 if not mutant else 0.52
	shape.height = 0.75 if crawler else (2.25 if mutant else 1.75)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.42 if crawler else shape.height * 0.5
	add_child(collision)

func _physics_process(delta: float) -> void:
	if attack_cooldown > 0.0:
		attack_cooldown -= delta
	var chasing := false
	var flat_offset := Vector3.ZERO
	var distance := INF
	if is_instance_valid(target):
		var offset := target.global_position - global_position
		flat_offset = Vector3(offset.x, 0, offset.z)
		distance = flat_offset.length()
		chasing = distance <= alert_radius
	if chasing and distance > attack_range:
		var direction := flat_offset.normalized()
		velocity.x = move_toward(velocity.x, direction.x * move_speed, 7.0 * delta)
		velocity.z = move_toward(velocity.z, direction.z * move_speed, 7.0 * delta)
		look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z), Vector3.UP)
	elif chasing and distance <= attack_range:
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
		if attack_cooldown <= 0.0 and target.has_method("take_damage"):
			target.take_damage(attack_damage)
			attack_cooldown = 1.45 if zombie_type != "mutant" else 1.8
	else:
		velocity.x = move_toward(velocity.x, 0.0, 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 5.0 * delta)
	_walk_time += delta * (2.8 if zombie_type == "runner" else 1.5)
	if is_instance_valid(_arm_l):
		var swing := sin(_walk_time * 3.0) * (0.38 if chasing else 0.12)
		_arm_l.rotation.x = swing
		_arm_r.rotation.x = -swing
		_leg_l.rotation.x = -swing * 0.8
		_leg_r.rotation.x = swing * 0.8
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	move_and_slide()

func take_damage(amount: float) -> void:
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		queue_free()
