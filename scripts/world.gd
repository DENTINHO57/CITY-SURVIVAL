extends Node3D
## Builds a lightweight procedural test world. Art assets can replace these
## primitives as the project grows, without changing the gameplay systems.

@export var world_radius: int = 90
@export var building_count: int = 34
@export var tree_count: int = 100
@export var random_seed: int = 572026

var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = random_seed
	_create_environment()
	_create_ground()
	_scatter_buildings()
	_scatter_trees()
	_scatter_supplies()
	var player := _create_player()
	if player:
		_spawn_zombies(player)

func _create_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.61, 0.66)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

func _create_ground() -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	add_child(body)
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(world_radius * 2.0, world_radius * 2.0)
	mesh.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.29, 0.20)
	mat.roughness = 1.0
	mesh.material_override = mat
	body.add_child(mesh)
	_add_building_facade(body, size)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(world_radius * 2.0, 1.0, world_radius * 2.0)
	collision.shape = shape
	collision.position.y = -0.5
	body.add_child(collision)

func _scatter_buildings() -> void:
	for i in building_count:
		var x := rng.randf_range(-world_radius + 12.0, world_radius - 12.0)
		var z := rng.randf_range(-world_radius + 12.0, world_radius - 12.0)
		if Vector2(x, z).length() < 18.0:
			continue
		var width := rng.randf_range(7.0, 13.0)
		var depth := rng.randf_range(7.0, 13.0)
		var height := rng.randf_range(5.0, 16.0)
		_create_building(Vector3(x, height * 0.5, z), Vector3(width, height, depth))

func _create_building(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	add_child(body)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(
		rng.randf_range(0.25, 0.48),
		rng.randf_range(0.27, 0.43),
		rng.randf_range(0.28, 0.42)
	)
	mat.roughness = 0.92
	mesh.material_override = mat
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)

func _add_building_facade(body: StaticBody3D, size: Vector3) -> void:
	var floors := maxi(1, int(size.y / 3.2))
	var columns := maxi(2, int(size.x / 3.2))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.055, 0.12, 0.16)
	glass.metallic = 0.25
	glass.roughness = 0.28
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.16, 0.17, 0.17)
	for floor_index in floors:
		for column_index in columns:
			var window := MeshInstance3D.new()
			var pane := BoxMesh.new()
			pane.size = Vector3(0.95, 1.25, 0.07)
			window.mesh = pane
			window.position = Vector3(-size.x * 0.5 + (column_index + 0.5) * size.x / columns, 1.7 + floor_index * 3.0, -size.z * 0.5 - 0.045)
			window.material_override = glass
			body.add_child(window)
			var frame := MeshInstance3D.new()
			var frame_mesh := BoxMesh.new()
			frame_mesh.size = Vector3(1.08, 0.08, 0.10)
			frame.mesh = frame_mesh
			frame.position = window.position + Vector3(0, -0.68, -0.015)
			frame.material_override = trim
			body.add_child(frame)

func _scatter_trees() -> void:
	for i in tree_count:
		var x := rng.randf_range(-world_radius, world_radius)
		var z := rng.randf_range(-world_radius, world_radius)
		if Vector2(x, z).length() < 12.0:
			continue
		_create_tree(Vector3(x, 0.0, z))

func _create_tree(pos: Vector3) -> void:
	var tree := Node3D.new()
	tree.position = pos
	add_child(tree)
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.35
	trunk_mesh.height = 3.0
	trunk.mesh = trunk_mesh
	trunk.position.y = 1.5
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.22, 0.15, 0.10)
	trunk.material_override = bark
	tree.add_child(trunk)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = rng.randf_range(1.5, 2.4)
	crown_mesh.height = crown_mesh.radius * 2.0
	crown.mesh = crown_mesh
	crown.position.y = 3.8
	var leaves := StandardMaterial3D.new()
	leaves.albedo_color = Color(0.12, rng.randf_range(0.23, 0.34), 0.16)
	leaves.roughness = 1.0
	crown.material_override = leaves
	tree.add_child(crown)

func _create_player() -> Node3D:
	var player_scene := load("res://scenes/player.tscn")
	if player_scene:
		var player: Node3D = player_scene.instantiate()
		player.position = Vector3(0.0, 1.2, 0.0)
		add_child(player)
		return player
	return null

func _spawn_zombies(player: Node3D) -> void:
	var zombie_script = load("res://scripts/zombie.gd")
	if zombie_script == null:
		push_warning("Could not load zombie.gd")
		return
	var types := ["walker", "walker", "walker", "walker", "walker", "crawler", "crawler", "crawler", "runner", "runner", "mutant"]
	for i in types.size():
		var infected = zombie_script.new()
		infected.zombie_type = types[i]
		infected.target = player
		var angle := rng.randf_range(0.0, TAU)
		var distance := rng.randf_range(10.0, 16.0)
		infected.position = Vector3(cos(angle) * distance, 0.15, sin(angle) * distance)
		add_child(infected)

func _scatter_supplies() -> void:
	for i in 18:
		var kind := "food" if i % 2 == 0 else "water"
		var x := rng.randf_range(-world_radius + 8.0, world_radius - 8.0)
		var z := rng.randf_range(-world_radius + 8.0, world_radius - 8.0)
		if Vector2(x, z).length() < 10.0:
			continue
		var pickup := Area3D.new()
		pickup.name = "FoodPickup" if kind == "food" else "WaterPickup"
		pickup.position = Vector3(x, 0.65, z)
		pickup.collision_layer = 0
		pickup.collision_mask = 1
		add_child(pickup)
		var mesh_instance := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.38
		sphere.height = 0.76
		mesh_instance.mesh = sphere
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.82, 0.24, 0.12) if kind == "food" else Color(0.12, 0.48, 0.92)
		material.emission_enabled = true
		material.emission = material.albedo_color * 0.25
		mesh_instance.material_override = material
		pickup.add_child(mesh_instance)
		var collision := CollisionShape3D.new()
		var shape := SphereShape3D.new()
		shape.radius = 1.2
		collision.shape = shape
		pickup.add_child(collision)
		pickup.body_entered.connect(func(body: Node3D):
			if body.has_method("collect_supply"):
				body.collect_supply(kind, 30.0)
				pickup.queue_free()
		)
