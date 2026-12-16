shader_type canvas_item;

// Framing modes for default & custom uploaded Villain images:
//   0 = Cutout (uses native PNG alpha, aspect-fit cleanly without distortion)
//   1 = Arena Card (beveled neon duelist card frame, ideal for rectangular photos/memes)
//   2 = Portrait Emblem (circular glowing medallion, ideal for faces)
//   3 = Full Fit (preserves exact aspect ratio with glowing neon border)
uniform int frame_mode = 0;
uniform float tex_aspect = 1.0;
uniform bool flip_h = false;
uniform vec4 rim_color : source_color = vec4(1.0, 0.28, 0.42, 1.0);
uniform vec4 secondary_color : source_color = vec4(1.0, 0.78, 0.28, 1.0);
uniform float time_sec = 0.0;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float telegraph_glow : hint_range(0.0, 1.0) = 0.0;
uniform float stun_tint : hint_range(0.0, 1.0) = 0.0;
uniform float enrage_aura : hint_range(0.0, 1.0) = 0.0;
uniform float ko_dissolve : hint_range(0.0, 1.0) = 0.0;

float sd_round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

vec2 fit_uv(vec2 uv, float aspect) {
	vec2 p = uv - vec2(0.5);
	if (aspect > 1.0) {
		p.y *= aspect;
	} else if (aspect > 0.001) {
		p.x /= aspect;
	}
	return p + vec2(0.5);
}

vec2 cover_uv(vec2 uv, float aspect) {
	vec2 p = uv - vec2(0.5);
	if (aspect > 1.0) {
		p.x /= aspect;
	} else if (aspect > 0.001) {
		p.y *= aspect;
	}
	return p + vec2(0.5);
}

