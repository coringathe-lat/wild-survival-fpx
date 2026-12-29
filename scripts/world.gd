class_name World
extends Node3D

const SIZE := 257
const HALF := 128.0
const WATER_Y := 0.0
const LAKE := Vector2(22.0, 18.0)
const CABIN := Vector2(-38.0, -30.0)
const CAVE := Vector2(36.0, -36.0)
const CAMP := Vector2(-35.0, 32.0)
const FALLS_Z := -44.0
const PLANE := Vector2(20.0, -12.0)
const TOWER := Vector2(72.0, -74.0)
const RUINS := Vector2(-78.0, 70.0)
const LAKE2 := Vector2(72.0, 58.0)
const SITES: Array = [CABIN, CAVE, CAMP, PLANE, TOWER, RUINS]

var manifest: Dictionary = {}
var heights := PackedFloat32Array()
var resources: Array[Dictionary] = []
var fires: Array[Node3D] = []
var terrain_mat: ShaderMaterial
var foliage_mat: ShaderMaterial
var chips: CPUParticles3D
var parts: Dictionary = {}
var crates: Dictionary = {}
const PARTS: Dictionary = {"bateria": CABIN + Vector2(-1.0, 0.0), "antena": CAVE + Vector2(0.0, -2.5), "placa": CAMP + Vector2(0.0, 1.6)}
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()

func build(density: float) -> void:
	rng.seed = 2026
	noise.seed = 2026
	noise.frequency = 0.025
	# texturas do projeto primeiro; as baixadas na geração do APK substituem por papel
	manifest = {"textures": {}, "models": {}}
	for path: String in ["res://textures/manifest.json", "res://assets/manifest.json"]:
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary:
				(manifest.textures as Dictionary).merge(parsed.get("textures", {}), true)
				(manifest.models as Dictionary).merge(parsed.get("models", {}), true)
	_terrain()
	_water()
	_trees()
	_grass(density)
	_props()
	_landmarks()

func _river_x(z: float) -> float:
	return -18.0 + sin(z * 0.07) * 9.0

func _path_amount(x: float, z: float) -> float:
	var a := absf(z - sin(x * 0.08) * 7.0)
	var b := absf(x - 6.0 - sin(z * 0.1) * 5.0)
	return 1.0 - smoothstep(0.8, 2.6, minf(a, b))

func _height_at_grid(x: float, z: float) -> float:
	var h := 2.0 + noise.get_noise_2d(x, z) * 4.0
	var river := 1.0 - smoothstep(2.0, 7.0, absf(x - _river_x(z)))
	h = lerpf(h, -1.2, river)
	var lake := 1.0 - smoothstep(9.0, 17.0, Vector2(x, z).distance_to(LAKE))
	h = lerpf(h, -2.0, lake)
	var lake2 := 1.0 - smoothstep(13.0, 24.0, Vector2(x, z).distance_to(LAKE2))
	h = lerpf(h, -2.2, lake2)
	for site: Vector2 in SITES:
		h = lerpf(h, 1.6, 1.0 - smoothstep(6.0, 11.0, Vector2(x, z).distance_to(site)))
	# borda montanhosa: limite físico do mapa
	var edge := smoothstep(116.0, 127.0, maxf(absf(x), absf(z)))
	return h + edge * 14.0

func height(x: float, z: float) -> float:
	var gx := clampf(x + HALF, 0.0, SIZE - 1.001)
	var gz := clampf(z + HALF, 0.0, SIZE - 1.001)
	var ix := int(gx)
	var iz := int(gz)
	var fx := gx - ix
	var fz := gz - iz
	var top := lerpf(heights[iz * SIZE + ix], heights[iz * SIZE + ix + 1], fx)
	var bottom := lerpf(heights[(iz + 1) * SIZE + ix], heights[(iz + 1) * SIZE + ix + 1], fx)
	return lerpf(top, bottom, fz)

func tex(role: String, key: String) -> Texture2D:
	var t: Dictionary = manifest.get("textures", {}).get(role, {})
	if t.has(key):
		return load(t[key]) as Texture2D
	return null

func _flat(color: Color) -> Texture2D:
	var img := Image.create(4, 4, false, Image.FORMAT_RGB8)
	img.fill(color)
	return ImageTexture.create_from_image(img)

