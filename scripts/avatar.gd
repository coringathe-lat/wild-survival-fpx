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

static func skin() -> StandardMaterial3D:
	return Creatures.flat(Color(0.58, 0.4, 0.3), 0.65)

static func fabric(color: Color) -> StandardMaterial3D:
	var m := Creatures.flat(color, 0.95)
	m.albedo_texture = load("res://textures/cloth_cor.png")
	m.albedo_color = color
	m.normal_enabled = true
	m.normal_texture = load("res://textures/cloth_normal.png")
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(3, 3, 3)
	return m

func _ready() -> void:
	var skin_mat := skin()
	var jacket := fabric(Color(0.75, 0.85, 0.65))
	var pants := fabric(Color(0.85, 0.65, 0.45))
	pants.albedo_color = Color(0.7, 0.52, 0.4)
	var leather := Creatures.flat(Color(0.16, 0.1, 0.06), 0.6)
	var hair := Creatures.flat(Color(0.09, 0.055, 0.03), 0.8)
	hips.position.y = 0.92
	add_child(hips)
	Creatures.part(hips, "h_torso", jacket)
	var head := _joint(hips, Vector3(0, 0.58, 0))
	Creatures.part(head, "h_cabeca", skin_mat)
	Creatures.part(head, "h_cabelo", hair)
	for side: float in [-1.0, 1.0]:
		_box(head, Vector3(0.022, 0.012, 0.01), Vector3(side * 0.035, 0.125, -0.093), Creatures.flat(Color(0.06, 0.04, 0.03), 0.2))
		_box(head, Vector3(0.038, 0.009, 0.012), Vector3(side * 0.036, 0.145, -0.092), hair)
		# alças da mochila
		_box(hips, Vector3(0.045, 0.36, 0.025), Vector3(side * 0.11, 0.33, -0.14), leather)
	_box(hips, Vector3(0.31, 0.4, 0.17), Vector3(0, 0.3, 0.23), fabric(Color(1.0, 0.72, 0.4)))
	_box(hips, Vector3(0.22, 0.17, 0.06), Vector3(0, 0.22, 0.33), leather)
	_box(hips, Vector3(0.38, 0.11, 0.13), Vector3(0, 0.55, 0.22), fabric(Color(0.55, 0.65, 0.5)))
	_box(hips, Vector3(0.31, 0.055, 0.235), Vector3(0, 0.02, 0), leather)
	for side: float in [-1.0, 1.0]:
		var arm := _joint(hips, Vector3(side * 0.235, 0.47, 0))
		Creatures.part(arm, "h_braco", jacket)
		var elbow := _joint(arm, Vector3(0, -0.29, 0))
		Creatures.part(elbow, "h_antebraco", jacket)
		Creatures.part(elbow, "h_mao", skin_mat)
		arms.append(arm)
		elbows.append(elbow)
		var leg := _joint(hips, Vector3(side * 0.1, -0.02, 0))
		Creatures.part(leg, "h_coxa", pants)
		var knee := _joint(leg, Vector3(0, -0.43, 0))
		Creatures.part(knee, "h_canela", pants)
		Creatures.part(knee, "h_bota", leather)
		legs.append(leg)
		knees.append(knee)

func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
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
