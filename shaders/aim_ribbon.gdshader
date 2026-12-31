shader_type spatial;
// The aim line: light lying on the ground. A fine bright thread with a soft
// wash of colour round it, thinning away in the distance. No outlines.
// UV.x runs across from -1 to 1, UV.y is metres from the start.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha, fog_disabled;

uniform vec3 tint : source_color = vec3(0.2, 0.9, 1.0);
uniform float total = 6.0;
uniform float half_wide = 0.09;
uniform float pace = 0.0;
// 0 on grass, 1 on pale wood, where light needs some shade behind it.
uniform float on_wood = 0.0;

void fragment() {
	float t = clamp(UV.y / max(total, 0.01), 0.0, 1.0);
	float narrow = mix(1.0, 0.42, t);
	float u = abs(UV.x) / narrow;
	float aa = max(fwidth(u), 0.01);
	float ends = smoothstep(0.0, 0.07, t) * pow(1.0 - t, 0.75);
	float thread = 1.0 - smoothstep(0.085, 0.085 + aa * 1.5, u);
	float wash = exp(-u * u * 9.0) * (1.0 - smoothstep(0.75, 1.0, u));
	// One slow glint travels up it, quicker with a harder pull.
	float glint = exp(-pow((t - fract(TIME * (0.38 + pace * 0.5)) * 1.3 + 0.12) * 9.0, 2.0));
	vec3 core = mix(vec3(1.0), tint, 0.18);
	vec3 light = core * thread * (0.80 + glint * 0.20) + tint * wash * (0.34 + glint * 0.30);
	float shade = on_wood * wash * 0.55;
	float cover = clamp(thread * 0.88 + wash * mix(0.10, 0.20, on_wood) + shade * (1.0 - thread), 0.0, 1.0);
	vec3 wood_ink = tint * vec3(0.10, 0.34, 0.62) * wash * 0.9 + core * thread;
	ALBEDO = mix(light, wood_ink, on_wood) * ends;
	ALPHA = cover * ends;
}
