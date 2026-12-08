shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, fog_disabled;

// Frame modes:
//   0 = Cutout / Raw (uses native PNG alpha, great for transparent sprites & default enemies)
//   1 = Neon Card (arcade rounded standee frame, great for any uploaded rectangular JPG photo)
//   2 = Circle Badge (circular token portrait w/ glowing metallic ring, great for uploaded faces)
//   3 = Fit Full (preserves exact uploaded aspect ratio with crisp thin neon rim)
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform int frame_mode = 0;
uniform float tex_aspect = 1.0; // width / height of source image
uniform vec4 rim_color : source_color = vec4(1.0, 0.35, 0.25, 1.0);
uniform vec4 card_bg : source_color = vec4(0.06, 0.08, 0.14, 1.0);
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float chill_tint : hint_range(0.0, 1.0) = 0.0;
uniform float boss_glow : hint_range(0.0, 1.0) = 0.0;
uniform float light_tint : hint_range(0.25, 1.4) = 1.0;
uniform vec4 fog_col : source_color = vec4(0.04, 0.05, 0.08, 1.0);
uniform float fog_density : hint_range(0.0, 0.12) = 0.02;

varying float v_cam_dist;

float sd_round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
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

vec2 fit_uv(vec2 uv, float aspect) {
	vec2 p = uv - vec2(0.5);
	if (aspect > 1.0) {
		p.y *= aspect;
	} else if (aspect > 0.001) {
		p.x /= aspect;
	}
	return p + vec2(0.5);
}

void vertex() {
	// Cylindrical Y-axis billboard facing camera (stable at extreme vertical pitch)
	vec3 cam_pos = INV_VIEW_MATRIX[3].xyz;
	vec3 obj_pos = MODEL_MATRIX[3].xyz;
	vec3 to_cam = cam_pos - obj_pos;
	v_cam_dist = length(to_cam);
	to_cam.y = 0.0;
	float len_xz = length(to_cam);
	vec3 fwd = (len_xz > 0.0001) ? (to_cam / len_xz) : vec3(0.0, 0.0, 1.0);
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 right = normalize(cross(up, fwd));

	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	float sz = length(MODEL_MATRIX[2].xyz);

	mat4 bb = mat4(
		vec4(right * sx, 0.0),
		vec4(up * sy, 0.0),
		vec4(fwd * sz, 0.0),
		vec4(obj_pos, 1.0)
	);
	MODELVIEW_MATRIX = VIEW_MATRIX * bb;
}

void fragment() {
	vec2 uv = UV;
	vec3 col = vec3(0.0);
	float a = 0.0;
	float pulse = 0.5 + 0.5 * sin(TIME * 5.2);

	if (frame_mode == 0) {
		// Cutout / Raw (aspect-preserving fit so wide/tall uploaded cutouts never stretch)
		vec2 fuv = fit_uv(uv, tex_aspect);
		if (fuv.x >= 0.0 && fuv.x <= 1.0 && fuv.y >= 0.0 && fuv.y <= 1.0) {
			vec4 s = texture(tex, fuv);
			col = s.rgb;
			a = s.a;
			// Optional subtle boss crown edge aura around opaque silhouette
			if (boss_glow > 0.01 && a > 0.15) {
				float off = 0.018;
				float nb = min(
					min(texture(tex, clamp(fuv + vec2(off, 0.0), 0.0, 1.0)).a,
						texture(tex, clamp(fuv - vec2(off, 0.0), 0.0, 1.0)).a),
					min(texture(tex, clamp(fuv + vec2(0.0, off), 0.0, 1.0)).a,
						texture(tex, clamp(fuv - vec2(0.0, off), 0.0, 1.0)).a)
				);
				float edge = clamp(1.0 - nb, 0.0, 1.0);
				col = mix(col, rim_color.rgb * (1.2 + 0.35 * pulse), edge * boss_glow * 0.72);
			}
		}
	} else if (frame_mode == 1) {
		// Neon Card (rounded standee frame filling card nicely)
		vec2 p = uv - vec2(0.5);
		float d = sd_round_box(p, vec2(0.45, 0.46), 0.085);
		if (d <= 0.0) {
			a = 1.0;
			vec2 inner_uv = clamp((uv - vec2(0.07)) / vec2(0.86), 0.0, 1.0);
			vec2 cuv = cover_uv(inner_uv, tex_aspect);
			vec4 s = texture(tex, clamp(cuv, 0.0, 1.0));
			vec3 inner = mix(card_bg.rgb, s.rgb, s.a);
			float border = smoothstep(-0.046, -0.022, d);
			float inner_hi = smoothstep(-0.060, -0.044, d) * (1.0 - border);
			vec3 rim = rim_color.rgb * (0.95 + 0.25 * pulse * (0.4 + boss_glow));
			col = mix(inner, vec3(0.05, 0.06, 0.10), inner_hi * 0.7);
			col = mix(col, rim, border);
		}
	} else if (frame_mode == 2) {
		// Circle Badge (token portrait ideal for faces/memes)
		vec2 p = uv - vec2(0.5);
		float r = length(p);
		if (r <= 0.465) {
			a = 1.0;
			vec2 inner_uv = clamp((uv - vec2(0.08)) / vec2(0.84), 0.0, 1.0);
			vec2 cuv = cover_uv(inner_uv, tex_aspect);
			vec4 s = texture(tex, clamp(cuv, 0.0, 1.0));
			vec3 inner = mix(card_bg.rgb, s.rgb, s.a);
			float ring = smoothstep(0.398, 0.422, r);
			float dark_groove = smoothstep(0.382, 0.398, r) * (1.0 - ring);
			float outer_edge = smoothstep(0.450, 0.465, r);
			vec3 rim = rim_color.rgb * (1.0 + 0.28 * pulse * (0.4 + boss_glow));
			col = mix(inner, vec3(0.04, 0.05, 0.09), dark_groove * 0.8);
			col = mix(col, rim, ring);
			col = mix(col, vec3(1.0), outer_edge * 0.32);
		}
	} else {
		// Fit Full (exact photo aspect ratio + crisp border)
		vec2 fuv = fit_uv((uv - vec2(0.04)) / vec2(0.92), tex_aspect);
		if (fuv.x >= -0.035 && fuv.x <= 1.035 && fuv.y >= -0.035 && fuv.y <= 1.035) {
			a = 1.0;
			bool on_border = (fuv.x < 0.0 || fuv.x > 1.0 || fuv.y < 0.0 || fuv.y > 1.0);
			if (on_border) {
				col = rim_color.rgb * (0.95 + 0.2 * pulse);
			} else {
				vec4 s = texture(tex, fuv);
				col = mix(card_bg.rgb, s.rgb, s.a);
			}
		}
	}

	// Distance-based gentle lighting & biome fog integration (keeps enemies punchy & readable)
	col *= light_tint;
	col = mix(col, vec3(0.45, 0.85, 1.0), chill_tint * 0.45);
	col = mix(col, vec3(1.0, 0.96, 0.92), hit_flash * 0.88);

	float fog_f = 1.0 - exp(-v_cam_dist * fog_density);
	col = mix(col, fog_col.rgb, clamp(fog_f * 0.72, 0.0, 0.78));

	ALBEDO = col;
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = 0.24;
}
