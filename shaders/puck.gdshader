shader_type spatial;
// A lacquered wooden disc. Lit by hand from the lamps over the table, darker
// where it meets the board, with a little of the board's colour coming back up.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.02, 0.10, 0.9);
uniform float foot = -0.0155;
uniform float tall = 0.034;
uniform float wide = 0.058;
varying vec3 at;
varying vec3 lean;

void vertex() {
	at = VERTEX;
	lean = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(lean);
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 r = reflect(-eye, n);
	float up = clamp((at.y - foot) / tall, 0.0, 1.0);
	float side = 1.0 - smoothstep(0.35, 0.85, n.y);
	float far = length(at.xz) / wide;
	// The chisel leaves fine rings on the top and down the side.
	float cut = sin(far * 210.0) * (1.0 - side) + sin(at.y * 5200.0) * side * 0.6;
	float sun = clamp(dot(n, normalize(vec3(-0.42, 0.82, 0.40))) * 0.5 + 0.5, 0.0, 1.0);
	float light = mix(0.20, 1.06, sun * sun);
	float meets = mix(1.0, mix(0.22, 1.0, smoothstep(0.0, 0.62, up)), side);
	vec3 color = tint * light * meets * (1.0 + cut * 0.035);
	color += vec3(0.34, 0.17, 0.045) * side * (1.0 - up) * 0.16 * (tint + 0.25);
	// Lacquer: a long lamp overhead, a small one behind, and the room at a slant.
	float slant = pow(1.0 - clamp(dot(n, eye), 0.0, 1.0), 4.0);
	float lamp = smoothstep(0.80, 0.93, dot(r, normalize(vec3(-0.34, 0.80, -0.50))));
	float spot = smoothstep(0.955, 0.985, dot(r, normalize(vec3(0.50, 0.70, -0.50))));
	float band = side * smoothstep(0.30, 0.45, up) * smoothstep(0.72, 0.58, up) * smoothstep(0.55, 0.95, dot(normalize(vec3(n.x, 0.0, n.z) + 1e-4), normalize(vec3(-0.55, 0.0, 0.83))));
	color += vec3(1.0, 0.93, 0.80) * (lamp * 0.16 + spot * 0.24 + band * 0.20);
	color += vec3(0.34, 0.25, 0.20) * slant * mix(0.30, 1.0, up) * 0.55;
	ALBEDO = color;
}
