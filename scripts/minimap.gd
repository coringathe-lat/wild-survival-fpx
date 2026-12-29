class_name MiniMap
extends Control

# Minimapa redondo estilo GPS: gira junto com o jogador e aponta o destino.
const R := 100.0
const VIEW := 55.0  # metros do centro até a borda

var player: Node3D
var target := Vector2.INF
var disc := ColorRect.new()
var over := Control.new()
var mat := ShaderMaterial.new()

func _init() -> void:
	custom_minimum_size = Vector2(R * 2, R * 2)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func setup(image: Texture2D, who: Node3D) -> void:
	player = who
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform sampler2D map_tex : filter_linear, repeat_disable;
uniform vec2 center;
uniform float yaw;
uniform float zoom;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float c = cos(-yaw);
	float s = sin(-yaw);
	vec2 q = vec2(c * p.x - s * p.y, s * p.x + c * p.y);
	vec3 col = texture(map_tex, center + q * zoom).rgb;
	if (d > 0.94) { col = vec3(0.36, 0.72, 0.45); }
	COLOR = vec4(col, d > 1.0 ? 0.0 : 0.92);
}
"""
	mat.shader = shader
	mat.set_shader_parameter("map_tex", image)
	mat.set_shader_parameter("zoom", VIEW / 256.0)
	disc.material = mat
	disc.size = Vector2(R * 2, R * 2)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(disc)
	over.size = disc.size
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.draw.connect(_paint)
	add_child(over)

func _process(_delta: float) -> void:
	if player == null:
		return
	mat.set_shader_parameter("center", (Vector2(player.position.x, player.position.z) + Vector2(128, 128)) / 256.0)
	mat.set_shader_parameter("yaw", player.rotation.y)
	over.queue_redraw()

# posição no mundo -> posição no disco, presa à borda
func _on_disc(at: Vector2) -> Vector2:
	var rel := (at - Vector2(player.position.x, player.position.z)).rotated(player.rotation.y)
	return Vector2(R, R) + (rel / VIEW * R).limit_length(R - 12.0)

func _paint() -> void:
	var font := ThemeDB.fallback_font
	for at: Vector2 in [World.CAVE, World.CABIN, World.CAMP, World.LAKE, World.PLANE, World.TOWER, World.RUINS, World.LAKE2]:
		over.draw_circle(_on_disc(at), 4.0, Color(0.95, 0.75, 0.3))
	var north := Vector2(R, R) + Vector2(0, -1).rotated(player.rotation.y) * (R - 14.0)
	over.draw_string(font, north + Vector2(-6, 6), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	var me := Vector2(R, R)
	over.draw_colored_polygon(PackedVector2Array([me + Vector2(0, -11), me + Vector2(8, 9), me + Vector2(0, 4), me + Vector2(-8, 9)]), Color(1.0, 0.25, 0.2))
	if target != Vector2.INF:
		var q := _on_disc(target)
		over.draw_dashed_line(me, q, Color(0.3, 0.9, 1.0), 3.0, 8.0)
		over.draw_circle(q, 7.0, Color(0.3, 0.9, 1.0))
		var meters := target.distance_to(Vector2(player.position.x, player.position.z))
		over.draw_string(font, Vector2(R - 26, R * 2 - 18), "%d m" % roundi(meters), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
