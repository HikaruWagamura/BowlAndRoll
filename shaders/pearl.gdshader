shader_type spatial;
// One white ball of the aiming trail, shaded by hand so it looks the same in
// evening sun, under floodlights and on the round table.
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 low : source_color = vec3(0.66, 0.73, 0.83);
varying float seen;

void vertex() {
	seen = INSTANCE_CUSTOM.x;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 color = mix(vec3(1.0), low, smoothstep(0.0, 1.0, 0.5 - n.y * 0.5));
	float spot = smoothstep(0.42, 0.10, length(n.xy - vec2(-0.30, 0.34)));
	ALBEDO = mix(color, vec3(1.0), spot);
	ALPHA = seen;
}
