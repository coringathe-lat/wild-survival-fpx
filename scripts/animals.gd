class_name Animals
extends Node3D

# IA por máquina de estados: parado, andando, descansando, fugindo.
# Usa dois limites (começa a fugir perto, só para longe) para não ficar oscilando.
const TYPES: Dictionary = {
	"veado": {"n": 6, "tam": 1.0, "cor": Color(0.42, 0.27, 0.15), "anda": 1.2, "corre": 7.0, "susto": 11.0, "voa": false},
	"coelho": {"n": 10, "tam": 0.32, "cor": Color(0.5, 0.43, 0.34), "anda": 0.9, "corre": 6.0, "susto": 7.0, "voa": false},
	"esquilo": {"n": 6, "tam": 0.22, "cor": Color(0.45, 0.2, 0.08), "anda": 1.0, "corre": 4.5, "susto": 5.0, "voa": false},
	"ave": {"n": 12, "tam": 0.25, "cor": Color(0.1, 0.1, 0.13), "anda": 3.0, "corre": 8.0, "susto": 8.0, "voa": true},
}

var world: World
var list: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()

func setup(w: World) -> void:
	world = w
	rng.seed = 99
	for tipo: String in TYPES:
		var t: Dictionary = TYPES[tipo]
		for i in int(t.n):
			var body := _body(tipo, float(t.tam), t.cor)
			var pos := _random_point()
			body.position = pos
			add_child(body)
			list.append({"node": body, "tipo": tipo, "estado": "parado", "tempo": rng.randf_range(0.5, 4.0), "alvo": pos, "fase": rng.randf() * TAU})
	for i in 4:
		var a := AudioStreamPlayer3D.new()
		a.stream = Sfx.chirp_stream()
		a.max_distance = 35.0
		a.name = "canto%d" % i
		add_child(a)

func _random_point() -> Vector3:
	for i in 40:
		var x := rng.randf_range(-48.0, 48.0)
		var z := rng.randf_range(-48.0, 48.0)
		var h := world.height(x, z)
		if h > 0.6 and Vector2(x, z).length() > 14.0:
			return Vector3(x, h, z)
	return Vector3(15, world.height(15, -15), -15)

