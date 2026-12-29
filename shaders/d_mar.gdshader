shader_type spatial;
uniform sampler2D ruido : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float ola(vec2 p) { return texture(ruido, p * 0.011 + TIME * 0.0050).r + 0.6 * texture(ruido, p.yx * 0.037 - TIME * 0.0085).r + 0.3 * texture(ruido, p * 0.13 + TIME * 0.02).r; }
void fragment() {
	vec2 p = mundo.xz;
	float h = ola(p); float hx = ola(p + vec2(0.7, 0.0)); float hz = ola(p + vec2(0.0, 0.7));
	float lejos = smoothstep(80.0, 900.0, length(VERTEX));
	vec3 n = normalize(vec3((h - hx) * 2.2, 1.0 + lejos * 2.0, (h - hz) * 2.2));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float orilla = 1.0 - smoothstep(0.93, 1.20, length(p / vec2(350.0, 290.0)));
	float f = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 4.0);
	vec3 c = mix(vec3(0.006, 0.055, 0.105), vec3(0.03, 0.30, 0.32), orilla);
	float espuma = smoothstep(0.98, 1.16, h * 0.62 + orilla * 0.42) * orilla;
	ALBEDO = mix(c, vec3(0.75, 0.78, 0.76), espuma * 0.7);
	METALLIC = 0.0;
	SPECULAR = 0.6;
	ROUGHNESS = mix(0.10, 0.6, espuma) + lejos * 0.12;
	RIM = f * 0.0;
}
