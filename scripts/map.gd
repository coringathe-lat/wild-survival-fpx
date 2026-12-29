class_name MapView
extends Control

var world: World
var player: Node3D
var image: ImageTexture

signal picked(at: Vector2)

var target := Vector2.INF

func _ready() -> void:
	custom_minimum_size = Vector2(520, 520)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_STOP
	image = make_image(world)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		target = click.position * (256.0 / 520.0) - Vector2(128, 128)
		picked.emit(target)
		queue_redraw()

static func make_image(w: World) -> ImageTexture:
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for z in 256:
		for x in 256:
			var p := Vector3(x - 128, 0, z - 128)
			var h := w.height(p.x, p.z)
			var color := Color(0.16, 0.3, 0.13).lightened(clampf(h * 0.04, 0.0, 0.3))
			if h < 0.0:
				color = Color(0.12, 0.34, 0.5)
			elif h > 6.0:
				color = Color(0.35, 0.34, 0.3)
			elif w.on_path(p):
				color = Color(0.5, 0.4, 0.25)
			img.set_pixel(x, z, color)
	return ImageTexture.create_from_image(img)

func _point(at: Vector2) -> Vector2:
	return (at + Vector2(128, 128)) * (520.0 / 256.0)

func _draw() -> void:
	draw_texture_rect(image, Rect2(0, 0, 520, 520), false)
	var font := ThemeDB.fallback_font
	var places: Dictionary = {"Caverna": World.CAVE, "Cabana": World.CABIN, "Acampamento": World.CAMP,
		"Lago": World.LAKE, "Cachoeira": Vector2(-18, World.FALLS_Z),
		"Avião": World.PLANE, "Torre": World.TOWER, "Ruínas": World.RUINS, "Lago Grande": World.LAKE2}
	for label: String in places:
		var q := _point(places[label])
		draw_circle(q, 6.0, Color(0.95, 0.75, 0.3))
		draw_string(font, q + Vector2(9, 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	if target != Vector2.INF:
		draw_circle(_point(target), 10.0, Color(0.3, 0.9, 1.0))
	var me := _point(Vector2(player.position.x, player.position.z))
	var front := Vector2(-sin(player.rotation.y), -cos(player.rotation.y))
	draw_colored_polygon(PackedVector2Array([me + front * 16.0, me + front.rotated(2.5) * 11.0, me + front.rotated(-2.5) * 11.0]), Color(1.0, 0.25, 0.2))
