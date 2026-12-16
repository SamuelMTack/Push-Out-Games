shader_type canvas_item;

uniform vec4 col_top : source_color = vec4(0.055, 0.042, 0.072, 1.0);
uniform vec4 col_mid : source_color = vec4(0.095, 0.068, 0.115, 1.0);
uniform vec4 col_low : source_color = vec4(0.038, 0.028, 0.045, 1.0);
uniform vec4 torch_col : source_color = vec4(0.95, 0.62, 0.22, 1.0);
uniform float time_sec = 0.0;
uniform float tension = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	float aspect = clamp(SCREEN_PIXEL_SIZE.y / max(SCREEN_PIXEL_SIZE.x, 0.00001), 0.5, 4.0);

	// Base vertical chamber gradient
	vec3 bg = mix(col_top.rgb, col_mid.rgb, smoothstep(0.0, 0.58, uv.y));
	bg = mix(bg, col_low.rgb, smoothstep(0.55, 1.0, uv.y));

	// Subtle gothic stone block masonry pattern (aspect-ratio preserving up to 4K & ultrawide)
	vec2 brick_uv = vec2(uv.x * 9.0 * aspect, uv.y * 10.0);
	float row = floor(brick_uv.y);
	brick_uv.x += mod(row, 2.0) * 0.5;
	vec2 f = fract(brick_uv);
	float mortar = smoothstep(0.0, 0.045, f.x) * smoothstep(0.0, 0.045, 1.0 - f.x)
				 * smoothstep(0.0, 0.075, f.y) * smoothstep(0.0, 0.075, 1.0 - f.y);
	float stone_var = hash21(floor(brick_uv)) * 0.05;
	bg *= mix(0.78, 1.0 + stone_var, mortar);

	// Vaulted gothic arch shadow framing center doorway
	vec2 center = vec2(0.5, 0.44);
	vec2 d = (uv - center) * vec2(aspect * 0.647, 1.0);
	float arch_dist = length(d);
	float arch_glow = exp(-arch_dist * 2.4) * (0.28 + tension * 0.18);
	bg += torch_col.rgb * arch_glow * 0.45;

	// Left and right flickering torchlight pools
	float flick_l = 0.90 + 0.10 * sin(time_sec * 7.3) * cos(time_sec * 3.1);
	float flick_r = 0.90 + 0.10 * sin(time_sec * 6.7 + 1.4) * cos(time_sec * 4.2);
	float dist_l = length((uv - vec2(0.24, 0.36)) * vec2(aspect * 0.7875, 1.0));
	float dist_r = length((uv - vec2(0.76, 0.36)) * vec2(aspect * 0.7875, 1.0));
	bg += torch_col.rgb * exp(-dist_l * 3.6) * 0.32 * flick_l;
	bg += torch_col.rgb * exp(-dist_r * 3.6) * 0.32 * flick_r;

	// Floating golden dust motes (aspect-corrected circular motes at any resolution)
	for (int i = 0; i < 6; i++) {
		float fi = float(i);
		vec2 m_pos = vec2(
			fract(0.17 * fi + 0.13 + sin(time_sec * (0.12 + fi * 0.02) + fi * 2.1) * 0.08),
			fract(0.85 - time_sec * (0.025 + fi * 0.006) + fi * 0.27)
		);
		float md = length((uv - m_pos) * vec2(aspect, 1.0));
		float mote = smoothstep(0.012, 0.0, md) * (0.35 + 0.35 * sin(time_sec * 2.5 + fi));
		bg += vec3(1.0, 0.85, 0.48) * mote;
	}

	// Edge vignette
	vec2 vig_uv = (uv - 0.5) * 1.55;
	float vig = clamp(1.0 - dot(vig_uv, vig_uv) * 0.46, 0.28, 1.0);
	bg *= vig;

	COLOR = vec4(bg, 1.0);
}
