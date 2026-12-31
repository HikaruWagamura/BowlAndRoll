shader_type canvas_item;

// A bowl, drawn small. Turns on its own pole like the one on the green.
uniform vec4 fill : source_color = vec4(0.88, 0.16, 0.20, 1.0);
uniform vec4 band : source_color = vec4(0.98, 0.95, 0.90, 1.0);
uniform float turn = 0.35;
uniform float phase = 0.0;
uniform float marks = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r2 = dot(p, p);
	float z = sqrt(max(0.0, 1.0 - r2));
	vec3 n = vec3(p.x, -p.y, z);
	float a = TIME * turn * 6.2832 + phase;
	vec3 pole = normalize(vec3(cos(a), 0.28, sin(a)));
	float along = dot(n, pole);
	float m = abs(along);
	vec3 col = fill.rgb;
	col *= 0.88 + 0.24 * hash(floor((n.xy - pole.xy * along) * 26.0));
	float ring = smoothstep(0.035, 0.018, abs(m - 0.62)) + smoothstep(0.022, 0.010, abs(m - 0.72));
	col = mix(col, band.rgb, clamp(ring, 0.0, 1.0) * 0.85 * marks);
	col = mix(col, band.rgb, smoothstep(0.955, 0.965, m) * marks);
	vec3 lamp = normalize(vec3(-0.45, 0.72, 0.55));
	float lit = 0.26 + 0.86 * max(dot(n, lamp), 0.0);
	float back = pow(1.0 - z, 3.0) * max(dot(n, normalize(vec3(0.7, -0.4, 0.2))), 0.0);
	float spec = pow(max(dot(n, normalize(lamp + vec3(0.0, 0.0, 1.0))), 0.0), 46.0);
	col = col * lit + spec * 0.75 + back * vec3(0.9, 0.55, 0.42);
	float w = fwidth(r2);
	COLOR = vec4(col, (1.0 - smoothstep(1.0 - w * 1.5, 1.0, r2)) * COLOR.a);
}
