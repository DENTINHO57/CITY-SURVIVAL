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
var view_model: Node3D
var left_view_arm: MeshInstance3D
var left_view_hand: MeshInstance3D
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

func _make_view_arm(part_name: String, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var arm := MeshInstance3D.new()
	arm.name = part_name
	var capsule := CapsuleMesh.new()
	capsule.radius = dimensions.x
	capsule.height = dimensions.y
	arm.mesh = capsule
	arm.material_override = _mat(color)
	view_model.add_child(arm)
	return arm

func _make_view_hand(part_name: String, position: Vector3, color: Color) -> MeshInstance3D:
	var hand := MeshInstance3D.new()
	hand.name = part_name
	var sphere := SphereMesh.new()
	sphere.radius = 0.105
	sphere.height = 0.21
	hand.mesh = sphere
	hand.position = position
	hand.material_override = _mat(color)
	view_model.add_child(hand)
	return hand

func _build_weapon_model() -> void:
	if not is_instance_valid(camera):
		push_warning("Weapon system: Camera3D not found under SpringArm3D.")
		return

	# First-person arms and equipment are children of the camera, so they stay
	# in view while the camera aims independently at the world.
	view_model = Node3D.new()
	view_model.name = "FirstPersonHandsAndWeapon"
	camera.add_child(view_model)

	var sleeve_color := Color(0.16, 0.22, 0.24)
	var glove_color := Color(0.055, 0.06, 0.055)
	var right_arm := _make_view_arm("RightForearm", Vector3(0.095, 0.68, 0.0), sleeve_color)
	right_arm.position = Vector3(0.34, -0.46, -0.48)
	right_arm.rotation.z = deg_to_rad(28.0)
	_make_view_hand("RightHand", Vector3(0.25, -0.30, -0.76), glove_color)

	left_view_arm = _make_view_arm("LeftForearm", Vector3(0.095, 0.68, 0.0), sleeve_color)
	left_view_hand = _make_view_hand("LeftHand", Vector3(-0.38, -0.55, -0.58), glove_color)

	weapon_model = Node3D.new()
	weapon_model.name = "VisibleWeapon"
	view_model.add_child(weapon_model)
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
		# Pistol: right hand only. The left hand remains free for a torch/item.
		weapon_model.position = Vector3(0.25, -0.30, -0.78)
		weapon_model.rotation = Vector3(deg_to_rad(-5.0), 0.0, 0.0)
		left_view_arm.position = Vector3(-0.38, -0.53, -0.48)
		left_view_arm.rotation.z = deg_to_rad(-28.0)
		left_view_hand.position = Vector3(-0.38, -0.55, -0.58)
		_box(weapon_model, "PistolSlide", Vector3(0, 0, -0.16), Vector3(0.13, 0.12, 0.36), metal)
		_box(weapon_model, "PistolBarrel", Vector3(0, 0.005, -0.36), Vector3(0.055, 0.055, 0.10), detail)
		_box(weapon_model, "PistolGrip", Vector3(0, -0.12, 0.015), Vector3(0.11, 0.22, 0.13), grip)
		_box(weapon_model, "PistolSight", Vector3(0, 0.075, -0.15), Vector3(0.035, 0.025, 0.06), detail)
	else:
		# Rifle: right hand on the grip and left hand supporting the fore-end.
		weapon_model.position = Vector3(0.13, -0.34, -0.82)
		weapon_model.rotation = Vector3(deg_to_rad(-2.0), 0.0, 0.0)
		left_view_arm.position = Vector3(-0.20, -0.43, -0.98)
		left_view_arm.rotation.z = deg_to_rad(-42.0)
		left_view_hand.position = Vector3(-0.015, -0.31, -1.27)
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
