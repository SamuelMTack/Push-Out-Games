shader_type canvas_item;
// Atmospheric god-rays, Royal Fever aura & subtle framing vignette overlay (GL Compatibility safe).

uniform float time_sec = 0.0;
uniform float sun_strength : hint_range(0.0, 1.0) = 0.65;
uniform float frenzy_amount : hint_range(0.0, 1.0) = 0.0;
uniform float veil_glow : hint_range(0.0, 1.0) = 0.0;
uniform vec4 ray_tint : source_color = vec4(1.0, 0.92, 0.72, 1.0);

void fragment() {
	vec2 uv = UV;
	float t = time_sec;

	// Diagonal golden sunbeam shafts sweeping softly from top-left
	vec2 src = vec2(0.16, -0.14);
	vec2 d = uv - src;
	float ang = atan(d.y, d.x);
	float dist = length(d);

	float r1 = sin(ang * 14.0 + t * 0.22) * 0.5 + 0.5;
	float r2 = sin(ang * 25.0 - t * 0.16 + 1.4) * 0.5 + 0.5;
	float beams = pow(max(0.0001, r1 * 0.62 + r2 * 0.38), 2.2);
	float falloff = exp(-dist * 1.45) * smoothstep(1.0, 0.12, uv.y);

	vec3 add_col = ray_tint.rgb * beams * falloff * sun_strength * 0.19;
	float alpha = clamp(beams * falloff * sun_strength * 0.24, 0.0, 0.45);

	// Royal Fever radiant border halo
	if (frenzy_amount > 0.001) {
		float edge = smoothstep(0.42, 0.92, length((uv - vec2(0.5)) * vec2(1.12, 1.05)));
		float pulse = 0.78 + 0.22 * sin(t * 7.5);
		add_col += vec3(1.0, 0.78, 0.24) * edge * frenzy_amount * pulse * 0.42;
		alpha = max(alpha, edge * frenzy_amount * pulse * 0.34);
	}

	// Celestial Veil golden burst on Realm Loop transitions
	if (veil_glow > 0.001) {
		add_col += vec3(1.0, 0.95, 0.75) * veil_glow * 0.55;
		alpha = max(alpha, veil_glow * 0.48);
	}

	// Very subtle edge vignette for crisp depth contrast
	float vig = smoothstep(0.62, 1.15, length((uv - vec2(0.5)) * vec2(1.10, 1.05)));
	vec3 final_rgb = mix(add_col, vec3(0.02, 0.03, 0.08), vig * 0.35);
	float final_a = clamp(max(alpha, vig * 0.24), 0.0, 0.65);

	COLOR = vec4(final_rgb, final_a);
}
