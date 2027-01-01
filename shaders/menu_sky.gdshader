shader_type sky;

// Last light over the club. Navy overhead, coral at the hedge line,
// a few early stars and slow bands of cloud.
uniform vec3 top : source_color = vec3(0.035, 0.065, 0.20);
uniform vec3 middle : source_color = vec3(0.30, 0.20, 0.42);
uniform vec3 low : source_color = vec3(0.98, 0.52, 0.34);
uniform vec3 ground : source_color = vec3(0.10, 0.12, 0.18);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void sky() {
	float h = EYEDIR.y;
	vec3 col = mix(low, middle, smoothstep(0.0, 0.17, h));
	col = mix(col, top, smoothstep(0.10, 0.42, h));
	vec2 band = vec2(atan(EYEDIR.x, -EYEDIR.z) * 3.2 + TIME * 0.006, h * 17.0);
	float cloud = noise(band) * 0.6 + noise(band * 2.3 + 4.0) * 0.4;
	cloud = smoothstep(0.52, 0.80, cloud) * smoothstep(0.03, 0.10, h) * (1.0 - smoothstep(0.20, 0.36, h));
	col = mix(col, mix(vec3(1.0, 0.60, 0.42), vec3(0.42, 0.25, 0.45), smoothstep(0.06, 0.24, h)), cloud * 0.55);
	vec2 cell = vec2(atan(EYEDIR.x, -EYEDIR.z), h) * 60.0;
	float star = step(0.975, hash(floor(cell))) * smoothstep(0.32, 0.05, length(fract(cell) - 0.5));
	col += star * smoothstep(0.20, 0.45, h) * 0.8;
	COLOR = h < 0.0 ? mix(low * 0.5, ground, smoothstep(0.0, -0.08, h)) : col;
}
