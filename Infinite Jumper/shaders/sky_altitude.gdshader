shader_type canvas_item;
// GL-Compatibility-safe continuous 6-biome vertical sky shader.
// Smoothly transitions with altitude_stage (0.0 -> 5.0+):
//   0: Sunlit Meadow Sky  ->  1: Golden Cloudline  ->  2: Twilight Stratosphere
//   3: Aurora Mesosphere  ->  4: Starlight Cosmos  ->  5: Astral Prism Core

uniform float altitude_progress : hint_range(0.0, 6.0) = 0.0;
uniform float scroll_y = 0.0;
uniform float time_sec = 0.0;
uniform float evolve_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.88, 0.42, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.53);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.52;
	mat2 rot = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		v += value_noise(p) * amp;
		p = rot * p * 2.02 + vec2(13.7, 29.3);
		amp *= 0.5;
	}
	return v;
}

void get_biome_colors(float idx, out vec3 top_c, out vec3 mid_c, out vec3 bot_c) {
	// 0: Sunlit Meadow Sky
	vec3 t0 = vec3(0.11, 0.42, 0.84);
	vec3 m0 = vec3(0.24, 0.65, 0.94);
	vec3 b0 = vec3(0.56, 0.86, 0.98);
	// 1: Golden Cloudline
	vec3 t1 = vec3(0.24, 0.23, 0.58);
	vec3 m1 = vec3(0.84, 0.44, 0.48);
	vec3 b1 = vec3(0.98, 0.74, 0.44);
	// 2: Twilight Stratosphere
	vec3 t2 = vec3(0.08, 0.11, 0.30);
	vec3 m2 = vec3(0.32, 0.19, 0.52);
	vec3 b2 = vec3(0.76, 0.34, 0.58);
	// 3: Aurora Mesosphere
	vec3 t3 = vec3(0.03, 0.08, 0.20);
	vec3 m3 = vec3(0.06, 0.28, 0.38);
	vec3 b3 = vec3(0.10, 0.48, 0.48);
	// 4: Starlight Cosmos
	vec3 t4 = vec3(0.02, 0.03, 0.10);
	vec3 m4 = vec3(0.11, 0.08, 0.28);
	vec3 b4 = vec3(0.24, 0.11, 0.40);
	// 5: Astral Prism Core
	vec3 t5 = vec3(0.06, 0.03, 0.16);
	vec3 m5 = vec3(0.30, 0.12, 0.44);
	vec3 b5 = vec3(0.62, 0.36, 0.24);

	float p = clamp(idx, 0.0, 5.0);
	if (p < 1.0) {
		float f = smoothstep(0.0, 1.0, p);
		top_c = mix(t0, t1, f); mid_c = mix(m0, m1, f); bot_c = mix(b0, b1, f);
	} else if (p < 2.0) {
		float f = smoothstep(0.0, 1.0, p - 1.0);
		top_c = mix(t1, t2, f); mid_c = mix(m1, m2, f); bot_c = mix(b1, b2, f);
	} else if (p < 3.0) {
		float f = smoothstep(0.0, 1.0, p - 2.0);
		top_c = mix(t2, t3, f); mid_c = mix(m2, m3, f); bot_c = mix(b2, b3, f);
	} else if (p < 4.0) {
		float f = smoothstep(0.0, 1.0, p - 3.0);
		top_c = mix(t3, t4, f); mid_c = mix(m3, m4, f); bot_c = mix(b3, b4, f);
	} else {
		float f = smoothstep(0.0, 1.0, p - 4.0);
		top_c = mix(t4, t5, f); mid_c = mix(m4, m5, f); bot_c = mix(b4, b5, f);
	}
}

