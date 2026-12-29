shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	VERTEX.z += (1.0 - UV.y) * 0.0 + UV.y * UV.y * 1.2;
}

void fragment() {
	float streak = noise(vec2(UV.x * 28.0, UV.y * 4.0 - TIME * 4.0));
	float fine = noise(vec2(UV.x * 70.0, UV.y * 11.0 - TIME * 8.0));
	float foam = smoothstep(0.35, 0.9, streak * 0.65 + fine * 0.35);
	float edge = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	ALBEDO = mix(vec3(0.3, 0.52, 0.6), vec3(0.92, 0.97, 1.0), foam);
	ALPHA = edge * (0.55 + 0.4 * foam);
}