func _terrain() -> void:
	heights.resize(SIZE * SIZE)
	for z in SIZE:
		for x in SIZE:
			heights[z * SIZE + x] = _height_at_grid(x - HALF, z - HALF)
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = load("res://shaders/terrain.gdshader")
	var fallback := {"grass": Color(0.2, 0.3, 0.1), "dirt": Color(0.35, 0.25, 0.16), "rock": Color(0.35, 0.35, 0.33), "sand": Color(0.6, 0.52, 0.36), "mud": Color(0.2, 0.15, 0.1)}
	for role: String in fallback:
		var t := tex(role, "albedo")
		terrain_mat.set_shader_parameter(role + "_tex", t if t else _flat(fallback[role]))
	var n := tex("grass", "normal")
	if n:
		terrain_mat.set_shader_parameter("grass_normal", n)
	for cz in 4:
		for cx in 4:
			_terrain_chunk(cx * 64, cz * 64, 64)

	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var hm := HeightMapShape3D.new()
	hm.map_width = SIZE
	hm.map_depth = SIZE
	hm.map_data = heights
	shape.shape = hm
	body.add_child(shape)
	add_child(body)
	# paredes invisíveis
	for d: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var wall := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2 if d.x != 0 else 258, 60, 2 if d.z != 0 else 258)
		cs.shape = box
		wall.add_child(cs)
		wall.position = d * 126.0
		add_child(wall)

