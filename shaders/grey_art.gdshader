shader_type canvas_item;
// Takes the gold out of a picture and leaves it silver.
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = vec4(vec3(dot(c.rgb, vec3(0.34, 0.50, 0.16))) * 1.12, c.a) * COLOR;
}
