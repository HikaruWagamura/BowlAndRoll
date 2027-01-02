shader_type canvas_item;

// A picture with round corners, a dark foot for words to sit on and a thin
// coloured edge, all in one draw.
uniform sampler2D photo : source_color, filter_linear_mipmap, repeat_disable;
uniform bool has_photo = false;
uniform vec2 photo_size = vec2(16.0, 9.0);
uniform vec2 box = vec2(100.0);
uniform float radius = 24.0;
uniform float focus = 0.5;
uniform float foot = 0.9;
uniform float foot_from = 0.42;
uniform float edge_wide = 3.0;
uniform vec4 edge : source_color = vec4(0.25, 0.4, 0.8, 1.0);
uniform vec4 inner : source_color = vec4(0.16, 0.24, 0.55, 1.0);
uniform vec4 outer : source_color = vec4(0.03, 0.05, 0.15, 1.0);

void fragment() {
	vec2 at = UV * box;
	vec2 q = abs(at - box * 0.5) - (box * 0.5 - radius);
	float away = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
	vec3 ink;
	if (has_photo) {
		float fit = max(box.x / photo_size.x, box.y / photo_size.y);
		vec2 seen = box / (photo_size * fit);
		ink = texture(photo, vec2(0.5, focus) + (UV - vec2(0.5, focus)) * seen).rgb;
	} else {
		float far = length((UV - vec2(0.5, 0.40)) * vec2(box.x / box.y, 1.0));
		ink = mix(inner.rgb, outer.rgb, smoothstep(0.0, 0.72, far));
	}
	ink = mix(ink, vec3(0.020, 0.035, 0.11), smoothstep(foot_from, 1.0, UV.y) * foot);
	if (edge_wide > 0.0) {
		ink = mix(ink, edge.rgb, smoothstep(-edge_wide - 0.7, -edge_wide + 0.7, away));
	}
	COLOR = vec4(ink, (1.0 - smoothstep(-0.7, 0.7, away)) * COLOR.a);
}
