shader_type canvas_item;
// Light runs across the chrome and the name is left behind it.

uniform float sweep = 0.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float at = UV.x * 0.80 + UV.y * 0.20;
	float shown = 1.0 - smoothstep(sweep - 0.07, sweep, at);
	float edge = exp(-pow((at - sweep + 0.08) * 9.0, 2.0));
	c.rgb = mix(c.rgb, vec3(1.0, 0.93, 0.74), edge * 0.85);
	COLOR = vec4(c.rgb, c.a * shown) * COLOR;
}
