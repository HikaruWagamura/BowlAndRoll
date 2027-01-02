shader_type canvas_item;
// Takes the gold out of a picture and leaves it silver.
void fragment() {
	COLOR.rgb = vec3(dot(COLOR.rgb, vec3(0.34, 0.50, 0.16))) * 1.12;
}
