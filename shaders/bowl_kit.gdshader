shader_type spatial;
render_mode cull_back;

uniform vec4 color_a : source_color = vec4(0.82, 0.08, 0.14, 1.0);
uniform vec4 color_b : source_color = vec4(0.96, 0.90, 0.88, 1.0);
uniform int look = 0;
uniform float seam = 0.02;
uniform sampler2D graphic_tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D graphic_tex_b : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float graphic_mix = 1.0;
uniform float graphic_scale = 1.0;
uniform vec3 graphic_tint = vec3(1.0);
uniform float roughness_val = 0.42;
uniform float metallic_val = 0.04;
// Pack mesh space: the short pole through the two grip faces.
uniform vec3 pole_axis = vec3(1.0, 0.0, 0.0);
uniform vec3 mesh_center = vec3(0.0);
uniform float pole_half = 1.0;
uniform vec3 face_up = vec3(0.0, 1.0, 0.0);
// 1 on the menus: flecked colour and the ringed face, as the painted bowls
// have. Matches leave it at 0.
uniform float dress = 0.0;
// 1 for the fancy bowls: the picture is a map of the whole ball, with an even
// scale from pole to pole. glow_tex is what shines from inside.
uniform float globe = 0.0;
uniform sampler2D glow_tex : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float glow = 0.0;

varying vec3 obj_pos;
varying vec3 obj_n;
// What the lacquer mirrors, worked out once a pixel and lit by every lamp.
varying vec3 coat;
varying vec3 bounce;

uniform sampler2D chips_tex : filter_linear_mipmap, repeat_enable;

// Chips of colour set in the bowl, read from a picture. One look, taken from
// whichever side of the bowl faces you most.
float chips(vec3 p, vec3 px, vec3 py) {
	vec3 a = abs(p);
	if (a.x > a.y && a.x > a.z) {
		return textureGrad(chips_tex, p.yz / 16.0 + vec2(0.37, 0.11), px.yz / 16.0, py.yz / 16.0).r;
	}
	if (a.y > a.z) {
		return textureGrad(chips_tex, p.xz / 16.0 + vec2(0.71, 0.53), px.xz / 16.0, py.xz / 16.0).r;
	}
	return textureGrad(chips_tex, p.xy / 16.0, px.xy / 16.0, py.xy / 16.0).r;
}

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

vec2 _face_uv(vec3 radial, vec3 tanv, vec3 bitv, float span) {
	vec2 uv = vec2(dot(radial, tanv), -dot(radial, bitv)) / max(span, 0.001);
	return uv * 0.5 + vec2(0.5);
}

vec2 _wrap_uv(vec3 radial, float along_n, vec3 tanv, vec3 bitv) {
	float u = atan(dot(radial, bitv), dot(radial, tanv)) / TAU + 0.5;
	float v = clamp(0.5 - along_n * 0.5, 0.0, 1.0);
	if (globe > 0.5) {
		v = atan(length(radial) / max(pole_half, 0.001) * 0.94, along_n) / PI;
	}
	return vec2(u, v) * max(graphic_scale, 0.25);
}

float _circle_mask(vec2 uv) {
	float r = length(uv * 2.0 - vec2(1.0));
	return 1.0 - smoothstep(0.90, 1.0, r);
}

