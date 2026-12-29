shader_type spatial;
render_mode cull_disabled;
// Piezas de color por vértice con textura proyectada en tres ejes: casas, balas, señales, rocas.
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float escala = 0.5;
uniform float mezcla = 0.5;
uniform float rugoso = 0.85;
varying vec3 m; varying vec3 mn;
void vertex() { m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; mn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec3 b = pow(abs(normalize(mn)), vec3(4.0)); b /= b.x + b.y + b.z;
	vec3 t = texture(alb, m.zy * escala).rgb * b.x + texture(alb, m.xz * escala).rgb * b.y + texture(alb, m.xy * escala).rgb * b.z;
	float g = dot(t, vec3(0.333)) * 2.3;
	float mancha = texture(ruido, m.xz * 0.06 + m.y * 0.09).r;
	vec3 c = pow(COLOR.rgb, vec3(1.45));
	ALBEDO = c * mix(1.0, g, mezcla) * (0.80 + 0.40 * mancha);
	ROUGHNESS = rugoso;
	SPECULAR = 0.3;
}
