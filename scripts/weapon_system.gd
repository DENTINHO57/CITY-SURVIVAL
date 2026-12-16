extends Node
## Simple test weapon system: pistol and rifle, ammo, reload and center-screen ray hits.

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
var weapon_model: Node3D

func setup(owner: CharacterBody3D, controls) -> void:
	player = owner
	hud = controls
	hud.fire_pressed.connect(fire)
	hud.reload_pressed.connect(start_reload)
	hud.weapon_switch_pressed.connect(switch_weapon)
	_build_weapon_model()
	_update_hud()

func _process(delta: float) -> void:
	if fire_cooldown > 0.0:
		fire_cooldown -= delta
	if reload_left > 0.0:
		reload_left -= delta
		if reload_left <= 0.0:
			_finish_reload()

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.72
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
	weapon_model = Node3D.new()
	weapon_model.name = "TestWeaponModel"
	weapon_model.position = Vector3(0.42, 1.22, -0.42)
	player.add_child(weapon_model)
	_refresh_weapon_model()

func _refresh_weapon_model() -> void:
	for child in weapon_model.get_children():
		child.queue_free()
	var metal := _mat(Color(0.075, 0.085, 0.09))
	var grip := _mat(Color(0.10, 0.075, 0.055))
	if weapon_index == 0:
		_box(weapon_model, "PistolSlide", Vector3(0, 0, -0.20), Vector3(0.13, 0.12, 0.42), metal)
		_box(weapon_model, "PistolGrip", Vector3(0, -0.12, -0.04), Vector3(0.11, 0.22, 0.13), grip)
	else:
		_box(weapon_model, "RifleBody", Vector3(0, 0, -0.28), Vector3(0.15, 0.16, 0.65), metal)
		_box(weapon_model, "RifleBarrel", Vector3(0, 0.015, -0.72), Vector3(0.055, 0.055, 0.55), metal)
		_box(weapon_model, "RifleStock", Vector3(0, -0.02, 0.16), Vector3(0.12, 0.13, 0.32), grip)
		_box(weapon_model, "RifleMagazine", Vector3(0, -0.17, -0.22), Vector3(0.10, 0.26, 0.13), grip)

func switch_weapon() -> void:
	if reload_left > 0.0:
		return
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
	var camera := player.get_node_or_null("SpringArm3D/Camera3D") as Camera3D
	if camera:
		var origin := camera.global_position
		var endpoint := origin + (-camera.global_transform.basis.z * 85.0)
		var query := PhysicsRayQueryParameters3D.create(origin, endpoint, 2)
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
