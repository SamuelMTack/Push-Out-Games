shader_type canvas_item;
// Dynamic Home Office Atmosphere Overlay:
// Shifts smoothly from harsh bluish fluorescent clutter & neon glare into
// warm golden Scandinavian afternoon sunbeams as noisy clutter is removed!

uniform float calm_level : hint_range(0.0, 1.0) = 0.0;
uniform float fluorescent_on : hint_range(0.0, 1.0) = 1.0;
uniform float neon_on : hint_range(0.0, 1.0) = 1.0;
uniform float candle_on : hint_range(0.0, 1.0) = 1.0;
uniform int light_mode = 0; // 0=Auto Calm, 1=Morning, 2=Golden Hour, 3=Quiet Evening

void fragment() {
	vec2 uv = UV;
	vec3 tint = vec3(0.0);
	float alpha = 0.0;

	// 1. Harsh overhead fluorescent sterile cyan-blue wash (with subtle nervous flicker!)
	if (fluorescent_on > 0.01) {
		float flk = 1.0 - 0.14 * step(0.94, sin(TIME * 3.1) * sin(TIME * 27.0));
		float top_fall = exp(-uv.y * 2.1) * fluorescent_on * flk;
		tint += vec3(0.58, 0.78, 0.98) * (top_fall * 0.18);
		alpha += top_fall * 0.15;
	}

	// 2. Distracting magenta neon spill in upper-right corner
	if (neon_on > 0.01) {
		float dn = length((uv - vec2(0.76, 0.21)) * vec2(1.5, 1.0));
		float glow = exp(-dn * 4.4) * neon_on * (0.90 + 0.10 * sin(TIME * 11.0));
		tint += vec3(0.95, 0.25, 0.62) * glow * 0.28;
		alpha += glow * 0.20;
	}

	// 3. Diagonal warm golden afternoon sunbeams pouring from the window as room clears!
	float sun_strength = calm_level * (1.0 - fluorescent_on * 0.45);
	if (light_mode == 1) {
		sun_strength = 0.75;
	} else if (light_mode == 2) {
		sun_strength = 1.0;
	} else if (light_mode == 3) {
		sun_strength = 0.12;
	}
	if (sun_strength > 0.01) {
		// Slanted beam coming from window (0.47, 0.28) down-right across the oak desk
		float diag = (uv.x - 0.34) - (uv.y - 0.18) * 0.62;
		float beam_a = exp(-pow((diag - 0.04) * 5.8, 2.0));
		float beam_b = exp(-pow((diag - 0.22) * 7.2, 2.0)) * 0.72;
		float beam_mask = smoothstep(0.14, 0.34, uv.y) * smoothstep(0.95, 0.62, uv.y);
		vec3 sun_col = (light_mode == 1) ? vec3(0.96, 0.94, 0.84) : vec3(1.0, 0.84, 0.54);
		float b_val = (beam_a + beam_b) * beam_mask * sun_strength * 0.22;
		tint += sun_col * b_val;
		alpha += b_val * 0.75;
	}

	// 4. Warm flickering beeswax desk candle glow pool
	if (candle_on > 0.01) {
		float dc = length((uv - vec2(0.415, 0.58)) * vec2(1.6, 1.0));
		float c_flk = 0.92 + 0.08 * sin(TIME * 7.3) * cos(TIME * 4.1);
		float cg = exp(-dc * 5.2) * candle_on * c_flk * (0.20 + calm_level * 0.14);
		tint += vec3(1.0, 0.72, 0.32) * cg;
		alpha += cg * 0.68;
	}

	// 5. Quiet Evening cozy dim wash
	if (light_mode == 3) {
		tint = mix(tint, vec3(0.04, 0.05, 0.11), 0.55);
		alpha = max(alpha, 0.34);
	}

	// Soft subtle editorial corner framing vignette
	vec2 vc = (uv - 0.5) * 1.25;
	float vig = smoothstep(0.42, 0.98, dot(vc, vc));
	tint = mix(tint, vec3(0.05, 0.04, 0.04), vig * 0.35);
	alpha = clamp(alpha + vig * 0.16, 0.0, 0.65);

	vec3 final_rgb = (alpha > 0.001) ? clamp(tint / max(alpha, 0.18), vec3(0.0), vec3(1.0)) : vec3(0.0);
	COLOR = vec4(final_rgb, alpha);
}
