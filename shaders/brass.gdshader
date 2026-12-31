shader_type spatial;
// Polished brass. The lamps over the table are read off the way a face leans,
// so it shines on every phone without a reflection map.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.70, 0.30);
varying vec3 lean;

void vertex() {
	lean = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(lean);
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 r = reflect(-eye, n);
	float up = r.y * 0.5 + 0.5;
	vec3 color = mix(vec3(0.16, 0.055, 0.012), tint * vec3(0.92, 0.74, 0.52), smoothstep(0.12, 0.78, up));
	float lamp = smoothstep(0.80, 0.97, dot(r, normalize(vec3(-0.30, 0.90, 0.32))));
	float strip = smoothstep(0.90, 0.985, dot(r, normalize(vec3(0.62, 0.42, -0.66))));
	float low = smoothstep(0.55, 0.95, dot(r, normalize(vec3(-0.75, 0.10, 0.65)))) * 0.35;
	color += vec3(1.0, 0.86, 0.60) * (lamp * 1.0 + strip * 0.55 + low);
	ALBEDO = min(color, vec3(1.0));
}
