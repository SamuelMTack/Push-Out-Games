shader_type canvas_item;
// Procedural 4K-crisp subterranean crystal grotto & lapidary workshop backdrop.
// GL Compatibility safe: layered faceted cavern walls, warm lantern glow, drifting
// crystalline caustics, and reactive reveal glow tinted to the freshly discovered gem!

uniform vec4 col_top : source_color = vec4(0.055, 0.048, 0.115, 1.0);
uniform vec4 col_mid : source_color = vec4(0.092, 0.074, 0.175, 1.0);
uniform vec4 col_bot : source_color = vec4(0.042, 0.032, 0.072, 1.0);
uniform vec4 lantern_col : source_color = vec4(0.98, 0.72, 0.30, 1.0);
uniform vec4 gem_aura_col : source_color = vec4(0.65, 0.42, 1.0, 1.0);
uniform float time_sec = 0.0;
uniform float aura_strength = 0.25;
uniform vec2 focus_uv = vec2(0.42, 0.52);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float facet_noise(vec2 uv) {
	vec2 i = floor(uv);
	vec2 f = fract(uv);
	float min_d = 8.0;
	float cell_val = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			float h = hash21(i + g);
			vec2 o = vec2(h, fract(h * 17.31));
			vec2 diff = g + o - f;
			float d = dot(diff, diff);
			if (d < min_d) {
				min_d = d;
				cell_val = h;
			}
		}
	}
	return cell_val * 0.75 + sqrt(min_d) * 0.25;
}

void fragment() {
	vec2 uv = UV;
	float aspect = clamp(SCREEN_PIXEL_SIZE.y / max(SCREEN_PIXEL_SIZE.x, 0.00001), 0.5, 4.0);

	// Rich vertical cavern stone gradient
	vec3 bg = mix(col_top.rgb, col_mid.rgb, smoothstep(0.0, 0.52, uv.y));
	bg = mix(bg, col_bot.rgb, smoothstep(0.52, 1.0, uv.y));

	// Subtle crystalline basalt Voronoi stone wall facets
	vec2 stone_uv = vec2(uv.x * 7.5 * aspect, uv.y * 7.5);
	float cell = facet_noise(stone_uv);
	bg *= mix(0.84, 1.12, cell);

	// Soft warm lapidary lantern pools on left & upper-right cavern arches
	float flick = 0.94 + 0.06 * sin(time_sec * 5.2) * cos(time_sec * 2.3);
	float d_lamp_l = length((uv - vec2(0.10, 0.20)) * vec2(aspect * 0.75, 1.0));
	float d_lamp_r = length((uv - vec2(0.86, 0.18)) * vec2(aspect * 0.75, 1.0));
	bg += lantern_col.rgb * exp(-d_lamp_l * 3.1) * 0.15 * flick;
	bg += lantern_col.rgb * exp(-d_lamp_r * 3.4) * 0.11 * flick;

	// Dynamic luminous crystal aura centered behind the workbench geode / revealed gem
	vec2 delta = (uv - focus_uv) * vec2(aspect * 0.78, 1.0);
	float d_gem = length(delta);
	float angle = atan(delta.y, delta.x);
	float rays = 0.5 + 0.5 * sin(angle * 7.0 + time_sec * 0.55) * cos(angle * 4.0 - time_sec * 0.35);
	float halo = exp(-d_gem * 2.55) * (0.65 + 0.35 * rays);
	bg += gem_aura_col.rgb * halo * aura_strength;

	// Subtle drifting caustic shimmer near top crystal ceiling
	float caustic = sin(uv.x * 18.0 * aspect + time_sec * 0.9) * cos(uv.y * 14.0 - time_sec * 0.65);
	bg += gem_aura_col.rgb * max(0.0, caustic) * smoothstep(0.55, 0.0, uv.y) * 0.035;

	// Gentle vignette framing the workbench
	float vig = 1.0 - smoothstep(0.42, 1.25, length((uv - 0.5) * vec2(1.1, 1.0)));
	bg *= mix(0.62, 1.0, vig);

	COLOR = vec4(bg, 1.0);
}
