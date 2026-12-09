shader_type canvas_item;
// GL-Compatibility-safe character sprite shader supporting:
//   frame_style: 0 = Cutout (raw PNG alpha), 1 = Circle portrait badge,
//                2 = Rounded Neon Card, 3 = Fit Full rectangle
//   flash_amount: radial white-gold burst when the character evolves to a new stage!
//   aura_color: border tint for Circle / Neon Card & evolution pulse.

uniform int frame_style = 0;
uniform vec4 aura_color : source_color = vec4(0.28, 0.92, 0.96, 1.0);
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float shield_amount : hint_range(0.0, 1.0) = 0.0;
uniform float time_sec = 0.0;

float sd_rounded_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

void fragment() {
	vec2 uv = UV;
	vec4 tex = texture(TEXTURE, uv);
	vec4 out_col = tex;

	if (frame_style == 1) {
		// Circle badge with crisp glowing rim (ideal for uploaded portraits/photos!)
		vec2 p = uv - vec2(0.5);
		float d = length(p);
		float mask = 1.0 - smoothstep(0.455, 0.48, d);
		float ring = smoothstep(0.415, 0.445, d) * (1.0 - smoothstep(0.468, 0.492, d));
		vec3 bg_fill = mix(vec3(0.08, 0.13, 0.26), aura_color.rgb * 0.45, 0.35);
		vec3 blended = mix(bg_fill, tex.rgb, tex.a);
		blended = mix(blended, mix(aura_color.rgb, vec3(1.0), 0.35), ring * 0.95);
		out_col = vec4(blended, max(mask, ring));
	} else if (frame_style == 2) {
		// Rounded Neon Card frame
		vec2 p = uv - vec2(0.5);
		float sd = sd_rounded_box(p, vec2(0.455, 0.455), 0.11);
		float mask = 1.0 - smoothstep(-0.008, 0.012, sd);
		float border = smoothstep(-0.048, -0.020, sd) * (1.0 - smoothstep(0.005, 0.022, sd));
		vec3 bg_fill = mix(vec3(0.07, 0.11, 0.24), aura_color.rgb * 0.35, 0.30);
		vec3 blended = mix(bg_fill, tex.rgb, tex.a);
		blended = mix(blended, mix(aura_color.rgb, vec3(1.0), 0.30), border * 0.95);
		out_col = vec4(blended, max(mask, border));
	} else if (frame_style == 3) {
		// Fit Full with crisp thin border
		vec2 p = abs(uv - vec2(0.5));
		float edge = max(p.x, p.y);
		float border = smoothstep(0.455, 0.48, edge);
		vec3 bg_fill = vec3(0.07, 0.11, 0.22);
		vec3 blended = mix(bg_fill, tex.rgb, tex.a);
		blended = mix(blended, aura_color.rgb, border * 0.85);
		out_col = vec4(blended, 1.0);
	}

	// Evolution transformation flash
	if (flash_amount > 0.001) {
		vec3 glow_mix = mix(vec3(1.0, 0.97, 0.86), aura_color.rgb, 0.35);
		out_col.rgb = mix(out_col.rgb, glow_mix, flash_amount * 0.85);
	}

	// Subtle shimmer when Cloud Shield is active
	if (shield_amount > 0.001 && out_col.a > 0.05) {
		float wave = 0.5 + 0.5 * sin(uv.y * 14.0 - time_sec * 6.0);
		out_col.rgb = mix(out_col.rgb, vec3(0.55, 0.96, 1.0), wave * 0.18 * shield_amount);
	}

	COLOR = out_col * COLOR;
}