func _part(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = color.lightened(0.5)
	m.albedo_texture = world.tex("fur", "albedo")
	m.normal_enabled = true
	m.normal_texture = world.tex("fur", "normal")
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(2.5, 2.5, 2.5)
	m.roughness = 0.95
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.visibility_range_end = 75.0
	parent.add_child(mi)
	return mi

func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	return c

# O animal olha para -Z.
func _body(tipo: String, s: float, color: Color) -> Node3D:
	var root := Node3D.new()
	if tipo == "ave":
		_part(root, _capsule(s * 0.25, s), color, Vector3.ZERO, Vector3(PI / 2.0, 0, 0))
		for side: float in [-1.0, 1.0]:
			var pivot := Node3D.new()
			pivot.name = "asa%d" % (0 if side < 0.0 else 1)
			root.add_child(pivot)
			var wing := BoxMesh.new()
			wing.size = Vector3(s * 1.2, s * 0.05, s * 0.45)
			_part(pivot, wing, color, Vector3(side * s * 0.7, 0, 0))
		return root
	var legs := s * 0.65 if tipo == "veado" or tipo == "lobo" else s * 0.35
	_part(root, _capsule(s * 0.27, s * 1.15), color, Vector3(0, legs + s * 0.2, 0), Vector3(PI / 2.0, 0, 0))
	var neck_up := s * 0.75 if tipo == "veado" else s * 0.4
	if tipo == "lobo":
		neck_up = s * 0.45
	_part(root, _capsule(s * 0.11, s * 0.6), color, Vector3(0, legs + s * 0.45, -s * 0.52), Vector3(-0.6, 0, 0))
	_part(root, _capsule(s * 0.14, s * 0.42), color.lightened(0.05), Vector3(0, legs + neck_up, -s * 0.72), Vector3(PI / 2.0, 0, 0))
	for side: float in [-1.0, 1.0]:
		var ear := s * 0.5 if tipo == "coelho" else s * 0.2
		_part(root, _capsule(s * 0.045, ear), color.darkened(0.2), Vector3(side * s * 0.1, legs + neck_up + ear * 0.6, -s * 0.66))
		if tipo == "veado":
			_part(root, _capsule(s * 0.02, s * 0.5), Color(0.75, 0.68, 0.52), Vector3(side * s * 0.2, legs + neck_up + s * 0.3, -s * 0.66), Vector3(0, 0, -side * 0.5))
	for i in 4:
		var pivot := Node3D.new()
		pivot.name = "perna%d" % i
		pivot.position = Vector3((-1.0 if i % 2 == 0 else 1.0) * s * 0.17, legs, (-1.0 if i < 2 else 1.0) * s * 0.35)
		root.add_child(pivot)
		_part(pivot, _capsule(s * 0.06, legs), color.darkened(0.15), Vector3(0, -legs * 0.5, 0))
	var tail := s * 0.7 if tipo == "esquilo" or tipo == "lobo" else s * 0.22
	_part(root, _capsule(s * 0.09, tail), color.lightened(0.25), Vector3(0, legs + s * 0.4, s * 0.6), Vector3(0.6, 0, 0))
	return root

func tick(delta: float, player_pos: Vector3, noisy: bool, night: bool) -> void:
	for a in list:
		var t: Dictionary = TYPES[a.tipo]
		var node := a.node as Node3D
		var flat := Vector2(node.position.x - player_pos.x, node.position.z - player_pos.z)
		var scare := float(t.susto) * (1.4 if noisy else 0.8)
		a.tempo = float(a.tempo) - delta
		a.fase = float(a.fase) + delta
		if flat.length() < scare and a.estado != "fugindo":
			a.estado = "fugindo"
			a.tempo = 3.0
		if a.estado == "fugindo":
			var away := flat.normalized() * 10.0
			a.alvo = Vector3(clampf(node.position.x + away.x, -48.0, 48.0), 0, clampf(node.position.z + away.y, -48.0, 48.0))
			if float(a.tempo) <= 0.0 and flat.length() > scare * 1.6:
				a.estado = "parado"
				a.tempo = 2.0
		elif float(a.tempo) <= 0.0:
			var roll := rng.randf()
			if roll < 0.5:
				a.estado = "andando"
				a.alvo = node.position + Vector3(rng.randf_range(-9, 9), 0, rng.randf_range(-9, 9))
			elif roll < 0.75 or night:
				a.estado = "descansando"
			else:
				a.estado = "parado"
			a.tempo = rng.randf_range(3.0, 8.0)
		_move(a, t, node, delta)
	if rng.randf() < delta * (0.02 if night else 0.35):
		var call_node := get_node("canto%d" % rng.randi_range(0, 3)) as AudioStreamPlayer3D
		call_node.position = player_pos + Vector3(rng.randf_range(-20, 20), 4, rng.randf_range(-20, 20))
		call_node.pitch_scale = rng.randf_range(0.8, 1.4)
		call_node.play()

func _move(a: Dictionary, t: Dictionary, node: Node3D, delta: float) -> void:
	var speed := 0.0
	if a.estado == "andando":
		speed = float(t.anda)
	elif a.estado == "fugindo":
		speed = float(t.corre)
	var target: Vector3 = a.alvo
	var to := Vector2(target.x - node.position.x, target.z - node.position.z)
	if to.length() < 0.5:
		speed = 0.0
	if speed > 0.0:
		var step := to.normalized() * speed * delta
		var nx := clampf(node.position.x + step.x, -49.0, 49.0)
		var nz := clampf(node.position.z + step.y, -49.0, 49.0)
		if t.voa or world.height(nx, nz) > 0.25:
			node.position.x = nx
			node.position.z = nz
			node.rotation.y = lerp_angle(node.rotation.y, atan2(-to.x, -to.y), delta * 6.0)
		else:
			a.alvo = node.position - Vector3(to.x, 0, to.y)
	var ground := world.height(node.position.x, node.position.z)
	var fase := float(a.fase)
	if t.voa:
		var lift := 5.0 if speed > 0.0 else 0.0
		node.position.y = move_toward(node.position.y, ground + lift + 0.1, delta * 4.0)
		var flap := sin(fase * 16.0) * 0.8 if node.position.y > ground + 0.4 else 0.0
		(node.get_node("asa0") as Node3D).rotation.z = flap
		(node.get_node("asa1") as Node3D).rotation.z = -flap
		return
	var sink := -float(t.tam) * 0.3 if a.estado == "descansando" else 0.0
	node.position.y = lerpf(node.position.y, ground + sink, delta * 8.0)
	for i in 4:
		var swing := sin(fase * speed * 4.0 + (0.0 if i == 0 or i == 3 else PI)) * 0.6 if speed > 0.0 else 0.0
		(node.get_node("perna%d" % i) as Node3D).rotation.x = swing
