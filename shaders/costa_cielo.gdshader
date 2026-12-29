shader_type sky;
uniform sampler2D foto : filter_linear, repeat_enable;
uniform float giro = 0.0;
uniform float fuerza = 1.0;
void sky() {
	vec2 uv = vec2(atan(EYEDIR.x, -EYEDIR.z) / TAU + 0.5 + giro, acos(clamp(EYEDIR.y, -1.0, 1.0)) / PI);
	vec3 c = pow(textureLod(foto, uv, 0.0).rgb, vec3(2.2));
	COLOR = min(c / max(vec3(1.0) - c, vec3(0.012)), vec3(28.0)) * fuerza;
}
