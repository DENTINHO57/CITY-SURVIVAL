extends Node3D
## Low-poly circling vulture used as a distant visual warning for nearby hordes.

var orbit_center := Vector3.ZERO
var orbit_radius := 9.0
var orbit_speed := 0.3
var _angle := 0.0
var _wing_time := 0.0
var _left_wing: MeshInstance3D
var _right_wing: MeshInstance3D

func _ready() -> void:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.075, 0.07, 0.06)
	dark.roughness = 0.9
	var body := MeshInstance3D.new()
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.22
	body_mesh.height = 0.55
	body.mesh = body_mesh
	body.scale = Vector3(0.8, 0.7, 1.4)
	body.material_override = dark
	add_child(body)
	_left_wing = _make_wing("LeftWing", Vector3(-0.32, 0.02, 0), dark)
	_right_wing = _make_wing("RightWing", Vector3(0.32, 0.02, 0), dark)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.11
	head_mesh.height = 0.20
	head.mesh = head_mesh
	head.position = Vector3(0, 0.02, -0.28)
	head.material_override = dark
	add_child(head)

func _make_wing(n: String, p: Vector3, mat: Material) -> MeshInstance3D:
	var wing := MeshInstance3D.new()
	wing.name = n
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.85, 0.045, 0.22)
	wing.mesh = mesh
	wing.position = p
	wing.material_override = mat
	add_child(wing)
	return wing

func _process(delta: float) -> void:
	_angle += orbit_speed * delta
	_wing_time += delta * 2.5
	global_position = orbit_center + Vector3(cos(_angle) * orbit_radius, sin(_wing_time) * 0.8, sin(_angle) * orbit_radius)
	look_at(global_position + Vector3(-sin(_angle) * orbit_speed, 0, cos(_angle) * orbit_speed), Vector3.UP)
	var flap := sin(_wing_time) * 0.22
	_left_wing.rotation.z = flap
	_right_wing.rotation.z = -flap
