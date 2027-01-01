shader_type spatial;
// A raked bunker with a turf lip.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float grain = texture(noise_tex, wp.xz * 0.32).r - 0.5;
	float near = 1.0 - smoothstep(6.0, 22.0, length(CAMERA_POSITION_WORLD - wp));
	float rake = sin((wp.x * 0.5 + wp.z + grain * 0.25) * 26.0) * 0.045 * near;
	vec3 c = vec3(0.66, 0.47, 0.23) * (0.96 + rake + grain * 0.20);
	c *= mix(1.0, 0.62, smoothstep(0.62, 0.90, UV.x));
	float w = max(fwidth(UV.x), 0.003);
	float lip = smoothstep(0.90 - w, 0.90 + w, UV.x);
	c = mix(c, mix(vec3(0.20, 0.46, 0.12), vec3(0.05, 0.22, 0.05), smoothstep(0.90, 1.0, UV.x)), lip);
	ALBEDO = c;
}
