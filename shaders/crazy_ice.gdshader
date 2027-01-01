shader_type spatial;
// Rink ice: pale blue, faint skate lines, and a soft shine that moves with you.
render_mode cull_back, diffuse_burley, specular_schlick_ggx, shadows_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float cloud = texture(noise_tex, wp.xz * 0.06).r;
	float fine = texture(noise_tex, wp.xz * vec2(0.9, 0.10) + cloud * 0.2).r;
	float cut = smoothstep(0.012, 0.0, abs(fine - 0.5)) * 0.5;
	vec3 c = mix(vec3(0.20, 0.50, 0.74), vec3(0.46, 0.78, 0.92), smoothstep(0.3, 0.7, cloud));
	ALBEDO = c + cut * vec3(0.35);
	ROUGHNESS = 0.16;
	SPECULAR = 0.7;
}
