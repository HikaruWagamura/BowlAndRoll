shader_type spatial;
// A special bowl: painted skin, real relief, polished gold, and light from
// inside. One skin and one relief picture each, both wrapped round the bowl.
render_mode cull_back;

// rgb is the paint. a is how much that spot glows, from 0.2 (none) to 1.
uniform sampler2D skin_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// rg is the lean of the surface, b is where it is metal.
uniform sampler2D relief_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 glow : source_color = vec3(1.0, 0.5, 0.1);
// 0 is spent, 1 is at rest, 2 is at full tilt.
uniform float charge = 1.0;
uniform float beat = 2.0;
uniform float turn = 0.25;
// Which way round the bowl is carried, so the medal is never upside down.
uniform float hand = 1.0;
uniform vec3 pole_axis = vec3(1.0, 0.0, 0.0);
uniform vec3 mesh_center = vec3(0.0);
uniform float pole_half = 1.0;
uniform float dress = 0.0;

varying vec3 obj_pos;
varying vec3 obj_n;
varying vec3 coat;
varying vec3 bounce;

vec3 grounds(vec3 r) {
	vec3 sky = mix(vec3(1.0, 0.80, 0.66), vec3(0.42, 0.46, 0.78), smoothstep(0.02, 0.75, r.y));
	vec3 grass = mix(vec3(0.10, 0.26, 0.05), vec3(0.04, 0.12, 0.03), smoothstep(0.0, -0.7, r.y));
	vec3 seen = mix(grass, sky, smoothstep(-0.03, 0.03, r.y));
	// The banks and the lit windows run round the middle.
	float bank = smoothstep(-0.02, 0.02, r.y) * smoothstep(0.17, 0.12, r.y);
	seen = mix(seen, vec3(0.13, 0.12, 0.22), bank * 0.85);
	float round_it = atan(r.x, r.z) * 9.0;
	float window = smoothstep(0.30, 0.42, abs(fract(round_it) - 0.5)) * smoothstep(0.05, 0.07, r.y) * smoothstep(0.15, 0.13, r.y);
	seen += vec3(1.0, 0.66, 0.24) * window * 1.3;
	return seen;
}

void vertex() {
	obj_pos = VERTEX;
	obj_n = NORMAL;
}

