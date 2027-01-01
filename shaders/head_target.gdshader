shader_type spatial;
// The head. The turf round the jack is lifted by a pool of light, with one
// chalk circle at a metre. Whoever holds shot tints the light, nothing more.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha, fog_disabled;

uniform vec3 lead : source_color = vec3(1.0, 0.93, 0.74);
uniform float held = 0.0;
varying vec2 spot;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float grain(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	spot = VERTEX.xz;
}

void fragment() {
	float r = length(spot);
	float px = max(fwidth(r), 0.001);
	float half_line = 0.011;
	// Thinner than a pixel means fainter, not flickering.
	float share = min(1.0, half_line * 2.0 / px);
	float line = (1.0 - smoothstep(half_line, half_line + px, abs(r - 1.0))) * share;
	float worn = mix(0.45, 1.0, grain(spot * 95.0)) * mix(0.70, 1.0, grain(spot * 7.0));
	float chalk = line * worn;
	float breath = 0.90 + 0.10 * sin(TIME * 1.6);
	float pool = pow(1.0 - smoothstep(0.0, 1.0, r), 1.25) * mix(0.20, 0.42, held) * breath;
	float skirt = (1.0 - smoothstep(0.92, 1.55, r)) * 0.045;
	vec3 glow = lead * (pool + skirt);
	ALBEDO = glow + vec3(0.95, 0.97, 0.90) * chalk * 0.80;
	ALPHA = clamp(chalk * 0.80 + pool * 0.22, 0.0, 1.0);
}
