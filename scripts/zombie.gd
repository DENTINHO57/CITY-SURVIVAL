extends CharacterBody3D
## Procedural infected enemy: walker, crawler, mutant or runner.

@export_enum("walker", "crawler", "mutant", "runner") var zombie_type: String = "walker"
var target: Node3D
var health := 60.0
var move_speed := 1.8
var attack_damage := 8.0
var attack_range := 1.45
var attack_cooldown := 0.0
var gravity := 20.0

func _ready() -> void:
	name = "Infected_" + zombie_type
	collision_layer = 2
	collision_mask = 1
	var crawler := zombie_type == "crawler"
	var mutant := zombie_type == "mutant"
	var runner := zombie_type == "runner"
	if crawler:
		move_speed = 1.45
		attack_damage = 7.0
		health = 45.0
	elif mutant:
		move_speed = 1.35
		attack_damage = 20.0
		health = 180.0
		attack_range = 1.8
	elif runner:
		move_speed = 3.7
		attack_damage = 11.0
		health = 55.0
	else:
		move_speed = 1.8
		attack_damage = 8.0
		health = 70.0

	var shape := CapsuleShape3D.new()
	shape.radius = 0.38 if not mutant else 0.62
	shape.height = 0.85 if crawler else (2.35 if mutant else 1.75)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.42 if crawler else shape.height * 0.5
	add_child(collision)
	_build_appearance(crawler, mutant, runner)

func take_damage(amount: float) -> void:
	health -= amount
	if health <= 0.0:
		queue_free()

func _build_appearance(crawler: bool, mutant: bool, runner: bool) -> void:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.20, 0.30, 0.20) if not mutant else Color(0.30, 0.12, 0.16)
	skin.roughness = 0.95
	var clothes := StandardMaterial3D.new()
	clothes.albedo_color = Color(0.16, 0.18, 0.17) if not mutant else Color(0.22, 0.08, 0.10)
	clothes.roughness = 1.0
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.8, 0.03, 0.015)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(0.8, 0.015, 0.005)

	if crawler:
		_add_capsule("Torso", Vector3(0.0, 0.48, 0.0), Vector3(0.95, 0.42, 0.48), clothes)
		_add_sphere("Head", Vector3(0.0, 0.48, -0.58), Vector3(0.34, 0.34, 0.34), skin)
		_add_box("LeftArm", Vector3(-0.43, 0.22, -0.12), Vector3(0.18, 0.18, 0.78), skin)
		_add_box("RightArm", Vector3(0.43, 0.22, -0.12), Vector3(0.18, 0.18, 0.78), skin)
		_add_box("LeftLeg", Vector3(-0.30, 0.20, 0.48), Vector3(0.20, 0.18, 0.72), skin)
		_add_box("RightLeg", Vector3(0.30, 0.20, 0.48), Vector3(0.20, 0.18, 0.72), skin)
	else:
		var scale := 1.35 if mutant else (0.92 if runner else 1.0)
		_add_capsule("Torso", Vector3(0.0, 1.05 * scale, 0.0), Vector3(0.72 * scale, 1.0 * scale, 0.72 * scale), clothes)
		_add_sphere("Head", Vector3(0.0, 1.92 * scale, -0.04), Vector3.ONE * (0.34 * scale), skin)
		_add_box("LeftArm", Vector3(-0.48 * scale, 1.08 * scale, -0.02), Vector3(0.22 * scale, 0.88 * scale, 0.24 * scale), skin)
		if zombie_type != "walker":
			_add_box("RightArm", Vector3(0.48 * scale, 1.08 * scale, -0.02), Vector3(0.22 * scale, 0.88 * scale, 0.24 * scale), skin)
		_add_box("LeftLeg", Vector3(-0.22 * scale, 0.38 * scale, 0.0), Vector3(0.28 * scale, 0.72 * scale, 0.30 * scale), skin)
		_add_box("RightLeg", Vector3(0.22 * scale, 0.38 * scale, 0.0), Vector3(0.28 * scale, 0.72 * scale, 0.30 * scale), skin)
	_add_sphere("EyeLeft", Vector3(-0.12, 1.94 if not crawler else 0.55, -0.34 if not crawler else -0.84), Vector3(0.075, 0.075, 0.045), eye_mat)
	_add_sphere("EyeRight", Vector3(0.12, 1.94 if not crawler else 0.55, -0.34 if not crawler else -0.84), Vector3(0.075, 0.075, 0.045), eye_mat)
	var wound_mat := StandardMaterial3D.new()
	wound_mat.albedo_color = Color(0.16, 0.025, 0.025)
	wound_mat.roughness = 1.0
	_add_sphere("WoundShoulder", Vector3(-0.30, 1.28 if not crawler else 0.48, -0.25), Vector3(0.12, 0.10, 0.035), wound_mat)
	_add_box("TornCloth", Vector3(0.18, 0.92 if not crawler else 0.48, -0.29), Vector3(0.15, 0.24, 0.035), wound_mat)
	_add_box("Jaw", Vector3(0.0, 1.76 if not crawler else 0.39, -0.31 if not crawler else -0.78), Vector3(0.22, 0.07, 0.08), skin)

func _add_capsule(part_name: String, pos: Vector3, part_scale: Vector3, material: Material) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = part_name
	var mesh := CapsuleMesh.new()
	mesh_node.mesh = mesh
	mesh_node.position = pos
	mesh_node.scale = part_scale
	mesh_node.material_override = material
	add_child(mesh_node)

func _add_sphere(part_name: String, pos: Vector3, part_scale: Vector3, material: Material) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = part_name
	var mesh := SphereMesh.new()
	mesh_node.mesh = mesh
	mesh_node.position = pos
	mesh_node.scale = part_scale
	mesh_node.material_override = material
	add_child(mesh_node)

func _add_box(part_name: String, pos: Vector3, dimensions: Vector3, material: Material) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = part_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_node.mesh = mesh
	mesh_node.position = pos
	mesh_node.material_override = material
	add_child(mesh_node)

func _physics_process(delta: float) -> void:
	if attack_cooldown > 0.0:
		attack_cooldown -= delta
	if not is_instance_valid(target):
		velocity.x = move_toward(velocity.x, 0.0, move_speed * delta)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * delta)
	else:
		var offset := target.global_position - global_position
		var flat_offset := Vector3(offset.x, 0.0, offset.z)
		var distance := flat_offset.length()
		if distance > attack_range * 0.75:
			var direction := flat_offset.normalized()
			velocity.x = move_toward(velocity.x, direction.x * move_speed, 7.0 * delta)
			velocity.z = move_toward(velocity.z, direction.z * move_speed, 7.0 * delta)
			look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z), Vector3.UP)
		else:
			velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
			if attack_cooldown <= 0.0 and target.has_method("take_damage"):
				target.take_damage(attack_damage)
				attack_cooldown = 1.35 if zombie_type != "mutant" else 1.7
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	move_and_slide()
