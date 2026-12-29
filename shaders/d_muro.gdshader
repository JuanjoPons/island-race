shader_type spatial;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
void vertex() {
	TANGENT = vec3(0.0);
}
void fragment() {
	vec2 uv = UV / vec2(2.6, 1.3);
	// Base tangente a partir de las derivadas
	vec3 dp1 = dFdx(VERTEX); vec3 dp2 = dFdy(VERTEX); vec2 du1 = dFdx(UV); vec2 du2 = dFdy(UV);
	vec3 p2 = cross(dp2, NORMAL); vec3 p1 = cross(NORMAL, dp1);
	vec3 T = p2 * du1.x + p1 * du2.x; vec3 B = p2 * du1.y + p1 * du2.y;
	float inv = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
	vec3 n = texture(nrm, uv).rgb * 2.0 - 1.0; n.xy *= 1.15;
	NORMAL = normalize(T * inv * n.x - B * inv * n.y + NORMAL * n.z);
	float t = texture(ruido, UV * 0.05).r;
	ALBEDO = texture(alb, uv).rgb * (0.72 + 0.56 * t) * mix(0.55, 1.0, smoothstep(-0.1, 0.35, COLOR.r));
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
}
