extends CharacterBody3D
## Human-like infected with limited vision and a short search memory.

@export_enum("walker", "crawler", "mutant", "runner") var zombie_type: String = "walker"
@export var detection_range: float = 14.0
@export_range(30.0, 180.0, 1.0) var view_angle: float = 110.0
@export var search_memory_seconds: float = 3.5

var target: Node3D
var health := 60.0
var move_speed := 1.8
var attack_damage := 8.0
var attack_range := 1.45
var attack_cooldown := 0.0
var gravity := 20.0
var _last_seen_position := Vector3.ZERO
var _search_timer := 0.0
var _has_seen_target := false
var _is_crawler := false

func _ready() -> void:
	name = "Infected_" + zombie_type
	collision_layer = 2
	collision_mask = 1
	_is_crawler = zombie_type == "crawler"
	var mutant := zombie_type == "mutant"
	var runner := zombie_type == "runner"
	if _is_crawler:
		move_speed = 1.05
		attack_damage = 7.0
		health = 45.0
		detection_range = 9.0
	elif mutant:
		move_speed = 1.35
		attack_damage = 20.0
		health = 180.0
		attack_range = 1.8
		detection_range = 12.0
	elif runner:
		move_speed = 3.7
		attack_damage = 11.0
		health = 55.0
		detection_range = 17.0
	else:
		move_speed = 1.8
		attack_damage = 8.0
		health = 70.0
		detection_range = 14.0

	var shape := CapsuleShape3D.new()
	shape.radius = 0.38 if not mutant else 0.62
	shape.height = 0.85 if _is_crawler else (2.35 if mutant else 1.75)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	if _is_crawler:
		collision.position.y = 0.38
		collision.rotation.z = PI * 0.5
	else:
		collision.position.y = shape.height * 0.5
	add_child(collision)
	_build_appearance(_is_crawler, mutant, runner)

func _build_appearance(crawler: bool, mutant: bool, runner: bool) -> void:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.34, 0.30, 0.24) if not mutant else Color(0.30, 0.12, 0.16)
	skin.roughness = 1.0
	var clothes := StandardMaterial3D.new()
	clothes.albedo_color = Color(0.12, 0.15, 0.14) if not mutant else Color(0.22, 0.08, 0.10)
	clothes.roughness = 1.0
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.22, 0.045, 0.025)
	eye_mat.roughness = 0.9

	if crawler:
		_add_capsule("Torso", Vector3(0.0, 0.48, 0.0), Vector3(0.48, 0.62, 0.30), clothes, Vector3(0.0, 0.0, PI * 0.5))
		_add_sphere("Head", Vector3(0.0, 0.52, -0.62), Vector3(0.30, 0.32, 0.30), skin)
		_add_capsule("Neck", Vector3(0.0, 0.50, -0.39), Vector3(0.13, 0.20, 0.13), skin, Vector3(PI * 0.5, 0.0, 0.0))
		_add_capsule("LeftArm", Vector3(-0.40, 0.25, -0.30), Vector3(0.13, 0.38, 0.13), skin, Vector3(0.0, 0.0, -0.35))
		_add_capsule("RightArm", Vector3(0.40, 0.25, -0.30), Vector3(0.13, 0.38, 0.13), skin, Vector3(0.0, 0.0, 0.35))
		_add_capsule("LeftLeg", Vector3(-0.25, 0.20, 0.42), Vector3(0.15, 0.42, 0.15), clothes, Vector3(0.0, 0.0, 0.25))
		_add_capsule("RightLeg", Vector3(0.25, 0.20, 0.42), Vector3(0.15, 0.42, 0.15), clothes, Vector3(0.0, 0.0, -0.25))
		_add_sphere("EyeLeft", Vector3(-0.11, 0.57, -0.88), Vector3(0.045, 0.045, 0.025), eye_mat)
		_add_sphere("EyeRight", Vector3(0.11, 0.57, -0.88), Vector3(0.045, 0.045, 0.025), eye_mat)
	else:
		var scale := 1.30 if mutant else (0.92 if runner else 1.0)
		_add_capsule("Torso", Vector3(0.0, 1.02 * scale, 0.0), Vector3(0.43 * scale, 0.64 * scale, 0.30 * scale), clothes)
		_add_sphere("Neck", Vector3(0.0, 1.67 * scale, -0.02), Vector3(0.16, 0.18, 0.16), skin)
		_add_sphere("Head", Vector3(0.0, 1.91 * scale, -0.04), Vector3.ONE * (0.30 * scale), skin)
		_add_capsule("LeftArm", Vector3(-0.49 * scale, 1.04 * scale, -0.02), Vector3(0.15 * scale, 0.48 * scale, 0.15 * scale), skin, Vector3(0.0, 0.0, -0.12))
		_add_capsule("RightArm", Vector3(0.49 * scale, 1.04 * scale, -0.02), Vector3(0.15 * scale, 0.48 * scale, 0.15 * scale), skin, Vector3(0.0, 0.0, 0.12))
		_add_capsule("LeftLeg", Vector3(-0.22 * scale, 0.39 * scale, 0.0), Vector3(0.17 * scale, 0.42 * scale, 0.17 * scale), clothes)
		_add_capsule("RightLeg", Vector3(0.22 * scale, 0.39 * scale, 0.0), Vector3(0.17 * scale, 0.42 * scale, 0.17 * scale), clothes)
		_add_sphere("EyeLeft", Vector3(-0.11 * scale, 1.94 * scale, -0.31 * scale), Vector3(0.045, 0.045, 0.025), eye_mat)
		_add_sphere("EyeRight", Vector3(0.11 * scale, 1.94 * scale, -0.31 * scale), Vector3(0.045, 0.045, 0.025), eye_mat)

