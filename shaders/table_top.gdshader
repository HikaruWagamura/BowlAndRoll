shader_type spatial;
// The board's light is baked into its picture. Only the polish is live.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D baked : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float polish = 1.0;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

float lamp(vec2 hit, vec2 centre, vec2 reach) {
	vec2 d = abs(hit - centre) / reach;
	return smoothstep(1.35, 0.55, d.x) * smoothstep(1.35, 0.55, d.y);
}

void fragment() {
	vec3 wood = texture(baked, UV).rgb * COLOR.rgb;
	vec3 look = normalize(at - CAMERA_POSITION_WORLD);
	vec3 bounce = reflect(look, normalize(facing));
	float glance = 0.045 + 0.60 * pow(1.0 - clamp(dot(-look, normalize(facing)), 0.0, 1.0), 4.0);
	float shine = 0.0;
	if (bounce.y > 0.02) {
		vec2 hit = at.xz + bounce.xz * ((3.6 - at.y) / bounce.y);
		shine = lamp(hit, vec2(-1.3, -3.4), vec2(1.5, 0.8)) + 0.5 * lamp(hit, vec2(2.6, -4.6), vec2(0.8, 1.6));
	}
	// A dim room above, the lamps over it.
	vec3 room = vec3(0.16, 0.10, 0.09) + vec3(1.0, 0.86, 0.66) * shine * 2.6;
	ALBEDO = wood + room * glance * polish * COLOR.a;
}
