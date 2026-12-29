shader_type spatial;

uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float wetness = 0.0;

varying vec3 wpos;
varying vec3 wnormal;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = wpos.xz * 0.28;
	vec3 col = texture(grass_tex, uv).rgb;
	// trilhas naturais: COLOR.r vem do gerador do terreno
	col = mix(col, texture(dirt_tex, uv).rgb, COLOR.r);
	col = mix(col, texture(sand_tex, uv).rgb, 1.0 - smoothstep(0.2, 0.8, wpos.y));
	// leito e margem molhada do rio e do lago
	col = mix(col, texture(mud_tex, uv).rgb, 1.0 - smoothstep(-0.3, 0.25, wpos.y));
	col = mix(col, texture(rock_tex, uv * 0.7).rgb, smoothstep(0.12, 0.3, 1.0 - wnormal.y));
	float macro = 0.85 + 0.15 * sin(wpos.x * 0.11) * sin(wpos.z * 0.13);
	ALBEDO = col * macro * mix(1.0, 0.65, wetness);
	ROUGHNESS = mix(0.95, 0.45, wetness);
	NORMAL_MAP = texture(grass_normal, uv).rgb;
}
