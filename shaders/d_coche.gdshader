shader_type spatial;
uniform vec3 color : source_color = vec3(0.5);
uniform float rugoso = 0.5;
uniform float metal = 0.0;
uniform float emision = 0.0;
uniform float polvo = 0.5;
uniform float giro = 0.0;
uniform sampler2D ao : filter_linear_mipmap;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
varying vec3 l;
void vertex() { l = VERTEX; }
void fragment() {
	float o = texture(ao, UV).r;
	float r = texture(ruido, l.zy * 0.55 + l.x * 0.31).r;
	float r2 = texture(ruido, l.zy * 2.1 + l.x).r;
	// Polvo del camino: más abajo, en los rincones y sobre lo horizontal
	float s = smoothstep(0.75, -0.25, l.y + (r - 0.5) * 0.9) * 0.75 + (1.0 - o) * 0.35;
	s = clamp(s * polvo * (0.55 + 0.9 * r2), 0.0, 0.85);
	vec3 c = mix(color, vec3(0.38, 0.225, 0.135), s);
	ALBEDO = c * mix(0.35, 1.0, o);
	AO = o;
	ROUGHNESS = mix(rugoso, 0.93, s);
	METALLIC = metal * (1.0 - s);
	EMISSION = color * emision * (1.0 - s * 0.5);
}
