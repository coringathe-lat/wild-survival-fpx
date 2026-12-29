class_name ItemIcon
extends Control

var id := ""

func _init(item: String = "") -> void:
	id = item
	custom_minimum_size = Vector2(56, 56)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var c: Color = Items.DATA[id].cor
	draw_rect(Rect2(0, 0, 56, 56), Color(0.05, 0.1, 0.07))
	match id:
		"madeira":
			draw_line(Vector2(10, 40), Vector2(44, 14), c, 14.0)
			draw_circle(Vector2(44, 14), 7.0, c.lightened(0.3))
		"galho":
			draw_line(Vector2(10, 46), Vector2(46, 10), c, 5.0)
			draw_line(Vector2(26, 30), Vector2(22, 12), c, 3.0)
		"pedra":
			draw_colored_polygon(PackedVector2Array([Vector2(8, 40), Vector2(16, 20), Vector2(34, 12), Vector2(48, 30), Vector2(42, 44)]), c)
		"fibra":
			for i in 5:
				draw_line(Vector2(18 + i * 5, 46), Vector2(8 + i * 10, 10), c, 3.0)
		"fruta":
			for p: Vector2 in [Vector2(20, 34), Vector2(36, 34), Vector2(28, 21)]:
				draw_circle(p, 9.0, c)
		"cogumelo", "cogumelo_assado":
			draw_rect(Rect2(23, 28, 10, 20), Color(0.85, 0.8, 0.68))
			draw_colored_polygon(PackedVector2Array([Vector2(8, 30), Vector2(16, 14), Vector2(28, 9), Vector2(40, 14), Vector2(48, 30)]), c)
		"carne", "carne_assada":
			draw_circle(Vector2(24, 30), 15.0, c)
			draw_line(Vector2(34, 22), Vector2(48, 10), Color(0.9, 0.86, 0.75), 6.0)
		"lanca":
			draw_line(Vector2(8, 50), Vector2(40, 16), Color(0.55, 0.38, 0.2), 4.0)
			draw_colored_polygon(PackedVector2Array([Vector2(36, 12), Vector2(52, 4), Vector2(44, 20)]), c)
		"arco":
			draw_arc(Vector2(14, 28), 26.0, -1.1, 1.1, 20, c, 5.0)
			draw_line(Vector2(26, 5), Vector2(26, 51), Color(0.9, 0.9, 0.85), 1.5)
		"flecha":
			draw_line(Vector2(10, 46), Vector2(44, 12), Color(0.55, 0.38, 0.2), 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(40, 8), Vector2(50, 6), Vector2(48, 16)]), c)
			draw_line(Vector2(10, 46), Vector2(8, 38), c, 3.0)
			draw_line(Vector2(10, 46), Vector2(18, 48), c, 3.0)
		"couro":
			draw_colored_polygon(PackedVector2Array([Vector2(12, 10), Vector2(28, 16), Vector2(44, 10), Vector2(40, 28), Vector2(46, 46), Vector2(28, 40), Vector2(10, 46), Vector2(16, 28)]), c)
		"casaco":
			draw_colored_polygon(PackedVector2Array([Vector2(18, 10), Vector2(38, 10), Vector2(50, 26), Vector2(42, 32), Vector2(40, 48), Vector2(16, 48), Vector2(14, 32), Vector2(6, 26)]), c)
		"vara":
			draw_line(Vector2(8, 48), Vector2(44, 8), c, 4.0)
			draw_line(Vector2(44, 8), Vector2(46, 40), Color(0.8, 0.8, 0.8), 1.5)
		"peixe", "peixe_assado":
			draw_colored_polygon(PackedVector2Array([Vector2(8, 28), Vector2(22, 16), Vector2(38, 24), Vector2(50, 14), Vector2(50, 42), Vector2(38, 32), Vector2(22, 40)]), c)
			draw_circle(Vector2(18, 26), 2.5, Color.BLACK)
		"machado", "picareta", "tocha":
			draw_line(Vector2(14, 48), Vector2(38, 14), Color(0.5, 0.33, 0.18), 6.0)
			if id == "machado":
				draw_colored_polygon(PackedVector2Array([Vector2(30, 14), Vector2(48, 8), Vector2(50, 28), Vector2(38, 22)]), c)
			elif id == "picareta":
				draw_line(Vector2(22, 6), Vector2(50, 30), c, 5.0)
			else:
				draw_circle(Vector2(40, 12), 10.0, c)
		_:
			draw_rect(Rect2(18, 16, 20, 32), c)
			draw_rect(Rect2(23, 8, 10, 8), c.darkened(0.3))
