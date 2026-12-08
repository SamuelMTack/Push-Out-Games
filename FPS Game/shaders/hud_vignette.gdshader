shader_type canvas_item;

uniform float damage_flash : hint_range(0.0, 1.0) = 0.0;
uniform float low_hp_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float heal_flash : hint_range(0.0, 1.0) = 0.0;
uniform float speed_lines : hint_range(0.0, 1.0) = 0.0;
uniform vec4 buff_tint : source_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform float scope_zoom : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	vec2 centered = (uv - vec2(0.5)) * vec2(1.777, 1.0);
	float dist = length(centered);
	float edge = smoothstep(0.42, 1.08, dist);

	vec3 col = vec3(0.0);
	float alpha = 0.0;

	// Subtle permanent arcade lens framing
	float base_vig = smoothstep(0.58, 1.18, dist) * 0.30;
	alpha = base_vig;

	// Damage crimson hit pulse
	if (damage_flash > 0.005) {
		float df = edge * damage_flash * 0.78;
		col = mix(col, vec3(0.95, 0.08, 0.14), clamp(df * 1.4, 0.0, 1.0));
		alpha = max(alpha, df);
	}

	// Low HP heartbeat edge glow
	if (low_hp_pulse > 0.005) {
		float beat = 0.55 + 0.45 * sin(TIME * 6.5);
		float lf = edge * low_hp_pulse * beat * 0.52;
		col = mix(col, vec3(0.75, 0.04, 0.08), clamp(lf * 1.5, 0.0, 1.0));
		alpha = max(alpha, lf);
	}

	// Heal / pickup brief crisp flash
	if (heal_flash > 0.005) {
		float hf = edge * heal_flash * 0.42;
		col = mix(col, vec3(0.18, 0.96, 0.58), clamp(hf * 1.6, 0.0, 1.0));
		alpha = max(alpha, hf);
	}

	// Active timed super power-up aura rim
	if (buff_tint.a > 0.005) {
		float bf = smoothstep(0.52, 1.12, dist) * buff_tint.a * (0.78 + 0.22 * sin(TIME * 4.5));
		col = mix(col, buff_tint.rgb, clamp(bf * 1.8, 0.0, 1.0));
		alpha = max(alpha, bf);
	}

	// Subtle radial speed streaks when dashing or hyper-speed
	if (speed_lines > 0.01) {
		float ang = atan(centered.y, centered.x);
		float ray = pow(max(0.0, sin(ang * 28.0 + sin(TIME * 12.0) * 1.5)), 8.0);
		float sf = smoothstep(0.45, 0.98, dist) * ray * speed_lines * 0.26;
		col = mix(col, vec3(0.82, 0.96, 1.0), clamp(sf * 2.5, 0.0, 1.0));
		alpha = max(alpha, sf);
	}

	// Rail Sniper tactical optic vignette when zoomed
	if (scope_zoom > 0.01) {
		float ring = smoothstep(0.42, 0.46, dist);
		float rim = (1.0 - smoothstep(0.0, 0.012, abs(dist - 0.435))) * scope_zoom;
		col = mix(col, vec3(0.02, 0.04, 0.08), ring * scope_zoom * 0.88);
		alpha = max(alpha, ring * scope_zoom * 0.82);
		col = mix(col, vec3(0.24, 0.92, 1.0), rim * 0.85);
		alpha = max(alpha, rim * 0.85);
	}

	COLOR = vec4(col, clamp(alpha, 0.0, 0.92));
}
