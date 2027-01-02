shader_type canvas_item;

// A streak of light that runs across a button every few seconds. It only
// shows on the solid part, so the soft glow round the edge is left alone.

uniform float every = 4.8;
uniform float delay = 0.0;
uniform float strength = 0.45;
uniform float wide = 0.085;
uniform float runs_for = 0.85;

void fragment() {
	vec4 c = COLOR;
	float t = mod(TIME + delay, every);
	float at = mix(-0.25, 1.25, clamp(t / runs_for, 0.0, 1.0));
	float d = abs(UV.x + (UV.y - 0.5) * 0.22 - at);
	float band = smoothstep(wide, 0.0, d) + 0.45 * smoothstep(wide * 0.35, 0.0, abs(d - wide * 1.7));
	band *= step(t, runs_for) * smoothstep(0.90, 1.0, c.a);
	c.rgb += vec3(1.0, 0.97, 0.88) * band * strength;
	COLOR = c;
}
