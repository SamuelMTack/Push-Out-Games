shader_type canvas_item;
// 4K procedural obsidian & royal-indigo throne hall backdrop with subtle
// marble stonework, twin warm sconce glows, and reactive check/ability pulse.

uniform vec4 col_top : source_color = vec4(0.075, 0.062, 0.115, 1.0);
uniform vec4 col_mid : source_color = vec4(0.110, 0.088, 0.160, 1.0);
uniform vec4 col_bot : source_color = vec4(0.042, 0.034, 0.064, 1.0);
uniform vec4 torch_col : source_color = vec4(0.98, 0.72, 0.30, 1.0);
uniform vec4 danger_col : source_color = vec4(0.95, 0.24, 0.32, 1.0);
uniform float time_sec = 0.0;
uniform float tension_pulse = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.12);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	float aspect = clamp(SCREEN_PIXEL_SIZE.y / max(SCREEN_PIXEL_SIZE.x, 0.00001), 0.5, 4.0);

	vec3 bg = mix(col_top.rgb, col_mid.rgb, smoothstep(0.0, 0.52, uv.y));
	bg = mix(bg, col_bot.rgb, smoothstep(0.52, 1.0, uv.y));

	// Subtle checkerboard cathedral floor filigree in background
	vec2 tile_uv = vec2(uv.x * 12.0 * aspect, uv.y * 12.0);
	vec2 cell = floor(tile_uv);
	float checker = mod(cell.x + cell.y, 2.0);
	float grain = hash21(cell) * 0.04;
	bg *= mix(0.93, 1.03 + grain, checker);

	// Dual warm chandelier sconce pools
	float fl = 0.92 + 0.08 * sin(time_sec * 5.2) * cos(time_sec * 2.3);
	float fr = 0.92 + 0.08 * sin(time_sec * 4.7 + 1.9) * cos(time_sec * 2.9);
	float dl = length((uv - vec2(0.16, 0.20)) * vec2(aspect * 0.75, 1.0));
	float dr = length((uv - vec2(0.84, 0.20)) * vec2(aspect * 0.75, 1.0));
	bg += torch_col.rgb * exp(-dl * 2.9) * 0.14 * fl;
	bg += torch_col.rgb * exp(-dr * 2.9) * 0.14 * fr;

	// Center royal board spotlight
	float dc = length((uv - vec2(0.50, 0.52)) * vec2(aspect * 0.80, 1.0));
	bg += vec3(0.32, 0.24, 0.56) * exp(-dc * 2.2) * 0.14;

	// Reactive crimson pulse on Check / Ability burst
	if (tension_pulse > 0.001) {
		float edge = smoothstep(0.30, 0.95, length((uv - 0.5) * vec2(1.1, 1.0)));
		bg += danger_col.rgb * edge * tension_pulse * 0.32;
	}

	// Soft vignette
	float vig = 1.0 - smoothstep(0.46, 1.24, length((uv - 0.5) * vec2(1.12, 1.0)));
	bg *= mix(0.68, 1.0, vig);

	COLOR = vec4(bg, 1.0);
}
