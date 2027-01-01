shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 ink : source_color = vec3(0.0, 0.10, 0.03);
varying float seen;

void vertex() {
	seen = INSTANCE_CUSTOM.x;
}

void fragment() {
	ALBEDO = ink;
	ALPHA = (1.0 - smoothstep(0.18, 1.0, length(UV * 2.0 - 1.0))) * 0.72 * seen;
}
