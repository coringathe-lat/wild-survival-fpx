class_name Creatures

# Monta os animais a partir das peças modeladas em models/criaturas.
const EYE := Color(0.03, 0.02, 0.015)

static var _info: Dictionary = {}
static var _materials: Dictionary = {}

static func info() -> Dictionary:
	if _info.is_empty():
		_info = JSON.parse_string(FileAccess.get_file_as_string("res://models/criaturas/info.json"))
	return _info

static func flat(color: Color, rough: float = 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m

static func coat(species: String) -> StandardMaterial3D:
	if not _materials.has(species):
		var m := flat(Color.WHITE, 0.92)
		m.albedo_texture = load("res://textures/criaturas/%s_cor.png" % species)
		m.normal_enabled = true
		m.normal_texture = load("res://textures/criaturas/%s_normal.png" % species)
		_materials[species] = m
	return _materials[species]

static func part(parent: Node3D, mesh_name: String, mat: Material, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://models/criaturas/%s.obj" % mesh_name) as Mesh
	mi.material_override = mat
	mi.position = pos
	mi.visibility_range_end = 90.0
	parent.add_child(mi)
	return mi

static func _ball(parent: Node3D, r: float, pos: Vector3, color: Color, rough: float) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 8
	s.rings = 4
	mi.mesh = s
	mi.material_override = flat(color, rough)
	mi.position = pos
	mi.visibility_range_end = 30.0
	parent.add_child(mi)

# O animal olha para -Z. Pernas: "perna0".."perna3"; asas: "asa0" e "asa1".
static func build(species: String) -> Node3D:
	var root := Node3D.new()
	var mat := coat(species)
	if species == "ave":
		part(root, "ave_corpo", mat)
		for i in 2:
			var pivot := Node3D.new()
			pivot.name = "asa%d" % i
			root.add_child(pivot)
			var wing := part(pivot, "ave_asa", mat)
			if i == 0:
				wing.rotation.y = PI
		for side: float in [-1.0, 1.0]:
			_ball(root, 0.009, Vector3(side * 0.047, 0.075, -0.165), EYE, 0.1)
		return root
	var d: Dictionary = info()[species]
	part(root, species + "_corpo", mat)
	for i in 4:
		var tag := "frente" if i < 2 else "tras"
		var hip: Array = d.quadril[tag]
		var pivot := Node3D.new()
		pivot.name = "perna%d" % i
		pivot.position = Vector3(float(hip[0]) * (-1.0 if i % 2 == 0 else 1.0), float(hip[1]), float(hip[2]))
		root.add_child(pivot)
		part(pivot, species + "_perna_" + tag, mat)
	var eye: Array = d.olho
	for side: float in [-1.0, 1.0]:
		_ball(root, float(d.olho_r), Vector3(float(eye[0]) * side, eye[1], eye[2]), EYE, 0.05)
	var nose: Array = d.focinho
	_ball(root, float(d.focinho_r), Vector3(0, nose[1], nose[2]), EYE, 0.4)
	if species == "veado":
		part(root, "veado_galhada", flat(Color(0.66, 0.56, 0.4), 0.7))
	return root
