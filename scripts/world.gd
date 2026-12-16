extends Node3D
## Procedural abandoned city. Instanced primitive props keep the mobile build light.

@export var world_radius: int = 100
@export var building_count: int = 38
@export var tree_count: int = 145
@export var random_seed: int = 572026
@export var horde_count: int = 5
@export var zombies_per_horde: int = 8

var rng := RandomNumberGenerator.new()
var _horde_points: Array[Vector3] = []

func _ready() -> void:
	rng.seed = random_seed
	_create_environment()
	_create_ground()
	_create_roads()
	_scatter_buildings()
	_scatter_trees()
	_scatter_ruins_and_cars()
	_scatter_supplies()
	var player := _create_player()
	if player:
		_spawn_zombies(player)
		_spawn_vultures()

func _create_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.13, 0.17, 0.20)
	sky_mat.sky_horizon_color = Color(0.36, 0.38, 0.35)
	sky_mat.ground_bottom_color = Color(0.10, 0.12, 0.10)
	sky_mat.ground_horizon_color = Color(0.30, 0.31, 0.28)
	env.sky.sky_material = sky_mat
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.48, 0.51, 0.49)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.42, 0.44, 0.40)
	env.fog_density = 0.008
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -28, 0)
	sun.light_color = Color(0.78, 0.79, 0.72)
	sun.light_energy = 0.82
	sun.shadow_enabled = true
	add_child(sun)

func _mat(color: Color, rough: float = 0.95) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m

