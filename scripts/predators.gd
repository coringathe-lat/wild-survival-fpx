class_name Predators
extends Node3D

# Lobos noturnos. Avisam com um uivo antes de atacar e fogem do fogo.
var world: World
var wolves: Array[Dictionary] = []
var howl := AudioStreamPlayer3D.new()
var howl_wait := 4.0

func setup(w: World, animals: Animals) -> void:
	world = w
	for i in 3:
		var body := animals._body("lobo", 0.85, Color(0.2, 0.2, 0.22))
		for side: float in [-1.0, 1.0]:
			var eye := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.025
			s.height = 0.05
			eye.mesh = s
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(1.0, 0.75, 0.1)
			eye.material_override = m
			eye.position = Vector3(side * 0.07, 0.92, -0.78)
			body.add_child(eye)
		body.visible = false
		add_child(body)
		wolves.append({"node": body, "vida": 3, "morto": false, "mordida": 0.0, "fase": float(i) * 2.0, "medo": 0.0})
	howl.stream = Sfx.howl_stream()
	howl.max_distance = 70.0
	howl.unit_size = 20.0
	add_child(howl)

func _spawn(wolf: Dictionary, player_pos: Vector3) -> void:
	for attempt in 20:
		var a := randf() * TAU
		var x := clampf(player_pos.x + cos(a) * 28.0, -48.0, 48.0)
		var z := clampf(player_pos.z + sin(a) * 28.0, -48.0, 48.0)
		var h := world.height(x, z)
		if h > 0.5 and Vector2(x - player_pos.x, z - player_pos.z).length() > 20.0:
			var node := wolf.node as Node3D
			node.position = Vector3(x, h, z)
			node.visible = true
			wolf.vida = 3
			return

# Devolve o dano causado ao jogador neste quadro.
func tick(delta: float, player_pos: Vector3, night: bool, safe: bool) -> float:
	var damage := 0.0
	howl_wait -= delta
	for w in wolves:
		var node := w.node as Node3D
		if not night:
			node.visible = false
			w.morto = false
			continue
		if w.morto:
			continue
		if not node.visible:
			if randf() < delta * 0.05:
				_spawn(w, player_pos)
			continue
		var flat := Vector2(player_pos.x - node.position.x, player_pos.z - node.position.z)
		var dist := flat.length()
		w.mordida = maxf(float(w.mordida) - delta, 0.0)
		w.medo = maxf(float(w.medo) - delta, 0.0)
		w.fase = float(w.fase) + delta
		var dir := flat.normalized()
		var speed := 3.6
		if safe or float(w.medo) > 0.0:
			dir = -dir
			speed = 4.5
			if dist > 26.0:
				speed = 0.0
		elif dist < 1.6:
			speed = 0.0
			if float(w.mordida) <= 0.0:
				w.mordida = 2.0
				damage += 9.0
		if howl_wait <= 0.0 and dist > 8.0:
			howl_wait = randf_range(9.0, 18.0)
			howl.position = node.position + Vector3(0, 1, 0)
			howl.play()
		var nx := node.position.x + dir.x * speed * delta
		var nz := node.position.z + dir.y * speed * delta
		if world.height(nx, nz) > 0.25 and absf(nx) < 50.0 and absf(nz) < 50.0:
			node.position = Vector3(nx, world.height(nx, nz), nz)
		node.rotation.y = lerp_angle(node.rotation.y, atan2(-dir.x, -dir.y), delta * 6.0)
		for i in 4:
			var swing := sin(float(w.fase) * speed * 3.0 + (0.0 if i == 0 or i == 3 else PI)) * 0.6 if speed > 0.0 else 0.0
			(node.get_node("perna%d" % i) as Node3D).rotation.x = swing
	return damage

# Golpe do jogador. Devolve "" se não havia lobo ao alcance, "ferido" ou "morto".
func hit(pos: Vector3, power: int) -> String:
	for w in wolves:
		var node := w.node as Node3D
		if node.visible and not w.morto and node.position.distance_to(pos) < 2.8:
			w.vida = int(w.vida) - power
			w.medo = 2.5
			if int(w.vida) <= 0:
				w.morto = true
				node.visible = false
				return "morto"
			return "ferido"
	return ""
