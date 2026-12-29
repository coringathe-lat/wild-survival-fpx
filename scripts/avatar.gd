class_name Avatar
extends Node3D

# Personagem visível na câmera em terceira pessoa, com membros articulados.
var hips := Node3D.new()
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var knees: Array[Node3D] = []
var elbows: Array[Node3D] = []
var phase := 0.0
var action := 0.0

func _ready() -> void:
	var skin := Color(0.55, 0.38, 0.28)
	var jacket := Color(0.14, 0.22, 0.14)
	var pants := Color(0.16, 0.13, 0.1)
	var boot := Color(0.07, 0.05, 0.04)
	hips.position.y = 0.92
	add_child(hips)
	_capsule(hips, 0.17, 0.66, Vector3(0, 0.3, 0), jacket)
	_capsule(hips, 0.15, 0.3, Vector3(0, 0.0, 0), pants)
	_capsule(hips, 0.06, 0.16, Vector3(0, 0.66, 0), skin)
	_ball(hips, 0.13, Vector3(0, 0.8, 0), skin)
	_ball(hips, 0.135, Vector3(0, 0.85, 0.02), Color(0.12, 0.08, 0.05))
	_box(hips, Vector3(0.3, 0.42, 0.18), Vector3(0, 0.34, 0.23), Color(0.28, 0.2, 0.1))
	_box(hips, Vector3(0.24, 0.12, 0.2), Vector3(0, 0.6, 0.23), Color(0.2, 0.26, 0.16))
	for side: float in [-1.0, 1.0]:
		var arm := _joint(hips, Vector3(side * 0.24, 0.5, 0))
		_capsule(arm, 0.062, 0.34, Vector3(0, -0.14, 0), jacket)
		var elbow := _joint(arm, Vector3(0, -0.29, 0))
		_capsule(elbow, 0.05, 0.3, Vector3(0, -0.12, 0), jacket)
		_ball(elbow, 0.05, Vector3(0, -0.29, 0), skin)
		arms.append(arm)
		elbows.append(elbow)
		var leg := _joint(hips, Vector3(side * 0.1, -0.02, 0))
		_capsule(leg, 0.085, 0.48, Vector3(0, -0.21, 0), pants)
		var knee := _joint(leg, Vector3(0, -0.43, 0))
		_capsule(knee, 0.068, 0.46, Vector3(0, -0.2, 0), pants)
		_box(knee, Vector3(0.13, 0.11, 0.26), Vector3(0, -0.43, -0.05), boot)
		legs.append(leg)
		knees.append(knee)

func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

func _add(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)

func _capsule(parent: Node3D, r: float, h: float, pos: Vector3, color: Color) -> void:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	_add(parent, c, pos, color)

func _ball(parent: Node3D, r: float, pos: Vector3, color: Color) -> void:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	_add(parent, s, pos, color)

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var b := BoxMesh.new()
	b.size = size
	_add(parent, b, pos, color)

func act() -> void:
	action = 0.6

func animate(delta: float, speed: float, crouch: bool, swimming: bool, airborne: bool) -> void:
	action = maxf(action - delta, 0.0)
	phase += delta * (5.0 if swimming else maxf(speed, 0.6) * 2.2)
	var amp := clampf(speed / 6.0, 0.0, 1.0) * 1.1
	var hip_y := 0.92
	var lean := -0.25 * clampf((speed - 3.5) / 2.5, 0.0, 1.0)
	if crouch:
		hip_y = 0.62
		lean = -0.45
	if swimming:
		lean = -1.25
		amp = 0.5
	hips.position.y = lerpf(hips.position.y, hip_y + absf(sin(phase)) * amp * 0.05, delta * 12.0)
	hips.rotation.x = lerpf(hips.rotation.x, lean, delta * 8.0)
	for i in 2:
		var s := sin(phase + i * PI)
		var leg_x := s * amp * 0.8
		var knee_x := -maxf(cos(phase + i * PI), 0.0) * amp
		var arm_x := -s * amp * 0.7
		var elbow_x := 0.25 + amp * 0.6
		if crouch:
			leg_x += 1.1
			knee_x -= 1.6
		if airborne and not swimming:
			leg_x = 0.5 - i * 0.7
			knee_x = -0.9
			arm_x = 0.6
		if swimming:
			arm_x = 1.5 + sin(phase + i * PI) * 1.4
			leg_x = s * 0.4
		if action > 0.0 and i == 1:
			arm_x = 1.2 + sin(action * 16.0) * 0.8
			elbow_x = 0.6
		legs[i].rotation.x = leg_x
		knees[i].rotation.x = knee_x
		arms[i].rotation.x = arm_x
		elbows[i].rotation.x = elbow_x