func _add_capsule(part_name: String, pos: Vector3, part_scale: Vector3, material: Material, part_rotation: Vector3 = Vector3.ZERO) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = part_name
	mesh_node.mesh = CapsuleMesh.new()
	mesh_node.position = pos
	mesh_node.scale = part_scale
	mesh_node.rotation = part_rotation
	mesh_node.material_override = material
	add_child(mesh_node)

func _add_sphere(part_name: String, pos: Vector3, part_scale: Vector3, material: Material) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = part_name
	mesh_node.mesh = SphereMesh.new()
	mesh_node.position = pos
	mesh_node.scale = part_scale
	mesh_node.material_override = material
	add_child(mesh_node)

func _can_see_target() -> bool:
	if not is_instance_valid(target):
		return false
	var eye_height := 0.48 if _is_crawler else 1.55
	var target_height := 1.0
	var eye_position := global_position + Vector3.UP * eye_height
	var target_position := target.global_position + Vector3.UP * target_height
	var to_target := target_position - eye_position
	var distance := to_target.length()
	if distance > detection_range or distance < 0.01:
		return false
	var forward := -global_transform.basis.z
	var flat_direction := Vector3(to_target.x, 0.0, to_target.z).normalized()
	if forward.dot(flat_direction) < cos(deg_to_rad(view_angle * 0.5)):
		return false
	var query := PhysicsRayQueryParameters3D.create(eye_position, target_position, 1)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.get("collider") == target

func _physics_process(delta: float) -> void:
	if attack_cooldown > 0.0:
		attack_cooldown -= delta

	var can_see := _can_see_target()
	var destination := global_position
	var should_move := false
	if can_see:
		_last_seen_position = target.global_position
		_search_timer = search_memory_seconds
		_has_seen_target = true
		destination = _last_seen_position
		should_move = true
	elif _has_seen_target and _search_timer > 0.0:
		_search_timer = maxf(0.0, _search_timer - delta)
		destination = _last_seen_position
		should_move = true
	else:
		_has_seen_target = false

	var offset := destination - global_position
	var flat_offset := Vector3(offset.x, 0.0, offset.z)
	var distance := flat_offset.length()
	if should_move and distance > 0.65:
		var direction := flat_offset.normalized()
		velocity.x = move_toward(velocity.x, direction.x * move_speed, 7.0 * delta)
		velocity.z = move_toward(velocity.z, direction.z * move_speed, 7.0 * delta)
		look_at(Vector3(destination.x, global_position.y, destination.z), Vector3.UP)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)

	if can_see and is_instance_valid(target):
		var target_distance := Vector2(target.global_position.x - global_position.x, target.global_position.z - global_position.z).length()
		if target_distance <= attack_range and attack_cooldown <= 0.0 and target.has_method("take_damage"):
			target.take_damage(attack_damage)
			attack_cooldown = 1.35 if zombie_type != "mutant" else 1.7

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	move_and_slide()
