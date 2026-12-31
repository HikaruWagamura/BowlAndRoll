shader_type spatial;
// The board's aim arrow: one short, solid arrow that fades in from the disc.
// UV.x runs across from -1 to 1, UV.y is metres from the start.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.0, 0.42, 1.0);
uniform float total = 0.3;
uniform float half_wide = 0.06;
uniform float pace = 1.0;

float arrow(vec2 at, float head) {
	float neck = total - head;
	float u = abs(at.x);
	// The shaft swells towards the head. The back of the head is swept.
	float body = mix(0.24, 0.42, clamp(at.y / neck, 0.0, 1.0)) - u;
	float swept = neck - head * 0.16 * (u - 0.42);
	float tip = min(0.94 * (1.0 - (at.y - neck) / head) - u, (at.y - swept) / half_wide);
	return max(at.y < neck + head * 0.3 ? body : -1.0, tip);
}

void fragment() {
	float head = min(half_wide * 1.9, total * 0.5);
	vec2 at = vec2(UV.x, UV.y);
	float inside = arrow(at, head);
	float aa = max(fwidth(UV.x) * 1.3, 0.02);
	float shape = smoothstep(-aa * 0.5, aa * 0.5, inside);
	float rim = shape - smoothstep(0.07, 0.07 + aa, inside);
	float along = clamp(at.y / total, 0.0, 1.0);
	float glint = exp(-pow((along - fract(TIME * (0.55 + pace * 0.7)) * 1.5 + 0.2) * 7.0, 2.0));
	// The room is lit brightly, so the paint starts out deep.
	vec3 color = mix(tint * 0.62, tint, along);
	color = mix(color, vec3(1.0), glint * 0.16);
	color = mix(color, vec3(1.0), rim * 0.80);
	float under = smoothstep(-0.30, 0.02, arrow(at + vec2(-0.06, half_wide * 0.10), head)) * (1.0 - shape);
	ALBEDO = mix(vec3(0.10, 0.03, 0.0), color, shape);
	ALPHA = max(shape, under * 0.34) * smoothstep(0.0, 0.16, along) * smoothstep(1.0, 0.92, abs(UV.x));
}
