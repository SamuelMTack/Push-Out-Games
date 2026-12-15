shader_type canvas_item;

uniform float time_sec = 0.0;
uniform float bull_mood = 0.0;
uniform float hype_glow = 0.0;
uniform float panic_pulse = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;

	// Deep Akihabara trading terminal indigo-obsidian base gradient
	vec3 top_col = vec3(0.055, 0.072, 0.125);
	vec3 mid_col = vec3(0.040, 0.052, 0.092);
	vec3 bot_col = vec3(0.028, 0.034, 0.062);

	vec3 col = mix(top_col, mid_col, smoothstep(0.0, 0.48, uv.y));
	col = mix(col, bot_col, smoothstep(0.48, 1.0, uv.y));

	// Subtle financial exchange coordinate grid
	vec2 grid_uv = uv * vec2(32.0, 18.0);
	vec2 grid_f = abs(fract(grid_uv - 0.5) - 0.5) / vec2(0.032, 0.032);
	float grid_line = 1.0 - min(min(grid_f.x, grid_f.y), 1.0);
	col += vec3(0.09, 0.16, 0.28) * grid_line * 0.18;

	// Classic manga screentone halftone dot wash drifting diagonally
	vec2 tone_uv = uv * vec2(96.0, 54.0) + vec2(time_sec * 0.45, -time_sec * 0.30);
	vec2 cell = fract(tone_uv) - 0.5;
	float dot_r = length(cell);
	float halftone = smoothstep(0.26, 0.12, dot_r);
	float tone_mask = smoothstep(0.35, 0.95, uv.y) * 0.045;
	col += vec3(0.28, 0.40, 0.68) * halftone * tone_mask;

	// Ambient neon spotlight wash (Akihabara magenta left + Tokyo cyan right)
	float left_pool = smoothstep(0.68, 0.05, length((uv - vec2(0.14, 0.22)) * vec2(1.0, 1.35)));
	float right_pool = smoothstep(0.70, 0.05, length((uv - vec2(0.86, 0.26)) * vec2(1.0, 1.35)));
	col += vec3(0.45, 0.08, 0.26) * left_pool * (0.14 + hype_glow * 0.14);
	col += vec3(0.06, 0.34, 0.48) * right_pool * (0.14 + max(bull_mood, 0.0) * 0.10);

	// Bull / Bear live market mood shift at bottom horizon
	float horizon = smoothstep(0.45, 1.0, uv.y);
	float bull_amt = clamp(bull_mood, 0.0, 1.0);
	float bear_amt = clamp(-bull_mood, 0.0, 1.0);
	col += vec3(0.05, 0.32, 0.20) * horizon * bull_amt * 0.24;
	col += vec3(0.38, 0.07, 0.12) * horizon * bear_amt * 0.24;

	// Hype catalyst golden diagonal sweep
	if (hype_glow > 0.01) {
		float sweep_pos = fract(time_sec * 0.22);
		float band = exp(-pow((uv.x * 0.75 + uv.y * 0.35 - sweep_pos * 1.4) * 5.2, 2.0));
		col += vec3(0.75, 0.54, 0.12) * band * hype_glow * 0.18;
	}

	// Closing Bell Panic crimson vignette pulse (<15s remaining)
	if (panic_pulse > 0.01) {
		float edge = max(smoothstep(0.16, 0.0, uv.x), smoothstep(0.84, 1.0, uv.x));
		edge = max(edge, max(smoothstep(0.14, 0.0, uv.y), smoothstep(0.86, 1.0, uv.y)));
		float pulse = 0.55 + 0.45 * sin(time_sec * 10.5);
		col += vec3(0.88, 0.12, 0.22) * edge * panic_pulse * (0.30 + 0.36 * pulse);
	}

	// Fine paper-ink micro grain
	float grain = (hash21(floor(uv * vec2(320.0, 180.0))) - 0.5) * 0.015;
	col += vec3(grain);

	COLOR = vec4(col, 1.0);
}
