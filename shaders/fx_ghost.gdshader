shader_type spatial;
// Where the phantom was a moment ago.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec3 tint : source_color = vec3(0.6, 0.35, 1.0);
uniform float show = 1.0;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.7);
	ALBEDO = tint * (0.10 + rim * 1.1) * show;
}
