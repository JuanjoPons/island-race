shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
// Agua clara y poco profunda que corre por el fondo del barranco.
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
varying vec3 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float o(vec2 p) { return texture(ruido, p * vec2(0.16, 0.05) + vec2(0.0, -TIME * 0.10)).r + 0.5 * texture(ruido, p * vec2(0.37, 0.15) + vec2(TIME * 0.03, -TIME * 0.19)).r; }
void fragment() {
	vec2 p = vec2(UV.x * 4.6, UV.y);
	float h = o(p);
	vec3 n = normalize(vec3((h - o(p + vec2(0.35, 0.0))) * 0.9, 1.0, (h - o(p + vec2(0.0, 0.35))) * 0.9));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float espuma = smoothstep(1.04, 1.24, h + 0.25 * texture(ruido, mundo.xz * 0.4).r - 0.05);
	ALBEDO = mix(vec3(0.05, 0.17, 0.12), vec3(0.75, 0.82, 0.80), espuma * 0.45);
	ALPHA = clamp(0.66 + espuma * 0.3, 0.0, 1.0) * smoothstep(1.0, 0.72, abs(UV.x));
	ROUGHNESS = 0.07 + espuma * 0.5;
	SPECULAR = 0.6;
}
