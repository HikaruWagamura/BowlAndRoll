shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx, shadows_disabled;

// A painted floor: lawn, carpet, wood or stone from one picture that repeats.
// Alpha in the picture is shine, or light given off when glow is above nothing.
uniform sampler2D face : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float metres = 4.0;
uniform float half_width = 2.9;
uniform float glow = 0.0;
uniform float gloss = 0.3;
uniform float lift = 1.0;
// How strong the lights are where it is laid, set by the rink.
uniform float room = 0.42;
uniform float wet = 0.0;
uniform vec3 trim : source_color = vec3(0.05, 0.09, 0.26);
uniform vec3 piping : source_color = vec3(0.90, 0.68, 0.28);
uniform float border = 0.0;
uniform vec3 line_colour : source_color = vec3(0.95, 0.96, 0.92);
uniform vec4 chalk_lines = vec4(0.0);
uniform float chalk_tee = 0.0;
varying vec3 world_position;

float stripe_of(float away, float px) {
	float half_line = 0.019;
	return (1.0 - smoothstep(half_line, half_line + px, abs(away))) * min(1.0, half_line * 2.0 / px);
}

float painted(vec2 p, vec2 px) {
	if (chalk_lines.w <= 0.0) {
		return 0.0;
	}
	float side = chalk_lines.x;
	float inside = step(chalk_lines.z + 0.55, p.y) * step(p.y, chalk_lines.y - 0.55);
	float middle = stripe_of(p.x, px.x) * step(chalk_lines.z + 1.2, p.y) * step(p.y, -6.2) * 0.72;
	float sides = stripe_of(abs(p.x) - side, px.x) * inside;
	float ends = max(stripe_of(p.y - chalk_lines.z - 0.55, px.y), stripe_of(p.y - chalk_lines.y + 0.55, px.y)) * step(abs(p.x), side);
	float tee = stripe_of(p.y - chalk_tee, px.y) * step(abs(p.x), 0.6);
	return max(max(middle, sides), max(ends, tee));
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz;
	vec2 px = max(fwidth(p), vec2(0.002));
	vec4 seen = texture(face, p / metres);
	// Broad light and shade, so the repeat never reads as wallpaper.
	float broad = texture(noise_tex, p * 0.0062).r;
	vec3 color = seen.rgb * lift * (0.90 + broad * 0.20);
	float shine = seen.a;
	if (border > 0.0) {
		float away = half_width - abs(p.x);
		float edge = 1.0 - smoothstep(border - px.x, border + px.x, away);
		float pipe = 1.0 - smoothstep(0.030, 0.030 + px.x, abs(away - border));
		color = mix(mix(color, trim, edge), piping, pipe);
		shine = mix(shine, 0.1, edge);
	}
	color = mix(color, line_colour, painted(p, px) * 0.85);
	color *= 1.0 - wet * 0.22;
	ALBEDO = color * room;
	if (glow > 0.0) {
		EMISSION = color * shine * glow;
		ROUGHNESS = 0.42;
		SPECULAR = 0.25;
	} else {
		ROUGHNESS = mix(0.86, 0.24, clamp(shine * gloss + wet * 0.3, 0.0, 1.0));
		SPECULAR = mix(0.10, 0.42, clamp(shine * gloss + wet * 0.3, 0.0, 1.0));
	}
}
