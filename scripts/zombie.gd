extends CharacterBody3D
## Infected humanoid with distinct walker, crawler, runner and mutant silhouettes.

@export_enum("walker", "crawler", "mutant", "runner") var zombie_type: String = "walker"
@export var alert_radius: float = 22.0
@export var lose_interest_radius: float = 32.0

var target: Node3D
var health := 60.0
var move_speed := 1.8
var attack_damage := 8.0
var attack_range := 1.45
var attack_cooldown := 0.0
var gravity := 20.0
var is_alerted := false

func _ready() -> void:
	name = "Infected_" + zombie_type
	collision_layer = 2
	collision_mask = 1
	var crawler := zombie_type == "crawler"
	var mutant := zombie_type == "mutant"
	var runner := zombie_type == "runner"
	if crawler:
		move_speed = 1.25
		attack_damage = 7.0
		health = 48.0
	elif mutant:
		move_speed = 1.3
		attack_damage = 20.0
		health = 180.0
		attack_range = 1.8
		alert_radius = 25.0
	elif runner:
		move_speed = 3.4
		attack_damage = 11.0
		health = 55.0
		alert_radius = 26.0
	else:
		move_speed = 1.55
		attack_damage = 8.0
		health = 70.0

	var shape := CapsuleShape3D.new()
	shape.radius = 0.42 if not mutant else 0.62
	shape.height = 0.9 if crawler else (2.3 if mutant else 1.8)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.43 if crawler else shape.height * 0.5
	add_child(collision)
	_build_appearance(crawler, mutant, runner)

func _build_appearance(crawler: bool, mutant: bool, runner: bool) -> void:
	var skin := _material(Color(0.34, 0.39, 0.29) if not mutant else Color(0.28, 0.16, 0.18))
	var sick_skin := _material(Color(0.22, 0.29, 0.21))
	var clothes := _material(Color(0.13, 0.16, 0.17) if not mutant else Color(0.20, 0.07, 0.09))
	var torn_cloth := _material(Color(0.28, 0.24, 0.18))
	var eyes := _material(Color(0.72, 0.035, 0.018), true)

	if crawler:
		_add_capsule("Torso", Vector3(0, 0.48, 0.05), Vector3(0.88, 0.38, 0.55), clothes)
		_add_sphere("Neck", Vector3(0, 0.55, -0.36), Vector3(0.23, 0.22, 0.25), skin)
		_add_sphere("Head", Vector3(0, 0.58, -0.62), Vector3(0.31, 0.29, 0.34), skin)
		_add_box("Jaw", Vector3(0, 0.43, -0.82), Vector3(0.34, 0.12, 0.16), sick_skin)
		_add_limb("LeftArm", Vector3(-0.35, 0.30, -0.22), Vector3(-0.52, 0.14, -0.66), 0.14, skin)
		_add_limb("RightArm", Vector3(0.35, 0.30, -0.22), Vector3(0.52, 0.14, -0.66), 0.14, skin)
		_add_limb("LeftLeg", Vector3(-0.28, 0.30, 0.30), Vector3(-0.42, 0.18, 0.82), 0.16, clothes)
		_add_limb("RightLeg", Vector3(0.28, 0.30, 0.30), Vector3(0.42, 0.18, 0.82), 0.16, clothes)
		_add_sphere("EyeLeft", Vector3(-0.115, 0.63, -0.91), Vector3(0.055, 0.055, 0.035), eyes)
		_add_sphere("EyeRight", Vector3(0.115, 0.63, -0.91), Vector3(0.055, 0.055, 0.035), eyes)
	else:
		var scale := 1.22 if mutant else (0.94 if runner else 1.0)
		_add_capsule("Pelvis", Vector3(0, 0.91 * scale, 0), Vector3(0.42 * scale, 0.36 * scale, 0.38 * scale), torn_cloth)
		_add_capsule("Torso", Vector3(0, 1.30 * scale, 0), Vector3(0.57 * scale, 0.67 * scale, 0.36 * scale), clothes)
		_add_sphere("Shoulders", Vector3(0, 1.62 * scale, 0), Vector3(0.68 * scale, 0.27 * scale, 0.34 * scale), clothes)
		_add_capsule("Neck", Vector3(0, 1.82 * scale, -0.015), Vector3(0.17 * scale, 0.20 * scale, 0.17 * scale), skin)
		_add_sphere("Head", Vector3(0, 2.08 * scale, -0.045), Vector3(0.28 * scale, 0.34 * scale, 0.27 * scale), skin)
		_add_box("Jaw", Vector3(0, 1.91 * scale, -0.24 * scale), Vector3(0.34 * scale, 0.14 * scale, 0.15 * scale), sick_skin)
		_add_limb("LeftArm", Vector3(-0.58 * scale, 1.52 * scale, 0), Vector3(-0.67 * scale, 0.91 * scale, -0.10), 0.17 * scale, skin)
		_add_limb("RightArm", Vector3(0.58 * scale, 1.52 * scale, 0), Vector3(0.67 * scale, 0.91 * scale, -0.10), 0.17 * scale, skin)
		_add_limb("LeftLeg", Vector3(-0.23 * scale, 0.82 * scale, 0.02), Vector3(-0.25 * scale, 0.18 * scale, 0.02), 0.19 * scale, sick_skin)
		_add_limb("RightLeg", Vector3(0.23 * scale, 0.82 * scale, 0.02), Vector3(0.25 * scale, 0.18 * scale, 0.02), 0.19 * scale, sick_skin)
		_add_box("TornShirt", Vector3(0.22 * scale, 1.18 * scale, -0.30 * scale), Vector3(0.18, 0.35, 0.035), torn_cloth)
		_add_sphere("EyeLeft", Vector3(-0.105 * scale, 2.12 * scale, -0.285 * scale), Vector3(0.045, 0.05, 0.035), eyes)
		_add_sphere("EyeRight", Vector3(0.105 * scale, 2.12 * scale, -0.285 * scale), Vector3(0.045, 0.05, 0.035), eyes)
		_add_box("BloodiedShirtTear", Vector3(-0.20 * scale, 1.35 * scale, -0.292 * scale), Vector3(0.16 * scale, 0.30 * scale, 0.025), _material(Color(0.24, 0.035, 0.025)))
		_add_box("RaggedClothSide", Vector3(0.31 * scale, 1.08 * scale, -0.10), Vector3(0.13 * scale, 0.28 * scale, 0.05), torn_cloth)
		_add_sphere("WoundShoulder", Vector3(-0.57 * scale, 1.48 * scale, -0.12), Vector3(0.12 * scale, 0.13 * scale, 0.08), _material(Color(0.25, 0.035, 0.025)))
		if runner:
			rotation.x = deg_to_rad(-5.0)

