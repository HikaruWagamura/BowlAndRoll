shader_type canvas_item;
// Metal lettering. Keeps the dark drop shadow as it is and only colours the
// bright letters, top to bottom.

uniform vec4 top_tint : source_color = vec4(1.0, 0.965, 0.812, 1.0);
uniform vec4 mid_tint : source_color = vec4(1.0, 0.824, 0.322, 1.0);
uniform vec4 low_tint : source_color = vec4(0.941, 0.635, 0.102, 1.0);
uniform float top_y = 0.0;
uniform float tall = 40.0;

varying float down;

void vertex() {
	down = (VERTEX.y - top_y) / max(tall, 1.0);
}

void fragment() {
	float t = clamp(down, 0.0, 1.0);
	vec3 metal = t < 0.55 ? mix(top_tint.rgb, mid_tint.rgb, t / 0.55) : mix(mid_tint.rgb, low_tint.rgb, (t - 0.55) / 0.45);
	float lit = step(0.5, max(COLOR.r, max(COLOR.g, COLOR.b)));
	COLOR.rgb = mix(COLOR.rgb, metal, lit);
}
