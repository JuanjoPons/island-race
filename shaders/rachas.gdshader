shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;
// Hilos de aire que cruzan la vista cuando sopla una ráfaga.
uniform vec3 ojo;
uniform vec3 rumbo = vec3(0.0, 0.0, 1.0);
uniform float fuerza = 0.0;
varying float v_a;
float az(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
void vertex() {
	float k = float(INSTANCE_ID);
	vec3 caja = vec3(56.0, 9.0, 56.0);
	vec3 o = vec3(az(k + 0.3), az(k + 7.1), az(k + 3.7)) * caja + rumbo * TIME * (26.0 + 16.0 * az(k + 1.9));
	o.y += sin(TIME * 1.3 + k) * 0.5;
	o = mod(o - ojo + caja * 0.5, caja) - caja * 0.5;
	o.y += 2.6;
	vec3 lado = normalize(cross(rumbo, vec3(0.0, 1.0, 0.0)));
	vec3 w = ojo + o + rumbo * VERTEX.x * (2.5 + 3.5 * az(k + 5.0)) + vec3(0.0, 1.0, 0.0) * (VERTEX.y * 0.028 + sin(VERTEX.x * 3.0 + k + TIME * 2.0) * 0.10) + lado * sin(VERTEX.x * 2.0 + k) * 0.12;
	VERTEX = w;
	v_a = (1.0 - smoothstep(16.0, 28.0, length(o.xz))) * smoothstep(2.0, 6.0, length(o)) * (1.0 - VERTEX.x * 0.0);
	v_a *= sin(UV.x * PI);
}
void fragment() {
	ALBEDO = vec3(0.95, 0.98, 1.0);
	ALPHA = v_a * fuerza * 0.42;
}