func _material(color: Color, emissive: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.96
	if emissive:
		mat.emission_enabled = true
		mat.emission = color * 0.35
	return mat

func _add_capsule(part_name: String, pos: Vector3, part_scale: Vector3, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.name = part_name
	node.mesh = CapsuleMesh.new()
	node.position = pos
	node.scale = part_scale
	node.material_override = material
	add_child(node)

func _add_sphere(part_name: String, pos: Vector3, part_scale: Vector3, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.name = part_name
	node.mesh = SphereMesh.new()
	node.position = pos
	node.scale = part_scale
	node.material_override = material
	add_child(node)

func _add_box(part_name: String, pos: Vector3, dimensions: Vector3, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.name = part_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	node.mesh = mesh
	node.position = pos
	node.material_override = material
	add_child(node)

func _add_limb(part_name: String, start: Vector3, finish: Vector3, radius: float, material: Material) -> void:
	var length := start.distance_to(finish)
	var node := MeshInstance3D.new()
	node.name = part_name
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = length + radius * 2.0
	node.mesh = mesh
	node.position = (start + finish) * 0.5
	node.quaternion = Quaternion(Vector3.UP, (finish - start).normalized())
	node.material_override = material
	add_child(node)

func _physics_process(delta: float) -> void:
	if attack_cooldown > 0.0:
		attack_cooldown -= delta

	var can_see_target := is_instance_valid(target)
	var flat_offset := Vector3.ZERO
	var distance := INF
	if can_see_target:
		var offset := target.global_position - global_position
		flat_offset = Vector3(offset.x, 0.0, offset.z)
		distance = flat_offset.length()
		if distance <= alert_radius:
			is_alerted = true
		elif distance >= lose_interest_radius:
			is_alerted = false

	if can_see_target and is_alerted and distance > attack_range * 0.75:
		var direction := flat_offset.normalized()
		velocity.x = move_toward(velocity.x, direction.x * move_speed, 6.0 * delta)
		velocity.z = move_toward(velocity.z, direction.z * move_speed, 6.0 * delta)
		look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z), Vector3.UP)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
		if can_see_target and is_alerted and distance <= attack_range and attack_cooldown <= 0.0 and target.has_method("take_damage"):
			target.take_damage(attack_damage)
			attack_cooldown = 1.35 if zombie_type != "mutant" else 1.7

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	move_and_slide()