void fragment() {
	vec2 uv = UV;
	vec3 top_c;
	vec3 mid_c;
	vec3 bot_c;
	get_biome_colors(altitude_progress, top_c, mid_c, bot_c);

	vec3 col = uv.y < 0.52
		? mix(top_c, mid_c, uv.y / 0.52)
		: mix(mid_c, bot_c, (uv.y - 0.52) / 0.48);

	// Soft drifting cloud/nebula wisps that parallax downward as player climbs up
	vec2 cloud_uv = vec2(uv.x * 3.4 + time_sec * 0.018, uv.y * 2.2 - scroll_y * 0.00024);
	float n1 = fbm(cloud_uv);
	float n2 = fbm(cloud_uv * 1.85 + vec2(-time_sec * 0.012, n1 * 0.65));
	float clouds = smoothstep(0.42, 0.84, n1 * 0.65 + n2 * 0.45);
	float cloud_vis = 1.0 - smoothstep(2.2, 4.0, altitude_progress) * 0.45;
	vec3 cloud_tint = mix(vec3(1.0, 0.98, 0.96), vec3(0.55, 0.35, 0.95), smoothstep(2.5, 4.8, altitude_progress));
	col = mix(col, cloud_tint, clouds * 0.24 * cloud_vis);

	// Glowing Aurora curtains around altitude_progress 2.4 -> 4.6
	float aurora_amt = smoothstep(1.8, 3.0, altitude_progress) * (1.0 - smoothstep(4.2, 5.2, altitude_progress));
	if (aurora_amt > 0.01) {
		float wave = sin(uv.x * 6.5 + time_sec * 0.55 + n1 * 3.2) * 0.14;
		float band = exp(-abs(uv.y - (0.34 + wave)) * 9.5);
		float band2 = exp(-abs(uv.y - (0.58 - wave * 0.8)) * 11.0);
		vec3 a_col1 = vec3(0.18, 0.96, 0.72);
		vec3 a_col2 = vec3(0.28, 0.74, 1.0);
		col += (a_col1 * band + a_col2 * band2 * 0.75) * aurora_amt * 0.42;
	}

	// Twinkling Starfield fading in from Twilight upward (altitude_progress >= 1.3)
	float star_amt = smoothstep(1.1, 2.7, altitude_progress);
	if (star_amt > 0.01) {
		vec2 grid = uv * vec2(58.0, 34.0) - vec2(0.0, scroll_y * 0.0045);
		vec2 cell = floor(grid);
		vec2 loc = fract(grid) - vec2(0.5);
		float h = hash21(cell);
		if (h > 0.88) {
			float d = length(loc);
			float tw = 0.62 + 0.38 * sin(time_sec * (2.5 + h * 5.0) + h * 40.0);
			float star = smoothstep(0.16, 0.02, d) * tw;
			vec3 s_col = mix(vec3(0.82, 0.92, 1.0), vec3(1.0, 0.86, 0.58), fract(h * 19.3));
			col += s_col * star * star_amt * 0.95;
		}
	}

	// Astral prism solar glow at peak altitude (4.2+)
	float prism_amt = smoothstep(4.0, 5.0, altitude_progress);
	if (prism_amt > 0.01) {
		vec2 cpos = vec2(0.5 + sin(time_sec * 0.25) * 0.10, 0.24);
		float r = length((uv - cpos) * vec2(1.3, 0.9));
		col += vec3(1.0, 0.78, 0.38) * exp(-r * 2.8) * prism_amt * 0.35;
		col += vec3(0.92, 0.38, 0.88) * clouds * prism_amt * 0.24;
	}

	// Subtle side vignette so the center climbing shaft pops cleanly
	float vig = 1.0 - smoothstep(0.45, 1.02, length((uv - vec2(0.5)) * vec2(1.15, 0.92)));
	col *= mix(0.68, 1.0, vig);

	// Evolution celebration flash pulse
	if (evolve_flash > 0.001) {
		float rad = smoothstep(0.85, 0.05, length(uv - vec2(0.5)));
		col = mix(col, flash_color.rgb, evolve_flash * (0.28 + rad * 0.32));
	}

	COLOR = vec4(col, 1.0);
}
