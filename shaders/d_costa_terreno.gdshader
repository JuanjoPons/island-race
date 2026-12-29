shader_type spatial;
// Costa norte: pizarra oscura, tierra rojiza, matas bajas, arena en la cala y acantilados con estratos.
uniform sampler2D distancia : filter_linear, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2D tierra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tierra_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hierbas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D piedras : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D piedras_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 tam_mundo;
varying vec3 mundo;
varying vec3 nm;
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = NORMAL;
	TANGENT = normalize(vec3(1.0, 0.0, 0.0) - NORMAL * NORMAL.x);
	BINORMAL = normalize(cross(NORMAL, TANGENT)) * -1.0;
}
void fragment() {
	vec2 p = mundo.xz;
	float a = abs(texture(distancia, p / tam_mundo + 0.5).r);
	float r1 = texture(ruido, p * 0.019).r;
	float r2 = texture(ruido, p * 0.11).r;
	float r3 = texture(ruido, p * 0.0063 + 0.31).r;
	vec3 gr = texture(piedras, p * 0.36).rgb;
	float alto = dot(gr, vec3(0.33));
	vec3 t = mix(texture(tierra, p * 0.31).rgb, texture(tierra, p.yx * 0.083 + 0.2).rgb, 0.35);
	// Campo: matas ralas, claros de tierra roja y losas de pizarra
	vec3 h = mix(texture(hierbas, p * 0.23).rgb, texture(hierbas, p.yx * 0.061 + 0.37).rgb, 0.45);
	float g = dot(h, vec3(0.33));
	vec3 mata = mix(h * vec3(0.62, 0.72, 0.48), mix(vec3(g), h, 0.3) * vec3(1.05, 0.96, 0.66), smoothstep(0.38, 0.66, r1));
	vec3 col = mix(mata, t * vec3(1.30, 0.70, 0.50), smoothstep(0.48, 0.60, r3 + (r2 - 0.5) * 0.42));
	float losa = smoothstep(0.52, 0.60, r2 * 0.55 + r1 * 0.45 + (alto - 0.4) * 0.2);
	col = mix(col, gr * vec3(0.62, 0.60, 0.64), losa * 0.85);
	col *= 0.74 + 0.52 * r1;
	// Camino de tierra roja con gravilla de pizarra
	vec3 camino = t * mix(vec3(1.62, 0.86, 0.62), vec3(1.52, 1.02, 0.80), r1);
	float rod = smoothstep(0.85, 0.15, abs(a - 1.85 - (r1 - 0.5) * 0.9));
	rod = max(rod, smoothstep(0.8, 0.1, abs(a - 3.9 - (r2 - 0.5) * 1.4)) * 0.5);
	float grava = smoothstep(0.50, 0.68, alto * 0.75 + r2 * 0.55 - rod * 0.22 + smoothstep(3.5, 6.0, a) * 0.16);
	camino *= 0.80 + 0.40 * r2;
	camino = mix(camino, camino * 0.72, rod);
	camino = mix(camino, gr * vec3(0.98, 0.86, 0.84), grava * 0.7);
	float borde = 6.1 + (r2 - 0.5) * 3.4 + (r1 - 0.5) * 1.2;
	float fuera = smoothstep(borde - 0.55, borde + 0.55, a + (alto - 0.4) * 1.2);
	col = mix(camino, col, fuera);
	// Arena de la cala, más oscura donde está mojada
	float cota = mundo.y + (r2 - 0.5) * 1.6;
	vec3 fina = texture(tierra, p * 0.12).rgb;
	vec3 arena = vec3(0.62, 0.43, 0.285) * (0.74 + 0.9 * dot(fina, vec3(0.33))) * (0.9 + 0.2 * r1);
	arena = mix(arena * mix(0.74, 0.86, r2), arena, max(fuera, 1.0 - rod));
	float playa = 1.0 - smoothstep(4.3, 5.9, cota);
	col = mix(col, arena, playa);
	// Acantilado: la roca se proyecta de lado para que no se estire
	float pared = smoothstep(0.82, 0.66, nm.y + (r2 - 0.5) * 0.16);
	if (pared > 0.0) {
		vec3 b = pow(abs(nm), vec3(3.0)); b /= b.x + b.y + b.z;
		vec3 q = mundo * 0.13;
		vec3 rk = texture(piedras, q.zy * vec2(1.0, 1.7)).rgb * b.x + texture(piedras, q.xz).rgb * b.y + texture(piedras, q.xy * vec2(1.0, 1.7)).rgb * b.z;
		float estrato = texture(ruido, vec2((p.x + p.y) * 0.005, mundo.y * 0.10 + r1 * 0.3)).r;
		float veta = texture(ruido, vec2((p.x - p.y) * 0.021, mundo.y * 0.045 + 0.4)).r;
		rk *= mix(vec3(0.66, 0.63, 0.68), vec3(1.12, 0.98, 0.90), smoothstep(0.30, 0.72, estrato * 0.6 + veta * 0.4));
		rk = mix(rk, rk * vec3(1.35, 0.84, 0.64), smoothstep(0.50, 0.70, veta) * 0.7);
		EMISSION = rk * vec3(0.055, 0.075, 0.095) * pared;
		col = mix(col, rk, pared);
	}
	col *= mix(0.42, 1.0, smoothstep(-0.6, 1.3, cota));
	ALBEDO = col;
	vec3 n1 = texture(tierra_n, p * 0.31).rgb;
	vec3 n2 = texture(piedras_n, p * 0.36).rgb;
	NORMAL_MAP = mix(n1, n2, clamp(max(max(grava * (1.0 - fuera), losa * fuera) * (1.0 - playa), pared * 0.6), 0.0, 1.0));
	NORMAL_MAP = mix(NORMAL_MAP, vec3(0.5, 0.5, 1.0), pared * 0.8);
	NORMAL_MAP_DEPTH = mix(0.75, 0.35, playa);
	ROUGHNESS = mix(mix(0.86 - rod * 0.10, 0.97, fuera), 0.55, (1.0 - smoothstep(0.2, 1.6, cota)));
	SPECULAR = 0.25;
}
