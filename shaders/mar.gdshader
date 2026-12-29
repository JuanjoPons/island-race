shader_type spatial;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
varying vec3 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = mundo.xz;
	float a = texture(ruido, p * 0.012 + TIME * 0.006).r;
	float b = texture(ruido, p * 0.031 - TIME * 0.009).r;
	float orilla = 1.0 - smoothstep(0.95, 1.22, length(p / vec2(350.0, 290.0)));
	vec3 col = mix(vec3(0.015, 0.13, 0.27), vec3(0.03, 0.42, 0.46), orilla);
	ALBEDO = col + smoothstep(0.62, 0.74, (a + b) * 0.5 + orilla * 0.05) * 0.25;
	ROUGHNESS = 0.25;
	SPECULAR = 0.5;
}
