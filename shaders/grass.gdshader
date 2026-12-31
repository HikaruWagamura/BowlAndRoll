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

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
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
	vec3 color = mix(stripe_b, stripe_a, stripe);
	float patch = value_noise(world_position.xz * 0.33);
	float grain = value_noise(world_position.xz * 5.5);
	color *= 0.97 + patch * 0.06 + grain * 0.02;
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
		color *= tone * mix(0.52, 1.48, cut);
	}
	if (carpet) {
		color *= 0.74;
	}
	ALBEDO = color;
	float pile_n = clamp(pile / 1.6, 0.12, 1.0);
	ROUGHNESS = carpet ? mix(0.28, 0.78, pile_n) : 0.78;
	SPECULAR = carpet ? mix(0.55, 0.12, pile_n) : 0.12;
	METALLIC = carpet ? 0.06 : 0.0;
}
