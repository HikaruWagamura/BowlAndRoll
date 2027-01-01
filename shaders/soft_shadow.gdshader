shader_type spatial;
// Darkest where the bowl meets the grass, gone at the edge.
render_mode unshaded, depth_draw_never, shadows_disabled;

uniform float reach = 0.27;
varying vec2 spot;

void vertex() {
	spot = VERTEX.xz;
}

void fragment() {
	float r = length(spot) / reach;
	ALBEDO = vec3(0.01, 0.035, 0.02);
	ALPHA = 0.74 * pow(1.0 - clamp(r, 0.0, 1.0), 1.15);
}
