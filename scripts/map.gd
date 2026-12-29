class_name MapView
extends Control

var world: World
var player: Node3D
var image: ImageTexture

func _ready() -> void:
	custom_minimum_size = Vector2(520, 520)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	for z in 128:
		for x in 128:
			var p := Vector3(x - 64, 0, z - 64)
			var h := world.height(p.x, p.z)
			var color := Color(0.16, 0.3, 0.13).lightened(clampf(h * 0.04, 0.0, 0.3))
			if h < 0.0:
				color = Color(0.12, 0.34, 0.5)
			elif h > 6.0:
				color = Color(0.35, 0.34, 0.3)
			elif world.on_path(p):
				color = Color(0.5, 0.4, 0.25)
			img.set_pixel(x, z, color)
	image = ImageTexture.create_from_image(img)
	queue_redraw()

func _point(at: Vector2) -> Vector2:
	return (at + Vector2(64, 64)) * (520.0 / 128.0)

func _draw() -> void:
	draw_texture_rect(image, Rect2(0, 0, 520, 520), false)
	var font := ThemeDB.fallback_font
	var places: Dictionary = {"Caverna": World.CAVE, "Cabana": World.CABIN, "Acampamento": World.CAMP,
		"Lago": World.LAKE, "Cachoeira": Vector2(-18, World.FALLS_Z)}
	for label: String in places:
		var q := _point(places[label])
		draw_circle(q, 6.0, Color(0.95, 0.75, 0.3))
		draw_string(font, q + Vector2(9, 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	var me := _point(Vector2(player.position.x, player.position.z))
	var front := Vector2(-sin(player.rotation.y), -cos(player.rotation.y))
	draw_colored_polygon(PackedVector2Array([me + front * 16.0, me + front.rotated(2.5) * 11.0, me + front.rotated(-2.5) * 11.0]), Color(1.0, 0.25, 0.2))
