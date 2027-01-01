shader_type spatial;
// Every spark, flame, ring and frost flower on the green, in one draw.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// r: how hot the middle is. g: cover. b: which bits burn away last.
uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
// picture, how solid (0 is pure light), how far burned away, heat
varying flat vec4 job;
varying flat vec4 tint;

void vertex() {
	job = INSTANCE_CUSTOM;
	tint = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
	float cell = floor(job.x + 0.5);
	UV = (UV + vec2(mod(cell, 4.0), floor(cell / 4.0))) * 0.25;
}

void fragment() {
	vec3 s = texture(sheet, UV).rgb;
	float left = smoothstep(job.z * 1.25 - 0.25, job.z * 1.25, s.b + 0.001);
	// The last sliver of each picture is dropped, so no card shows its edge.
	float cover = max(s.g - 0.02, 0.0) * 1.0204 * left * tint.a;
	vec3 hot = mix(tint.rgb, vec3(1.0, 0.97, 0.90), 0.88);
	ALBEDO = mix(tint.rgb, hot, clamp(s.r * job.w, 0.0, 1.0)) * cover;
	ALPHA = cover * job.y;
}
