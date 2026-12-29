class_name Gauge
extends Control

# Medidor circular do HUD: arco, ícone desenhado e número.
var kind := ""
var value := 100.0
var text := ""
var color := Color.WHITE

func _init(k: String, c: Color) -> void:
	kind = k
	color = c
	custom_minimum_size = Vector2(68, 82)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func put(v: float, t: String) -> void:
	if absf(v - value) > 0.4 or t != text:
		value = v
		text = t
		queue_redraw()

func _draw() -> void:
	var c := Vector2(34, 34)
	var low := value < 25.0
	var main_color := Color(1.0, 0.25, 0.2) if low else color
	draw_circle(c, 31.0, Color(0.02, 0.04, 0.03, 0.72))
	draw_arc(c, 28.0, 0.0, TAU, 40, Color(1, 1, 1, 0.12), 5.0, true)
	draw_arc(c, 28.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(value / 100.0, 0.0, 1.0), 40, main_color, 5.0, true)
	match kind:
		"vida":
			draw_circle(c + Vector2(-6, -4), 7.0, main_color)
			draw_circle(c + Vector2(6, -4), 7.0, main_color)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-13, -1), c + Vector2(13, -1), c + Vector2(0, 13)]), main_color)
		"fome":
			draw_circle(c + Vector2(-3, 3), 9.0, main_color)
			draw_line(c + Vector2(2, -2), c + Vector2(12, -12), main_color, 5.0)
			draw_circle(c + Vector2(12, -12), 4.0, main_color)
		"sede":
			draw_circle(c + Vector2(0, 4), 9.0, main_color)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 0), c + Vector2(0, -14), c + Vector2(8, 0)]), main_color)
		"energia":
			draw_colored_polygon(PackedVector2Array([c + Vector2(3, -15), c + Vector2(-9, 3), c + Vector2(-1, 3)]), main_color)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-3, 15), c + Vector2(9, -3), c + Vector2(1, -3)]), main_color)
		"sono":
			draw_circle(c, 11.0, main_color)
			draw_circle(c + Vector2(6, -5), 10.0, Color(0.03, 0.06, 0.04))
		"temp":
			draw_line(c + Vector2(0, -13), c + Vector2(0, 7), main_color, 6.0)
			draw_circle(c + Vector2(0, 8), 7.0, main_color)
	var font := ThemeDB.fallback_font
	draw_string_outline(font, Vector2(0, 78), text, HORIZONTAL_ALIGNMENT_CENTER, 68, 17, 5, Color(0, 0, 0, 0.8))
	draw_string(font, Vector2(0, 78), text, HORIZONTAL_ALIGNMENT_CENTER, 68, 17, Color.WHITE)
