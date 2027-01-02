shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx, shadows_disabled;

uniform vec3 stripe_a : source_color = vec3(0.486, 0.690, 0.251);
uniform vec3 stripe_b : source_color = vec3(0.345, 0.545, 0.176);
uniform float stripe_width = 0.48;
uniform float half_width = 2.9;
uniform float depth_fade = 0.16;
uniform sampler2D grass_tex :  filter_linear_mipmap_anisotropic, repeat_enable;
uniform float grass_tex_scale = 2.4;
uniform bool use_grass_tex = false;
uniform float tone = 0.34;
uniform int pattern_mode = 0;
uniform bool carpet_surface = false;
uniform float pile = 0.70;

varying vec3 world_position;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

// Soft blotches, one step to a unit. Read from a picture, which a phone does
// far quicker than working it out for every pixel.
float value_noise(vec2 p) {
	return texture(noise_tex, p / 64.0).r;
}


// Lines painted on the turf. z is near end, far end; w is half the width.
uniform vec4 chalk_lines = vec4(0.0);
uniform float chalk_tee = 0.0;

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
	float band = abs(fract(world_position.x / stripe_width) - 0.5) * 2.0;
	if (pattern_mode == 1) {
		float cx = floor(world_position.x / stripe_width);
		float cz = floor(world_position.z / stripe_width);
		band = abs(mod(cx + cz, 2.0));
	} else if (pattern_mode == 2) {
		band = abs(fract((world_position.x + world_position.z) / stripe_width) - 0.5) * 2.0;
	} else if (pattern_mode == 3) {
		float ring = length(vec2(world_position.x, world_position.z + 34.0)) / max(stripe_width, 0.2);
		band = abs(fract(ring) - 0.5) * 2.0;
	} else if (pattern_mode == 4) {
		float wx = abs(fract(world_position.x / max(stripe_width, 0.08)) - 0.5) * 2.0;
		float wz = abs(fract(world_position.z / max(stripe_width, 0.08)) - 0.5) * 2.0;
		band = mix(wx, wz, 0.5);
	} else if (pattern_mode == 5) {
		band = value_noise(world_position.xz / max(stripe_width, 0.08));
	} else if (pattern_mode == 6) {
		float dx = abs(fract(world_position.x / max(stripe_width, 0.2)) - 0.5);
		float dz = abs(fract(world_position.z / max(stripe_width, 0.2)) - 0.5);
		band = abs(dx + dz - 0.5) * 2.0;
	} else if (pattern_mode == 7) {
		float hz = world_position.z / max(stripe_width, 0.08);
		float hx = world_position.x / max(stripe_width, 0.08) + floor(hz) * 0.5;
		band = abs(fract(hx) - 0.5) * 2.0;
	} else if (pattern_mode == 8) {
		band = abs(fract(world_position.z / max(stripe_width, 0.08)) - 0.5) * 2.0;
	}
	float stripe = smoothstep(0.12, 0.88, band);
	if (pattern_mode == 0 && !carpet_surface) {
		// A mower's width each way, with a crisp edge between them.
		float lane = fract(world_position.x / (stripe_width * 2.0));
		float soft = 0.012 + fwidth(world_position.x / (stripe_width * 2.0));
		stripe = smoothstep(0.5 - soft, 0.5 + soft, lane) * (1.0 - smoothstep(1.0 - soft, 1.0, lane)) + (1.0 - smoothstep(0.0, soft, lane));
	}
	if (carpet_surface) {
		// A weave is a quiet thing. Full strength checks swam up the rink, so
		// they sit back and melt away before they get finer than the screen.
		float fine = max(fwidth(world_position.x), fwidth(world_position.z)) / max(stripe_width, 0.08);
		float keep = (1.0 - smoothstep(0.12, 0.5, fine)) * (pattern_mode == 4 ? 0.22 : (pattern_mode == 5 ? 0.14 : 1.0));
		stripe = mix(0.5, stripe, keep);
	}
	vec3 color = mix(stripe_b, stripe_a, stripe);
	float patch = value_noise(world_position.xz * 0.33);
	color *= 0.98 + patch * 0.06;
	bool carpet = carpet_surface;
	float edge = smoothstep(half_width - 0.7, half_width - 0.02, abs(world_position.x));
	if (!carpet) {
		color = mix(color, color * vec3(0.72, 0.95, 0.55), edge * 0.35);
	}
	float depth = clamp((-world_position.z) / 40.0, 0.0, 1.0);
	color = mix(color, color * vec3(0.86, 1.0, 0.82), depth * depth_fade);
	if (use_grass_tex && !carpet) {
		// The picture holds only light and dark, so every grass keeps its own
		// colour. Two turned copies hide the repeat.
		vec2 tile = world_position.xz / max(grass_tex_scale, 0.05);
		vec2 other = mat2(vec2(0.83, 0.56), vec2(-0.56, 0.83)) * tile * 0.73;
		float mixer = smoothstep(0.35, 0.65, value_noise(world_position.xz * 0.9));
		float cut = mix(texture(grass_tex, tile).g, texture(grass_tex, other).g, mixer);
		color *= tone * mix(0.74, 1.26, cut);
	}
	if (carpet) {
		// Woven loops close up. Further off the lengths it was laid in show,
		// each brushed a shade differently from the next.
		float loops = use_grass_tex ? texture(grass_tex, world_position.xz / 0.62).g : 0.5;
		float length_of = mod(floor(world_position.x / 1.83 + 0.5), 2.0);
		color *= 0.46 * mix(0.52, 1.48, loops) * mix(0.965, 1.035, length_of) * (0.94 + patch * 0.12);
	}
	float paint = painted(world_position.xz, max(fwidth(world_position.xz), vec2(0.002)));
	if (paint > 0.0) {
		// It takes on the tips and misses the gaps, and wears where people walk.
		float worn = mix(0.50, 1.0, value_noise(world_position.xz * vec2(60.0, 40.0))) * mix(0.62, 1.0, value_noise(world_position.xz * 2.3));
		color = mix(color, vec3(0.43, 0.46, 0.40), paint * worn * 0.80);
	}
	ALBEDO = color;
	float pile_n = clamp(pile / 1.6, 0.12, 1.0);
	ROUGHNESS = carpet ? 0.92 : 0.78;
	SPECULAR = carpet ? mix(0.16, 0.06, pile_n) : 0.12;
	METALLIC = 0.0;
}
