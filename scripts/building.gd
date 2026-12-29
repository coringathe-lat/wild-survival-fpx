class_name Building
extends Node3D

# Construções com pré-visualização. Cada uma é montada por peças com textura PBR.
const NAMES: Dictionary = {
	"fogueira": "Fogueira", "barraca": "Barraca", "abrigo": "Abrigo", "cama": "Cama",
	"bau": "Caixa de armazenamento", "bancada": "Bancada de trabalho", "cabana": "Pequena cabana", "armadilha": "Armadilha", "radio": "Rádio de resgate",
}

var world: World
var placed: Array[Dictionary] = []
var ghost: Node3D
var ghost_type := ""
var ghost_turn := 0.0
var valid := false

func _part(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, solid: bool = false) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
		body.position = pos
		body.rotation = rot
		parent.add_child(body)

func make(tipo: String, solid: bool) -> Node3D:
	var n := Node3D.new()
	var wood := world.pbr("wood", Color(0.36, 0.24, 0.13), 1.0)
	var cloth := world.pbr("cloth", Color(0.13, 0.2, 0.12), 1.0)
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var leaf := world.pbr("leaves", Color(0.17, 0.27, 0.09), 0.8)
	match tipo:
		"fogueira":
			_part(n, Vector3(0.8, 0.12, 0.12), Vector3(0, 0.1, 0), wood)
			_part(n, Vector3(0.12, 0.12, 0.8), Vector3(0, 0.16, 0), wood)
		"armadilha":
			for i in 6:
				var a := i * TAU / 6.0
				_part(n, Vector3(0.05, 0.55, 0.05), Vector3(cos(a) * 0.35, 0.22, sin(a) * 0.35), wood, Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5))
			_part(n, Vector3(0.5, 0.04, 0.5), Vector3(0, 0.04, 0), leaf)
		"radio":
			_part(n, Vector3(0.9, 0.7, 0.5), Vector3(0, 0.35, 0), wood, Vector3.ZERO, solid)
			var metal := StandardMaterial3D.new()
			metal.albedo_color = Color(0.2, 0.25, 0.2)
			metal.metallic = 0.8
			metal.roughness = 0.35
			_part(n, Vector3(0.6, 0.35, 0.35), Vector3(0, 0.88, 0), metal)
			_part(n, Vector3(0.03, 1.8, 0.03), Vector3(0.22, 1.9, 0), metal)
			var red := StandardMaterial3D.new()
			red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			red.albedo_color = Color(1.0, 0.15, 0.1)
			_part(n, Vector3(0.09, 0.09, 0.09), Vector3(0.22, 2.83, 0), red)
		"barraca":
			_part(n, Vector3(0.05, 1.7, 2.3), Vector3(-0.6, 0.65, 0), cloth, Vector3(0, 0, -0.75), solid)
			_part(n, Vector3(0.05, 1.7, 2.3), Vector3(0.6, 0.65, 0), cloth, Vector3(0, 0, 0.75), solid)
			_part(n, Vector3(0.08, 0.08, 2.5), Vector3(0, 1.28, 0), wood)
		"abrigo":
			for x: float in [-1.1, 1.1]:
				_part(n, Vector3(0.14, 1.9, 0.14), Vector3(x, 0.95, -0.7), wood, Vector3.ZERO, solid)
				_part(n, Vector3(0.14, 1.2, 0.14), Vector3(x, 0.6, 0.7), wood, Vector3.ZERO, solid)
			_part(n, Vector3(2.6, 0.12, 2.0), Vector3(0, 1.62, 0), leaf, Vector3(0.45, 0, 0))
		"cama":
			_part(n, Vector3(1.0, 0.18, 2.0), Vector3(0, 0.12, 0), wood)
			_part(n, Vector3(0.9, 0.14, 1.9), Vector3(0, 0.28, 0), leaf)
			_part(n, Vector3(0.6, 0.12, 0.35), Vector3(0, 0.4, -0.7), cloth)
		"bau":
			_part(n, Vector3(0.9, 0.5, 0.55), Vector3(0, 0.25, 0), wood, Vector3.ZERO, solid)
			_part(n, Vector3(0.96, 0.12, 0.6), Vector3(0, 0.56, 0), wood)
		"bancada":
			_part(n, Vector3(1.6, 0.12, 0.8), Vector3(0, 0.92, 0), wood, Vector3.ZERO, solid)
			for x: float in [-0.7, 0.7]:
				for z: float in [-0.3, 0.3]:
					_part(n, Vector3(0.1, 0.9, 0.1), Vector3(x, 0.45, z), wood)
		"cabana":
			_part(n, Vector3(4.0, 0.12, 4.0), Vector3(0, 0.02, 0), wood)
			for i in 9:
				var y := 0.2 + i * 0.27
				_part(n, Vector3(4.0, 0.25, 0.22), Vector3(0, y, -2.0), wood, Vector3.ZERO, solid)
				_part(n, Vector3(0.22, 0.25, 4.0), Vector3(-2.0, y, 0), wood, Vector3.ZERO, solid)
				_part(n, Vector3(0.22, 0.25, 4.0), Vector3(2.0, y, 0), wood, Vector3.ZERO, solid)
				for x: float in [-1.35, 1.35]:
					_part(n, Vector3(1.3, 0.25, 0.22), Vector3(x, y, 2.0), wood, Vector3.ZERO, solid)
			for side: float in [-1.0, 1.0]:
				_part(n, Vector3(2.6, 0.12, 4.5), Vector3(side * 1.1, 3.05, 0), wood, Vector3(0, 0, -side * 0.5))
	return n

