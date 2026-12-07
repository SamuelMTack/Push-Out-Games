shader_type canvas_item;
// Embossed metallic scratch-off foil shader (Godot 4.7 GL Compatibility safe).
// Layered over the crisp photo TextureRect; alpha = 0 reveals the pristine print below.

uniform sampler2D mask_tex : filter_linear, repeat_disable;
uniform vec2 mask_texel_size = vec2(0.004166, 0.00625);

uniform vec4 foil_color_a : source_color = vec4(0.84, 0.87, 0.92, 1.0);
uniform vec4 foil_color_b : source_color = vec4(0.50, 0.54, 0.63, 1.0);
uniform vec4 foil_accent : source_color = vec4(1.0, 0.99, 0.96, 1.0);

uniform int pattern_type = 0;
uniform float shimmer_time = 0.0;
uniform float holo_strength = 0.08;
uniform float peel_progress = 0.0; // 0.0 = normal, 0.0..1.0 = diagonal auto-peel sweep

uniform vec2 cursor_uv = vec2(0.5, 0.5);
uniform float cursor_active = 0.0;
uniform float aspect_ratio = 1.5;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float compute_pattern(vec2 p, int ptype) {
	if (ptype == 0) {
		// Guilloche wavy diagonal stripes
		float wave = sin(p.x * 46.0 + p.y * 46.0 + sin(p.y * 18.0) * 1.4);
		float fine = sin(p.x * 92.0 - p.y * 44.0) * 0.35;
		return (wave + fine) * 0.5;
	} else if (ptype == 1) {
		// Diamond lattice quilt
		float d1 = abs(fract((p.x + p.y) * 14.0) - 0.5) * 2.0;
		float d2 = abs(fract((p.x - p.y) * 14.0) - 0.5) * 2.0;
		float edge = min(d1, d2);
		return smoothstep(0.08, 0.28, edge) * 0.9 - 0.45;
	} else if (ptype == 2) {
		// Sunburst concentric ripples
		vec2 c = p - vec2(aspect_ratio * 0.5, 0.5);
		float r = length(c);
		float ang = atan(c.y, c.x);
		float rings = sin(r * 58.0);
		float rays = sin(ang * 24.0) * 0.45;
		return (rings + rays) * 0.5;
	} else if (ptype == 3) {
		// Geometric hex-like triangular mesh
		float s1 = sin(p.y * 56.0);
		float s2 = sin((p.x * 0.866 + p.y * 0.5) * 56.0);
		float s3 = sin((p.x * 0.866 - p.y * 0.5) * 56.0);
		return (s1 * s2 * s3) * 1.1;
	} else if (ptype == 4) {
		// Chevron metallic ribbons
		float zig = abs(fract(p.x * 11.0) - 0.5) * 2.0;
		return sin((p.y * 22.0 + zig * 2.2) * 3.14159) * 0.65;
	} else {
		// Celestial orbital rings
		vec2 c1 = p - vec2(aspect_ratio * 0.34, 0.42);
		vec2 c2 = p - vec2(aspect_ratio * 0.68, 0.58);
		float r1 = sin(length(c1) * 44.0);
		float r2 = sin(length(c2) * 44.0);
		return (r1 + r2) * 0.42;
	}
}

