shader_type canvas_item;
// The hall in the dark, with its lamps coming up from the floor and the ring
// drawing itself from the bottom to the top. One picture, one draw.

uniform float rise = 0.0;
uniform float ring = 0.0;
uniform float pulse = 0.0;
// Where the painting sits on the page: left, top, width, height.
uniform vec4 frame = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 night : source_color = vec3(0.02, 0.04, 0.12);

void fragment() {
	vec2 at = (UV - frame.xy) / frame.zw;
	// The curtains carry on above the painting, and the floor shines below it.
	float below = max(0.0, at.y - 0.985);
	vec2 look = vec2(at.x, at.y > 0.985 ? 1.97 - at.y : max(at.y, 0.012));
	vec3 c = textureLod(TEXTURE, look, 0.0).rgb;
	vec2 p = vec2(at.x * 0.78, at.y) - vec2(0.391, 0.415);
	float d = length(p);
	float up = 1.0 - at.y;
	float lit = 1.0 - smoothstep(rise - 0.34, rise, up);
	float near = 1.0 - smoothstep(0.012, 0.050, abs(d - 0.238));
	float round_by = abs(atan(p.x, p.y)) / PI;
	float drawn = 1.0 - smoothstep(ring - 0.10, ring, round_by);
	float inner = (1.0 - smoothstep(0.16, 0.34, d)) * clamp(ring, 0.0, 1.0);
	float light = max(lit, inner * 0.7);
	// An unlit tube is the colour of the wall behind it, not a black hole.
	vec3 off = vec3(0.085, 0.095, 0.200) * (0.10 + 1.6 * light) + c * 0.03;
	vec3 seen = mix(c * mix(0.10, 1.0, light), mix(off, c, drawn), near);
	float tip = near * exp(-pow((round_by - ring + 0.04) * 15.0, 2.0)) * step(0.01, ring) * (1.0 - smoothstep(1.0, 1.1, ring));
	seen += vec3(1.0, 0.80, 0.42) * tip * 0.55;
	seen *= 1.0 + pulse * (0.20 + near * 0.9);
	seen += vec3(1.0, 0.72, 0.30) * pulse * 0.14 * exp(-d * 5.0);
	seen *= 1.0 - smoothstep(0.0, 0.16, below) * 0.96;
	if (below > 0.0) {
		seen *= 0.38;
	}
	float keep = smoothstep(-0.30, 0.12, at.y) * (1.0 - smoothstep(0.0, 0.17, below));
	COLOR = vec4(mix(night, seen, keep), COLOR.a);
}
