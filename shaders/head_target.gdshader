shader_type spatial;
// The head, marked out like a proper target: rings at half a metre, one
// metre and a metre and a half, a mown centre, and a slow sweep of light.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 lead : source_color = vec3(1.0, 0.86, 0.42);
uniform float held = 0.0;
varying vec2 spot;

void vertex() {
	spot = VERTEX.xz;
}

float ring(float r, float at, float wide, float aa) {
	return 1.0 - smoothstep(wide - aa, wide + aa, abs(r - at));
}

void fragment() {
	float r = length(spot);
	float a = atan(spot.y, spot.x) / TAU + 0.5;
	float aa = max(fwidth(r), 0.002);
	float thin = max(0.010, aa * 0.6);
	float outer = ring(r, 1.5, thin * 1.5, aa) + ring(r, 1.44, thin * 0.6, aa) * 0.6;
	float mid = ring(r, 1.0, thin * 1.1, aa);
	float close = ring(r, 0.5, thin * 1.4, aa);
	// Marks every 30 degrees outside, every 90 on the metre ring.
	float turn = abs(fract(a * 12.0 + 0.5) - 0.5) / 12.0 * TAU * r;
	float tick = (1.0 - smoothstep(thin, thin + aa, turn)) * step(1.36, r) * step(r, 1.44);
	float quarter = abs(fract(a * 4.0 + 0.5) - 0.5) / 4.0 * TAU * r;
	float cross_mark = (1.0 - smoothstep(thin, thin + aa, quarter)) * step(0.90, r) * step(r, 1.10);
	float sweep = pow(fract(a - TIME * 0.09), 5.0);
	float wave = fract(TIME * 0.42);
	float pulse = ring(r, mix(0.24, 0.50, wave), 0.016 + aa, aa * 2.0) * (1.0 - wave);
	float chalk = clamp(outer + mid * 0.80 + tick * 0.8 + cross_mark * 0.8, 0.0, 1.0);
	float glow = exp(-abs(r - 0.5) * 16.0) * mix(0.22, 0.46, held);
	float pool = smoothstep(0.5, 0.0, r) * 0.16 + step(r, 1.5) * sweep * 0.10;
	vec3 color = mix(vec3(1.0), lead, clamp(close + pulse + glow * 2.0 + pool * 3.0, 0.0, 1.0));
	ALBEDO = color;
	ALPHA = clamp(chalk * mix(0.62, 0.95, sweep) + close * 0.95 + pulse * 0.8 + glow + pool, 0.0, 1.0);
}
