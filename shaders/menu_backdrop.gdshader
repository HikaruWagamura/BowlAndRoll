shader_type canvas_item;

// The live green, graded for type. `soft` blurs it behind long pages.
uniform float soft = 0.0;
uniform float shade = 0.0;
uniform float shade_top = 0.35;
uniform float shade_low = 0.8;
uniform float low_from = 0.55;
uniform vec4 ink : source_color = vec4(0.020, 0.035, 0.085, 1.0);

void fragment() {
	vec3 col = texture(TEXTURE, UV).rgb;
	if (soft > 0.01) {
		// The picture is already small, so four more looks make it smooth.
		vec2 px = vec2(1.0 / 108.0, 1.0 / 234.0) * soft * 1.5;
		col = (col * 2.0 + texture(TEXTURE, UV + px).rgb + texture(TEXTURE, UV - px).rgb + texture(TEXTURE, UV + vec2(px.x, -px.y)).rgb + texture(TEXTURE, UV + vec2(-px.x, px.y)).rgb) / 6.0;
	}
	float top = shade_top * (1.0 - smoothstep(0.0, 0.26, UV.y));
	float low = shade_low * smoothstep(low_from, min(low_from + 0.30, 1.0), UV.y);
	vec2 edge = UV - 0.5;
	float rim = 0.22 * smoothstep(0.25, 0.75, length(edge));
	float k = clamp(max(max(top, low), shade) + rim * (1.0 - shade), 0.0, 1.0);
	COLOR = vec4(mix(col, ink.rgb, k), 1.0);
}