func _mesh_box(parent: Node3D, name_text: String, pos: Vector3, dims: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = name_text
	var mesh := BoxMesh.new()
	mesh.size = dims
	node.mesh = mesh
	node.position = pos
	node.material_override = mat
	parent.add_child(node)
	return node

func _create_ground() -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	add_child(body)
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(world_radius * 2.0, world_radius * 2.0)
	mesh.mesh = plane
	mesh.material_override = _mat(Color(0.19, 0.22, 0.17))
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(world_radius * 2.0, 1.0, world_radius * 2.0)
	collision.shape = shape
	collision.position.y = -0.5
	body.add_child(collision)

func _create_roads() -> void:
	var road_mat := _mat(Color(0.12, 0.13, 0.12))
	var crack_mat := _mat(Color(0.24, 0.25, 0.21))
	for axis in 2:
		var road := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(world_radius * 1.9, 11.0) if axis == 0 else Vector2(11.0, world_radius * 1.9)
		road.mesh = plane
		road.position.y = 0.012
		road.material_override = road_mat
		add_child(road)
	for i in 30:
		var x := rng.randf_range(-world_radius + 5, world_radius - 5)
		var z := rng.randf_range(-world_radius + 5, world_radius - 5)
		var crack := _mesh_box(self, "RoadCrack", Vector3(x, 0.025, z), Vector3(rng.randf_range(0.4, 2.0), 0.025, 0.07), crack_mat)
		crack.rotation.y = rng.randf_range(0, TAU)

func _scatter_buildings() -> void:
	for i in building_count:
		var x := rng.randf_range(-world_radius + 14.0, world_radius - 14.0)
		var z := rng.randf_range(-world_radius + 14.0, world_radius - 14.0)
		if Vector2(x, z).length() < 22.0 or (absf(x) < 9.0 or absf(z) < 9.0):
			continue
		var size := Vector3(rng.randf_range(7, 13), rng.randf_range(5, 15), rng.randf_range(7, 13))
		_create_building(Vector3(x, size.y * 0.5, z), size)

func _create_building(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	add_child(body)
	var wall := _mat(Color(rng.randf_range(0.22, 0.40), rng.randf_range(0.23, 0.36), rng.randf_range(0.22, 0.32)))
	_mesh_box(body, "WeatheredConcrete", Vector3.ZERO, size, wall)
	var roof := _mat(Color(0.12, 0.14, 0.13))
	_mesh_box(body, "DarkRoof", Vector3(0, size.y * 0.5 + 0.08, 0), Vector3(size.x + 0.2, 0.16, size.z + 0.2), roof)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	var window_mat := _mat(Color(0.055, 0.075, 0.075), 0.35)
	var frame_mat := _mat(Color(0.12, 0.13, 0.12), 0.72)
	for side in [-1.0, 1.0]:
		for level in 2:
			var window_pos := Vector3(
				side * size.x * 0.25,
				-size.y * 0.12 + level * 1.6,
				-size.z * 0.5 - 0.012
			)
			_mesh_box(body, "BrokenWindow", window_pos, Vector3(1.0, 1.0, 0.04), window_mat)
			_mesh_box(body, "WindowFrameVertical", window_pos + Vector3(0, 0, -0.035), Vector3(0.055, 1.12, 0.055), frame_mat)
			_mesh_box(body, "WindowFrameHorizontal", window_pos + Vector3(0, 0, -0.04), Vector3(1.12, 0.055, 0.06), frame_mat)
			_mesh_box(body, "WindowSill", window_pos + Vector3(0, -0.58, -0.07), Vector3(1.25, 0.10, 0.16), roof)
	# Vines hanging down one facade.
	var vine_mat := _mat(Color(0.10, 0.20, 0.11))
	for v in 3:
		_mesh_box(body, "FacadeVine", Vector3(rng.randf_range(-size.x * 0.4, size.x * 0.4), -size.y * 0.20, -size.z * 0.5 - 0.05), Vector3(0.07, rng.randf_range(1.0, 3.0), 0.06), vine_mat)

func _scatter_trees() -> void:
	for i in tree_count:
		var x := rng.randf_range(-world_radius, world_radius)
		var z := rng.randf_range(-world_radius, world_radius)
		if Vector2(x, z).length() < 13.0:
			continue
		_create_tree(Vector3(x, 0, z))

func _create_tree(pos: Vector3) -> void:
	var tree := Node3D.new()
	tree.position = pos
	add_child(tree)
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.30
	trunk_mesh.height = 2.7
	trunk.mesh = trunk_mesh
	trunk.position.y = 1.35
	trunk.material_override = _mat(Color(0.20, 0.14, 0.09))
	tree.add_child(trunk)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = rng.randf_range(1.2, 2.0)
	crown_mesh.height = crown_mesh.radius * 2.0
	crown.mesh = crown_mesh
	crown.position.y = 3.2
	crown.material_override = _mat(Color(0.10, rng.randf_range(0.19, 0.29), 0.12))
	tree.add_child(crown)
	for j in 2:
		var bush := MeshInstance3D.new()
		var bmesh := SphereMesh.new()
		bmesh.radius = 0.7
		bmesh.height = 1.0
		bush.mesh = bmesh
		bush.position = Vector3(rng.randf_range(-1.2, 1.2), 0.45, rng.randf_range(-1.2, 1.2))
		bush.material_override = _mat(Color(0.12, 0.23, 0.11))
		tree.add_child(bush)

func _scatter_ruins_and_cars() -> void:
	var rust := _mat(Color(0.25, 0.12, 0.07))
	var glass := _mat(Color(0.045, 0.065, 0.065), 0.25)
	for i in 14:
		var car := Node3D.new()
		car.position = Vector3(rng.randf_range(-world_radius + 12, world_radius - 12), 0, rng.randf_range(-world_radius + 12, world_radius - 12))
		car.rotation.y = rng.randf_range(0, TAU)
		add_child(car)
		_mesh_box(car, "RustyCarBody", Vector3(0, 0.65, 0), Vector3(2.0, 0.7, 4.0), rust)
		_mesh_box(car, "Cabin", Vector3(0, 1.18, 0.25), Vector3(1.65, 0.65, 1.8), glass)
		for side in [-1.0, 1.0]:
			for front in [-1.0, 1.0]:
				var wheel := MeshInstance3D.new()
				var wm := CylinderMesh.new()
				wm.top_radius = 0.34
				wm.bottom_radius = 0.34
				wm.height = 0.20
				wheel.mesh = wm
				wheel.rotation.z = PI * 0.5
				wheel.position = Vector3(side * 1.0, 0.35, front * 1.3)
				wheel.material_override = _mat(Color(0.035, 0.04, 0.04))
				car.add_child(wheel)
	# Small rubble clusters break up the empty pavement without expensive textures.
	var rubble_colors := [_mat(Color(0.30, 0.29, 0.25)), _mat(Color(0.20, 0.22, 0.20)), _mat(Color(0.36, 0.32, 0.26))]
	for i in 90:
		var debris := MeshInstance3D.new()
		var chunk := BoxMesh.new()
		chunk.size = Vector3(rng.randf_range(0.12, 0.42), rng.randf_range(0.06, 0.22), rng.randf_range(0.12, 0.38))
		debris.mesh = chunk
		debris.position = Vector3(rng.randf_range(-world_radius, world_radius), chunk.size.y * 0.5, rng.randf_range(-world_radius, world_radius))
		debris.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0, TAU), rng.randf_range(-0.2, 0.2))
		debris.material_override = rubble_colors[rng.randi_range(0, rubble_colors.size() - 1)]
		add_child(debris)
	for i in 36:
		var x := rng.randf_range(-world_radius, world_radius)
		var z := rng.randf_range(-world_radius, world_radius)
		var grass := MeshInstance3D.new()
		var blade := BoxMesh.new()
		blade.size = Vector3(rng.randf_range(0.12, 0.28), rng.randf_range(0.3, 0.9), 0.10)
		grass.mesh = blade
		grass.position = Vector3(x, blade.size.y * 0.5, z)
		grass.rotation.y = rng.randf_range(0, TAU)
		grass.material_override = _mat(Color(0.16, 0.28, 0.12))
		add_child(grass)

