shader_type canvas_item;

// A glint across the chrome every few seconds.
void fragment() {
	vec4 col = texture(TEXTURE, UV);
	float run = fract(TIME * 0.17) * 4.0 - 0.8;
	float band = smoothstep(0.10, 0.0, abs(UV.x + UV.y * 0.35 - run));
	float bright = smoothstep(0.35, 0.95, max(col.r, max(col.g, col.b)));
	col.rgb += band * bright * 0.55;
	COLOR = col * COLOR;
}