void fragment() {
	vec2 uv = UV;
	float m = texture(mask_tex, uv).r;

	// Diagonal auto-peel sweep wave
	float peel_ribbon = 0.0;
	if (peel_progress > 0.0001) {
		float diag = uv.x * 0.68 + uv.y * 0.32;
		float front = mix(-0.14, 1.16, peel_progress);
		if (diag < front - 0.045) {
			discard;
		}
		float edge_dist = diag - front;
		float fade = smoothstep(-0.045, 0.04, edge_dist);
		float edge_k = edge_dist * 24.0;
		peel_ribbon = exp(-(edge_k * edge_k)) * (1.0 - step(0.995, peel_progress));
		m *= fade;
	}

	// Neighbor samples for 3D bevel highlight & cast shadow on revealed print
	float m_l = texture(mask_tex, uv - vec2(mask_texel_size.x * 1.35, 0.0)).r;
	float m_r = texture(mask_tex, uv + vec2(mask_texel_size.x * 1.35, 0.0)).r;
	float m_u = texture(mask_tex, uv - vec2(0.0, mask_texel_size.y * 1.35)).r;
	float m_d = texture(mask_tex, uv + vec2(0.0, mask_texel_size.y * 1.35)).r;
	float m_tl = texture(mask_tex, uv - mask_texel_size * 2.1).r;

	// Procedural brushed foil grain & scuff breakup noise
	vec2 p = vec2(uv.x * aspect_ratio, uv.y);
	float brush_grain = value_noise(vec2(p.x * 180.0 + p.y * 55.0, p.y * 28.0));
	float micro_speck = value_noise(p * 115.0);
	float scuff_grain = value_noise(p * 42.0) * 0.6 + micro_speck * 0.4;

	// Convert continuous R8 mask (0..1) into physical flaked foil coverage
	// Intact foil (m >= 0.96) is completely opaque; intermediate m (0.12..0.95) shows realistic scratched latex/foil scuffs!
	float flake_alpha = smoothstep(0.05, 0.98, m + (scuff_grain - 0.46) * (1.0 - m) * 0.62);
	if (m <= 0.008) {
		flake_alpha = 0.0;
	} else if (m >= 0.975 && peel_progress <= 0.001) {
		flake_alpha = 1.0;
	}

	// Subtle cast shadow onto revealed photo adjacent to top-left raised foil lip
	float shadow_alpha = clamp((m_tl - m) * 0.55, 0.0, 0.40) * (1.0 - flake_alpha);

	if (flake_alpha <= 0.004 && shadow_alpha <= 0.004 && peel_ribbon <= 0.01) {
		discard;
	}

	// Embossed metallic base tone
	float pat = compute_pattern(p, pattern_type);
	float diag_grad = clamp(uv.x * 0.55 + uv.y * 0.45 + pat * 0.14, 0.0, 1.0);
	vec3 base_col = mix(foil_color_a.rgb, foil_color_b.rgb, diag_grad);

	// Brushed satin texture & metallic sparkle micro-flakes
	base_col *= (0.90 + brush_grain * 0.18 + pat * 0.08);
	float sparkle = smoothstep(0.84, 0.99, micro_speck) * 0.16;
	base_col += foil_accent.rgb * sparkle;

	// Moving ambient diagonal specular sheen
	float sweep_pos = fract(shimmer_time * 0.13) * 2.2 - 0.6;
	float sweep_dist = (uv.x * 0.72 + uv.y * 0.28) - sweep_pos;
	float s_wide = sweep_dist * 6.5;
	float s_thin = (sweep_dist - 0.05) * 22.0;
	float sheen_band = exp(-(s_wide * s_wide)) * 0.28;
	float sheen_thin = exp(-(s_thin * s_thin)) * 0.18;
	base_col += foil_accent.rgb * (sheen_band + sheen_thin);

	// Interactive tilt catch-light following cursor/coin position
	vec2 cp = vec2((uv.x - cursor_uv.x) * aspect_ratio, uv.y - cursor_uv.y);
	float c_dist = length(cp);
	float tilt_light = exp(-c_dist * 3.4) * (0.14 + cursor_active * 0.14);
	base_col += foil_accent.rgb * tilt_light;

	// Subtle holographic diffraction tint (stronger on high-tier cards)
	float holo_wave = (uv.x * 4.5 - uv.y * 3.2) + shimmer_time * 0.35 + pat * 0.5;
	vec3 rainbow = 0.5 + 0.5 * cos(holo_wave + vec3(0.0, 2.094, 4.188));
	base_col = mix(base_col, base_col * (0.75 + rainbow * 0.65), holo_strength);

	// Subtle worn inner dark latex undercoat when partially scratched (gives tactile multi-pass feedback!)
	float worn = clamp(1.0 - smoothstep(0.35, 0.94, m), 0.0, 1.0);
	base_col = mix(base_col, foil_color_b.rgb * 0.78 + vec3(0.08), worn * 0.34);

	// 3D curled metallic bevel rim along scratched edges
	vec2 grad = vec2(m_r - m_l, m_d - m_u);
	float grad_mag = length(grad);
	float rim_light = clamp(dot(normalize(grad + vec2(0.0001)), vec2(0.707, 0.707)), -1.0, 1.0);
	float edge_mask = smoothstep(0.05, 0.45, grad_mag) * smoothstep(0.02, 0.32, flake_alpha);
	base_col += foil_accent.rgb * max(0.0, rim_light) * edge_mask * 0.58;
	base_col -= vec3(0.22) * max(0.0, -rim_light) * edge_mask * 0.45;

	// Delicate inset border line stamped around outer card edge (like a real collector ticket)
	float border_x = min(uv.x, 1.0 - uv.x) * aspect_ratio;
	float border_y = min(uv.y, 1.0 - uv.y);
	float edge_d = min(border_x, border_y);
	float frame_line = smoothstep(0.022, 0.026, edge_d) * (1.0 - smoothstep(0.029, 0.033, edge_d));
	base_col = mix(base_col, foil_accent.rgb, frame_line * 0.32 * smoothstep(0.6, 0.95, m));

	// Golden glowing curl frontier during auto-peel finale
	vec3 peel_col = mix(foil_accent.rgb, vec3(1.0, 0.86, 0.45), 0.65);
	base_col += peel_col * peel_ribbon * 1.15;

	// Composite foil & soft cast shadow onto transparent background
	float out_alpha = clamp(max(flake_alpha, shadow_alpha) + peel_ribbon * 0.85, 0.0, 1.0);
	vec3 out_rgb = mix(vec3(0.04, 0.04, 0.08), base_col, clamp(flake_alpha / max(0.001, out_alpha), 0.0, 1.0));
	out_rgb = mix(out_rgb, peel_col, clamp(peel_ribbon * 0.75, 0.0, 1.0));

	COLOR = vec4(out_rgb, out_alpha);
}
