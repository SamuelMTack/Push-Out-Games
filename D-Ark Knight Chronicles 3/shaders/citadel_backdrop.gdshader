shader_type canvas_item;
// Procedural 4K-crisp obsidian gothic citadel masonry backdrop with flickering
// twin amber torchlight pools, drifting arcane cyan mist, and reactive D-Ark Overdrive glow.

uniform vec4 col_top : source_color = vec4(0.068, 0.052, 0.102, 1.0);
uniform vec4 col_mid : source_color = vec4(0.095, 0.072, 0.145, 1.0);
uniform vec4 col_bot : source_color = vec4(0.036, 0.028, 0.055, 1.0);
uniform vec4 torch_col : source_color = vec4(0.95, 0.65, 0.24, 1.0);
uniform vec4 arcane_col : source_color = vec4(0.32, 0.88, 0.98, 1.0);
uniform float time_sec = 0.0;
uniform float overdrive_pulse = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.12);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	float aspect = clamp(SCREEN_PIXEL_SIZE.y / max(SCREEN_PIXEL_SIZE.x, 0.00001), 0.5, 4.0);

	// Deep vertical obsidian-indigo gradient
	vec3 bg = mix(col_top.rgb, col_mid.rgb, smoothstep(0.0, 0.55, uv.y));
	bg = mix(bg, col_bot.rgb, smoothstep(0.55, 1.0, uv.y));

	// Aspect-safe stone block masonry pattern
	vec2 brick_uv = vec2(uv.x * 10.0 * aspect, uv.y * 12.0);
	float row = floor(brick_uv.y);
	brick_uv.x += mod(row, 2.0) * 0.5;
	vec2 f = fract(brick_uv);
	float mortar = smoothstep(0.0, 0.04, f.x) * smoothstep(0.0, 0.04, 1.0 - f.x)
				 * smoothstep(0.0, 0.07, f.y) * smoothstep(0.0, 0.07, 1.0 - f.y);
	float tone = hash21(floor(brick_uv)) * 0.06;
	bg *= mix(0.80, 1.02 + tone, mortar);

	// Dual warm flickering torchlight glows
	float flick_l = 0.90 + 0.10 * sin(time_sec * 6.8) * cos(time_sec * 2.9);
	float flick_r = 0.90 + 0.10 * sin(time_sec * 6.1 + 1.7) * cos(time_sec * 3.7);
	float dl = length((uv - vec2(0.18, 0.25)) * vec2(aspect * 0.72, 1.0));
	float dr = length((uv - vec2(0.84, 0.28)) * vec2(aspect * 0.72, 1.0));
	bg += torch_col.rgb * exp(-dl * 2.8) * 0.16 * flick_l;
	bg += torch_col.rgb * exp(-dr * 3.0) * 0.14 * flick_r;

	// Arcane cyan aura behind left Knight Stage & Overdrive surge pulse
	float d_ark = length((uv - vec2(0.22, 0.56)) * vec2(aspect * 0.75, 1.0));
	float wave = 0.88 + 0.12 * sin(time_sec * 2.2 - uv.y * 5.0);
	bg += arcane_col.rgb * exp(-d_ark * 2.4) * (0.09 * wave + overdrive_pulse * 0.34);

	// Subtle outer vignette
	float vig = 1.0 - smoothstep(0.45, 1.25, length((uv - 0.5) * vec2(1.15, 1.0)));
	bg *= mix(0.68, 1.0, vig);

	COLOR = vec4(bg, 1.0);
}
