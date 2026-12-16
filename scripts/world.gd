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
	_create_roads()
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
	env.fog_enabled = true
	env.fog_light_color = Color(0.43, 0.49, 0.48)
	env.fog_density = 0.0045
	env.fog_sky_affect = 0.35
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
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(world_radius * 2.0, 1.0, world_radius * 2.0)
	collision.shape = shape
	collision.position.y = -0.5
	body.add_child(collision)

func _create_roads() -> void:
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color(0.075, 0.085, 0.085)
	asphalt.roughness = 0.96
	var road_a := MeshInstance3D.new()
	var road_mesh_a := BoxMesh.new()
	road_mesh_a.size = Vector3(world_radius * 2.0, 0.12, 8.5)
	road_a.mesh = road_mesh_a
	road_a.position.y = 0.045
	road_a.material_override = asphalt
	add_child(road_a)
	var road_b := MeshInstance3D.new()
	var road_mesh_b := BoxMesh.new()
	road_mesh_b.size = Vector3(8.5, 0.12, world_radius * 2.0)
	road_b.mesh = road_mesh_b
	road_b.position.y = 0.046
	road_b.material_override = asphalt
	add_child(road_b)
	var marking := StandardMaterial3D.new()
	marking.albedo_color = Color(0.78, 0.66, 0.30)
	marking.roughness = 1.0
	for i in range(-int(world_radius / 2), int(world_radius / 2), 8):
		var dash := MeshInstance3D.new()
		var dash_mesh := BoxMesh.new()
		dash_mesh.size = Vector3(3.0, 0.015, 0.13)
		dash.mesh = dash_mesh
		dash.position = Vector3(float(i), 0.112, 0.0)
		dash.material_override = marking
		add_child(dash)
		var dash_cross := MeshInstance3D.new()
		var cross_mesh := BoxMesh.new()
		cross_mesh.size = Vector3(0.13, 0.015, 3.0)
		dash_cross.mesh = cross_mesh
		dash_cross.position = Vector3(0.0, 0.113, float(i))
		dash_cross.material_override = marking
		add_child(dash_cross)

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
	# Dark, recessed-looking windows break up the plain concrete facades.
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.055, 0.095, 0.11)
	glass.metallic = 0.18
	glass.roughness = 0.28
	var frame := StandardMaterial3D.new()
	frame.albedo_color = Color(0.20, 0.21, 0.19)
	frame.roughness = 0.9
	var columns := maxi(1, int(size.x / 2.8))
	var floors := maxi(1, int(size.y / 3.2))
	for floor_index in floors:
		for column in columns:
			var wx := -size.x * 0.5 + (float(column) + 0.5) * size.x / float(columns)
			var wy := -size.y * 0.5 + 1.8 + float(floor_index) * 2.8
			if wy > size.y * 0.5 - 0.6:
				continue
			var window_node := MeshInstance3D.new()
			var window_mesh := BoxMesh.new()
			window_mesh.size = Vector3(1.0, 1.15, 0.07)
			window_node.mesh = window_mesh
			window_node.position = Vector3(wx, wy, -size.z * 0.5 - 0.045)
			window_node.material_override = glass
			body.add_child(window_node)
			var sill := MeshInstance3D.new()
			var sill_mesh := BoxMesh.new()
			sill_mesh.size = Vector3(1.18, 0.09, 0.12)
			sill.mesh = sill_mesh
			sill.position = Vector3(wx, wy - 0.62, -size.z * 0.5 - 0.08)
			sill.material_override = frame
			body.add_child(sill)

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
