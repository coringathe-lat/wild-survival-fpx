class_name Hands
extends Node3D

# Braços em primeira pessoa com animações por Tween.
var right := Node3D.new()
var left := Node3D.new()
var tool_mesh := Node3D.new()
var held := Node3D.new()
var tween: Tween
var bob := 0.0

func _ready() -> void:
	_arm(right, 0.28)
	_arm(left, -0.28)
	right.add_child(tool_mesh)
	right.add_child(held)

func _mesh(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

func _arm(node: Node3D, x: float) -> void:
	node.position = Vector3(x, -0.34, -0.45)
	add_child(node)
	var sleeve := CapsuleMesh.new()
	sleeve.radius = 0.055
	sleeve.height = 0.36
	_mesh(node, sleeve, Color(0.12, 0.17, 0.12), Vector3(0, -0.03, 0.14), Vector3(PI / 2.0 - 0.25, 0, 0))
	var skin := Color(0.55, 0.38, 0.28)
	var palm := BoxMesh.new()
	palm.size = Vector3(0.062, 0.03, 0.07)
	_mesh(node, palm, skin, Vector3(0, 0.015, -0.05))
	var finger := CapsuleMesh.new()
	finger.radius = 0.008
	finger.height = 0.055
	for i in 4:
		_mesh(node, finger, skin, Vector3(-0.022 + i * 0.015, 0.012, -0.102), Vector3(PI / 2.0 - 0.2, 0, 0))
	_mesh(node, finger, skin, Vector3(-signf(x) * 0.04, 0.012, -0.06), Vector3(PI / 2.0, -signf(x) * 0.7, 0))

func set_tool(id: String) -> void:
	for c in tool_mesh.get_children():
		c.queue_free()
	if id == "":
		return
	var handle := CylinderMesh.new()
	handle.top_radius = 0.018
	handle.bottom_radius = 0.022
	handle.height = 0.42
	_mesh(tool_mesh, handle, Color(0.35, 0.22, 0.11), Vector3(0, 0.14, -0.08))
	var head := BoxMesh.new()
	if id == "machado":
		head.size = Vector3(0.03, 0.09, 0.13)
		_mesh(tool_mesh, head, Color(0.45, 0.46, 0.48), Vector3(0, 0.33, -0.13))
	elif id == "picareta":
		head.size = Vector3(0.03, 0.035, 0.28)
		_mesh(tool_mesh, head, Color(0.45, 0.46, 0.48), Vector3(0, 0.34, -0.08))
	elif id == "tocha":
		head.size = Vector3(0.06, 0.09, 0.06)
		_mesh(tool_mesh, head, Color(0.95, 0.45, 0.08), Vector3(0, 0.37, -0.08))
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.6, 0.25)
		light.omni_range = 11.0
		light.light_energy = 1.6
		light.position = Vector3(0, 0.45, -0.1)
		tool_mesh.add_child(light)

func _process(_delta: float) -> void:
	var busy := tween != null and tween.is_running()
	right.visible = busy or tool_mesh.get_child_count() > 0
	left.visible = busy

func _restart() -> Tween:
	if tween:
		tween.kill()
	right.position = Vector3(0.28, -0.34, -0.45)
	right.rotation = Vector3.ZERO
	left.position = Vector3(-0.28, -0.34, -0.45)
	left.rotation = Vector3.ZERO
	for c in held.get_children():
		c.queue_free()
	tween = create_tween()
	return tween

# Golpe: coleta e uso de ferramenta.
func swing() -> void:
	var t := _restart()
	t.tween_property(right, "rotation", Vector3(0.7, 0, 0), 0.14)
	t.tween_property(right, "rotation", Vector3(-0.9, 0, 0.15), 0.12)
	t.tween_property(right, "rotation", Vector3.ZERO, 0.25)

# Comer ou beber: leva o objeto à boca.
func consume(color: Color) -> void:
	var t := _restart()
	var s := SphereMesh.new()
	s.radius = 0.05
	s.height = 0.12
	_mesh(held, s, color, Vector3(0, 0.08, -0.08))
	t.tween_property(right, "position", Vector3(0.05, -0.16, -0.33), 0.3)
	t.tween_property(right, "rotation", Vector3(0.8, 0, 0), 0.3)
	t.tween_interval(0.3)
	t.tween_property(right, "position", Vector3(0.28, -0.34, -0.45), 0.25)
	t.parallel().tween_property(right, "rotation", Vector3.ZERO, 0.25)
	t.tween_callback(func() -> void:
		for c in held.get_children():
			c.queue_free())

# Construção e fogueira: as duas mãos trabalham.
func build() -> void:
	var t := _restart()
	for i in 3:
		t.tween_property(right, "position", Vector3(0.14, -0.24, -0.55), 0.14)
		t.parallel().tween_property(left, "position", Vector3(-0.14, -0.4, -0.45), 0.14)
		t.tween_property(right, "position", Vector3(0.14, -0.4, -0.45), 0.14)
		t.parallel().tween_property(left, "position", Vector3(-0.14, -0.24, -0.55), 0.14)
	t.tween_property(right, "position", Vector3(0.28, -0.34, -0.45), 0.2)
	t.parallel().tween_property(left, "position", Vector3(-0.28, -0.34, -0.45), 0.2)

func walk(delta: float, speed: float, swimming: bool) -> void:
	bob += delta * (4.0 if swimming else speed * 2.0)
	var amount := 0.09 if swimming else (0.012 if speed > 0.5 else 0.002)
	position = Vector3(cos(bob * 0.5) * amount, absf(sin(bob * 0.5)) * amount, -absf(sin(bob * 0.5)) * amount if swimming else 0.0)
