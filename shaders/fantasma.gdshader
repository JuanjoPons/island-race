shader_type spatial;
render_mode unshaded, shadows_disabled, blend_mix, depth_draw_always;
uniform vec3 color : source_color = vec3(0.25, 0.85, 1.0);
void fragment() {
	float borde = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
	ALBEDO = color * (0.55 + borde);
	// Se desvanece al acercarse para no tapar la vista
	float cerca = smoothstep(3.0, 9.0, length(VERTEX));
	ALPHA = mix(0.05, 0.34 + 0.4 * borde, cerca);
}
