shader_type canvas_item;

uniform float holo_strength : hint_range(0.0, 1.0) = 0.0;
uniform float rainbow_mix : hint_range(0.0, 1.0) = 0.0;
uniform float time_sec = 0.0;
uniform vec2 tilt = vec2(0.0, 0.0);
uniform vec3 foil_tint = vec3(1.0, 0.84, 0.36);

vec3 spectral_palette(float t) {
	vec3 a = vec3(0.55, 0.55, 0.60);
	vec3 b = vec3(0.45, 0.45, 0.40);
	vec3 c = vec3(1.0, 1.0, 1.0);
	vec3 d = vec3(0.00, 0.33, 0.67);
	return a + b * cos(6.28318 * (c * t + d));
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 col = tex.rgb;

	if (holo_strength > 0.005) {
		vec2 uv = UV;
		float angle = (uv.x * 0.85 + uv.y * 0.55) + tilt.x * 0.35 + tilt.y * 0.25;

		// Primary sweeping collector-foil gloss band
		float sweep = sin(angle * 7.0 - time_sec * 2.2);
		float gloss = pow(max(0.0, sweep), 5.0);

		// Secondary tight diagonal mirror gleam
		float gleam_pos = fract(time_sec * 0.28 + tilt.x * 0.15);
		float gleam = exp(-pow((uv.x * 0.72 + uv.y * 0.42 - gleam_pos * 1.35) * 9.5, 2.0));

		// Subtle micro-foil diamond hatch
		float hatch = sin((uv.x + uv.y) * 90.0 + time_sec * 1.4) * sin((uv.x - uv.y) * 90.0 - time_sec * 1.1);
		float sparkle = smoothstep(0.65, 1.0, hatch) * (0.35 + 0.65 * gloss);

		// Mix metallic rarity tint with full prismatic rainbow for Mythic / First-Print Foil
		vec3 prism = spectral_palette(angle * 1.4 + time_sec * 0.35);
		vec3 sheen_col = mix(foil_tint, prism, rainbow_mix);

		float foil_amt = (gloss * 0.34 + gleam * 0.48 + sparkle * 0.30) * holo_strength;
		col += sheen_col * foil_amt;

		// Subtle crisp foil edge rim highlight
		float rim = max(smoothstep(0.04, 0.0, uv.x), smoothstep(0.96, 1.0, uv.x));
		rim = max(rim, max(smoothstep(0.03, 0.0, uv.y), smoothstep(0.97, 1.0, uv.y)));
		col += sheen_col * rim * holo_strength * 0.42;
	}

	COLOR = vec4(col, tex.a);
}
