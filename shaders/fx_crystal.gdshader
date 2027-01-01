shader_type spatial;
// Ice that grew round a frozen bowl. Flat cut faces, each with its own light.
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec3 wn;
varying float tall;
void vertex() {
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tall = VERTEX.y;
}
void fragment() {
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float face = clamp(dot(normalize(wn), normalize(vec3(-0.45, 0.62, 0.52))) * 0.5 + 0.5, 0.0, 1.0);
	float rim = pow(1.0 - clamp(dot(normalize(wn), eye), 0.0, 1.0), 2.0);
	vec3 c = mix(vec3(0.03, 0.22, 0.52), vec3(0.42, 0.82, 1.0), face);
	c = mix(c, vec3(0.95, 1.0, 1.0), smoothstep(0.80, 0.97, face) * 0.9 + rim * 0.45);
	c *= mix(0.62, 1.08, clamp(tall, 0.0, 1.0));
	ALBEDO = c;
}