void fragment() {
	vec3 n = normalize(obj_n);
	vec3 pole = normalize(pole_axis);
	// True plane through the mesh centre, halfway between the two
	// modelled hand-groove faces. No vertex displace — that warped the
	// seam so it looked centred at the top and hit one groove at the bottom.
	vec3 rel = obj_pos - mesh_center;
	float along_n = dot(rel, pole) / max(pole_half, 0.001);
	float side = smoothstep(-seam, seam, along_n);
	vec3 radial = rel - pole * (along_n * pole_half);
	vec3 up = face_up;
	if (length(up) < 0.001) {
		up = vec3(0.0, 1.0, 0.0);
	}
	if (abs(dot(normalize(up), pole)) > 0.92) {
		up = vec3(0.0, 0.0, 1.0);
	}
	vec3 tanv = normalize(cross(up, pole));
	vec3 bitv = cross(pole, tanv);
	vec2 suv = UV * max(graphic_scale, 0.25);
	vec4 graphic = texture(graphic_tex, suv);
	vec3 paint = color_a.rgb;
	vec3 lit = vec3(0.0);

	if (look == 0) {
		vec3 colored = mix(color_a.rgb, graphic.rgb * graphic_tint, graphic.a * graphic_mix);
		paint = mix(color_b.rgb, colored, side);
	}
	if (look == 1) {
		paint = color_a.rgb;
	}
	if (dress > 0.0 && (look == 1 || look >= 3)) {
		vec3 fleck = rel / max(pole_half, 0.001);
		vec3 fx = dFdx(fleck);
		vec3 fy = dFdy(fleck);
		float bits = chips(fleck * 9.0, fx * 9.0, fy * 9.0) * 0.9 + chips(fleck * 17.0, fx * 17.0, fy * 17.0) * 0.6;
		paint = mix(paint * 0.62, mix(paint, vec3(1.0), 0.42), clamp(bits, 0.0, 1.0) * 0.55);
	}
	if (look == 2) {
		vec2 wuv = _wrap_uv(radial, along_n, tanv, bitv);
		// Going round, the map jumps from one edge back to the other. Measure
		// the step without the jump, or a thin line shows there.
		float turn = max(graphic_scale, 0.25);
		vec2 wx = dFdx(wuv);
		vec2 wy = dFdy(wuv);
		wx.x -= round(wx.x / turn) * turn;
		wy.x -= round(wy.x / turn) * turn;
		if (globe > 0.5) {
			// At the poles one step crosses half the map, but the picture is the
			// same all the way round there. Keep it sharp.
			float most = length(vec2(wx.y, wy.y)) * 0.6;
			wx.x = clamp(wx.x, -most, most);
			wy.x = clamp(wy.x, -most, most);
		}
		vec4 wrap = textureGrad(graphic_tex, wuv, wx, wy);
		if (glow > 0.0) {
			float beat = 0.82 + 0.18 * sin(TIME * 1.7 + along_n * 3.0);
			lit = textureGrad(glow_tex, wuv, wx, wy).rgb * glow * beat;
		}
		paint = mix(color_a.rgb, wrap.rgb * graphic_tint, wrap.a * graphic_mix);
	}
	if (look >= 3) {
		float span = pole_half * 0.92;
		vec2 fuv = _face_uv(radial, tanv, bitv, span);
		float disc = _circle_mask(fuv);
		vec4 face_a = texture(graphic_tex, fuv);
		vec4 face_b = texture(graphic_tex_b, fuv);
		if (look == 3) {
			paint = mix(paint, face_a.rgb, face_a.a * disc * graphic_mix * (1.0 - side));
		}
		if (look == 4) {
			paint = mix(paint, face_a.rgb, face_a.a * disc * graphic_mix * side);
		}
		if (look == 5) {
			paint = mix(paint, face_a.rgb, face_a.a * disc * graphic_mix * (1.0 - side));
			paint = mix(paint, face_b.rgb, face_b.a * disc * graphic_mix * side);
		}
	}
	// Shade the mesh's own creases so the modelled grips read, without
	// drawing a second set of rings on top of them.
	float shine = 1.0;
	if (look == 0) {
		// Deeper colour under the lacquer, richest away from the join.
		paint = mix(paint, paint * paint * 1.25 + paint * 0.12, 0.62);
		vec3 grain = rel / max(pole_half, 0.001);
		// The pale half is stone, not plain white.
		vec3 gx = dFdx(grain);
		vec3 gy = dFdy(grain);
		float set_in = chips(grain * 5.0, gx * 5.0, gy * 5.0) * 0.85 + chips(grain * 10.0, gx * 10.0, gy * 10.0) * 0.55;
		vec3 pale = color_b.rgb * vec3(0.60, 0.585, 0.57);
		pale = mix(pale, mix(color_a.rgb, vec3(0.55), 0.18), clamp(set_in, 0.0, 1.0) * 0.85);
		paint = mix(paint, pale, 1.0 - side);
		// A gold line let into the join.
		float off = abs(along_n);
		float gaa = max(fwidth(along_n), 0.002);
		float inlay = 1.0 - smoothstep(0.022, 0.022 + gaa, off);
		float lip = (1.0 - smoothstep(0.036, 0.036 + gaa, off)) - inlay;
		paint = mix(paint, vec3(0.66, 0.38, 0.09), inlay);
		paint *= 1.0 - max(lip, 0.0) * 0.55;
		shine = 1.0 + inlay * 1.4;
	}
	if (dress > 0.0 && look < 3 && globe < 0.5) {
		float out_r = length(radial) / max(pole_half, 0.001);
		float ra = max(fwidth(out_r), 0.003);
		float cap = smoothstep(0.35, 0.45, abs(along_n));
		float rings = 1.0 - smoothstep(0.105, 0.105 + ra, out_r);
		rings += smoothstep(0.20 - ra, 0.20, out_r) * (1.0 - smoothstep(0.285, 0.285 + ra, out_r));
		rings += smoothstep(0.385 - ra, 0.385, out_r) * (1.0 - smoothstep(0.47, 0.47 + ra, out_r));
		float thin = smoothstep(0.66 - ra, 0.66, out_r) * (1.0 - smoothstep(0.682, 0.682 + ra, out_r));
		// One ink for the whole face, picked from the bowl and not the spot.
		vec3 ground = look == 2 ? mix(color_a.rgb, textureLod(graphic_tex, vec2(0.5), 9.0).rgb, graphic_mix) : color_a.rgb;
		float pale_on = look == 0 ? 1.0 - side : smoothstep(0.622, 0.634, dot(ground, vec3(0.3, 0.6, 0.1)) + (look == 2 ? 0.16 : 0.0));
		vec3 ring_ink = mix(vec3(0.72, 0.71, 0.68), look == 0 ? color_a.rgb * 0.8 : vec3(0.03), pale_on);
		paint = mix(paint, ring_ink, clamp(rings, 0.0, 1.0) * cap * dress);
		paint = mix(paint, vec3(0.72, 0.44, 0.12), thin * cap * dress);
	}
	float crease = clamp(length(fwidth(n)) * 3.4, 0.0, 0.50);
	paint *= 1.0 - crease;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 r = reflect(-eye, wn);
	float skim = pow(1.0 - clamp(dot(wn, eye), 0.0, 1.0), 4.0);
	float key = smoothstep(0.955, 0.974, dot(r, normalize(vec3(-0.42, 0.86, 0.30))));
	float strip = smoothstep(0.984, 0.992, dot(r, normalize(vec3(0.58, 0.78, 0.22))));
	coat = grounds(r) * (0.020 + 0.40 * skim) * shine + vec3(1.0, 0.95, 0.86) * (key * 0.26 + strip * 0.18);
	coat *= 1.0 - crease;
	// Indoors there is no sky or grass to mirror.
	coat *= mix(1.0, 0.35, dress);
	bounce = vec3(0.10, 0.24, 0.05) * clamp(0.25 - wn.y, 0.0, 1.0) * paint * (1.0 - dress);
	ALBEDO = paint;
	EMISSION = lit;
	ROUGHNESS = roughness_val;
	METALLIC = metallic_val;
	SPECULAR = 0.48;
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
