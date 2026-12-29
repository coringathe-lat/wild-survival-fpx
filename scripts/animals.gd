class_name Animals
extends Node3D

# IA por máquina de estados: parado, andando, descansando, fugindo.
# Usa dois limites (começa a fugir perto, só para longe) para não ficar oscilando.
const TYPES: Dictionary = {
	"veado": {"n": 14, "tam": 1.0, "cor": Color(0.42, 0.27, 0.15), "anda": 1.2, "corre": 7.0, "susto": 11.0, "voa": false},
	"coelho": {"n": 24, "tam": 0.32, "cor": Color(0.5, 0.43, 0.34), "anda": 0.9, "corre": 6.0, "susto": 7.0, "voa": false},
	"esquilo": {"n": 14, "tam": 0.22, "cor": Color(0.45, 0.2, 0.08), "anda": 1.0, "corre": 4.5, "susto": 5.0, "voa": false},
	"ave": {"n": 26, "tam": 0.25, "cor": Color(0.1, 0.1, 0.13), "anda": 3.0, "corre": 8.0, "susto": 8.0, "voa": true},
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
			var body := Creatures.build(tipo)
			var pos := _random_point()
			body.position = pos
			add_child(body)
			list.append({"node": body, "tipo": tipo, "estado": "parado", "tempo": rng.randf_range(0.5, 4.0), "alvo": pos, "fase": rng.randf() * TAU, "morto": 0.0})
	for i in 4:
		var a := AudioStreamPlayer3D.new()
		a.stream = Sfx.chirp_stream()
		a.max_distance = 35.0
		a.name = "canto%d" % i
		add_child(a)

func _random_point() -> Vector3:
	for i in 40:
		var x := rng.randf_range(-112.0, 112.0)
		var z := rng.randf_range(-112.0, 112.0)
		var h := world.height(x, z)
		if h > 0.6 and Vector2(x, z).length() > 14.0:
			return Vector3(x, h, z)
	return Vector3(15, world.height(15, -15), -15)

func tick(delta: float, player_pos: Vector3, noisy: bool, night: bool) -> void:
	for a in list:
		var t: Dictionary = TYPES[a.tipo]
		var node := a.node as Node3D
		if float(a.morto) > 0.0:
			a.morto = float(a.morto) - delta
			if float(a.morto) <= 0.0:
				node.position = _random_point()
				a.alvo = node.position
				node.visible = true
			continue
		# longe demais: não precisa simular
		if Vector2(node.position.x - player_pos.x, node.position.z - player_pos.z).length() > 75.0:
			continue
		var flat := Vector2(node.position.x - player_pos.x, node.position.z - player_pos.z)
		var scare := float(t.susto) * (1.4 if noisy else 0.8)
		a.tempo = float(a.tempo) - delta
		a.fase = float(a.fase) + delta
		if flat.length() < scare and a.estado != "fugindo":
			a.estado = "fugindo"
			a.tempo = 3.0
		if a.estado == "fugindo":
			var away := flat.normalized() * 10.0
			a.alvo = Vector3(clampf(node.position.x + away.x, -112.0, 112.0), 0, clampf(node.position.z + away.y, -112.0, 112.0))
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
		var nx := clampf(node.position.x + step.x, -115.0, 115.0)
		var nz := clampf(node.position.z + step.y, -115.0, 115.0)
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

# Flecha: acerta o animal mais próximo dentro da mira. Devolve a espécie ou "".
func shoot(from: Vector3, dir: Vector3) -> String:
	var best: Dictionary = {}
	var best_d := 35.0
	for a in list:
		var node := a.node as Node3D
		if float(a.morto) > 0.0:
			continue
		var to := node.position + Vector3(0, float(TYPES[a.tipo].tam) * 0.6, 0) - from
		var d := to.length()
		if d < best_d and to.normalized().dot(dir) > cos(atan2(0.9, d)):
			best_d = d
			best = a
	if best.is_empty():
		return ""
	best.morto = 180.0
	(best.node as Node3D).visible = false
	return str(best.tipo)
