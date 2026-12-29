shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tinte = vec3(1.0);
uniform float viento = 0.06;
uniform float corte = 0.42;
varying float v_tono;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	v_tono = 0.82 + 0.36 * fract(sin(dot(o.xz, vec2(12.98, 78.23))) * 43758.5);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float r = sin(TIME * 1.7 + w.x * 0.35 + w.z * 0.28) + 0.5 * sin(TIME * 3.9 + w.x * 1.1 + VERTEX.y * 2.0);
	VERTEX.x += r * viento * COLOR.a;
	VERTEX.z += r * viento * 0.5 * COLOR.a;
}
void fragment() {
	vec4 t = texture(alb, UV);
	ALBEDO = t.rgb * tinte * COLOR.rgb * v_tono;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = corte;
	// Las hojas dejan pasar luz: misma normal por las dos caras
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = normalize(NORMAL);
	BACKLIGHT = t.rgb * tinte * COLOR.rgb * 0.22;
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
}