func _terrain_chunk(ox: int, oz: int, cells: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var row := cells + 1
	for z in row:
		for x in row:
			var gx := ox + x
			var gz := oz + z
			var wx := gx - HALF
			var wz := gz - HALF
			# normal calculada pela grade inteira, sem emenda entre blocos
			var left := heights[gz * SIZE + maxi(gx - 1, 0)]
			var right := heights[gz * SIZE + mini(gx + 1, SIZE - 1)]
			var up := heights[maxi(gz - 1, 0) * SIZE + gx]
			var down := heights[mini(gz + 1, SIZE - 1) * SIZE + gx]
			st.set_normal(Vector3(left - right, 2.0, up - down).normalized())
			st.set_color(Color(_path_amount(wx, wz), 0, 0))
			st.set_uv(Vector2(gx, gz) * 0.28)
			st.add_vertex(Vector3(wx, heights[gz * SIZE + gx], wz))
	for z in cells:
		for x in cells:
			var i := z * row + x
			for idx in [i, i + 1, i + row, i + 1, i + row + 1, i + row]:
				st.add_index(idx)
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = terrain_mat
	add_child(mi)

func _water() -> void:
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(252, 252)
	plane.subdivide_width = 160
	plane.subdivide_depth = 160
	mi.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/water.gdshader")
	mi.material_override = mat
	mi.position.y = WATER_Y
	add_child(mi)
	for p: Vector2 in [LAKE, LAKE2, Vector2(_river_x(-20.0), -20.0), Vector2(_river_x(25.0), 25.0)]:
		var a := AudioStreamPlayer3D.new()
		a.stream = Sfx.water_stream()
		a.max_distance = 28.0
		a.volume_db = -8.0
		a.autoplay = true
		a.position = Vector3(p.x, 0.3, p.y)
		add_child(a)

func pbr(role: String, color: Color, scale: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var a := tex(role, "albedo")
	if a:
		m.albedo_texture = a
	else:
		m.albedo_color = color
	var n := tex(role, "normal")
	if n:
		m.normal_enabled = true
		m.normal_texture = n
	var r := tex(role, "rough")
	if r:
		m.roughness_texture = r
	m.uv1_scale = Vector3(scale, scale, scale)
	# projeção triplanar evita textura esticada em caixas e rochas
	m.uv1_triplanar = role != "bark"
	return m

func _spot(min_h: float = 0.6) -> Vector3:
	for attempt in 200:
		var x := rng.randf_range(-116.0, 116.0)
		var z := rng.randf_range(-116.0, 116.0)
		var h := height(x, z)
		var p := Vector2(x, z)
		if h > min_h and _path_amount(x, z) < 0.1 and p.length() > 5.0 and p.distance_to(CABIN) > 8.0 and p.distance_to(CAVE) > 9.0 and p.distance_to(CAMP) > 7.0 and p.distance_to(PLANE) > 9.0 and p.distance_to(TOWER) > 9.0 and p.distance_to(RUINS) > 12.0:
			return Vector3(x, h, z)
	return Vector3(8, height(8, 8), 8)

func _mesh_instance(path: String, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = load(path) as Mesh
	mi.material_override = mat
	return mi

func _trees() -> void:
	var bark := pbr("bark", Color(0.27, 0.18, 0.11), 1.0)
	var birch := pbr("birch", Color(0.8, 0.78, 0.72), 1.0)
	birch.uv1_triplanar = false
	foliage_mat = ShaderMaterial.new()
	foliage_mat.shader = load("res://shaders/foliage.gdshader")
	foliage_mat.set_shader_parameter("leaf_tex", load("res://textures/foliage_cor.png"))
	foliage_mat.set_shader_parameter("use_tex", true)
	foliage_mat.set_shader_parameter("wind", 0.15)
	for i in 520:
		var pos := _spot()
		var kind := rng.randi_range(0, 5)
		var body := StaticBody3D.new()
		body.position = pos
		body.rotation.y = rng.randf() * TAU
		body.scale = Vector3.ONE * rng.randf_range(0.75, 1.3)
		var trunk := _mesh_instance("res://models/tree%d_wood.obj" % kind, birch if kind == 5 else bark)
		trunk.visibility_range_end = 140.0
		body.add_child(trunk)
		var leaves := _mesh_instance("res://models/tree%d_leaves.obj" % kind, foliage_mat)
		leaves.visibility_range_end = 100.0
		body.add_child(leaves)
		var cs := CollisionShape3D.new()
		var cap := CylinderShape3D.new()
		cap.radius = 0.3
		cap.height = 3.0
		cs.shape = cap
		cs.position.y = 1.5
		body.add_child(cs)
		add_child(body)
		resources.append({"node": body, "tipo": "arvore", "respawn": 0.0})

func _grass(density: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in 16:
		var base := Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))
		var side := Vector3(0.018, 0, 0).rotated(Vector3.UP, rng.randf() * TAU)
		var tip := base + Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(0.16, 0.34), rng.randf_range(-0.12, 0.12))
		for v: Vector3 in [base - side, base + side, tip]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.083, 0.0625))
			st.add_vertex(v)
	var blade_mesh := st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = foliage_mat.shader
	mat.set_shader_parameter("base_color", Color(0.24, 0.36, 0.12))
	mat.set_shader_parameter("wind", 1.0)
	var chunks: Dictionary = {}
	for i in int(36000 * density):
		var p := _spot(0.5)
		var key := Vector2i(floori(p.x / 16.0), floori(p.z / 16.0))
		if not chunks.has(key):
			chunks[key] = []
		(chunks[key] as Array).append(p)
	for key: Vector2i in chunks:
		var points: Array = chunks[key]
		var center := Vector3(key.x * 16.0 + 8.0, 0, key.y * 16.0 + 8.0)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = blade_mesh
		mm.instance_count = points.size()
		for i in points.size():
			var at: Vector3 = points[i]
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at - center))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = mat
		node.position = center
		node.visibility_range_end = 45.0
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)

func _merged_aabb(node: Node, xform: Transform3D, out: Array[AABB]) -> void:
	var t := xform
	if node is Node3D:
		t = xform * (node as Node3D).transform
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		out.append(t * mi.get_aabb())
		mi.visibility_range_end = 60.0
	for c in node.get_children():
		_merged_aabb(c, t, out)

# Modelo baixado, redimensionado para "size" metros; usa forma simples se não houver.
func model(role: String, index: int, size: float, color: Color) -> Node3D:
	var holder := Node3D.new()
	var list: Array = manifest.get("models", {}).get(role, [])
	if not list.is_empty():
		var scene := load(list[index % list.size()]) as PackedScene
		if scene:
			var inst := scene.instantiate() as Node3D
			var boxes: Array[AABB] = []
			_merged_aabb(inst, Transform3D.IDENTITY, boxes)
			if not boxes.is_empty():
				var box := boxes[0]
				for b in boxes:
					box = box.merge(b)
				var k := size / maxf(box.get_longest_axis_size(), 0.01)
				inst.scale *= k
				inst.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z) * k
				holder.add_child(inst)
				return holder
	if role == "rock":
		var stone := _mesh_instance("res://models/rock%d.obj" % (index % 8), pbr("rock", color, 0.8))
		stone.scale = Vector3.ONE * size * 0.5
		stone.visibility_range_end = 80.0
		holder.add_child(stone)
		return holder
	var mi := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = size / 2.0
	sphere.height = size * 0.6
	mi.mesh = sphere
	mi.position.y = size * 0.2
	mi.material_override = pbr("rock" if role == "rock" else "wood", color, 1.0)
	holder.add_child(mi)
	return holder

