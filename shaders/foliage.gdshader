shader_type spatial;
render_mode cull_disabled;

uniform vec3 base_color : source_color = vec3(0.16, 0.3, 0.1);
uniform float wind = 0.3;
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform bool use_tex = false;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bend = max(VERTEX.y, 0.0);
	VERTEX.x += sin(TIME * 1.8 + w.x * 0.4 + w.z * 0.3) * wind * 0.08 * bend;
}

void fragment() {
	ROUGHNESS = 0.85;
	if (use_tex) {
		vec4 t = texture(leaf_tex, UV);
		if (t.a < 0.5) {
			discard;
		}
		ALBEDO = t.rgb;
	} else {
		ALBEDO = base_color * (0.6 + clamp(1.0 - UV.y, 0.0, 1.0) * 0.6);
	}
}
