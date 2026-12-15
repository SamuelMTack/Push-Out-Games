shader_type canvas_item;

uniform float time_sec = 0.0;
uniform float gamer_blend = 0.0;
uniform float switch_flash = 0.0;
uniform float danger_level = 0.0;
uniform float typo_flash = 0.0;

void fragment() {
	vec2 uv = UV;
	vec4 out_col = vec4(0.0);

	// 1) Crisp diagonal glass monitor reflection sheen
	float diag = smoothstep(0.28, 0.0, abs((uv.x * 0.65 + uv.y * 0.35) - 0.24));
	float sheen_alpha = diag * mix(0.032, 0.048, gamer_blend);
	out_col.rgb += vec3(0.88, 0.96, 1.0) * sheen_alpha;
	out_col.a = max(out_col.a, sheen_alpha);

	// 2) Subtle cyber scanlines visible only in Pro Gamer Mode
	if (gamer_blend > 0.01) {
		float scan = 0.5 + 0.5 * sin(uv.y * 420.0 + time_sec * 4.0);
		float sl_alpha = (1.0 - scan) * 0.075 * gamer_blend;
		out_col.rgb = mix(out_col.rgb, vec3(0.02, 0.01, 0.08), sl_alpha);
		out_col.a = max(out_col.a, sl_alpha);
	}

	// 3) Instant Alt-Tab holographic RGB glitch bar wipe on Space press/release
	if (switch_flash > 0.01) {
		float band = sin(uv.y * 90.0 + time_sec * 65.0) * 0.5 + 0.5;
		float wipe = smoothstep(0.0, 0.85, switch_flash);
		vec3 rgb_col = mix(vec3(0.18, 0.88, 0.52), vec3(0.28, 0.86, 1.0), gamer_blend);
		rgb_col = mix(rgb_col, vec3(1.0, 0.30, 0.78), band * gamer_blend);
		float flash_a = wipe * (0.28 + 0.22 * band);
		out_col.rgb += rgb_col * flash_a;
		out_col.a = clamp(out_col.a + flash_a, 0.0, 0.65);
	}

	// 4) Typo red micro-border flash
	float edge_x = min(uv.x, 1.0 - uv.x);
	float edge_y = min(uv.y, 1.0 - uv.y);
	float border_mask = 1.0 - smoothstep(0.0, 0.065, min(edge_x, edge_y));
	if (typo_flash > 0.01) {
		float ta = typo_flash * border_mask * 0.42;
		out_col.rgb = mix(out_col.rgb, vec3(1.0, 0.22, 0.26), ta);
		out_col.a = max(out_col.a, ta);
	}

	// 5) Boss Caught / High Suspicion pulsing red screen border
	if (danger_level > 0.01) {
		float vig = 1.0 - smoothstep(0.02, 0.22, min(edge_x, edge_y));
		float pulse = 0.65 + 0.35 * sin(time_sec * 14.0);
		float da = danger_level * vig * pulse * 0.52;
		out_col.rgb = mix(out_col.rgb, vec3(0.96, 0.10, 0.16), da);
		out_col.a = clamp(out_col.a + da, 0.0, 0.75);
	}

	COLOR = out_col;
}
