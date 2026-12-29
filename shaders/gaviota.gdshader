shader_type spatial;
render_mode cull_disabled;
// Vuelo en círculos con aleteo; el centro es la posición de cada copia.
void vertex() {
	float k = float(INSTANCE_ID);
	float s = fract(sin(k * 12.9) * 4375.5);
	float g = TIME * (0.28 + 0.16 * s) + k * 1.7;
	float r = 9.0 + 16.0 * s;
	float bate = sin(TIME * (5.0 + 2.0 * s) + k) * smoothstep(-0.2, 0.5, sin(TIME * 0.7 + k * 2.0));
	vec3 v = VERTEX;
	v.y += abs(v.x) * (0.18 + 0.42 * bate);
	float c = cos(-g); float n = sin(-g);
	float b = 0.35; v = vec3(v.x * cos(b) - v.y * sin(b), v.x * sin(b) + v.y * cos(b), v.z);
	VERTEX = vec3(c * v.x + n * v.z, v.y, -n * v.x + c * v.z) + vec3(cos(g) * r, sin(TIME * 0.4 + k) * 2.0, sin(g) * r);
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() { ALBEDO = COLOR.rgb; ROUGHNESS = 0.9; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); EMISSION = COLOR.rgb * 0.18; }
