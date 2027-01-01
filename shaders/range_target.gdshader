shader_type spatial;
// One lit target. UV.x runs from the middle (0) to the edge (1).
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 paint : source_color = vec3(0.1, 0.4, 1.0);
uniform float flash = 0.0;
uniform float chase = 0.35;
uniform float bull = 0.34;

varying vec3 wn;
varying vec3 wp;

void vertex() {
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float past(float at, float t, float w) {
	return smoothstep(at - w, at + w, t);
}

void fragment() {
	float t = UV.x;
	float w = max(fwidth(t) * 0.8, 0.002);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - wp);
	float sheen = pow(1.0 - clamp(dot(normalize(wn), eye), 0.0, 1.0), 2.0);
	vec3 deep = paint * mix(vec3(0.60), paint, 0.28);
	vec3 cream = vec3(0.84, 0.82, 0.79);
	vec3 c = mix(paint * 1.0 + 0.05, cream, past(bull - 0.05, t, w));
	c = mix(c, deep, past(bull, t, w));
	c = mix(c, cream * 0.96, past(0.56, t, w));
	c = mix(c, deep, past(0.64, t, w));
	c += vec3(0.10, 0.11, 0.14) * sheen;
	// The floodlights catch one side of it more than the other.
	c *= 1.0 + 0.20 * t * cos(UV.y * 6.28318 + 2.3);
	// The light that runs round the edge.
	float run = 0.5 + 0.5 * sin(UV.y * 6.28318 * 3.0 - TIME * 2.6);
	float beam = mix(0.85, 1.0 + run * 0.9, chase);
	vec3 led = mix(paint, vec3(1.0), 0.42) * beam * 1.05;
	c = mix(c, led, past(0.80, t, w) * (1.0 - past(0.90, t, w)));
	float up = normalize(wn).y;
	vec3 gold = mix(vec3(0.34, 0.14, 0.02), vec3(0.86, 0.50, 0.11), smoothstep(0.2, 0.95, up)) + vec3(0.8, 0.62, 0.34) * sheen * 0.35;
	c = mix(c, gold, past(0.90, t, w));
	c += (paint * 0.45 + 0.16) * flash * (0.5 + 0.5 * sin(t * 22.0 - TIME * 14.0));
	ALBEDO = c;
}
