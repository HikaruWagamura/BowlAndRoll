shader_type spatial;
// Light on the wood round the disc that is waiting for you.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, fog_disabled;

uniform float wide = 0.058;
uniform float edge = 1.2064;
varying vec2 rel;
varying vec3 at;

void vertex() {
	rel = VERTEX.xz;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (length(at.xz) > edge) {
		discard;
	}
	float r = length(rel) / wide;
	float breath = 0.72 + 0.28 * sin(TIME * 2.6);
	float ring = 1.0 - smoothstep(0.0, 0.055, abs(r - 1.36));
	float glow = exp(-max(r - 1.0, 0.0) * 4.2) * 0.34;
	ALBEDO = vec3(1.0, 0.90, 0.62);
	ALPHA = (ring * 0.62 + glow) * breath;
}
