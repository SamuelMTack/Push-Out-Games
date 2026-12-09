shader_type canvas_item;
// Animated Toilet Bowl Water Shader (Godot 4.7 GL Compatibility).
// Renders clear porcelain-reflected bowl water, submerged drain throat, bullseye rings,
// dynamic stream impact ripples, golden tint buildup, and swirling flush vortex!

uniform float time_sec = 0.0;
uniform float yellow_tint : hint_range(0.0, 1.0) = 0.0;
uniform float flush_progress : hint_range(0.0, 1.0) = 0.0;
uniform float bullseye_glow : hint_range(0.0, 1.0) = 0.0;
uniform float show_target_rings : hint_range(0.0, 1.0) = 1.0;

// Up to 4 live water ripple slots: xy = local UV (0..1), z = age_sec, w = strength
uniform vec4 ripple_0 = vec4(0.5, 0.5, 10.0, 0.0);
uniform vec4 ripple_1 = vec4(0.5, 0.5, 10.0, 0.0);
uniform vec4 ripple_2 = vec4(0.5, 0.5, 10.0, 0.0);
uniform vec4 ripple_3 = vec4(0.5, 0.5, 10.0, 0.0);

float eval_ripple(vec2 p, vec4 rp) {
	if (rp.w <= 0.005 || rp.z > 1.8) {
		return 0.0;
	}
	float d = length(p - rp.xy);
	float radius = rp.z * 0.52;
	float wave = sin((d - radius) * 44.0) * exp(-abs(d - radius) * 14.0);
	float fade = max(0.0, 1.0 - rp.z / 1.55) * rp.w;
	return wave * fade;
}

void fragment() {
	// Elliptical mask inside local 0..1 water rect
	vec2 centered = (UV - vec2(0.5, 0.5)) * 2.0;
	float r_ell = length(centered);

	if (r_ell > 1.02) {
		COLOR = vec4(0.0);
	} else {
		float edge_alpha = 1.0 - smoothstep(0.95, 1.02, r_ell);

		// Swirling vortex UV distortion during Flush animation!
		vec2 sample_p = UV;
		if (flush_progress > 0.001) {
			float swirl_env = sin(flush_progress * 3.14159265);
			vec2 dv = sample_p - vec2(0.5, 0.46);
			float dr = length(dv);
			float ang = swirl_env * (10.5 / (dr + 0.22));
			float ca = cos(ang);
			float sa = sin(ang);
			sample_p = vec2(0.5, 0.46) + vec2(dv.x * ca - dv.y * sa, dv.x * sa + dv.y * ca);
		}

		// Subtle caustic shimmer
		float caust1 = sin(sample_p.x * 16.0 + time_sec * 2.1 + sin(sample_p.y * 12.0 - time_sec * 1.6));
		float caust2 = cos(sample_p.y * 18.0 - time_sec * 1.9 + cos(sample_p.x * 14.0 + time_sec * 1.3));
		float caustics = (caust1 * caust2) * 0.5 + 0.5;

		// Submerged oval drain throat slightly above-center
		vec2 drain_d = (sample_p - vec2(0.5, 0.43)) / vec2(0.24, 0.21);
		float drain_mask = 1.0 - smoothstep(0.55, 1.15, length(drain_d));

		// Base clean water gradient (bright aqua near edge, deeper cerulean over drain)
		vec3 shallow_water = vec3(0.72, 0.91, 0.98);
		vec3 deep_water = vec3(0.24, 0.56, 0.78);
		vec3 drain_dark = vec3(0.11, 0.27, 0.42);

		vec3 water_rgb = mix(shallow_water, deep_water, clamp(1.0 - r_ell * 0.65, 0.0, 1.0));
		water_rgb = mix(water_rgb, drain_dark, drain_mask * 0.72);

		// Golden tint as you fill the bowl (clears smoothly when flushed!)
		float tint_eff = yellow_tint * (1.0 - smoothstep(0.15, 0.85, flush_progress));
		vec3 golden_water = vec3(0.95, 0.83, 0.26);
		water_rgb = mix(water_rgb, mix(golden_water, golden_water * 0.62, drain_mask), tint_eff * 0.62);

		// Caustic sparkles
		water_rgb += vec3(0.12, 0.16, 0.18) * caustics * (1.0 - drain_mask * 0.6);

		// Live stream impact ripples
		float rip = 0.0;
		rip += eval_ripple(UV, ripple_0);
		rip += eval_ripple(UV, ripple_1);
		rip += eval_ripple(UV, ripple_2);
		rip += eval_ripple(UV, ripple_3);
		water_rgb += vec3(0.36, 0.42, 0.44) * max(0.0, rip);
		water_rgb -= vec3(0.12, 0.14, 0.12) * max(0.0, -rip);

		// Flush vortex whitewater spiral streaks
		if (flush_progress > 0.01) {
			float swirl_env = sin(flush_progress * 3.14159265);
			vec2 dv = UV - vec2(0.5, 0.46);
			float a = atan(dv.y, dv.x);
			float rad = length(dv);
			float spiral = sin(a * 5.0 + rad * 26.0 - time_sec * 16.0) * 0.5 + 0.5;
			float foam_band = smoothstep(0.55, 0.92, spiral) * smoothstep(0.08, 0.45, rad) * swirl_env;
			water_rgb = mix(water_rgb, vec3(0.95, 0.99, 1.0), foam_band * 0.85);
			// Dark center whirlpool eye
			float eye = (1.0 - smoothstep(0.0, 0.18, rad)) * swirl_env;
			water_rgb = mix(water_rgb, vec3(0.05, 0.15, 0.28), eye * 0.82);
		}

		// Subtle floating precision Bullseye Rings at center (0.5, 0.5)
		if (show_target_rings > 0.05 && flush_progress < 0.05) {
			float td = length(centered);
			float d_outer = (td - 0.66) * 28.0;
			float d_mid = (td - 0.36) * 32.0;
			float d_bull = (td - 0.14) * 38.0;
			float ring_outer = exp(-(d_outer * d_outer)) * 0.24;
			float ring_mid = exp(-(d_mid * d_mid)) * 0.34;
			float ring_bull = exp(-(d_bull * d_bull)) * (0.52 + 0.35 * bullseye_glow);
			float dot_bull = (1.0 - smoothstep(0.05, 0.10, td)) * (0.34 + 0.45 * bullseye_glow);
			vec3 ring_col = mix(vec3(1.0, 0.95, 0.72), vec3(1.0, 0.84, 0.20), bullseye_glow);
			water_rgb = mix(water_rgb, ring_col, clamp((ring_outer + ring_mid + ring_bull + dot_bull) * show_target_rings, 0.0, 0.88));
		}

		// Top-left water meniscus gloss reflection
		float spec_r = length((UV - vec2(0.36, 0.32)) * vec2(1.4, 2.1));
		float water_gloss = (1.0 - smoothstep(0.05, 0.24, spec_r)) * 0.32;
		water_rgb += vec3(0.95, 0.99, 1.0) * water_gloss;

		// Soft shadow rim right under the inner ceramic overhang
		float meniscus_shadow = smoothstep(0.76, 1.0, r_ell) * 0.32;
		water_rgb *= (1.0 - meniscus_shadow);

		COLOR = vec4(clamp(water_rgb, vec3(0.0), vec3(1.0)), edge_alpha);
	}
}