void fragment() {
	vec2 uv = UV;
	if (flip_h) {
		uv.x = 1.0 - uv.x;
	}

	vec3 col = vec3(0.0);
	float a = 0.0;
	float pulse = 0.5 + 0.5 * sin(time_sec * 6.0);
	float edge_outline = 0.0;

	if (frame_mode == 0) {
		// Cutout / Transparent PNG
		vec2 fuv = fit_uv(uv, tex_aspect);
		if (fuv.x >= 0.0 && fuv.x <= 1.0 && fuv.y >= 0.0 && fuv.y <= 1.0) {
			vec4 s = texture(TEXTURE, fuv);
			col = s.rgb;
			a = s.a;

			// Compute clean alpha silhouette rim for telegraph / enrage / stun glow
			if (a > 0.08) {
				float off = 0.012;
				float nb = min(
					min(texture(TEXTURE, clamp(fuv + vec2(off, 0.0), 0.0, 1.0)).a,
						texture(TEXTURE, clamp(fuv - vec2(off, 0.0), 0.0, 1.0)).a),
					min(texture(TEXTURE, clamp(fuv + vec2(0.0, off), 0.0, 1.0)).a,
						texture(TEXTURE, clamp(fuv - vec2(0.0, off), 0.0, 1.0)).a)
				);
				edge_outline = clamp(1.0 - nb, 0.0, 1.0);
			} else {
				// Soft outer aura halo when enraged or telegraphing an attack
				float aura_strength = max(enrage_aura * 0.7, telegraph_glow);
				if (aura_strength > 0.02) {
					float off2 = 0.018;
					float near_a = max(
						max(texture(TEXTURE, clamp(fuv + vec2(off2, 0.0), 0.0, 1.0)).a,
							texture(TEXTURE, clamp(fuv - vec2(off2, 0.0), 0.0, 1.0)).a),
						max(texture(TEXTURE, clamp(fuv + vec2(0.0, off2), 0.0, 1.0)).a,
							texture(TEXTURE, clamp(fuv - vec2(0.0, off2), 0.0, 1.0)).a)
					);
					if (near_a > 0.25) {
						vec3 glow_c = mix(rim_color.rgb, vec3(1.0, 0.22, 0.22), telegraph_glow);
						col = glow_c * (1.2 + 0.35 * pulse);
						a = near_a * aura_strength * 0.72;
					}
				}
			}
		}
	} else if (frame_mode == 1) {
		// Arena Card (beveled rounded frame filling cleanly)
		vec2 p = uv - vec2(0.5);
		float d = sd_round_box(p, vec2(0.39, 0.45), 0.065);
		if (d < 0.022) {
			vec2 card_uv = (p / vec2(0.76, 0.88)) + vec2(0.5);
			vec2 cuv = cover_uv(card_uv, tex_aspect * (0.88 / 0.76));
			vec4 s = texture(TEXTURE, clamp(cuv, 0.0, 1.0));
			vec3 bg = vec3(0.06, 0.075, 0.13);
			vec3 img_col = mix(bg, s.rgb, s.a);
			float border_mask = smoothstep(-0.016, -0.002, d) * smoothstep(0.022, 0.008, d);
			float inner_mask = smoothstep(0.004, -0.004, d);
			vec3 border_col = mix(rim_color.rgb, secondary_color.rgb, 0.5 + 0.5 * sin(uv.y * 5.0 - time_sec * 3.0));
			col = mix(img_col, border_col * (1.15 + 0.25 * pulse), border_mask);
			a = max(inner_mask, border_mask * 0.96);
			edge_outline = border_mask;
		}
	} else if (frame_mode == 2) {
		// Portrait Emblem (circular glowing medallion)
		vec2 p = uv - vec2(0.5);
		float r = length(p);
		if (r < 0.47) {
			vec2 cuv = cover_uv(uv, tex_aspect);
			vec4 s = texture(TEXTURE, clamp(cuv, 0.0, 1.0));
			vec3 bg = vec3(0.06, 0.08, 0.14);
			vec3 img_col = mix(bg, s.rgb, s.a);
			float ring = smoothstep(0.415, 0.432, r) * smoothstep(0.470, 0.450, r);
			float inner = smoothstep(0.435, 0.422, r);
			vec3 ring_col = mix(rim_color.rgb, secondary_color.rgb, 0.5 + 0.5 * sin(atan(p.y, p.x) * 3.0 + time_sec * 3.0));
			col = mix(img_col, ring_col * (1.2 + 0.3 * pulse), ring);
			a = max(inner, ring);
			edge_outline = ring;
		}
	} else {
		// Full Fit (exact aspect ratio with crisp glowing rim)
		vec2 fuv = fit_uv(uv, tex_aspect);
		float pad = 0.035;
		vec2 box_uv = (fuv - vec2(pad)) / (1.0 - 2.0 * pad);
		if (box_uv.x >= -0.02 && box_uv.x <= 1.02 && box_uv.y >= -0.02 && box_uv.y <= 1.02) {
			float bd = max(abs(box_uv.x - 0.5), abs(box_uv.y - 0.5));
			float border = smoothstep(0.48, 0.50, bd) * smoothstep(0.525, 0.505, bd);
			if (bd <= 0.50) {
				vec4 s = texture(TEXTURE, clamp(box_uv, 0.0, 1.0));
				col = mix(vec3(0.05, 0.065, 0.12), s.rgb, s.a);
				a = max(s.a, 0.95);
			}
			if (border > 0.01) {
				col = mix(col, rim_color.rgb * 1.25, border);
				a = max(a, border);
				edge_outline = border;
			}
		}
	}

	// Reactive Combat Visuals
	if (a > 0.01) {
		// Subtle ambient rim highlight
		col = mix(col, rim_color.rgb * 1.15, edge_outline * (0.28 + 0.38 * enrage_aura));

		// Telegraph wind-up flare (signals incoming Block spot!)
		if (telegraph_glow > 0.01) {
			vec3 warn_col = vec3(1.0, 0.24, 0.28);
			col = mix(col, warn_col * (1.25 + 0.35 * pulse), (0.20 + edge_outline * 0.72) * telegraph_glow);
		}

		// Parried / Staggered electric-gold shimmer
		if (stun_tint > 0.01) {
			vec3 stun_col = mix(vec3(0.25, 0.92, 1.0), vec3(1.0, 0.85, 0.30), pulse);
			col = mix(col, stun_col, (0.22 + edge_outline * 0.65) * stun_tint);
		}

		// Damage impact hit flash
		if (hit_flash > 0.01) {
			col = mix(col, vec3(1.0, 0.97, 0.90), hit_flash * 0.85);
		}

		// KO shatter dissolve
		if (ko_dissolve > 0.005) {
			vec2 cell = floor(uv * 28.0);
			float n = hash21(cell);
			float edge = ko_dissolve * 1.15;
			if (n < edge - 0.12) {
				a = 0.0;
			} else if (n < edge) {
				col = mix(secondary_color.rgb, vec3(1.0, 1.0, 0.9), 0.5) * 1.6;
			}
		}
	}

	COLOR = vec4(col, a);
}
