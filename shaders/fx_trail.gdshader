shader_type spatial;
// The mark a special bowl leaves behind it on the grass.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D flow : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0, 0.5, 0.1);
uniform vec3 core : source_color = vec3(1.0, 0.9, 0.6);
uniform float solid = 0.2;
uniform float rough = 1.0;
uniform float drift = 1.5;
uniform float gain = 1.0;

void fragment() {
	float age = 1.0 - COLOR.a;
	float across = abs(UV.y * 2.0 - 1.0);
	vec3 n = texture(flow, vec2(UV.x * 0.42 + TIME * drift * 0.2, UV.y)).rgb;
	float tear = (n.r * 0.6 + n.g * 0.4) * rough;
	float body = 1.0 - smoothstep(0.30, 1.0, across + tear * (0.35 + age * 0.9));
	float live = body * smoothstep(0.0, 0.25, COLOR.a) * (1.0 - age * 0.55);
	float mid = (1.0 - smoothstep(0.0, 0.55, across + tear * 0.35 + age * 0.55));
	ALBEDO = mix(tint, core, mid) * live * gain;
	ALPHA = live * solid;
}
