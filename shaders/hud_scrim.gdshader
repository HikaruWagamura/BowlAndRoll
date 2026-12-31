shader_type canvas_item;

void fragment() {
	float top = smoothstep(0.15, 0.0, UV.y);
	float alpha = top * 0.62;
	COLOR = vec4(0.02, 0.035, 0.11, alpha);
}
