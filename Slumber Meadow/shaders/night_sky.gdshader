shader_type canvas_item;
// Dreamy Low-Blue-Light Night Sky, Drifting Nebula Mist, Twinkling Starfield & Breathing Moon Glow.

uniform vec4 sky_top : source_color = vec4(0.035, 0.045, 0.105, 1.0);
uniform vec4 sky_mid : source_color = vec4(0.075, 0.095, 0.195, 1.0);
uniform vec4 sky_horizon : source_color = vec4(0.145, 0.145, 0.260, 1.0);
uniform vec4 moon_color : source_color = vec4(0.99, 0.90, 0.68, 1.0);
uniform vec4 accent_color : source_color = vec4(0.92, 0.78, 0.52, 1.0);
uniform vec2 moon_uv = vec2(0.50, 0.27);
uniform float breath_amount : hint_range(0.0, 1.0) = 0.5;
uniform float stillness_glow : hint_range(0.0, 1.0) = 0.0;
uniform float aspect_ratio = 1.777;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.53);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		v += a * noise2(p);
		p = p * 2.02 + vec2(11.3, 5.7);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	float y = clamp(uv.y, 0.0, 1.0);

	// Smooth 3-stop nocturnal twilight gradient
	vec3 col = mix(sky_top.rgb, sky_mid.rgb, smoothstep(0.0, 0.48, y));
	col = mix(col, sky_horizon.rgb, smoothstep(0.42, 0.85, y));

	// Ultra-slow drifting dreamy nebula / aurora silk ribbons
	vec2 neb_p = vec2(uv.x * 2.6 + TIME * 0.012, uv.y * 2.2 - TIME * 0.006);
	float n1 = fbm(neb_p);
	float n2 = fbm(neb_p * 1.65 - vec2(TIME * 0.018, 0.0));
	float ribbon = smoothstep(0.42, 0.80, n1 * 0.65 + n2 * 0.35) * smoothstep(0.82, 0.12, y);
	col += accent_color.rgb * ribbon * (0.11 + stillness_glow * 0.07);

	// Gentle luminous breathing moon atmospheric halo
	vec2 dm = (uv - moon_uv) * vec2(aspect_ratio, 1.0);
	float dist_m = length(dm);
	float halo_r = 0.24 + breath_amount * 0.09 + stillness_glow * 0.04;
	float halo = exp(-dist_m / halo_r) * (0.34 + breath_amount * 0.18);
	float inner_halo = exp(-dist_m / (0.095 + breath_amount * 0.03)) * (0.28 + breath_amount * 0.14);
	col += moon_color.rgb * (halo * 0.65 + inner_halo);

	// Subtle crisp twinkling distant stars across the upper 68% of the sky
	vec2 star_grid = uv * vec2(aspect_ratio * 58.0, 58.0);
	vec2 cell = floor(star_grid);
	vec2 f = fract(star_grid) - 0.5;
	float rnd = hash21(cell);
	if (rnd > 0.915 && y < 0.72) {
		vec2 offset = vec2(hash21(cell + 13.7) - 0.5, hash21(cell + 41.2) - 0.5) * 0.55;
		float d = length(f - offset);
		float twinkle = 0.55 + 0.45 * sin(TIME * (0.9 + fract(rnd * 31.7) * 1.4) + rnd * 62.8);
		float star = smoothstep(0.16, 0.015, d) * twinkle * smoothstep(0.72, 0.28, y);
		vec3 star_tint = mix(moon_color.rgb, vec3(0.86, 0.90, 1.0), fract(rnd * 17.3));
		col += star_tint * star * 0.85;
	}

	// Cozy dark perimeter bedtime vignette
	vec2 vc = (uv - 0.5) * vec2(1.15, 1.10);
	float vig = 1.0 - smoothstep(0.38, 0.92, dot(vc, vc));
	col *= mix(0.68, 1.0, vig);

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), 1.0);
}
