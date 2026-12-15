shader_type canvas_item;

uniform float time_sec = 0.0;
uniform float map_seed = 1.0;
uniform vec3 base_col_a = vec3(0.24, 0.30, 0.19);
uniform vec3 base_col_b = vec3(0.18, 0.23, 0.15);
uniform vec3 dirt_col = vec3(0.30, 0.25, 0.18);
uniform float battle_heat = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7) + map_seed * 0.173);
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		v += amp * value_noise(p);
		p *= 2.04;
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	vec2 aspect_uv = vec2(uv.x * 1.9, uv.y);

	float n1 = fbm(aspect_uv * 4.5 + vec2(map_seed * 0.37, map_seed * 0.19));
	float n2 = fbm(aspect_uv * 11.0 - vec2(map_seed * 0.21, map_seed * 0.43));

	vec3 col = mix(base_col_b, base_col_a, smoothstep(0.28, 0.74, n1));

	// Natural muddy/trampled patches across battlefield
	float dirt_mask = smoothstep(0.56, 0.78, n2);
	col = mix(col, dirt_col, dirt_mask * 0.55);

	// Subtle military topo-map contour elevation lines for stylized CoH tabletop feel
	float contour_val = n1 * 9.0;
	float contour = abs(fract(contour_val) - 0.5);
	float contour_line = smoothstep(0.045, 0.015, contour);
	col += vec3(0.06, 0.07, 0.05) * contour_line * 0.35;

	// Subtle tactical map sector grid
	vec2 grid = abs(fract(uv * vec2(16.0, 9.0) - 0.5) - 0.5);
	float g_line = 1.0 - smoothstep(0.008, 0.018, min(grid.x, grid.y));
	col += vec3(0.08, 0.10, 0.09) * g_line * 0.14;

	// Soft drifting cloud shadow sweep
	float cloud = value_noise(aspect_uv * 2.1 + vec2(time_sec * 0.025, time_sec * 0.012));
	col *= (0.93 + 0.10 * cloud);

	// Fine painterly soil grain
	float grain = (hash21(floor(uv * vec2(380.0, 210.0))) - 0.5) * 0.032;
	col += vec3(grain);

	// Gentle battlefield edge vignette + warm combat haze when shells erupt
	float dist_edge = length((uv - vec2(0.5, 0.5)) * vec2(1.25, 1.35));
	float vig = smoothstep(0.52, 1.08, dist_edge);
	col *= (1.0 - vig * 0.30);
	col += vec3(0.26, 0.10, 0.04) * vig * battle_heat * 0.28;

	COLOR = vec4(col, 1.0);
}
