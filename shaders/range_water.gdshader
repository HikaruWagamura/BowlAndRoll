shader_type spatial;
// A lit pool: deep blue, soft moving light, a bright lip and a stone edge.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	float t = TIME * 0.8;
	float a = sin(p.x * 1.9 + t + 1.4 * sin(p.y * 1.3 + t * 0.7));
	float b = sin(p.y * 2.3 - t * 0.9 + 1.6 * sin(p.x * 1.1 - t * 0.6));
	float web = 1.0 - abs(a * 0.5 + b * 0.5);
	web *= web; web *= web;
	float far = smoothstep(6.0, 40.0, length(CAMERA_POSITION_WORLD - wp));
	web = mix(web, 0.22, far);
	vec3 c = mix(vec3(0.004, 0.050, 0.20), vec3(0.010, 0.17, 0.42), UV.x * UV.x);
	c += vec3(0.10, 0.42, 0.62) * web * 0.55;
	float w = max(fwidth(UV.x), 0.003);
	float lip = smoothstep(0.84, 0.90, UV.x);
	float stone = smoothstep(0.90 - w, 0.90 + w, UV.x);
	c = mix(c, vec3(0.22, 0.72, 1.0), lip * 0.9);
	c = mix(c, mix(vec3(0.62, 0.66, 0.78), vec3(0.20, 0.24, 0.38), smoothstep(0.91, 1.0, UV.x)), stone);
	ALBEDO = c;
}