func _place(node: Node3D, pos: Vector3) -> void:
	node.position = pos
	node.rotation.y = rng.randf() * TAU
	add_child(node)

func _resource(tipo: String, node: Node3D, pos: Vector3) -> void:
	_place(node, pos)
	resources.append({"node": node, "tipo": tipo, "respawn": 0.0})

func _props() -> void:
	for i in 140:
		_resource("pedra", model("rock", i, rng.randf_range(0.5, 1.1), Color(0.4, 0.4, 0.4)), _spot(0.2))
	for i in 75:
		_place(model("rock", i + 2, rng.randf_range(2.0, 4.5), Color(0.35, 0.35, 0.33)), _spot(0.0) - Vector3(0, 0.3, 0))
	for i in 380:
		_place(model("plant", i, rng.randf_range(0.6, 1.3), Color(0.15, 0.32, 0.1)), _spot())
	for i in 100:
		var bush := model("plant", i, 1.1, Color(0.15, 0.3, 0.12))
		for k in 7:
			var berry := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.05
			s.height = 0.1
			berry.mesh = s
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.7, 0.08, 0.2)
			berry.material_override = m
			berry.position = Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(0.35, 0.75), rng.randf_range(-0.35, 0.35))
			bush.add_child(berry)
		_resource("arbusto", bush, _spot())
	for i in 90:
		_resource("cogumelo", _mushrooms(), _spot())
	for i in 120:
		_resource("galho", model("branch", i, 0.9, Color(0.4, 0.28, 0.16)), _spot())
	for i in 30:
		_place(model("stump", i, 1.2, Color(0.35, 0.24, 0.14)), _spot())
		_place(model("log", i, 3.0, Color(0.35, 0.24, 0.14)), _spot())

func _mushrooms() -> Node3D:
	var group := Node3D.new()
	var stem := StandardMaterial3D.new()
	stem.albedo_color = Color(0.82, 0.77, 0.65)
	var cap := StandardMaterial3D.new()
	cap.albedo_color = Color(0.55, 0.3, 0.14)
	cap.roughness = 0.6
	for i in 3:
		var h := rng.randf_range(0.1, 0.2)
		var at := Vector3(rng.randf_range(-0.18, 0.18), 0, rng.randf_range(-0.18, 0.18))
		var a := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.025
		cyl.bottom_radius = 0.035
		cyl.height = h
		a.mesh = cyl
		a.material_override = stem
		a.position = at + Vector3(0, h * 0.5, 0)
		group.add_child(a)
		var b := MeshInstance3D.new()
		var dome := SphereMesh.new()
		dome.radius = h * 0.55
		dome.height = h * 0.55
		dome.is_hemisphere = true
		b.mesh = dome
		b.material_override = cap
		b.position = at + Vector3(0, h, 0)
		group.add_child(b)
	return group

func burst(pos: Vector3, color: Color) -> void:
	if chips == null:
		chips = _particles(Color.WHITE, 16, 0.6, 0.06, 2.5, false)
		chips.one_shot = true
		chips.explosiveness = 1.0
		chips.spread = 70.0
		chips.gravity = Vector3(0, -9.0, 0)
		chips.emitting = false
		add_child(chips)
	chips.position = pos
	chips.color = color
	(chips.mesh.surface_get_material(0) as StandardMaterial3D).vertex_color_use_as_albedo = true
	chips.restart()

func shake(node: Node3D) -> void:
	var t := node.create_tween()
	t.tween_property(node, "rotation:z", 0.04, 0.06)
	t.tween_property(node, "rotation:z", -0.025, 0.08)
	t.tween_property(node, "rotation:z", 0.0, 0.1)

