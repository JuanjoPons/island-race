shader_type sky;
uniform sampler2D foto : filter_linear, repeat_enable;
uniform float giro = 0.0;
uniform float fuerza = 1.0;
void sky() {
	vec2 uv = vec2(fract(SKY_COORDS.x + giro), SKY_COORDS.y);
	vec3 c = pow(textureLod(foto, uv, 0.0).rgb, vec3(2.2));
	// Aclara el azul oscuro del cenit de la foto
	vec3 k = min(c / max(vec3(1.0) - c, vec3(0.012)), vec3(28.0));
	k += vec3(0.045, 0.085, 0.135) * (1.0 - smoothstep(0.15, 0.9, max(k.r, k.b)));
	COLOR = k * fuerza;
}
