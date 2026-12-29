shader_type spatial;
// Costa norte, versión ligera: pizarra oscura, tierra rojiza, matas bajas y arena.
uniform sampler2D distancia : filter_linear, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec2 tam_mundo;
varying vec3 mundo;
varying vec3 nm;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; nm = NORMAL; }
void fragment() {
	vec2 p = mundo.xz;
	float a = abs(texture(distancia, p / tam_mundo + 0.5).r);
	float r1 = texture(ruido, p * 0.021).r;
	float r2 = texture(ruido, p * 0.13).r;
	float r3 = texture(ruido, p * 0.0063 + 0.31).r;
	float g1 = texture(ruido, p * 0.93).r;
	vec3 mata = mix(vec3(0.115, 0.15, 0.06), vec3(0.25, 0.255, 0.12), r1);
	vec3 roja = mix(vec3(0.30, 0.125, 0.07), vec3(0.40, 0.20, 0.12), r2);
	vec3 col = mix(mata, roja, smoothstep(0.50, 0.62, r3 + (r2 - 0.5) * 0.35));
	col = mix(col, vec3(0.17, 0.16, 0.165), smoothstep(0.60, 0.68, r2 * 0.6 + r1 * 0.4));
	vec3 tierra = mix(vec3(0.34, 0.145, 0.085), vec3(0.47, 0.25, 0.155), r1 * 0.6 + r2 * 0.4);
	float rodada = smoothstep(0.75, 0.2, abs(a - 1.9 - (r1 - 0.5) * 0.8));
	tierra *= 1.0 - rodada * 0.22;
	float borde = 6.0 + (r2 - 0.5) * 2.6;
	float fuera = smoothstep(borde - 0.7, borde + 0.7, a);
	col = mix(tierra, col, fuera);
	float cerca = 1.0 - smoothstep(15.0, 60.0, length(VERTEX));
	col *= 1.0 + cerca * (g1 - 0.5) * 1.1;
	float cota = mundo.y + (r2 - 0.5) * 1.4;
	vec3 arena = vec3(0.60, 0.40, 0.25) * (0.85 + 0.3 * r2) * mix(0.82, 1.0, fuera);
	col = mix(arena, col, smoothstep(4.3, 5.8, cota));
	float estrato = texture(ruido, vec2((p.x + p.y) * 0.006, mundo.y * 0.11 + r1 * 0.25)).r;
	vec3 pizarra = mix(vec3(0.13, 0.122, 0.13), vec3(0.24, 0.21, 0.19), smoothstep(0.25, 0.75, estrato));
	pizarra = mix(pizarra, vec3(0.34, 0.17, 0.11), smoothstep(0.55, 0.75, r1) * 0.5);
	col = mix(col, pizarra, smoothstep(0.80, 0.62, nm.y + (r2 - 0.5) * 0.15));
	col *= mix(0.45, 1.0, smoothstep(-0.8, 0.9, cota));
	ALBEDO = col * 1.35;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
