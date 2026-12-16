extends Node3D
## Lightweight stylized humanoid made from smooth low-poly pieces.
## Keeps the draw cost low for mobile while giving characters human proportions.

@export var infected: bool = false
@export var mutant: bool = false
@export var runner: bool = false

func _ready() -> void:
	_build()

func _mat(color: Color, roughness: float = 0.92) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material

func _piece(part_name: String, mesh: Mesh, pos: Vector3, part_scale: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var node := MeshInstance3D.new()
	node.name = part_name
	node.mesh = mesh
	node.position = pos
	node.scale = part_scale
	node.rotation = rot
	node.material_override = material
	add_child(node)

func _sphere(part_name: String, pos: Vector3, part_scale: Vector3, material: Material) -> void:
	_piece(part_name, SphereMesh.new(), pos, part_scale, material)

func _capsule(part_name: String, pos: Vector3, part_scale: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> void:
	_piece(part_name, CapsuleMesh.new(), pos, part_scale, material, rot)

func _build() -> void:
	var skin_color := Color(0.72, 0.61, 0.48)
	var shirt_color := Color(0.12, 0.24, 0.34)
	var pants_color := Color(0.12, 0.15, 0.19)
	var shoes_color := Color(0.055, 0.06, 0.065)
	if infected:
		skin_color = Color(0.43, 0.43, 0.35)
		shirt_color = Color(0.22, 0.18, 0.15)
		pants_color = Color(0.16, 0.15, 0.13)
		shoes_color = Color(0.07, 0.065, 0.055)
	if mutant:
		skin_color = Color(0.34, 0.27, 0.25)
		shirt_color = Color(0.25, 0.09, 0.10)
		pants_color = Color(0.12, 0.09, 0.10)
	if runner:
		shirt_color = Color(0.18, 0.20, 0.16)

	var skin := _mat(skin_color)
	var shirt := _mat(shirt_color)
	var pants := _mat(pants_color)
	var shoes := _mat(shoes_color)
	var dark := _mat(Color(0.035, 0.03, 0.028))
	var trim := _mat(Color(0.30, 0.25, 0.18) if infected else Color(0.28, 0.31, 0.34))
	var eye := _mat(Color(0.075, 0.025, 0.02) if infected else Color(0.12, 0.075, 0.045))
	var wound := _mat(Color(0.22, 0.045, 0.035))

	# Torso, chest, waist and clothing layers.
	_sphere("Torso", Vector3(0, 0.02, 0), Vector3(0.31, 0.39, 0.19), shirt)
	_sphere("Chest", Vector3(0, 0.22, -0.015), Vector3(0.34, 0.24, 0.20), shirt)
	_sphere("Waist", Vector3(0, -0.23, 0.005), Vector3(0.25, 0.17, 0.16), pants)
	_piece("Belt", BoxMesh.new(), Vector3(0, -0.22, -0.005), Vector3(0.43, 0.055, 0.34), dark)
	_piece("BeltBuckle", BoxMesh.new(), Vector3(0, -0.22, -0.18), Vector3(0.075, 0.065, 0.025), trim)
	_piece("LeftPocket", BoxMesh.new(), Vector3(-0.16, -0.26, -0.17), Vector3(0.11, 0.12, 0.025), trim)
	_piece("RightPocket", BoxMesh.new(), Vector3(0.16, -0.26, -0.17), Vector3(0.11, 0.12, 0.025), trim)

	# Neck, head and readable facial silhouette.
	_capsule("Neck", Vector3(0, 0.43, 0), Vector3(0.085, 0.12, 0.085), skin)
	_sphere("Head", Vector3(0, 0.64, -0.015), Vector3(0.17, 0.205, 0.16), skin)
	_sphere("EarLeft", Vector3(-0.17, 0.64, -0.01), Vector3(0.045, 0.07, 0.035), skin)
	_sphere("EarRight", Vector3(0.17, 0.64, -0.01), Vector3(0.045, 0.07, 0.035), skin)
	_sphere("Hair", Vector3(0, 0.79, 0.015), Vector3(0.175, 0.09, 0.17), dark if infected else trim)
	_sphere("EyeLeft", Vector3(-0.065, 0.67, -0.163), Vector3(0.025, 0.025, 0.014), eye)
	_sphere("EyeRight", Vector3(0.065, 0.67, -0.163), Vector3(0.025, 0.025, 0.014), eye)
	_sphere("Nose", Vector3(0, 0.615, -0.18), Vector3(0.035, 0.05, 0.035), skin)
	_piece("Mouth", BoxMesh.new(), Vector3(0, 0.545, -0.166), Vector3(0.075, 0.014, 0.012), dark)

	# Shoulders, sleeves, forearms and hands.
	for side in [-1.0, 1.0]:
		_sphere("Shoulder", Vector3(side * 0.32, 0.25, 0), Vector3(0.16, 0.16, 0.17), shirt)
		_capsule("UpperArm", Vector3(side * 0.40, 0.04, 0), Vector3(0.115, 0.25, 0.115), shirt, Vector3(0, 0, side * -0.10))
		_capsule("Forearm", Vector3(side * 0.43, -0.25, -0.005), Vector3(0.095, 0.22, 0.095), skin if infected else shirt, Vector3(0, 0, side * 0.06))
		_sphere("Hand", Vector3(side * 0.44, -0.43, -0.015), Vector3(0.085, 0.095, 0.07), skin)
		_capsule("Thigh", Vector3(side * 0.145, -0.43, 0), Vector3(0.145, 0.29, 0.145), pants)
		_capsule("Shin", Vector3(side * 0.15, -0.70, -0.005), Vector3(0.115, 0.22, 0.115), pants)
		_piece("Boot", BoxMesh.new(), Vector3(side * 0.15, -0.87, -0.055), Vector3(0.19, 0.12, 0.31), shoes)
		if not infected:
			_piece("SleeveStripe", BoxMesh.new(), Vector3(side * 0.405, 0.13, -0.105), Vector3(0.12, 0.035, 0.025), trim)

	# Small survival backpack and shoulder straps on the player.
	if not infected:
		_piece("Backpack", BoxMesh.new(), Vector3(0, 0.02, 0.22), Vector3(0.31, 0.42, 0.16), dark)
		_piece("BackpackTop", BoxMesh.new(), Vector3(0, 0.25, 0.23), Vector3(0.27, 0.12, 0.17), trim)
	else:
		# A few restrained discolorations make infected faces less toy-like.
		_sphere("OldWound", Vector3(0.11, 0.61, -0.17), Vector3(0.045, 0.035, 0.012), wound)
		_sphere("SkinMark", Vector3(-0.22, 0.10, -0.02), Vector3(0.025, 0.07, 0.025), wound)
