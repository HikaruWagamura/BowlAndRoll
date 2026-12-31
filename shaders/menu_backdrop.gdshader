shader_type canvas_item;

// The live green, graded for type. `soft` blurs it behind long pages.
uniform float soft = 0.0;
uniform float shade = 0.0;
uniform float shade_top = 0.35;
uniform float shade_low = 0.8;
uniform float low_from = 0.55;
uniform vec4 ink : source_color = vec4(0.020, 0.035, 0.085, 1.0);

void fragment() {
	vec2 px = vec2(1.0 / 270.0, 1.0 / 585.0) * soft * 3.0;
	vec3 col = texture(TEXTURE, UV).rgb;
	if (soft > 0.01) {
		vec3 sum = col * 2.0;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.7854;
			vec2 dir = vec2(cos(a), sin(a));
			sum += texture(TEXTURE, UV + dir * px).rgb;
			sum += texture(TEXTURE, UV + dir * px * 2.2).rgb;
		}
		col = sum / 18.0;
	}
	float top = shade_top * (1.0 - smoothstep(0.0, 0.26, UV.y));
	float low = shade_low * smoothstep(low_from, min(low_from + 0.30, 1.0), UV.y);
	vec2 edge = UV - 0.5;
	float rim = 0.22 * smoothstep(0.25, 0.75, length(edge));
	float k = clamp(max(max(top, low), shade) + rim * (1.0 - shade), 0.0, 1.0);
	COLOR = vec4(mix(col, ink.rgb, k), 1.0);
}
