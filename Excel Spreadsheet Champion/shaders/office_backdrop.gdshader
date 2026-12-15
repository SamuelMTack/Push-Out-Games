shader_type canvas_item;

uniform float time_sec = 0.0;
uniform float gamer_blend = 0.0;
uniform float danger_pulse = 0.0;
uniform float boss_near = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;

	// Corporate open-office cool slate/mint wall gradient
	vec3 office_top = vec3(0.11, 0.14, 0.17);
	vec3 office_mid = vec3(0.08, 0.11, 0.14);
	vec3 office_bot = vec3(0.06, 0.075, 0.095);

	// Pro-gamer neon backlight spill behind monitor when holding SPACE
	vec3 gamer_top = vec3(0.09, 0.06, 0.18);
	vec3 gamer_mid = vec3(0.06, 0.05, 0.14);
	vec3 gamer_bot = vec3(0.04, 0.04, 0.09);

	vec3 top_c = mix(office_top, gamer_top, gamer_blend);
	vec3 mid_c = mix(office_mid, gamer_mid, gamer_blend);
	vec3 bot_c = mix(office_bot, gamer_bot, gamer_blend);

	vec3 col = mix(top_c, mid_c, smoothstep(0.0, 0.45, uv.y));
	col = mix(col, bot_c, smoothstep(0.45, 1.0, uv.y));

	// Overhead fluorescent light pools across the office ceiling
	float lamp_l = exp(-pow((uv.x - 0.24) * 4.2, 2.0)) * smoothstep(0.42, 0.0, uv.y);
	float lamp_c = exp(-pow((uv.x - 0.50) * 4.2, 2.0)) * smoothstep(0.42, 0.0, uv.y);
	float lamp_r = exp(-pow((uv.x - 0.76) * 4.2, 2.0)) * smoothstep(0.42, 0.0, uv.y);
	float lamps = (lamp_l + lamp_c + lamp_r) * (0.14 - gamer_blend * 0.04);
	col += vec3(0.75, 0.90, 0.88) * lamps;

	// Subtle RGB monitor ambient spill radiating from center screen onto cubicle walls
	vec2 m_diff = (uv - vec2(0.5, 0.54)) * vec2(1.15, 1.35);
	float m_glow = smoothstep(0.62, 0.05, length(m_diff));
	vec3 rgb_spill = mix(vec3(0.08, 0.34, 0.20), vec3(0.32, 0.10, 0.52), gamer_blend);
	vec3 cyan_accent = vec3(0.06, 0.42, 0.50) * (0.5 + 0.5 * sin(time_sec * 2.4 + uv.x * 4.0));
	col += (rgb_spill + cyan_accent * gamer_blend * 0.45) * m_glow * 0.22;

	// Subtle amber/crimson edge warning glow when Boss is approaching or inspecting
	float edge = max(smoothstep(0.18, 0.0, uv.x), smoothstep(0.82, 1.0, uv.x));
	edge = max(edge, smoothstep(0.14, 0.0, uv.y));
	float warn_wave = 0.55 + 0.45 * sin(time_sec * 9.5);
	col += vec3(0.72, 0.34, 0.06) * boss_near * edge * (0.28 + 0.18 * warn_wave);
	col += vec3(0.85, 0.10, 0.16) * danger_pulse * edge * (0.45 + 0.35 * warn_wave);

	// Fine subtle fabric/cubicle felt grain
	float grain = (hash21(floor(uv * vec2(320.0, 180.0))) - 0.5) * 0.018;
	col += vec3(grain);

	COLOR = vec4(col, 1.0);
}