func _tint(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for c in node.get_children():
		_tint(c, mat)

func start(tipo: String) -> void:
	cancel()
	ghost_type = tipo
	ghost_turn = 0.0
	ghost = make(tipo, false)
	add_child(ghost)

func cancel() -> void:
	if ghost:
		ghost.queue_free()
		ghost = null

func update_ghost(player: Node3D) -> void:
	if ghost == null:
		return
	var dist := 5.0 if ghost_type == "cabana" else 2.6
	var p := player.global_position - player.global_transform.basis.z * dist
	p.y = world.height(p.x, p.z)
	ghost.position = p
	ghost.rotation.y = player.rotation.y + ghost_turn
	var r := 2.0 if ghost_type == "cabana" else 0.8
	var slope := 0.0
	for o: Vector2 in [Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		slope = maxf(slope, absf(world.height(p.x + o.x, p.z + o.y) - p.y))
	valid = p.y > 0.3 and slope < (0.7 if ghost_type == "cabana" else 0.5) and absf(p.x) < 118.0 and absf(p.z) < 118.0
	for s in placed:
		var other := s.node as Node3D
		if other.position.distance_to(p) < r + 0.6:
			valid = false
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.2, 1.0, 0.35, 0.45) if valid else Color(1.0, 0.2, 0.15, 0.45)
	_tint(ghost, m)

func add(tipo: String, pos: Vector3, turn: float, items: Dictionary = {}) -> void:
	var node: Node3D
	if tipo == "fogueira":
		node = world.add_campfire(pos)
	else:
		node = make(tipo, true)
		node.position = Vector3(pos.x, world.height(pos.x, pos.z), pos.z)
		node.rotation.y = turn
		add_child(node)
	placed.append({"node": node, "tipo": tipo, "itens": items.duplicate()})

func nearest(pos: Vector3, tipos: Array, reach: float = 3.0) -> Dictionary:
	for s in placed:
		if tipos.has(s.tipo) and (s.node as Node3D).position.distance_to(pos) < reach:
			return s
	return {}

func to_array() -> Array:
	var out: Array = []
	for s in placed:
		var n := s.node as Node3D
		out.append({"tipo": s.tipo, "x": n.position.x, "z": n.position.z, "giro": n.rotation.y, "itens": s.itens})
	return out

# As armadilhas pegam caça depois de um tempo.
func tick(delta: float) -> void:
	for s in placed:
		if s.tipo == "armadilha" and int(s.itens.get("carne", 0)) == 0:
			s.itens["tempo"] = float(s.itens.get("tempo", 0.0)) + delta
			if float(s.itens["tempo"]) > 120.0:
				s.itens["carne"] = 1
				s.itens["tempo"] = 0.0
