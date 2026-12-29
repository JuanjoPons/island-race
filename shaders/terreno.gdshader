shader_type spatial;
// Pinta el camino, los campos y la costa según la distancia al eje de la pista.
uniform sampler2D distancia : filter_linear, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec2 tam_mundo;
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mundo.xz;
	float lat = texture(distancia, p / tam_mundo + 0.5).r;
	float a = abs(lat);
	float r1 = texture(ruido, p * 0.021).r;
	float r2 = texture(ruido, p * 0.13).r;
	float r3 = texture(ruido, p * 0.0043 + 0.31).r;
	vec3 verde = mix(vec3(0.13, 0.19, 0.055), vec3(0.24, 0.27, 0.085), r1);
	vec3 seco = mix(vec3(0.40, 0.33, 0.13), vec3(0.50, 0.42, 0.19), r2);
	vec3 col = mix(verde, seco, smoothstep(0.44, 0.60, r3 + (r2 - 0.5) * 0.12));
	col *= 0.82 + 0.36 * r2;
	// Camino de tierra rojiza con rodadas y borde irregular
	float borde = 6.0 + (r2 - 0.5) * 2.6;
	vec3 tierra = mix(vec3(0.33, 0.175, 0.10), vec3(0.46, 0.28, 0.17), r1 * 0.6 + r2 * 0.4);
	float rodada = smoothstep(0.75, 0.2, abs(a - 1.9 - (r1 - 0.5) * 0.8));
	tierra *= 1.0 - rodada * 0.22;
	tierra = mix(tierra, vec3(0.56, 0.36, 0.21), smoothstep(3.6, 5.6, a) * 0.5);
	tierra *= 0.86 + 0.3 * texture(ruido, p * 0.41).r;
	col = mix(tierra, col, smoothstep(borde - 0.7, borde + 0.7, a));
	// Grano fino y gravilla, que se atenúa con la distancia
	float g1 = texture(ruido, p * 0.93).r;
	float g2 = texture(ruido, p.yx * 2.7 + 0.4).r;
	float cerca = 1.0 - smoothstep(15.0, 60.0, length(VERTEX));
	col *= 1.0 + cerca * ((g1 - 0.5) * 0.7 + (g2 - 0.5) * 0.9);
	col = mix(col, vec3(0.62, 0.50, 0.38), cerca * smoothstep(0.66, 0.72, g2 * 0.6 + g1 * 0.4) * (1.0 - smoothstep(6.0, 9.0, a)) * 0.6);
	// Costa
	float cota = mundo.y + (r2 - 0.5) * 1.6;
	col = mix(vec3(0.62, 0.52, 0.36) * (0.8 + 0.4 * r2), col, smoothstep(1.6, 3.0, cota));
	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
