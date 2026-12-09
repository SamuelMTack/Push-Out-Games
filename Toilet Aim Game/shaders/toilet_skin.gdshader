shader_type canvas_item;
// Glazed Ceramic Opacity-Skin Shader for Toilet Aim Game (Godot 4.7 GL Compatibility).
// Reimages the toilet texture with any uploaded skin image while strictly retaining
// the exact toilet silhouette, 3D ceramic curvature shading, rim contours, chrome hardware,
// and glossy porcelain specular glaze.

uniform sampler2D mask_tex : filter_linear, repeat_disable;
uniform sampler2D skin_tex : filter_linear, repeat_enable;

uniform float skin_enabled : hint_range(0.0, 1.0) = 0.0;
uniform float skin_opacity : hint_range(0.0, 1.0) = 0.78;
uniform float relief_strength : hint_range(0.0, 1.0) = 0.78;
uniform int blend_mode = 0; // 0=Opacity Glaze, 1=Multiply Ceramic, 2=Overlay Vivid, 3=Hydro-Dip Full
uniform int fit_mode = 0;   // 0=Cover, 1=Tile Repeat, 2=Stretch
uniform float uv_scale : hint_range(0.35, 3.5) = 1.0;
uniform vec2 uv_offset = vec2(0.0, 0.0);
uniform vec2 skin_aspect_scale = vec2(1.0, 1.0);
uniform float cover_inner_bowl : hint_range(0.0, 1.0) = 1.0;

uniform vec2 wet_hit_uv = vec2(-1.0, -1.0);
uniform float wet_hit_strength : hint_range(0.0, 1.0) = 0.0;
uniform float time_sec = 0.0;

vec3 overlay_blend(vec3 base_c, vec3 blend_c) {
	vec3 lo = 2.0 * base_c * blend_c;
	vec3 hi = vec3(1.0) - 2.0 * (vec3(1.0) - base_c) * (vec3(1.0) - blend_c);
	return mix(lo, hi, step(vec3(0.5), base_c));
}

void fragment() {
	vec4 base_col = texture(TEXTURE, UV);
	vec4 mask = texture(mask_tex, UV);

	// Preserve exact toilet shape silhouette strictly.
	float shape_alpha = base_col.a;
	if (shape_alpha <= 0.004) {
		COLOR = vec4(0.0);
	} else {
		float shade_ao = mask.r;
		float spec_glaze = mask.g;
		float zone_id = mask.b;

		vec3 result_rgb = base_col.rgb;

		if (skin_enabled > 0.5 && skin_opacity > 0.005) {
			vec2 centered = UV - vec2(0.5);
			vec2 aspect_mul = (fit_mode == 2) ? vec2(1.0) : skin_aspect_scale;
			vec2 suv = centered * aspect_mul / max(uv_scale, 0.05) + vec2(0.5) - uv_offset;

			if (fit_mode == 1) {
				suv = fract(suv);
			} else {
				suv = clamp(suv, vec2(0.002), vec2(0.998));
			}

			vec4 skin_sample = texture(skin_tex, suv);

			// Keep chrome flush handle & seat hinges recognizable as shiny metal.
			float is_chrome = smoothstep(0.86, 0.94, zone_id);
			// Inner bowl ceramic slope toggleable for artistic looks.
			float is_inner_bowl = (1.0 - smoothstep(0.50, 0.60, zone_id)) * smoothstep(0.18, 0.30, zone_id);

			float zone_weight = (1.0 - is_chrome * 0.88) * mix(1.0, cover_inner_bowl, is_inner_bowl);
			float eff_alpha = clamp(skin_opacity * skin_sample.a * zone_weight, 0.0, 1.0);

			// 3D ceramic curvature shading multiplier preserves lid bevels, rim curve & bowl depth.
			float lit_curve = mix(1.0, clamp(shade_ao * 1.18, 0.24, 1.14), relief_strength);
			vec3 shaded_skin = skin_sample.rgb * lit_curve;

			// Subtle crisp contour preservation (dark crease lines where base porcelain drops sharply).
			float base_lum = dot(base_col.rgb, vec3(0.299, 0.587, 0.114));
			float crease_darken = mix(1.0, smoothstep(0.20, 0.72, base_lum), relief_strength * 0.65);

			if (blend_mode == 0) {
				// Classic Opacity Skin + Glazed Ceramic 3D Shading
				vec3 glazed = shaded_skin * crease_darken;
				result_rgb = mix(base_col.rgb, glazed, eff_alpha);
			} else if (blend_mode == 1) {
				// Multiply Ceramic Tint (ultra-realistic porcelain dye)
				vec3 dyed = base_col.rgb * mix(vec3(1.0), skin_sample.rgb * 1.08, eff_alpha);
				result_rgb = dyed;
			} else if (blend_mode == 2) {
				// Vivid Overlay + 3D Ceramic Shading
				vec3 ov = overlay_blend(base_col.rgb, skin_sample.rgb) * mix(1.0, lit_curve, 0.45);
				result_rgb = mix(base_col.rgb, ov, eff_alpha);
			} else {
				// Hydro-Dip Full Wrap (boldest colors while still keeping rim/tank contours)
				vec3 dip = skin_sample.rgb * mix(1.0, clamp(shade_ao * 1.12, 0.42, 1.08), relief_strength * 0.80) * mix(1.0, crease_darken, 0.55);
				result_rgb = mix(base_col.rgb, dip, eff_alpha);
			}

			// Re-apply glossy porcelain glaze specular catch-light on top of the skin!
			float glaze_add = spec_glaze * relief_strength * eff_alpha * 0.44;
			result_rgb += vec3(0.96, 0.99, 1.0) * glaze_add;
		}

		// Live glistening golden-wet sheen where stream hits ceramic rim/bowl.
		if (wet_hit_strength > 0.01) {
			float dist_wet = length((UV - wet_hit_uv) * vec2(0.85, 1.0));
			float wet_spot = exp(-dist_wet * dist_wet * 240.0) * wet_hit_strength;
			float sparkle = 0.5 + 0.5 * sin(time_sec * 18.0 + dist_wet * 80.0);
			result_rgb = mix(result_rgb, result_rgb * vec3(1.06, 1.02, 0.78) + vec3(0.28, 0.24, 0.08) * sparkle, wet_spot * 0.65);
		}

		COLOR = vec4(clamp(result_rgb, vec3(0.0), vec3(1.0)), shape_alpha);
	}
}
