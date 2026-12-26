shader_type canvas_item;

uniform vec4 bg_top : source_color = vec4(0.04, 0.04, 0.10, 1.0);
uniform vec4 bg_bot : source_color = vec4(0.09, 0.05, 0.16, 1.0);
uniform vec4 accent_a : source_color = vec4(0.18, 0.90, 1.0, 1.0);
uniform vec4 accent_b : source_color = vec4(1.0, 0.42, 0.72, 1.0);
uniform float beat_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float groove_energy : hint_range(0.0, 1.0) = 0.2;

void fragment() {
	vec2 uv = UV;
	float t = TIME;

	vec3 col = mix(bg_top.rgb, bg_bot.rgb, smoothstep(0.0, 1.0, uv.y));

	// Subtle glowing studio console radial ambience
	vec2 c1 = vec2(0.25 + sin(t * 0.25) * 0.08, 0.35 + cos(t * 0.2) * 0.06);
	vec2 c2 = vec2(0.78 + cos(t * 0.22) * 0.08, 0.68 + sin(t * 0.18) * 0.06);
	float g1 = exp(-length((uv - c1) * vec2(1.4, 1.0)) * 3.2);
	float g2 = exp(-length((uv - c2) * vec2(1.4, 1.0)) * 3.0);

	col += accent_a.rgb * g1 * (0.10 + groove_energy * 0.14 + beat_pulse * 0.08);
	col += accent_b.rgb * g2 * (0.09 + groove_energy * 0.12 + beat_pulse * 0.07);

	// Soft animated soundwave ribbon across the back
	float wave_y = 0.50 + sin(uv.x * 10.0 + t * 1.8) * (0.03 + groove_energy * 0.04) * (1.0 + beat_pulse * 0.6);
	float wave_glow = exp(-abs(uv.y - wave_y) * 28.0);
	col += mix(accent_a.rgb, accent_b.rgb, uv.x) * wave_glow * (0.06 + groove_energy * 0.12);

	// Subtle CRT/hardware console micro-scanlines
	float scan = 0.97 + 0.03 * sin(uv.y * 420.0);
	col *= scan;

	COLOR = vec4(col, 1.0);
}
