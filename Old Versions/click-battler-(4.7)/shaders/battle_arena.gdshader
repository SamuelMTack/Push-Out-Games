shader_type canvas_item;

uniform vec4 top_color : source_color = vec4(0.14, 0.04, 0.09, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.03, 0.04, 0.09, 1.0);
uniform vec4 accent_color : source_color = vec4(1.0, 0.25, 0.40, 1.0);
uniform vec4 secondary_color : source_color = vec4(1.0, 0.65, 0.24, 1.0);
uniform float time_sec = 0.0;
uniform float enrage_amt : hint_range(0.0, 1.0) = 0.0;
uniform float counter_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float danger_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float combo_energy : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	// Base dramatic arena sky gradient
	vec3 col = mix(top_color.rgb, bottom_color.rgb, smoothstep(0.0, 0.85, uv.y));

	// Central spotlight halo behind the Villain
	vec2 spot_center = vec2(0.5, 0.40);
	vec2 dp = (uv - spot_center) * vec2(1.45, 1.0);
	float dist = length(dp);
	float halo = exp(-dist * 2.9);
	vec3 halo_col = mix(accent_color.rgb, secondary_color.rgb, 0.35 + 0.25 * sin(time_sec * 1.4));
	col += halo_col * halo * (0.28 + 0.16 * combo_energy + 0.18 * enrage_amt);

	// Sweeping diagonal arena light beams
	float angle = atan(uv.y - 0.38, uv.x - 0.5);
	float rays = pow(max(0.0, sin(angle * 7.0 + time_sec * 0.45)), 5.0);
	float rays2 = pow(max(0.0, sin(angle * 5.0 - time_sec * 0.32 + 1.4)), 4.0);
	float ray_mask = smoothstep(0.85, 0.10, dist) * (1.0 - smoothstep(0.62, 0.92, uv.y));
	col += halo_col * (rays * 0.10 + rays2 * 0.07) * ray_mask * (0.75 + 0.55 * combo_energy);

	// Perspective dueling stage floor below y = 0.66
	float horizon = 0.66;
	if (uv.y > horizon) {
		float fy = (uv.y - horizon) / (1.0 - horizon);
		float depth = 1.0 / (fy + 0.085);
		float gx = (uv.x - 0.5) * depth * 0.65;
		float gz = depth * 0.55 - time_sec * (0.45 + 0.35 * enrage_amt);

		float line_x = smoothstep(0.045, 0.0, abs(fract(gx + 0.5) - 0.5));
		float line_z = smoothstep(0.055, 0.0, abs(fract(gz) - 0.5));
		float grid = max(line_x, line_z) * smoothstep(0.0, 0.25, fy) * (1.0 - fy * 0.35);

		vec3 floor_base = mix(bottom_color.rgb * 0.85, vec3(0.02, 0.025, 0.055), fy);
		vec3 grid_col = mix(accent_color.rgb, vec3(0.22, 0.88, 1.0), 0.30);
		col = mix(col, floor_base, smoothstep(horizon, horizon + 0.03, uv.y));
		col += grid_col * grid * (0.20 + 0.15 * combo_energy);

		// Glowing arena horizon line
		float h_glow = exp(-abs(uv.y - horizon) * 65.0);
		col += halo_col * h_glow * 0.42;
	}

	// Rising embers / energy motes
	for (int i = 0; i < 2; i++) {
		float fi = float(i);
		vec2 cell_uv = uv * vec2(18.0 + fi * 10.0, 10.0 + fi * 6.0);
		cell_uv.y += time_sec * (0.55 + fi * 0.35 + enrage_amt * 0.6);
		cell_uv.x += sin(time_sec * 1.1 + uv.y * 5.0 + fi * 2.0) * 0.35;
		vec2 id = floor(cell_uv);
		vec2 f = fract(cell_uv) - 0.5;
		float h = hash21(id + fi * 19.3);
		if (h > 0.80) {
			vec2 off = vec2(fract(h * 13.7) - 0.5, fract(h * 29.1) - 0.5) * 0.55;
			float d = length(f - off);
			float spark = smoothstep(0.14, 0.015, d) * (0.4 + 0.6 * sin(time_sec * 4.5 + h * 30.0));
			vec3 scol = mix(secondary_color.rgb, vec3(1.0, 0.92, 0.65), h);
			col += scol * spark * (0.35 + 0.45 * enrage_amt + 0.30 * counter_pulse);
		}
	}

	// Counter golden-violet radial surge
	if (counter_pulse > 0.005) {
		float ring = exp(-abs(dist - (1.0 - counter_pulse) * 0.85) * 14.0);
		col += vec3(1.0, 0.84, 0.32) * (ring * 0.45 + 0.16) * counter_pulse;
	}

	// Danger / Hit crimson edge flash
	float edge_v = smoothstep(0.28, 0.95, length((uv - 0.5) * vec2(1.25, 1.15)));
	if (danger_pulse > 0.005) {
		col = mix(col, vec3(0.95, 0.10, 0.22), edge_v * danger_pulse * 0.72);
	}

	// Subtle dramatic vignette
	col *= mix(1.0, 0.58, edge_v * 0.78);

	COLOR = vec4(col, 1.0);
}
