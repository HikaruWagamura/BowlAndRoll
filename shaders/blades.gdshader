shader_type spatial;
// Close-cut blades around the lens. One patch follows the camera and wraps,
// so the same few thousand tufts cover the whole green.
render_mode cull_disabled, diffuse_burley, specular_disabled, shadows_disabled;

uniform vec3 stripe_a : source_color = vec3(0.4, 0.8, 0.2);
uniform vec3 stripe_b : source_color = vec3(0.16, 0.6, 0.16);
uniform float stripe_width = 1.4;
uniform vec2 centre = vec2(0.0);
uniform float span = 5.0;
uniform vec4 green = vec4(-6.0, -68.0, 6.0, 0.0);
uniform float tone = 0.34;

varying vec3 tint;

void vertex() {
	vec2 spot = MODEL_MATRIX[3].xz;
	vec2 at = centre + mod(spot - centre + span * 0.5, span) - span * 0.5;
	float away = length(at - centre) / (span * 0.5);
	float inside = step(green.x, at.x) * step(at.x, green.z) * step(green.y, at.y) * step(at.y, green.w);
	float tall = (1.0 - smoothstep(0.55, 1.0, away)) * inside;
	mat3 turn = mat3(MODEL_MATRIX);
	vec3 local = turn * VERTEX;
	float sway = sin(TIME * 1.7 + at.x * 3.1 + at.y * 2.3) * 0.0016 * UV.y;
	VERTEX = vec3(at.x + local.x * tall + sway, local.y * tall, at.y + local.z * tall);
	MODELVIEW_MATRIX = VIEW_MATRIX;
	NORMAL = vec3(0.0, 1.0, 0.0);
	float band = step(0.5, fract(at.x / (stripe_width * 2.0)));
	tint = mix(stripe_b, stripe_a, band) * tone * mix(0.70, 1.34, UV.y) * mix(0.86, 1.14, INSTANCE_CUSTOM.x);
}

void fragment() {
	// Both faces of a blade take the light of the turf they stand in.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = tint;
	ROUGHNESS = 0.9;
}