func add_parts(have: Array) -> void:
	for id: String in PARTS:
		if have.has(id):
			continue
		var at: Vector2 = PARTS[id]
		var node := Node3D.new()
		node.position = Vector3(at.x, height(at.x, at.y) + 0.35, at.y)
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.32, 0.22, 0.24)
		mi.mesh = box
		var m := StandardMaterial3D.new()
		m.albedo_color = Items.DATA[id].cor
		m.emission_enabled = true
		m.emission = Items.DATA[id].cor
		m.emission_energy_multiplier = 1.2
		mi.material_override = m
		node.add_child(mi)
		var light := OmniLight3D.new()
		light.light_color = Items.DATA[id].cor
		light.omni_range = 3.0
		light.position.y = 0.5
		node.add_child(light)
		add_child(node)
		parts[id] = node

func take_part(pos: Vector3) -> String:
	for id: String in parts:
		var node := parts[id] as Node3D
		if node.position.distance_to(pos) < 2.6:
			node.queue_free()
			parts.erase(id)
			return id
	return ""

func on_path(pos: Vector3) -> bool:
	return _path_amount(pos.x, pos.z) > 0.4

func add_campfire(pos: Vector3) -> Node3D:
	var fire := Node3D.new()
	fire.position = Vector3(pos.x, height(pos.x, pos.z), pos.z)
	for i in 8:
		var stone := model("rock", i, 0.3, Color(0.3, 0.3, 0.3))
		stone.position = Vector3(cos(i * TAU / 8.0), 0, sin(i * TAU / 8.0)) * 0.55
		fire.add_child(stone)
	var wood := pbr("wood", Color(0.3, 0.18, 0.09), 1.0)
	for i in 3:
		var stick := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.07
		c.bottom_radius = 0.07
		c.height = 0.8
		stick.mesh = c
		stick.material_override = wood
		stick.rotation = Vector3(1.2, i * TAU / 3.0, 0)
		stick.position.y = 0.15
		fire.add_child(stick)
	fire.add_child(_particles(Color(1.0, 0.55, 0.12, 0.85), 40, 0.8, 0.22, 1.4, true))
	fire.add_child(_particles(Color(0.25, 0.25, 0.25, 0.25), 20, 3.0, 0.5, 1.0, false))
	fire.add_child(_particles(Color(1.0, 0.7, 0.2, 1.0), 14, 1.6, 0.03, 2.2, true))
	var light := OmniLight3D.new()
	light.name = "Luz"
	light.light_color = Color(1.0, 0.55, 0.2)
	light.omni_range = 14.0
	light.light_energy = 2.5
	light.position.y = 0.9
	fire.add_child(light)
	var a := AudioStreamPlayer3D.new()
	a.stream = Sfx.fire_stream()
	a.max_distance = 16.0
	a.autoplay = true
	fire.add_child(a)
	add_child(fire)
	fires.append(fire)
	return fire

