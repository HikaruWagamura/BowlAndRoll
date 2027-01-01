shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float a = texture(noise_tex, wp.xz * 0.045 + vec2(TIME * 0.010, TIME * 0.006)).r;
	float b = texture(noise_tex, wp.xz * 0.070 - vec2(TIME * 0.008, TIME * 0.012)).r;
	float ripple = smoothstep(0.50, 0.62, a * 0.5 + b * 0.5);
	float glint = smoothstep(0.60, 0.68, a * 0.5 + b * 0.5);
	vec3 c = mix(vec3(0.010, 0.045, 0.14), vec3(0.03, 0.20, 0.42), ripple) + vec3(0.55, 0.75, 1.0) * glint * 0.7;
	float rim = smoothstep(0.86, 0.90, UV.x);
	float stone = smoothstep(0.90, 0.92, UV.x);
	c = mix(c, vec3(0.35, 0.80, 1.0), rim * (1.0 - stone));
	c = mix(c, vec3(0.16, 0.19, 0.30) + texture(noise_tex, wp.xz * 0.5).r * 0.10, stone);
	ALBEDO = c;
}
