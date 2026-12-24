shader_type canvas_item;
// Subtle Midnight Songwriter's Desk atmospheric backdrop:
// Warm breathing studio-lamp amber glow + distant twilight cyan wash + faint floating ember dust.

void fragment() {
	vec2 uv = UV;
	float t = TIME * 0.18;

	// Deep midnight slate-indigo base gradient
	vec3 col = mix(vec3(0.056, 0.060, 0.080), vec3(0.084, 0.088, 0.116), uv.y * 0.85 + uv.x * 0.15);

	// Soft warm amber desk-lamp glow from upper-right
	vec2 lamp_pos = vec2(0.84 + sin(t * 0.7) * 0.02, 0.14 + cos(t * 0.5) * 0.015);
	float d_lamp = length((uv - lamp_pos) * vec2(1.4, 1.0));
	col += vec3(0.95, 0.64, 0.28) * exp(-d_lamp * d_lamp * 3.2) * 0.095;

	// Subtle cool twilight cyan wash from bottom-left
	vec2 cool_pos = vec2(0.14, 0.86);
	float d_cool = length((uv - cool_pos) * vec2(1.2, 1.0));
	col += vec3(0.32, 0.66, 0.82) * exp(-d_cool * d_cool * 2.8) * 0.065;

	// Delicate drifting warm bokeh motes (smooth radial, zero grain)
	for (int i = 0; i < 6; i++) {
		float fi = float(i);
		vec2 p = vec2(
			fract(0.15 * fi + 0.11 + t * (0.04 + 0.012 * fi)),
			fract(0.23 * fi + 0.37 - t * (0.025 + 0.008 * fi))
		);
		float md = length((uv - p) * vec2(1.6, 1.0));
		float pulse = 0.55 + 0.45 * sin(TIME * (0.8 + fi * 0.25) + fi * 2.1);
		col += vec3(0.96, 0.74, 0.38) * exp(-md * md * 280.0) * 0.09 * pulse;
	}

	// Gentle outer vignette for calm studio focus
	float vig = smoothstep(1.15, 0.25, length((uv - 0.5) * vec2(1.15, 1.05)));
	col *= mix(0.82, 1.0, vig);

	COLOR = vec4(col, 1.0);
}
