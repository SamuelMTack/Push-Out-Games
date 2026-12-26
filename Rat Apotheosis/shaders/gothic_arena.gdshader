shader_type canvas_item;

uniform vec4 col_dark : source_color = vec4(0.07, 0.05, 0.10, 1.0);
uniform vec4 col_mid : source_color = vec4(0.15, 0.10, 0.18, 1.0);
uniform vec4 col_glow : source_color = vec4(0.95, 0.72, 0.24, 1.0);
uniform float battle_mode : hint_range(0.0, 1.0) = 0.0;
uniform float apotheosis_glow : hint_range(0.0, 1.0) = 0.15;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;

	vec3 col = mix(col_dark.rgb, col_mid.rgb, smoothstep(0.0, 1.0, uv.y));

	if (battle_mode < 0.5) {
		// Top-Down Stone Tile Floor with subtle torchlight pools
		vec2 tile_uv = uv * vec2(16.0, 9.0);
		vec2 cell = floor(tile_uv);
		vec2 f = fract(tile_uv);
		float mortar = smoothstep(0.0, 0.05, f.x) * smoothstep(0.0, 0.05, f.y)
					 * smoothstep(0.0, 0.05, 1.0 - f.x) * smoothstep(0.0, 0.05, 1.0 - f.y);
		float shade = 0.86 + hash21(cell) * 0.22;
		col *= mix(0.62, shade, mortar);

		// Flickering warm corner torchlights
		float flick = 0.88 + 0.12 * sin(t * 7.5 + sin(t * 3.1));
		float d1 = length((uv - vec2(0.08, 0.14)) * vec2(1.6, 1.0));
		float d2 = length((uv - vec2(0.92, 0.14)) * vec2(1.6, 1.0));
		float d3 = length((uv - vec2(0.50, 0.50)) * vec2(1.4, 1.0));
		col += col_glow.rgb * (exp(-d1 * 3.8) + exp(-d2 * 3.8)) * 0.24 * flick;
		col += col_glow.rgb * exp(-d3 * 2.6) * apotheosis_glow * 0.25;
	} else {
		// Side-View Gothic / Celestial Boss Battle Backdrop
		float n1 = noise(vec2(uv.x * 4.5 - t * 0.12, uv.y * 3.0 + t * 0.06));
		float n2 = noise(vec2(uv.x * 8.0 + t * 0.08, uv.y * 5.0 - t * 0.05));
		float mist = smoothstep(0.32, 0.88, n1 * 0.65 + n2 * 0.35);

		// Dramatic celestial rays descending from top-center
		vec2 ray_p = uv - vec2(0.5, -0.05);
		float ang = atan(ray_p.y, ray_p.x);
		float rays = pow(max(0.0, sin(ang * 14.0 + t * 0.35)), 4.0) * smoothstep(0.95, 0.1, uv.y);
		col += col_glow.rgb * rays * (0.12 + apotheosis_glow * 0.22);
		col += col_glow.rgb * mist * 0.14 * smoothstep(0.2, 0.85, uv.y);
	}

	// Atmospheric vignette
	float vig = smoothstep(1.15, 0.28, length((uv - 0.5) * vec2(1.25, 1.05)));
	col *= mix(0.58, 1.0, vig);

	COLOR = vec4(col, 1.0);
}
