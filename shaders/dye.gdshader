shader_type canvas_item;
// Puts a chosen colour on the coloured part of the disc picture.
uniform vec3 tint : source_color = vec3(1.0);

void fragment() {
	vec4 seen = texture(TEXTURE, UV);
	float top = max(seen.r, max(seen.g, seen.b));
	float low = min(seen.r, min(seen.g, seen.b));
	float strong = smoothstep(0.15, 0.60, (top - low) / max(top, 0.001));
	COLOR = vec4(mix(seen.rgb, tint * mix(0.45, 1.15, top), strong), seen.a * COLOR.a);
}
