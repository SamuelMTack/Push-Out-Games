shader_type canvas_item;
// GL-Compatibility-safe reactive arcade stage overlay.
// Renders soft beat-reactive vignette, sweeping spotlights, fever prism shimmer,
// and subtle dim tint WITHOUT obscuring the custom per-level background image.

uniform float beat_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float fever_amount : hint_range(0.0, 1.0) = 0.0;
uniform float danger_amount : hint_range(0.0, 1.0) = 0.0;
uniform float dim_amount : hint_range(0.0, 0.85) = 0.34;
uniform float time_sec = 0.0;
uniform vec4 primary_color : source_color = vec4(1.0, 0.48, 0.36, 1.0);
uniform vec4 secondary_color : source_color = vec4(1.0, 0.82, 0.36, 1.0);

void fragment() {
	vec2 uv = UV;
	vec2 centered = uv - vec2(0.5, 0.5);
	float dist = length(centered * vec2(1.18, 1.05));

	// Base soft scrim keeping edges atmospheric while preserving art visibility
	float vig = smoothstep(0.28, 0.92, dist);
	vec3 dark_tint = vec3(0.02, 0.03, 0.07);

	// Dual sweeping angled stage beams on outer wings
	float left_angle = sin(time_sec * 0.65) * 0.14;
	float right_angle = -sin(time_sec * 0.65 + 1.1) * 0.14;
	vec2 l_dir = normalize(vec2(0.45 + left_angle, 0.89));
	vec2 r_dir = normalize(vec2(-0.45 + right_angle, 0.89));
	float l_beam = max(0.0, dot(normalize(uv - vec2(-0.04, -0.10)), l_dir));
	float r_beam = max(0.0, dot(normalize(uv - vec2(1.04, -0.10)), r_dir));
	float beam_mask_l = pow(l_beam, 24.0) * (0.12 + beat_pulse * 0.16 + fever_amount * 0.12);
	float beam_mask_r = pow(r_beam, 24.0) * (0.12 + beat_pulse * 0.16 + fever_amount * 0.12);

	// Bottom floor glow reactive to beat
	float floor_glow = pow(max(0.0, uv.y), 3.4) * (0.09 + beat_pulse * 0.18);

	// Edge halo in primary/secondary theme colors
	float edge_halo = smoothstep(0.52, 0.95, dist) * (0.08 + beat_pulse * 0.22 + fever_amount * 0.18);
	vec3 halo_col = mix(primary_color.rgb, secondary_color.rgb, clamp(uv.x + sin(time_sec * 1.4) * 0.22, 0.0, 1.0));

	// Subtle prismatic ribbon in fever mode
	vec3 fever_col = 0.5 + 0.5 * cos(time_sec * 2.8 + uv.xyx * 3.5 + vec3(0.0, 2.1, 4.2));
	halo_col = mix(halo_col, fever_col, fever_amount * 0.45);

	// Danger low-groove crimson edge flash
	float danger_flash = smoothstep(0.45, 0.92, dist) * danger_amount * (0.45 + 0.35 * sin(time_sec * 10.0));

	// Very subtle horizontal arcade scanline sheen
	float scan = 0.5 + 0.5 * sin(uv.y * 540.0);
	float scan_alpha = scan * 0.022;

	vec3 light_add = primary_color.rgb * beam_mask_l
		+ secondary_color.rgb * beam_mask_r
		+ halo_col * (floor_glow + edge_halo)
		+ vec3(1.0, 0.16, 0.26) * danger_flash;

	float base_alpha = clamp(dim_amount * 0.68 + vig * (0.30 + dim_amount * 0.32) + scan_alpha, 0.0, 0.88);
	float light_strength = clamp(length(light_add) * 0.65, 0.0, 0.52);

	vec3 out_rgb = mix(dark_tint, clamp(light_add * 1.45, 0.0, 1.0), light_strength);
	float out_alpha = clamp(base_alpha + danger_flash * 0.28, 0.0, 0.90);

	COLOR = vec4(out_rgb, out_alpha);
}
