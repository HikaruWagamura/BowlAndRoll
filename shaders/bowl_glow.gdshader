shader_type spatial;
// Light on the grass round a counting bowl. No drawn ring: a soft pool, and
// two bright sweeps that run round it and fade out behind themselves.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(1.0, 0.78, 0.30);
uniform float power = 1.0;
varying vec2 p;
void vertex() { p = VERTEX.xz; }
void fragment() {
	float r = length(p);
	float a = atan(p.y, p.x);
	float pool = exp(-pow(max(r - 0.16, 0.0) / 0.17, 2.0)) * 0.42;
	float beat = 0.5 + 0.5 * sin(TIME * 3.2);
	float run = fract((a - TIME * 2.1) / PI);
	float sweep = pow(run, 3.0) * smoothstep(1.0, 0.94, run);
	float band = exp(-pow((r - 0.345) / 0.022, 2.0)) + 0.35 * exp(-pow((r - 0.345) / 0.07, 2.0));
	float edge = 1.0 - smoothstep(0.56, 0.70, r);
	float light = (pool * (0.95 + 0.25 * beat) * 1.25 + band * sweep * 1.3) * edge * power;
	// Laid over the grass, not added to it: gold added to green goes lemon.
	ALBEDO = mix(tint, vec3(1.0, 0.97, 0.90), clamp(band * sweep * 0.55 + light * 0.18, 0.0, 0.8));
	ALPHA = clamp(light, 0.0, 0.94);
}
