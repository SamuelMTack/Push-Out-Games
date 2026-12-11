shader_type canvas_item;

uniform float time_sec = 0.0;
uniform float battle_tension = 0.0;
uniform float sunlight_warmth = 0.72;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;

	// Warm sunlit tabletop mahogany / botanical study desk background
	vec3 desk_top = vec3(0.155, 0.105, 0.072);
	vec3 desk_bot = vec3(0.095, 0.062, 0.044);
	vec3 col = mix(desk_top, desk_bot, uv.y);

	// Subtle horizontal wood grain streaks
	float grain = noise(vec2(uv.x * 4.5, uv.y * 34.0 + noise(uv * 5.0) * 1.4));
	float fine_grain = noise(vec2(uv.x * 16.0, uv.y * 92.0));
	col *= 0.88 + grain * 0.18 + fine_grain * 0.06;

	// Diagonal dappled greenhouse sunlight shafts from upper-left window
	float ray_coord = uv.x * 1.35 - uv.y * 0.65;
	float ray1 = smoothstep(0.15, 0.55, sin(ray_coord * 6.5 + time_sec * 0.22) * 0.5 + 0.5);
	float ray2 = smoothstep(0.30, 0.75, sin(ray_coord * 11.2 - time_sec * 0.14 + 1.8) * 0.5 + 0.5);
	float leaf_dapple = noise(uv * 6.0 + vec2(time_sec * 0.04, -time_sec * 0.025));
	float sun_mask = (ray1 * 0.55 + ray2 * 0.35) * smoothstep(0.2, 0.9, leaf_dapple);
	sun_mask *= smoothstep(1.15, 0.0, length(uv - vec2(0.15, 0.08)));

	vec3 sun_col = vec3(1.0, 0.86, 0.56);
	col += sun_col * sun_mask * (0.13 * sunlight_warmth);

	// Subtle battle crimson-amber rim pulse when giant bugs invade
	float edge = smoothstep(0.28, 0.88, length((uv - vec2(0.5)) * vec2(1.15, 1.35)));
	float pulse = 0.55 + 0.45 * sin(time_sec * 3.8);
	col = mix(col, col + vec3(0.24, 0.055, 0.035), edge * battle_tension * (0.55 + 0.35 * pulse));

	// Soft cozy desk vignette
	float vig = smoothstep(0.95, 0.35, length((uv - vec2(0.5)) * vec2(1.08, 1.18)));
	col *= mix(0.62, 1.0, vig);

	COLOR = vec4(col, 1.0);
}