func _particles(color: Color, amount: int, life: float, size: float, speed: float, glow: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = color
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	m.albedo_texture = soft
	if glow:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = m
	p.mesh = q
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.2
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3(0, 0.5, 0)
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	p.position.y = 0.25
	return p

func _process(delta: float) -> void:
	for r in resources:
		if float(r.respawn) > 0.0:
			r.respawn = float(r.respawn) - delta
			if float(r.respawn) <= 0.0:
				(r.node as Node3D).visible = true
	for f in fires:
		(f.get_node("Luz") as OmniLight3D).light_energy = 2.3 + randf() * 0.5

func nearest_resource(pos: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_d := 2.4
	for r in resources:
		var n := r.node as Node3D
		if float(r.respawn) > 0.0:
			continue
		var d := Vector2(pos.x - n.position.x, pos.z - n.position.z).length()
		if d < best_d:
			best_d = d
			best = r
	return best

func near_fire(pos: Vector3) -> bool:
	for f in fires:
		if f.position.distance_to(pos) < 4.0:
			return true
	return false

func _solid_box(size: Vector3, pos: Vector3, mat: Material, turn: float = 0.0) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = turn
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	add_child(body)

# tora redonda deitada no eixo mais longo de "size", com colisão em caixa
func _log(size: Vector3, pos: Vector3, mat: Material) -> void:
	_solid_box(size, pos, mat)
	var body := get_child(get_child_count() - 1)
	var mi := body.get_child(0) as MeshInstance3D
	var cyl := CylinderMesh.new()
	cyl.top_radius = size.y * 0.55
	cyl.bottom_radius = size.y * 0.55
	cyl.height = maxf(size.x, size.z) + 0.3
	cyl.radial_segments = 12
	mi.mesh = cyl
	if size.x > size.z:
		mi.rotation.z = PI / 2.0
	else:
		mi.rotation.x = PI / 2.0

func _boulder(pos: Vector3, size: float, index: int) -> void:
	_place(model("rock", index, size, Color(0.3, 0.3, 0.29)), pos)

func _landmarks() -> void:
	var wood := pbr("wood", Color(0.25, 0.18, 0.11), 0.6)
	wood.albedo_color = Color(0.68, 0.6, 0.52)
	var rock := pbr("cave", Color(0.2, 0.2, 0.2), 0.4)
	# cabana abandonada: paredes falhadas e telhado caído de um lado
	var c := Vector3(CABIN.x, height(CABIN.x, CABIN.y), CABIN.y)
	for i in 9:
		var y := 0.15 + i * 0.3
		_log(Vector3(5.0, 0.27, 0.25), c + Vector3(0, y, -2.5), wood)
		_log(Vector3(0.25, 0.27, 5.0), c + Vector3(-2.5, y, 0), wood)
		if i < 5:
			_log(Vector3(0.25, 0.27, 5.0), c + Vector3(2.5, y, 0), wood)
		_log(Vector3(1.6, 0.27, 0.25), c + Vector3(-1.7, y, 2.5), wood)
		_log(Vector3(1.6, 0.27, 0.25), c + Vector3(1.7, y, 2.5), wood)
	for side: float in [-1.0, 1.0]:
		var roof := MeshInstance3D.new()
		var slab := BoxMesh.new()
		slab.size = Vector3(3.3, 0.16, 5.8)
		roof.mesh = slab
		roof.material_override = wood
		roof.position = c + Vector3(side * 1.4, 3.5, 0)
		roof.rotation.z = -side * 0.55
		add_child(roof)
	_solid_box(Vector3(1.8, 0.75, 0.9), c + Vector3(-1.2, 0.4, -1.6), wood, 0.2)
	# caverna: paredes e teto de pedra com entrada voltada para +Z
	var k := Vector3(CAVE.x, height(CAVE.x, CAVE.y), CAVE.y)
	_solid_box(Vector3(9.0, 4.5, 1.2), k + Vector3(0, 2.0, -5.0), rock)
	for side: float in [-1.0, 1.0]:
		_solid_box(Vector3(1.2, 4.5, 9.0), k + Vector3(side * 4.0, 2.0, -0.5), rock)
		for i in 4:
			_boulder(k + Vector3(side * 5.0, -0.3, -4.5 + i * 2.8), 3.8, i)
	_solid_box(Vector3(9.5, 1.0, 9.5), k + Vector3(0, 4.4, -0.6), rock)
	for i in 6:
		_boulder(k + Vector3(-3.5 + (i % 3) * 3.5, 4.2, -3.5 + (i / 3) * 4.0), 4.0, i)
	# rochas cobrindo as paredes e o teto, para parecer formação natural
	for side: float in [-1.0, 1.0]:
		for i in 3:
			_boulder(k + Vector3(side * 4.6, 1.8 + i * 0.9, -4.0 + i * 3.0), 3.4, i + 2)
			_boulder(k + Vector3(side * (3.9 - i * 0.3), 3.2 + i * 0.5, 3.6 - i * 0.4), 2.8, i + 5)
	for i in 5:
		_boulder(k + Vector3(-3.6 + i * 1.8, 3.9, 3.9), 2.9, i)
		_boulder(k + Vector3(-4.0 + i * 2.0, 1.0, -5.6), 4.6, i + 3)
		for j in 3:
			_boulder(k + Vector3(-3.6 + i * 1.8, 4.5, -3.0 + j * 2.6), 3.2, i + j)
	for side: float in [-1.0, 1.0]:
		for i in 4:
			_boulder(k + Vector3(side * (4.3 - i * 0.25), -0.4 + i * 1.15, 4.3), 2.7 - i * 0.2, i * 2 + 1)
	# acampamentos antigos
	for site: Vector2 in [CAMP, CABIN + Vector2(8, 6)]:
		var b := Vector3(site.x, height(site.x, site.y), site.y)
		for i in 7:
			var a := i * TAU / 7.0
			_boulder(b + Vector3(cos(a) * 0.6, 0, sin(a) * 0.6), 0.35, i)
		_place(model("log", 0, 2.4, Color(0.3, 0.2, 0.12)), b + Vector3(1.8, 0, 0))
		_place(model("log", 1, 2.4, Color(0.3, 0.2, 0.12)), b + Vector3(-1.8, 0, 0.5))
	_waterfall()
	_plane_wreck()
	_tower()
	_ruins()

func _waterfall() -> void:
	var x := _river_x(FALLS_Z)
	var base := Vector3(x, 0, FALLS_Z)
	var rock := pbr("rock", Color(0.3, 0.3, 0.29), 0.5)
	_solid_box(Vector3(13.0, 7.0, 4.0), base + Vector3(0, 1.5, -3.0), rock)
	for i in 10:
		var side := -1.0 if i % 2 == 0 else 1.0
		_boulder(base + Vector3(side * (3.5 + (i / 2) * 0.8), -0.5 + (i / 2) * 0.9, -1.5), 3.5, i)
	var sheet := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(3.2, 5.4)
	quad.orientation = PlaneMesh.FACE_Z
	quad.subdivide_depth = 12
	sheet.mesh = quad
	var water := ShaderMaterial.new()
	water.shader = load("res://shaders/waterfall.gdshader")
	sheet.material_override = water
	sheet.position = base + Vector3(0, 2.5, -0.95)
	add_child(sheet)
	var mist := _particles(Color(0.85, 0.9, 0.95, 0.2), 50, 2.0, 1.0, 0.8, false)
	mist.position = base + Vector3(0, 0.3, 0.3)
	add_child(mist)
	var sound := AudioStreamPlayer3D.new()
	sound.stream = Sfx.water_stream()
	sound.max_distance = 40.0
	sound.volume_db = 2.0
	sound.autoplay = true
	sound.position = base + Vector3(0, 2, 0)
	add_child(sound)

func _prop(mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	add_child(mi)

func _crate(id: String, pos: Vector3) -> void:
	var node := Node3D.new()
	node.position = pos
	var wood := pbr("oldwood", Color(0.4, 0.3, 0.2), 1.0)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.75, 0.6, 0.2)
	metal.metallic = 0.7
	metal.roughness = 0.4
	for part: Array in [[Vector3(0.8, 0.5, 0.55), Vector3(0, 0.25, 0), wood], [Vector3(0.84, 0.07, 0.59), Vector3(0, 0.42, 0), metal], [Vector3(0.1, 0.14, 0.03), Vector3(0, 0.36, 0.29), metal]]:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		mi.mesh = box
		mi.material_override = part[2]
		mi.position = part[1]
		node.add_child(mi)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.8, 0.35)
	light.omni_range = 3.0
	light.position.y = 0.9
	node.add_child(light)
	add_child(node)
	crates[id] = node

# Abre a caixa ao lado; devolve o identificador ou "".
func take_crate(pos: Vector3) -> String:
	for id: String in crates:
		var node := crates[id] as Node3D
		if node.position.distance_to(pos) < 2.4:
			node.queue_free()
			crates.erase(id)
			return id
	return ""

# O avião em que o personagem caiu.
func _plane_wreck() -> void:
	var p := Vector3(PLANE.x, height(PLANE.x, PLANE.y), PLANE.y)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.72, 0.73, 0.7)
	paint.metallic = 0.6
	paint.roughness = 0.45
	paint.normal_enabled = true
	paint.normal_texture = tex("rock", "normal")
	paint.normal_scale = 0.15
	paint.uv1_triplanar = true
	var red := paint.duplicate() as StandardMaterial3D
	red.albedo_color = Color(0.55, 0.09, 0.06)
	var fuselage := CylinderMesh.new()
	fuselage.top_radius = 1.15
	fuselage.bottom_radius = 1.05
	fuselage.height = 6.5
	_prop(fuselage, paint, p + Vector3(0, 0.95, 0), Vector3(0, 0, PI / 2.0))
	var nose := CylinderMesh.new()
	nose.top_radius = 0.2
	nose.bottom_radius = 1.15
	nose.height = 1.8
	_prop(nose, red, p + Vector3(-4.1, 0.95, 0), Vector3(0, 0, PI / 2.0))
	var tail := CylinderMesh.new()
	tail.top_radius = 0.3
	tail.bottom_radius = 1.0
	tail.height = 3.0
	_prop(tail, paint, p + Vector3(5.6, 1.6, 1.0), Vector3(0, 0.4, -PI / 2.0 + 0.3))
	var wing := BoxMesh.new()
	wing.size = Vector3(1.7, 0.14, 6.0)
	_prop(wing, paint, p + Vector3(-0.5, 1.5, 3.4), Vector3(0.14, 0, 0))
	_prop(wing, paint, p + Vector3(1.5, 0.35, -5.6), Vector3(-0.06, 0.6, 0.03))
	var fin := BoxMesh.new()
	fin.size = Vector3(1.0, 1.9, 0.1)
	_prop(fin, red, p + Vector3(6.5, 3.0, 1.4), Vector3(0, 0.4, -0.25))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.05, 0.1, 0.14)
	glass.metallic = 0.9
	glass.roughness = 0.1
	var window := BoxMesh.new()
	window.size = Vector3(0.5, 0.45, 2.34)
	for i in 4:
		_prop(window, glass, p + Vector3(-2.2 + i * 1.2, 1.25, 0))
	var body := StaticBody3D.new()
	body.position = p + Vector3(0, 0.95, 0)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(8.5, 2.0, 2.2)
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	var smoke := _particles(Color(0.12, 0.12, 0.12, 0.4), 30, 5.0, 1.8, 1.2, false)
	smoke.position = p + Vector3(-1.0, 2.0, 0)
	add_child(smoke)
	_crate("aviao", p + Vector3(-1.0, 0.0, 2.2))

