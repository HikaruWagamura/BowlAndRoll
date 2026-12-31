shader_type canvas_item;

// A rounded plate with a real gradient, a lit top edge and an optional
// sheen that crosses it every few seconds.
uniform vec2 box = vec2(200.0, 64.0);
uniform float radius = 20.0;
uniform vec4 from : source_color = vec4(1.0, 0.83, 0.36, 1.0);
uniform vec4 to : source_color = vec4(0.95, 0.60, 0.11, 1.0);
uniform vec4 line : source_color = vec4(1.0, 1.0, 1.0, 0.25);
uniform vec4 core : source_color = vec4(0.0);
uniform vec4 lip : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float lip_px = 0.0;
uniform float slant = 0.0;
uniform float sheen = 0.0;
uniform float phase = 0.0;

float plate(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = (UV - 0.5) * box;
	float whole = plate(p, box * 0.5 - 1.0, radius);
	float inside = 1.0 - smoothstep(-0.75, 0.75, whole);
	// The face is the plate less the edge it stands on.
	float d = plate(p + vec2(0.0, lip_px * 0.5), box * 0.5 - 1.0 - vec2(0.0, lip_px * 0.5), min(radius, box.y * 0.5 - 1.0 - lip_px * 0.5));
	float t = clamp(mix(UV.y * box.y / max(box.y - lip_px, 1.0), UV.x, slant), 0.0, 1.0);
	vec4 col = mix(from, to, t);
	if (core.a > 0.0) {
		col = t < 0.46 ? mix(from, core, t / 0.46) : mix(core, to, (t - 0.46) / 0.54);
	}
	float rim = smoothstep(-2.4, -0.9, d);
	col = mix(col, vec4(line.rgb, max(col.a, line.a)), rim * line.a * mix(1.0, 0.25, UV.y));
	if (sheen > 0.0) {
		float run = fract(TIME * 0.24 + phase) * 3.4 - 0.6;
		float at = (UV.x * box.x + (UV.y - 0.5) * box.y * 0.7) / max(box.x, 1.0);
		float band = smoothstep(0.13, 0.0, abs(at - run));
		col.rgb += band * sheen * vec3(1.0, 0.97, 0.88);
	}
	if (lip_px > 0.0) {
		col = mix(col, lip, smoothstep(-0.75, 0.75, d));
	}
	COLOR = vec4(col.rgb, col.a * inside) * COLOR;
}