func _create_player() -> Node3D:
	var scene := load("res://scenes/player.tscn")
	if scene:
		var player: Node3D = scene.instantiate()
		player.position = Vector3(0, 1.2, 0)
		add_child(player)
		return player
	return null

func _spawn_zombies(player: Node3D) -> void:
	var script = load("res://scripts/zombie.gd")
	if script == null:
		push_warning("Could not load zombie.gd")
		return
	# Place visible horde hotspots around the abandoned city.
	for h in horde_count:
		var angle := TAU * float(h) / float(horde_count) + rng.randf_range(-0.35, 0.35)
		var center := Vector3(cos(angle) * rng.randf_range(42, 72), 0.0, sin(angle) * rng.randf_range(42, 72))
		_horde_points.append(center)
		for j in zombies_per_horde:
			var infected = script.new()
			infected.zombie_type = "crawler" if j % 7 == 0 else ("mutant" if j == 1 else ("runner" if j % 4 == 0 else "walker"))
			infected.target = player
			infected.position = center + Vector3(rng.randf_range(-9, 9), 0.15, rng.randf_range(-9, 9))
			add_child(infected)
	# Small groups and lone infected between hotspots.
	for i in 24:
		var infected = script.new()
		infected.zombie_type = "crawler" if i % 9 == 0 else "walker"
		infected.target = player
		var angle := rng.randf_range(0, TAU)
		var distance := rng.randf_range(18, world_radius - 8)
		infected.position = Vector3(cos(angle) * distance, 0.15, sin(angle) * distance)
		add_child(infected)

func _spawn_vultures() -> void:
	var bird_script = load("res://scripts/vulture.gd")
	if bird_script == null:
		return
	for point in _horde_points:
		for i in 2:
			var bird = bird_script.new()
			bird.orbit_center = point + Vector3(0, 17.0 + i * 3.0, 0)
			bird.orbit_radius = 7.0 + i * 4.0
			bird.orbit_speed = 0.35 if i == 0 else -0.25
			add_child(bird)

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
		var mi := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.32
		sphere.height = 0.64
		mi.mesh = sphere
		mi.material_override = _mat(Color(0.72, 0.22, 0.10) if kind == "food" else Color(0.10, 0.38, 0.72))
		pickup.add_child(mi)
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
