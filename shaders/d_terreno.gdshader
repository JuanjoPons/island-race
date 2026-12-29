shader_type spatial;
uniform sampler2D distancia : filter_linear, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2D tierra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tierra_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hierbas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D piedras : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D piedras_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 tam_mundo;
varying vec3 mundo;
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	TANGENT = normalize(vec3(1.0, 0.0, 0.0) - NORMAL * NORMAL.x);
	BINORMAL = normalize(cross(NORMAL, TANGENT)) * -1.0;
}
void fragment() {
	vec2 p = mundo.xz;
	float lat = texture(distancia, p / tam_mundo + 0.5).r;
	float a = abs(lat);
	float r1 = texture(ruido, p * 0.019).r;
	float r2 = texture(ruido, p * 0.11).r;
	float r3 = texture(ruido, p * 0.0043 + 0.31).r;
	// Campo: hierba seca y verde a dos escalas, para que no se note la repetición
	vec3 h = mix(texture(hierbas, p * 0.23).rgb, texture(hierbas, p.yx * 0.061 + 0.37).rgb, 0.45);
	float g = dot(h, vec3(0.33));
	vec3 seca = mix(vec3(g), h, 0.35) * vec3(1.22, 1.03, 0.64);
	vec3 verde = h * vec3(0.66, 0.76, 0.46);
	vec3 col = mix(verde, seca, smoothstep(0.40, 0.62, r3 + (r2 - 0.5) * 0.30));
	col *= 0.72 + 0.56 * r1;
	// Camino: tierra rojiza, rodadas pisadas, gravilla en el centro y los bordes
	vec3 t = mix(texture(tierra, p * 0.31).rgb, texture(tierra, p.yx * 0.083 + 0.2).rgb, 0.35);
	vec3 camino = t * mix(vec3(1.42, 0.98, 0.72), vec3(1.40, 1.12, 0.90), r1);
	float rod = smoothstep(0.85, 0.15, abs(a - 1.85 - (r1 - 0.5) * 0.9));
	rod = max(rod, smoothstep(0.8, 0.1, abs(a - 3.9 - (r2 - 0.5) * 1.4)) * 0.5);
	vec3 gr = texture(piedras, p * 0.36).rgb;
	float alto = dot(gr, vec3(0.33));
	float grava = smoothstep(0.50, 0.68, alto * 0.75 + r2 * 0.55 - rod * 0.22 + smoothstep(3.5, 6.0, a) * 0.16);
	camino *= 0.80 + 0.40 * r2;
	camino = mix(camino, camino * 0.72, rod);
	camino = mix(camino, gr * vec3(1.42, 1.22, 1.02), grava * 0.75);
	float borde = 6.1 + (r2 - 0.5) * 3.4 + (r1 - 0.5) * 1.2;
	float fuera = smoothstep(borde - 0.55, borde + 0.55, a + (alto - 0.4) * 1.2);
	col = mix(camino, col, fuera);
	// Afloramientos de roca en pendientes y costa
	float cota = mundo.y + (r2 - 0.5) * 2.4;
	float roca = max(1.0 - smoothstep(1.4, 3.4, cota), smoothstep(0.30, 0.50, 1.0 - normalize(cross(dFdy(mundo), dFdx(mundo))).y * sign(normalize(cross(dFdy(mundo), dFdx(mundo))).y)));
	vec3 rk = texture(piedras, p * 0.10).rgb * vec3(1.65, 1.48, 1.22);
	col = mix(col, rk, roca);
	col *= mix(0.55, 1.0, smoothstep(-1.0, 0.8, cota));
	ALBEDO = col;
	vec3 n1 = texture(tierra_n, p * 0.31).rgb;
	vec3 n2 = texture(piedras_n, p * 0.36).rgb;
	NORMAL_MAP = mix(n1, n2, clamp(max(grava * (1.0 - fuera), roca), 0.0, 1.0));
	NORMAL_MAP_DEPTH = mix(0.75, 0.7, fuera);
	ROUGHNESS = mix(0.86 - rod * 0.10, 0.97, fuera);
	SPECULAR = 0.25;
}
