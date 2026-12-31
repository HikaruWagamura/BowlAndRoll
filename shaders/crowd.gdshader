shader_type spatial;
// Spectators as cards. One draw call for the whole bank: every card picks a
// person and a pose from the sheet, and gets up when the crowd does.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 light_tint : source_color = vec3(1.0);
uniform float cheer = 0.0;
uniform bool face_lens = false;
uniform float haze = 0.0;
uniform vec3 haze_tint : source_color = vec3(0.6, 0.5, 0.6);

varying vec2 cell_uv;

void vertex() {
	// x person, y beat, z turned round, w how hard they are to please
	float up_now = step(INSTANCE_CUSTOM.w, cheer);
	float beat = INSTANCE_CUSTOM.y * 6.2831;
	float hop = up_now * abs(sin(TIME * (5.6 + INSTANCE_CUSTOM.y * 2.2) + beat)) * 0.13;
	float sway = sin(TIME * (0.7 + INSTANCE_CUSTOM.y * 0.6) + beat) * 0.012;
	vec3 seat = MODEL_MATRIX[3].xyz;
	float tall = length(MODEL_MATRIX[1].xyz);
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 up = face_lens ? normalize(INV_VIEW_MATRIX[1].xyz) : vec3(0.0, 1.0, 0.0);
	vec3 at = seat + side * (VERTEX.x + sway) * tall + up * (VERTEX.y + hop) * tall;
	VERTEX = at;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	NORMAL = vec3(0.0, 1.0, 0.0);
	float card = floor(INSTANCE_CUSTOM.x + 0.5) * 2.0 + up_now;
	float across = mix(UV.x, 1.0 - UV.x, step(0.5, INSTANCE_CUSTOM.z));
	cell_uv = (vec2(mod(card, 8.0), floor(card / 8.0)) + vec2(across, UV.y)) / vec2(8.0, 3.0);
}

void fragment() {
	vec4 ink = texture(sheet, cell_uv);
	ALBEDO = mix(ink.rgb * light_tint, haze_tint, haze);
	ALPHA = ink.a;
}
