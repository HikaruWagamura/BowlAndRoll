shader_type spatial;
// Two shadows in one: a tight dark line where the disc touches the wood, and
// a softer one thrown away from the lamps.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float wide = 0.058;
uniform float edge = 1.2064;
varying vec2 rel;
varying vec3 at;

void vertex() {
	rel = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xz;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Nothing to fall on past the edge of the board.
	if (abs(at.y) < 0.02 && length(at.xz) > edge) {
		discard;
	}
	float touch = 1.0 - smoothstep(wide * 0.93, wide * 1.20, length(rel));
	float thrown = 1.0 - smoothstep(wide * 0.72, wide * 1.62, length(rel - vec2(0.021, 0.004)));
	float dark = max(touch * 0.86, thrown * 0.58);
	ALBEDO = vec3(0.075, 0.022, 0.004);
	ALPHA = dark;
}
