shader_type canvas_item;

uniform vec4 col_top : source_color = vec4(0.953, 0.933, 0.890, 1.0);
uniform vec4 col_bottom : source_color = vec4(0.890, 0.875, 0.824, 1.0);
uniform vec4 col_accent : source_color = vec4(0.755, 0.835, 0.750, 1.0);
uniform float grain_strength : hint_range(0.0, 0.08) = 0.022;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	// Warm botanical parchment gradient
	vec3 base = mix(col_top.rgb, col_bottom.rgb, smoothstep(0.0, 1.0, uv.y));

	// Soft sunlit corner glow & botanical sage wash
	float sun_glow = exp(-distance(uv, vec2(0.14, 0.12)) * 2.2) * 0.08;
	float sage_wash = exp(-distance(uv, vec2(0.88, 0.86)) * 2.0) * 0.16;
	base += vec3(0.06, 0.05, 0.02) * sun_glow;
	base = mix(base, col_accent.rgb, sage_wash);

	// Subtle cold-press watercolor paper fiber texture
	float n1 = hash21(floor(FRAGCOORD.xy * 0.5)) - 0.5;
	float fiber = sin(FRAGCOORD.x * 0.12 + n1 * 2.0) * sin(FRAGCOORD.y * 0.11) * 0.5;
	base += (n1 * 0.7 + fiber * 0.3) * grain_strength;

	// Gentle warm studio vignette
	float vig = smoothstep(0.92, 0.30, distance(uv, vec2(0.5, 0.5)));
	base *= mix(0.94, 1.0, vig);

	COLOR = vec4(clamp(base, 0.0, 1.0), 1.0);
}
