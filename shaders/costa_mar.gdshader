shader_type spatial;
// Mar de la costa norte: el color y la espuma dependen del fondo; borreguillos con la tramontana.
uniform sampler2D ruido : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fondo : filter_linear, repeat_disable;
uniform vec2 tam_mundo;
uniform vec3 hondura = vec3(0.004, 0.050, 0.120);
uniform vec3 orilla = vec3(0.020, 0.30, 0.34);
uniform float bravo = 1.0;
varying vec3 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float ola(vec2 p) {
	return texture(ruido, p * vec2(0.010, 0.017) + vec2(0.0, TIME * 0.011)).r + 0.6 * texture(ruido, p.yx * vec2(0.043, 0.031) + vec2(TIME * 0.016, 0.0)).r
		+ 0.3 * texture(ruido, p * 0.14 + vec2(TIME * 0.01, TIME * 0.03)).r;
}
void fragment() {
	vec2 p = mundo.xz;
	vec2 uv = p / tam_mundo + 0.5;
	float dentro = step(0.001, uv.x) * step(uv.x, 0.999) * step(0.001, uv.y) * step(uv.y, 0.999);
	float hondo = mix(9.0, -texture(fondo, uv).r, dentro);
	float h = ola(p); float hx = ola(p + vec2(0.8, 0.0)); float hz = ola(p + vec2(0.0, 0.8));
	float lejos = smoothstep(70.0, 800.0, length(VERTEX));
	vec3 n = normalize(vec3((h - hx) * 2.6, 1.0 + lejos * 1.8, (h - hz) * 2.6));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float somero = 1.0 - smoothstep(0.2, 7.5, hondo);
	vec3 c = mix(hondura, orilla, somero * somero);
	float fino = texture(ruido, p * 0.21 + vec2(TIME * 0.02, -TIME * 0.015)).r;
	// Rompiente: bandas que llegan a la orilla
	float banda = 0.5 + 0.5 * sin(hondo * 1.5 + TIME * 1.1 + texture(ruido, p * 0.02).r * 9.0);
	float rompe = smoothstep(4.8, 0.2, hondo + (fino - 0.5) * 3.5) * (0.35 + 0.65 * banda);
	rompe = max(rompe, smoothstep(1.3, 0.3, hondo + (fino - 0.5) * 1.6));
	// Borreguillos mar adentro
	float cresta = smoothstep(1.13, 1.27, h + (fino - 0.5) * 0.25) * smoothstep(0.42, 0.62, texture(ruido, p * vec2(0.09, 0.16) + vec2(0.0, TIME * 0.02)).r);
	float espuma = clamp(rompe * smoothstep(0.28, 0.62, fino + rompe * 0.35) * mix(0.45, 1.0, bravo) + cresta * 0.75 * bravo, 0.0, 1.0);
	ALBEDO = mix(c, vec3(0.86, 0.90, 0.92), espuma);
	SPECULAR = 0.55;
	ROUGHNESS = mix(0.16, 0.75, espuma) + lejos * 0.16;
}