void fragment() {
	vec3 n = normalize(obj_n);
	vec3 pole = normalize(pole_axis) * hand;
	vec3 rel = obj_pos - mesh_center;
	float along_n = dot(rel, pole) / max(pole_half, 0.001);
	vec3 radial = rel - pole * (along_n * pole_half);
	vec3 up = abs(pole.y) > 0.92 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
	vec3 tanv = normalize(cross(up, pole));
	vec3 bitv = cross(pole, tanv);
	float round_it = atan(dot(radial, bitv), dot(radial, tanv)) / TAU + 0.5;
	// The join in the angle would pick the smallest copy of the picture, so
	// the slopes come from whichever side of the join is calm.
	float other = fract(round_it + 0.5);
	vec2 near_side = vec2(dFdx(round_it), dFdy(round_it));
	vec2 far_side = vec2(dFdx(other), dFdy(other));
	bool past = dot(abs(far_side), vec2(1.0)) < dot(abs(near_side), vec2(1.0));
	vec2 calm = past ? far_side : near_side;
	float whole_turn = past ? other - 0.5 : round_it;
	vec2 sx = vec2(calm.x, dFdx(along_n) * -0.5);
	vec2 sy = vec2(calm.y, dFdy(along_n) * -0.5);
	vec2 uv = vec2(whole_turn + turn, 0.5 - along_n * 0.5);
	vec3 tu = normalize(cross(pole, radial));
	vec3 tv = -pole;
	// The ends wear the same medal as the sides, only larger.
	float out_r = length(radial) / max(pole_half, 0.001);
	float cap = smoothstep(0.74, 0.80, abs(along_n));
	float medal = cap * (1.0 - smoothstep(0.60, 0.62, out_r));
	float aim = along_n > 0.0 ? 1.0 : -1.0;
	vec2 flat_uv = vec2(dot(radial, bitv), dot(radial, tanv) * aim) / max(pole_half, 0.001) / 0.60;
	vec2 face_uv = vec2(0.25 + flat_uv.x * 0.0939, 0.5 + flat_uv.y * 0.3189);
	vec4 skin = textureGrad(skin_tex, uv, sx, sy);
	vec3 relief = textureGrad(relief_tex, uv, sx, sy).rgb;
	vec2 fx = dFdx(flat_uv) * vec2(0.0939, 0.3189);
	vec2 fy = dFdy(flat_uv) * vec2(0.0939, 0.3189);
	if (cap > 0.0) {
		skin = mix(skin, textureGrad(skin_tex, face_uv, fx, fy), medal);
		relief = mix(relief, textureGrad(relief_tex, face_uv, fx, fy).rgb, medal);
		tu = normalize(mix(tu, bitv, medal));
		tv = normalize(mix(tv, tanv * aim, medal));
	}
	vec2 lean = (relief.rg - 0.5) * 2.0;
	float metal = relief.b;
	float lit = clamp((skin.a - 0.2) / 0.8, 0.0, 1.0);
	float crease = clamp(length(fwidth(n)) * 3.0, 0.0, 0.45) * (1.0 - medal);
	vec3 bent = normalize(n + tu * lean.x * 0.85 + tv * lean.y * 0.85);
	vec3 wn = normalize((MODEL_MATRIX * vec4(bent, 0.0)).xyz);
	vec3 smooth_n = normalize((MODEL_MATRIX * vec4(n, 0.0)).xyz);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	// The lacquer over the top is smooth. The gold follows the carving.
	vec3 r = reflect(-eye, smooth_n);
	vec3 rm = reflect(-eye, wn);
	float skim = pow(1.0 - clamp(dot(smooth_n, eye), 0.0, 1.0), 4.0);
	float key = smoothstep(0.955, 0.974, dot(r, normalize(vec3(-0.42, 0.86, 0.30))));
	float strip = smoothstep(0.984, 0.992, dot(r, normalize(vec3(0.58, 0.78, 0.22))));
	// A spent bowl goes dark where it used to glow.
	vec3 paint = skin.rgb * (1.0 - crease) * mix(1.0, 0.16, lit * clamp(1.0 - charge, 0.0, 1.0));
	vec3 lacquer = mix(grounds(r), vec3(0.6, 0.66, 0.85), dress * 0.6) * (0.022 + 0.30 * skim) + vec3(1.0, 0.95, 0.86) * (key * 0.34 + strip * 0.22);
	float high = rm.y * 0.5 + 0.5;
	float lamp = smoothstep(0.74, 0.97, dot(rm, normalize(vec3(-0.36, 0.86, 0.36))));
	float side_lamp = smoothstep(0.84, 0.98, dot(rm, normalize(vec3(0.62, 0.44, 0.60))));
	vec3 shine = paint * (mix(0.12, 0.92, smoothstep(0.24, 0.86, high)) + side_lamp * 0.55) + vec3(1.0, 0.84, 0.52) * lamp * 0.62;
	coat = mix(lacquer * (1.0 - crease), shine, metal);
	bounce = vec3(0.10, 0.24, 0.05) * clamp(0.25 - wn.y, 0.0, 1.0) * paint * (1.0 - dress);
	float pulse = 0.86 + 0.14 * sin(TIME * beat * TAU + along_n * 3.0 + round_it * TAU);
	float rim = pow(1.0 - clamp(dot(smooth_n, eye), 0.0, 1.0), 2.6);
	ALBEDO = mix(paint, paint * 0.30, metal);
	EMISSION = mix(glow, skin.rgb, 0.55) * lit * lit * pulse * charge * 0.85 + glow * rim * max(charge - 1.0, 0.0) * 0.55 + shine * metal * 0.16;
	ROUGHNESS = mix(0.30, 0.22, metal);
	METALLIC = 0.0;
	SPECULAR = 0.5;
}

void light() {
	float facing = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	// Wrapped a little, so the dark side still has a colour.
	float soft = clamp((dot(NORMAL, LIGHT) + 0.22) / 1.22, 0.0, 1.0);
	float reach = mix(facing, soft, 0.65) * mix(0.45, 1.0, ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * reach * 0.92;
	vec3 h = normalize(LIGHT + VIEW);
	float spark = pow(clamp(dot(NORMAL, h), 0.0, 1.0), mix(320.0, 40.0, ROUGHNESS));
	// The sun carries the reflections. A floodlight only adds its own spark.
	float whole = LIGHT_IS_DIRECTIONAL ? 1.0 : 0.0;
	SPECULAR_LIGHT += LIGHT_COLOR / PI * ((coat * 0.62 + bounce * 0.30) * whole + vec3(spark * 0.45 * ATTENUATION));
}
