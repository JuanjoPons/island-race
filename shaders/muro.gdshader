shader_type spatial;
// Pared seca.
uniform sampler2D piedra : filter_linear_mipmap, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
void fragment() {
	float j = texture(piedra, UV * vec2(0.42, 0.62)).r;
	float t = texture(ruido, UV * 0.23).r;
	vec3 col = mix(vec3(0.42, 0.37, 0.29), vec3(0.66, 0.61, 0.50), t);
	ALBEDO = col * mix(0.28, 1.0, smoothstep(0.03, 0.26, j));
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
