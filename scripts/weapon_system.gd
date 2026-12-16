extends Node
## Mobile test weapons with right-hand attached models, camera aiming, ammo and reload.

var player: CharacterBody3D
var hud
var weapon_index := 0
var ammo := [12, 30]
var reserve := [36, 120]
var magazine_size := [12, 30]
var fire_delay := [0.32, 0.105]
var damage := [35.0, 22.0]
var reload_time := [1.15, 1.65]
var fire_cooldown := 0.0
var reload_left := 0.0
var fire_held := false
var weapon_model: Node3D
var camera: Camera3D

func setup(owner: CharacterBody3D, controls) -> void:
	player = owner
	hud = controls
	camera = player.get_node_or_null("SpringArm3D/Camera3D") as Camera3D
	hud.fire_pressed.connect(_on_fire_pressed)
	hud.fire_released.connect(_on_fire_released)
	hud.reload_pressed.connect(start_reload)
	hud.weapon_switch_pressed.connect(switch_weapon)
	_build_weapon_model()
	_update_hud()

func _process(delta: float) -> void:
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	if reload_left > 0.0:
		reload_left -= delta
		if reload_left <= 0.0:
			_finish_reload()
	elif fire_held and fire_cooldown <= 0.0:
		fire()

func _on_fire_pressed() -> void:
	fire_held = true
	fire()

func _on_fire_released() -> void:
	fire_held = false

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.62
	m.metallic = 0.35
	return m

func _box(parent: Node3D, part: String, pos: Vector3, size: Vector3, mat: Material) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = part
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = pos
	mesh.material_override = mat
	parent.add_child(mesh)

func _build_weapon_model() -> void:
	# Keep the visible weapon attached to the survivor's right hand, not the camera.
	# The camera remains responsible for aiming and raycast shots.
	var right_hand_arm := player.get_node_or_null("Visual/RightArm") as Node3D
	if not is_instance_valid(right_hand_arm):
		push_warning("Weapon system: Visual/RightArm not found on player.")
		return
	weapon_model = Node3D.new()
	weapon_model.name = "VisibleWeapon"
	weapon_model.position = Vector3(0.0, -0.31, -0.10)
	weapon_model.rotation = Vector3(deg_to_rad(-10.0), 0.0, 0.0)
	right_hand_arm.add_child(weapon_model)
	_refresh_weapon_model()

func _refresh_weapon_model() -> void:
	if not is_instance_valid(weapon_model):
		return
	for child in weapon_model.get_children():
		child.queue_free()
	var metal := _mat(Color(0.075, 0.085, 0.09))
	var grip := _mat(Color(0.10, 0.075, 0.055))
	var detail := _mat(Color(0.23, 0.25, 0.24))
	if weapon_index == 0:
		_box(weapon_model, "PistolSlide", Vector3(0, 0, -0.16), Vector3(0.13, 0.12, 0.36), metal)
		_box(weapon_model, "PistolBarrel", Vector3(0, 0.005, -0.36), Vector3(0.055, 0.055, 0.10), detail)
		_box(weapon_model, "PistolGrip", Vector3(0, -0.12, 0.015), Vector3(0.11, 0.22, 0.13), grip)
		_box(weapon_model, "PistolSight", Vector3(0, 0.075, -0.15), Vector3(0.035, 0.025, 0.06), detail)
	else:
		_box(weapon_model, "RifleBody", Vector3(0, 0, -0.24), Vector3(0.15, 0.16, 0.56), metal)
		_box(weapon_model, "RifleBarrel", Vector3(0, 0.015, -0.62), Vector3(0.055, 0.055, 0.28), metal)
		_box(weapon_model, "RifleStock", Vector3(0, -0.02, 0.13), Vector3(0.12, 0.13, 0.28), grip)
		_box(weapon_model, "RifleMagazine", Vector3(0, -0.17, -0.20), Vector3(0.10, 0.26, 0.13), grip)
		_box(weapon_model, "RifleSight", Vector3(0, 0.105, -0.22), Vector3(0.045, 0.04, 0.10), detail)

func switch_weapon() -> void:
	if reload_left > 0.0:
		return
	fire_held = false
	weapon_index = 1 - weapon_index
	_refresh_weapon_model()
	_update_hud()

func fire() -> void:
	if reload_left > 0.0 or fire_cooldown > 0.0:
		return
	if ammo[weapon_index] <= 0:
		start_reload()
		return
	ammo[weapon_index] -= 1
	fire_cooldown = fire_delay[weapon_index]
	if is_instance_valid(camera):
		var origin := camera.global_position
		var endpoint := origin + (-camera.global_transform.basis.z * 100.0)
		var query := PhysicsRayQueryParameters3D.create(origin, endpoint)
		query.collision_mask = 3
		query.exclude = [player.get_rid()]
		var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var target = hit.get("collider")
			if is_instance_valid(target) and target.has_method("take_damage"):
				target.take_damage(damage[weapon_index])
	_update_hud()

func start_reload() -> void:
	if reload_left > 0.0 or ammo[weapon_index] >= magazine_size[weapon_index] or reserve[weapon_index] <= 0:
		return
	fire_held = false
	reload_left = reload_time[weapon_index]
	_update_hud()

func _finish_reload() -> void:
	var needed: int = magazine_size[weapon_index] - ammo[weapon_index]
	var loaded: int = mini(needed, reserve[weapon_index])
	ammo[weapon_index] += loaded
	reserve[weapon_index] -= loaded
	_update_hud()

func _update_hud() -> void:
	if not is_instance_valid(hud):
		return
	var label := "PISTOLA" if weapon_index == 0 else "RIFLE"
	var status := "  RECARREGANDO..." if reload_left > 0.0 else ""
	hud.set_ammo_text("%s  %d / %d%s" % [label, ammo[weapon_index], reserve[weapon_index], status])
