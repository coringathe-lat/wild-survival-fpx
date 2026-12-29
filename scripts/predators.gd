class_name Predators
extends Node3D

# Lobos noturnos. Avisam com um uivo antes de atacar e fogem do fogo.
var world: World
var wolves: Array[Dictionary] = []
var howl := AudioStreamPlayer3D.new()
var howl_wait := 4.0

func setup(w: World) -> void:
	world = w
	for i in 6:
		var bear := i >= 4
		var body := Creatures.build("urso" if bear else "lobo")
		if not bear:
			var head: Array = Creatures.info().lobo.olho
			for side: float in [-1.0, 1.0]:
				var eye := MeshInstance3D.new()
				var ball := SphereMesh.new()
				ball.radius = 0.018
				ball.height = 0.036
				eye.mesh = ball
				var m := StandardMaterial3D.new()
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.albedo_color = Color(1.0, 0.75, 0.1)
				eye.material_override = m
				eye.position = Vector3(float(head[0]) * side * 1.05, head[1], float(head[2]) - 0.012)
				body.add_child(eye)
		body.visible = false
		add_child(body)
		wolves.append({"node": body, "vida": 8 if bear else 3, "morto": false, "mordida": 0.0, "fase": float(i) * 2.0, "medo": 0.0,
			"urso": bear, "casa": World.RUINS + Vector2(8.0 * (i - 4), 12.0)})
	howl.stream = Sfx.howl_stream()
	howl.max_distance = 70.0
	howl.unit_size = 20.0
	add_child(howl)

func _spawn(wolf: Dictionary, player_pos: Vector3) -> void:
	for attempt in 20:
		var a := randf() * TAU
		var x := clampf(player_pos.x + cos(a) * 28.0, -112.0, 112.0)
		var z := clampf(player_pos.z + sin(a) * 28.0, -112.0, 112.0)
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
		if w.urso:
			damage += _bear(w, delta, player_pos, safe)
			continue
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
		if world.height(nx, nz) > 0.25 and absf(nx) < 116.0 and absf(nz) < 116.0:
			node.position = Vector3(nx, world.height(nx, nz), nz)
		node.rotation.y = lerp_angle(node.rotation.y, atan2(-dir.x, -dir.y), delta * 6.0)
		for i in 4:
			var swing := sin(float(w.fase) * speed * 3.0 + (0.0 if i == 0 or i == 3 else PI)) * 0.6 if speed > 0.0 else 0.0
			(node.get_node("perna%d" % i) as Node3D).rotation.x = swing
	return damage

# O urso vive perto das ruínas, de dia e de noite.
func _bear(w: Dictionary, delta: float, player_pos: Vector3, safe: bool) -> float:
	var node := w.node as Node3D
	if w.morto:
		return 0.0
	var home: Vector2 = w.casa
	if not node.visible:
		node.position = Vector3(home.x, world.height(home.x, home.y), home.y)
		node.visible = true
	var flat := Vector2(player_pos.x - node.position.x, player_pos.z - node.position.z)
	var near := Vector2(player_pos.x, player_pos.z).distance_to(home) < 16.0 and not safe and float(w.medo) <= 0.0
	var goal := flat if near else home - Vector2(node.position.x, node.position.z)
	var speed := 4.2 if near else 1.0
	if goal.length() < 2.0:
		speed = 0.0
	w.mordida = maxf(float(w.mordida) - delta, 0.0)
	w.medo = maxf(float(w.medo) - delta, 0.0)
	w.fase = float(w.fase) + delta
	var dir := goal.normalized()
	if speed > 0.0:
		var nx := node.position.x + dir.x * speed * delta
		var nz := node.position.z + dir.y * speed * delta
		node.position = Vector3(nx, world.height(nx, nz), nz)
		node.rotation.y = lerp_angle(node.rotation.y, atan2(-dir.x, -dir.y), delta * 5.0)
	for i in 4:
		var swing := sin(float(w.fase) * speed * 2.5 + (0.0 if i == 0 or i == 3 else PI)) * 0.5 if speed > 0.0 else 0.0
		(node.get_node("perna%d" % i) as Node3D).rotation.x = swing
	if near and flat.length() < 2.2 and float(w.mordida) <= 0.0:
		w.mordida = 2.5
		return 18.0
	return 0.0

func _hurt(w: Dictionary, power: int) -> String:
	w.vida = int(w.vida) - power
	w.medo = 1.2 if w.urso else 2.5
	if int(w.vida) <= 0:
		w.morto = true
		(w.node as Node3D).visible = false
		return "urso" if w.urso else "morto"
	return "ferido"

# Golpe do jogador. Devolve "" se não havia fera ao alcance.
func hit(pos: Vector3, power: int) -> String:
	for w in wolves:
		var node := w.node as Node3D
		if node.visible and not w.morto and node.position.distance_to(pos) < 3.0:
			return _hurt(w, power)
	return ""

# Flecha.
func shoot(from: Vector3, dir: Vector3) -> String:
	for w in wolves:
		var node := w.node as Node3D
		var to := node.position + Vector3(0, 0.6, 0) - from
		if node.visible and not w.morto and to.length() < 35.0 and to.normalized().dot(dir) > cos(atan2(1.1, to.length())):
			return _hurt(w, 2)
	return ""
