shader_type spatial;
// Barranc, versión ligera: caliza clara, fondo verde, barro y arena.
uniform sampler2D distancia : filter_linear, repeat_disable;
uniform sampler2D rio : filter_linear, repeat_disable;
uniform vec4 cuevas[14];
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
	float valle = smoothstep(33.0, 20.0, mundo.y);
	vec3 mata = mix(mix(vec3(0.17, 0.21, 0.07), vec3(0.34, 0.33, 0.14), r1), mix(vec3(0.07, 0.17, 0.035), vec3(0.16, 0.27, 0.07), r1), valle);
	vec3 roja = mix(vec3(0.34, 0.23, 0.13), vec3(0.44, 0.32, 0.20), r2);
	vec3 col = mix(mata, roja, smoothstep(0.50, 0.62, r3 + (r2 - 0.5) * 0.35));
	col = mix(col, vec3(0.42, 0.38, 0.31), smoothstep(0.60, 0.68, r2 * 0.6 + r1 * 0.4));
	vec3 tierra = mix(vec3(0.42, 0.30, 0.19), vec3(0.58, 0.45, 0.31), r1 * 0.6 + r2 * 0.4);
	float rodada = smoothstep(0.75, 0.2, abs(a - 1.9 - (r1 - 0.5) * 0.8));
	tierra *= 1.0 - rodada * 0.22;
	float agua = texture(rio, p / tam_mundo + 0.5).r + (r2 - 0.5) * 3.0;
	tierra *= mix(1.0, 0.5, smoothstep(9.0, 4.0, agua) * valle);
	float borde = 6.0 + (r2 - 0.5) * 2.6;
	float fuera = smoothstep(borde - 0.7, borde + 0.7, a);
	col = mix(tierra, col, fuera);
	float cerca = 1.0 - smoothstep(15.0, 60.0, length(VERTEX));
	col *= 1.0 + cerca * (g1 - 0.5) * 1.1;
	float cota = mundo.y + (r2 - 0.5) * 1.4;
	vec3 arena = vec3(0.74, 0.60, 0.42) * (0.85 + 0.3 * r2) * mix(0.82, 1.0, fuera);
	col = mix(col, arena, (1.0 - smoothstep(3.3, 4.6, cota)) * smoothstep(182.0, 200.0, p.y));
	float estrato = texture(ruido, vec2((p.x + p.y) * 0.006, mundo.y * 0.11 + r1 * 0.25)).r;
	vec3 pizarra = mix(vec3(0.36, 0.32, 0.25), vec3(0.62, 0.57, 0.46), smoothstep(0.25, 0.75, estrato));
	pizarra = mix(pizarra, vec3(0.46, 0.29, 0.14), smoothstep(0.55, 0.75, r1) * 0.5);
	if (nm.y < 0.85) {
		// Cuevas
		for (int k = 0; k < 14; k++) {
			vec3 cv = mundo - cuevas[k].xyz;
			float e = length(vec2(length(cv.xz) / cuevas[k].w, cv.y / (cuevas[k].w * (cv.y > 0.0 ? 0.62 : 0.42)))) + (r2 - 0.5) * 0.5;
			pizarra *= mix(1.0, 0.045, smoothstep(1.05, 0.72, e)) * (1.0 + 0.18 * smoothstep(1.35, 1.1, e) * smoothstep(1.0, 1.1, e));
		}
	}
	col = mix(col, pizarra, smoothstep(0.80, 0.62, nm.y + (r2 - 0.5) * 0.15));
	col *= mix(0.45, 1.0, smoothstep(-0.8, 0.9, cota));
	ALBEDO = col * 1.02;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
