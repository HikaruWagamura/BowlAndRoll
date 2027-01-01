shader_type spatial;
// Light a target or a strip throws on the grass. UV.x is 0 at the source.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(0.1, 0.4, 1.0);
uniform float power = 0.5;
void fragment() {
	float fall = 1.0 - clamp(UV.x, 0.0, 1.0);
	ALBEDO = tint * fall * fall * power;
}
