shader_type spatial;
render_mode blend_mix, cull_disabled;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(w.x * 0.9 + TIME * 1.4) * 0.03 + cos(w.z * 0.7 + TIME * 1.1) * 0.03;
	float dx = cos(w.x * 2.3 + TIME * 2.0) * 0.08 + cos((w.x + w.z) * 4.1 + TIME * 2.7) * 0.05;
	float dz = sin(w.z * 2.1 + TIME * 1.7) * 0.08 + sin((w.x - w.z) * 3.7 + TIME * 2.2) * 0.05;
	NORMAL = normalize(vec3(dx, 1.0, dz));
}

void fragment() {
	ALBEDO = vec3(0.04, 0.13, 0.12);
	METALLIC = 0.3;
	ROUGHNESS = 0.06;
	ALPHA = 0.8;
}