# Torre de vigia: rampa até a plataforma.
func _tower() -> void:
	var b := Vector3(TOWER.x, height(TOWER.x, TOWER.y), TOWER.y)
	var wood := pbr("oldwood", Color(0.3, 0.22, 0.14), 0.8)
	for x: float in [-2.0, 2.0]:
		for z: float in [-2.0, 2.0]:
			_solid_box(Vector3(0.35, 7.0, 0.35), b + Vector3(x, 3.5, z), wood)
	_solid_box(Vector3(5.0, 0.25, 5.0), b + Vector3(0, 7.0, 0), wood)
	for x: float in [-2.45, 2.45]:
		_solid_box(Vector3(0.12, 1.0, 5.0), b + Vector3(x, 7.6, 0), wood)
	_solid_box(Vector3(5.0, 1.0, 0.12), b + Vector3(0, 7.6, -2.45), wood)
	# rampa de 7 m de altura por 12 m de comprimento
	var ramp := StaticBody3D.new()
	ramp.position = b + Vector3(0, 3.45, 8.5)
	ramp.rotation.x = atan2(7.05, 12.0)
	var size := Vector3(1.8, 0.2, sqrt(12.0 * 12.0 + 7.05 * 7.05))
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = wood
	ramp.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	ramp.add_child(cs)
	add_child(ramp)
	_crate("torre", b + Vector3(-1.2, 7.13, -1.4))

