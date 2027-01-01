shader_type spatial;
// Dusk water: slow ripples, warm glints, and a pale line where it meets land.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.02, 0.10, 0.24);
uniform vec3 lit : source_color = vec3(0.05, 0.38, 0.52);
uniform vec3 glint : source_color = vec3(1.0, 0.72, 0.45);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float a = texture(noise_tex, wp.xz * 0.045 + vec2(TIME * 0.010, TIME * 0.007)).r;
	float b = texture(noise_tex, wp.xz * 0.078 - vec2(TIME * 0.009, TIME * 0.013)).r;
	float m = a * 0.5 + b * 0.5;
	float far = clamp(length(wp.xz - CAMERA_POSITION_WORLD.xz) / 42.0, 0.0, 1.0);
	float fine = texture(noise_tex, wp.xz * vec2(0.16, 0.42) + vec2(TIME * 0.02, -TIME * 0.015)).r;
	m = m * 0.62 + fine * 0.38;
	vec3 c = mix(deep, lit, smoothstep(0.30, 0.74, m));
	c += glint * smoothstep(0.60, 0.74, m) * mix(0.34, 0.18, far);
	ALBEDO = mix(c, mix(lit, glint, 0.35) * 0.8, far * 0.55);
}
