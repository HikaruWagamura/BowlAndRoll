shader_type spatial;
// Where the phantom was a moment ago.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(0.56, 0.22, 1.0);
uniform float show = 1.0;
void fragment() {
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(edge, 1.6);
	ALBEDO = (tint * (0.16 + rim * 0.95) + vec3(0.55, 0.42, 0.75) * pow(edge, 5.0)) * show;
	ALPHA = (0.30 + rim * 0.50) * show;
}
