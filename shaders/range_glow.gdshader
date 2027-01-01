shader_type spatial;
// Light thrown on the grass and the air. UV.x is 0 at the source and 1 where
// it has gone. The vertex colour is how bright it is and what colour.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(1.0);
uniform float power = 1.0;
void fragment() {
	float fall = 1.0 - clamp(UV.x, 0.0, 1.0);
	ALBEDO = tint * COLOR.rgb * (fall * fall * power);
}