# Ruínas de pedra guardadas por ursos.
func _ruins() -> void:
	var b := Vector3(RUINS.x, height(RUINS.x, RUINS.y), RUINS.y)
	var stone := pbr("cave", Color(0.4, 0.38, 0.34), 0.5)
	stone.albedo_color = Color(1.5, 1.4, 1.2)
	for i in 14:
		var a := i * TAU / 14.0
		if i == 3 or i == 4:
			continue
		var h := rng.randf_range(1.2, 4.0)
		_solid_box(Vector3(2.4, h, 0.7), b + Vector3(cos(a) * 7.0, h / 2.0 - 0.2, sin(a) * 7.0), stone, -a + PI / 2.0)
	for i in 4:
		var column := CylinderMesh.new()
		column.top_radius = 0.35
		column.bottom_radius = 0.45
		column.height = rng.randf_range(2.0, 4.5)
		var at := b + Vector3(-2.5 + (i % 2) * 5.0, column.height / 2.0, -2.5 + (i / 2) * 5.0)
		_prop(column, stone, at)
	for i in 8:
		_boulder(b + Vector3(rng.randf_range(-9, 9), -0.2, rng.randf_range(-9, 9)), 1.2, i)
	_crate("ruinas1", b + Vector3(0, 0, 0))
	_crate("ruinas2", b + Vector3(-4.0, 0, 3.0))
