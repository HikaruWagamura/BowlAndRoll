shader_type spatial;
// The aim line: a band of light with arrows running up it and a proper head.
// UV.x runs across from -1 to 1, UV.y is metres from the start.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.2, 0.9, 1.0);
uniform float total = 6.0;
uniform float half_wide = 0.09;
uniform float pace = 1.0;

void fragment() {
	float u = abs(UV.x);
	float d = UV.y;
	float head = half_wide * 2.9;
	float neck = total - head;
	// How far inside the arrow this spot is, 0 at its edge.
	float body = 0.40 - u;
	float tip = (1.0 - (d - neck) / head) * 0.96 - u;
	float inside = d < neck ? body : tip;
	float aa = max(fwidth(u) * 1.2, 0.012);
	float shape = smoothstep(-aa, aa, inside);
	float edge = smoothstep(-aa, aa, inside) - smoothstep(-aa, aa, inside - 0.10);
	float halo = exp(-max(-inside, 0.0) * 7.0) * (1.0 - shape) * smoothstep(1.0, 0.72, u);
	// Arrows that run away from you, faster as you pull harder.
	float step_long = half_wide * 3.0;
	float run = fract((d + u * half_wide * 1.5) / step_long - TIME * (0.9 + pace * 1.6));
	float beat = smoothstep(0.0, 0.10, run) * smoothstep(0.56, 0.42, run);
	beat = d < neck ? beat : 1.0;
	float lead = smoothstep(0.0, half_wide * 2.2, d);
	vec3 color = mix(tint * 0.50, mix(tint, vec3(1.0), 0.42), beat);
	color = mix(color, vec3(1.0), edge * 0.80);
	float fill = mix(0.46, 0.98, max(beat, edge));
	// A soft dark rim keeps it readable on pale wood.
	float rim = smoothstep(-0.22, 0.0, inside) * (1.0 - shape);
	vec3 round_it = mix(tint * 0.9, vec3(0.0, 0.07, 0.14), rim);
	ALBEDO = mix(round_it, color, shape);
	ALPHA = clamp(shape * fill + max(halo * 0.36, rim * 0.50), 0.0, 1.0) * lead;
}
