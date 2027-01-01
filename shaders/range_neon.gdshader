shader_type spatial;
// A glass tube with the light inside it.
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(0.1, 0.8, 1.0);
uniform float flash = 0.0;
void fragment() {
	float face = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float core = smoothstep(0.55, 0.98, face);
	vec3 c = mix(tint * 0.85, vec3(1.0), core * 0.88);
	ALBEDO = mix(c, vec3(1.0), flash * 0.7);
}
