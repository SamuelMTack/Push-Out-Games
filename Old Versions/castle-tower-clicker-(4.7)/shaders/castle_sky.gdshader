shader_type canvas_item;
// Endless cyclical atmospheric sky shader for Skyward Citadel (GL Compatibility safe).
// Smoothly transitions across 6,000m loops:
// Meadow Dawn -> Azure Sky -> Golden Cloudline -> Storm Peaks -> Stratosphere Frost ->
// Twilight Mesosphere -> Aurora Borealis -> Orbital Exosphere -> Deep Space Nebula ->
// Celestial Sky Veil -> Seamless wrap into the next endless Realm Loop!

uniform float time_sec = 0.0;
uniform float altitude_m = 0.0;
uniform float loop_cycle : hint_range(0.0, 1.0) = 0.0;
uniform float realm_loop = 1.0;
uniform float frenzy_amount : hint_range(0.0, 1.0) = 0.0;
uniform float lightning_flash : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 rot = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		v += vnoise(p) * a;
		p = rot * p * 2.03 + vec2(13.7, 29.1);
		a *= 0.5;
	}
	return v;
}

vec3 hue_shift_subtle(vec3 col, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	vec3 k = vec3(0.57735);
	return col * c + cross(k, col) * s + k * dot(k, col) * (1.0 - c);
}

void get_sky_palette(float cyc, out vec3 zenith, out vec3 mid, out vec3 horizon) {
	// 8 continuous waypoints wrapping smoothly from 0.0 -> 1.0 -> 0.0
	vec3 z0 = vec3(0.18, 0.49, 0.86); vec3 m0 = vec3(0.46, 0.74, 0.95); vec3 h0 = vec3(0.95, 0.87, 0.72); // Meadow Morning
	vec3 z1 = vec3(0.14, 0.36, 0.76); vec3 m1 = vec3(0.56, 0.65, 0.88); vec3 h1 = vec3(0.99, 0.74, 0.45); // Golden Cloudline
	vec3 z2 = vec3(0.09, 0.14, 0.28); vec3 m2 = vec3(0.22, 0.27, 0.42); vec3 h2 = vec3(0.42, 0.44, 0.56); // Storm Peaks
	vec3 z3 = vec3(0.04, 0.11, 0.32); vec3 m3 = vec3(0.14, 0.36, 0.62); vec3 h3 = vec3(0.62, 0.84, 0.96); // Stratosphere Frost
	vec3 z4 = vec3(0.08, 0.05, 0.24); vec3 m4 = vec3(0.32, 0.15, 0.44); vec3 h4 = vec3(0.92, 0.46, 0.38); // Twilight Mesosphere
	vec3 z5 = vec3(0.02, 0.04, 0.14); vec3 m5 = vec3(0.05, 0.14, 0.28); vec3 h5 = vec3(0.12, 0.42, 0.48); // Aurora Thermosphere
	vec3 z6 = vec3(0.01, 0.01, 0.06); vec3 m6 = vec3(0.04, 0.03, 0.14); vec3 h6 = vec3(0.14, 0.11, 0.32); // Orbital Exosphere
	vec3 z7 = vec3(0.04, 0.01, 0.10); vec3 m7 = vec3(0.24, 0.09, 0.36); vec3 h7 = vec3(0.68, 0.34, 0.62); // Astral Nebula
	vec3 z8 = vec3(0.24, 0.34, 0.68); vec3 m8 = vec3(0.74, 0.62, 0.86); vec3 h8 = vec3(1.00, 0.92, 0.72); // Celestial Veil -> Dawn Wrap

	float t = clamp(cyc, 0.0, 1.0);
	if (t < 0.12) {
		float f = smoothstep(0.0, 0.12, t);
		zenith = mix(z0, z1, f); mid = mix(m0, m1, f); horizon = mix(h0, h1, f);
	} else if (t < 0.24) {
		float f = smoothstep(0.12, 0.24, t);
		zenith = mix(z1, z2, f); mid = mix(m1, m2, f); horizon = mix(h1, h2, f);
	} else if (t < 0.36) {
		float f = smoothstep(0.24, 0.36, t);
		zenith = mix(z2, z3, f); mid = mix(m2, m3, f); horizon = mix(h2, h3, f);
	} else if (t < 0.48) {
		float f = smoothstep(0.36, 0.48, t);
		zenith = mix(z3, z4, f); mid = mix(m3, m4, f); horizon = mix(h3, h4, f);
	} else if (t < 0.62) {
		float f = smoothstep(0.48, 0.62, t);
		zenith = mix(z4, z5, f); mid = mix(m4, m5, f); horizon = mix(h4, h5, f);
	} else if (t < 0.76) {
		float f = smoothstep(0.62, 0.76, t);
		zenith = mix(z5, z6, f); mid = mix(m5, m6, f); horizon = mix(h5, h6, f);
	} else if (t < 0.90) {
		float f = smoothstep(0.76, 0.90, t);
		zenith = mix(z6, z7, f); mid = mix(m6, m7, f); horizon = mix(h6, h7, f);
	} else if (t < 0.96) {
		float f = smoothstep(0.90, 0.96, t);
		zenith = mix(z7, z8, f); mid = mix(m7, m8, f); horizon = mix(h7, h8, f);
	} else {
		float f = smoothstep(0.96, 1.0, t);
		zenith = mix(z8, z0, f); mid = mix(m8, m0, f); horizon = mix(h8, h0, f);
	}
}

void fragment() {
	vec2 uv = UV;
	float t = time_sec;

	vec3 zenith, mid, horizon;
	get_sky_palette(loop_cycle, zenith, mid, horizon);

	// Subtle ethereal palette evolution on Realm Loop II, III, IV...
	float loop_shift = mod(max(0.0, realm_loop - 1.0), 6.0) * 0.22;
	if (loop_shift > 0.01) {
		zenith = mix(zenith, clamp(hue_shift_subtle(zenith, loop_shift), 0.0, 1.0), 0.28);
		mid = mix(mid, clamp(hue_shift_subtle(mid, loop_shift), 0.0, 1.0), 0.24);
	}

	// Rich vertical sky gradient
	vec3 sky = mix(zenith, mid, smoothstep(0.0, 0.56, uv.y));
	sky = mix(sky, horizon, smoothstep(0.45, 1.0, uv.y));

	// Radiant Sun / Moon / Celestial Orb
	float sun_vis = 1.0 - smoothstep(0.50, 0.68, loop_cycle) + smoothstep(0.92, 1.0, loop_cycle);
	vec2 sun_pos = vec2(0.24 + sin(loop_cycle * 6.28318) * 0.08, 0.20 + sin(loop_cycle * 3.14159) * 0.14);
	vec2 aspect_d = (uv - sun_pos) * vec2(1.65, 1.0);
	float d_sun = length(aspect_d);
	vec3 sun_col = mix(vec3(1.0, 0.94, 0.78), vec3(1.0, 0.66, 0.36), smoothstep(0.10, 0.45, loop_cycle));
	sky += sun_col * exp(-d_sun * 5.2) * 0.52 * clamp(sun_vis, 0.0, 1.0);
	sky += vec3(1.0, 0.98, 0.92) * smoothstep(0.060, 0.036, d_sun) * 0.85 * clamp(sun_vis, 0.0, 1.0);

	// Soft upper-altitude FBM cloud wisps (fade out above stratosphere)
	float cloud_vis = (1.0 - smoothstep(0.32, 0.52, loop_cycle)) + smoothstep(0.93, 1.0, loop_cycle);
	if (cloud_vis > 0.01) {
		vec2 c_uv = vec2(uv.x * 3.2 + t * 0.012, uv.y * 2.4 + altitude_m * 0.00055);
		float n_c = fbm(c_uv);
		float n_c2 = fbm(c_uv * 2.1 - vec2(t * 0.018, 0.0));
		float wisp = smoothstep(0.48, 0.82, n_c * 0.65 + n_c2 * 0.45);
		vec3 wisp_col = mix(horizon * 1.08, vec3(1.0, 0.97, 0.92), 0.42);
		sky = mix(sky, wisp_col, wisp * 0.24 * clamp(cloud_vis, 0.0, 1.0));
	}

	// Twinkling Multi-Layer Procedural Starfield (visible from Twilight through Nebula)
	float star_vis = smoothstep(0.34, 0.56, loop_cycle) * (1.0 - smoothstep(0.93, 0.99, loop_cycle));
	if (star_vis > 0.01) {
		vec2 st_uv = uv * vec2(140.0, 82.0) + vec2(0.0, altitude_m * 0.008);
		vec2 cell = floor(st_uv);
		vec2 f = fract(st_uv) - 0.5;
		float rnd = hash21(cell);
		if (rnd > 0.945) {
			float d = length(f);
			float tw = 0.62 + 0.38 * sin(t * (2.2 + rnd * 5.0) + rnd * 40.0);
			float br = smoothstep(0.24, 0.02, d) * tw;
			vec3 sc = mix(vec3(0.75, 0.88, 1.0), vec3(1.0, 0.90, 0.72), fract(rnd * 19.3));
			sky += sc * br * star_vis * 1.15;
		}
		// Finer background star dust
		vec2 st2 = uv * vec2(260.0, 150.0) + vec2(37.0, altitude_m * 0.004);
		vec2 c2 = floor(st2);
		float r2 = hash21(c2);
		if (r2 > 0.968) {
			float d2 = length(fract(st2) - 0.5);
			sky += vec3(0.82, 0.90, 1.0) * smoothstep(0.26, 0.03, d2) * star_vis * 0.55;
		}
	}

	// Shimmering Aurora Borealis Ribbons (Frost -> Thermosphere)
	float aurora_vis = smoothstep(0.32, 0.46, loop_cycle) * (1.0 - smoothstep(0.68, 0.78, loop_cycle));
	if (aurora_vis > 0.01) {
		float wave = sin(uv.x * 7.5 + t * 0.45 + fbm(vec2(uv.x * 2.4, t * 0.12)) * 3.5);
		float a_dist = (uv.y - 0.28 - wave * 0.09) * 5.6;
		float band = exp(-(a_dist * a_dist));
		float rays = 0.55 + 0.45 * sin(uv.x * 36.0 - t * 1.1 + fbm(vec2(uv.x * 5.0, uv.y * 2.0)) * 4.0);
		vec3 aur_col = mix(vec3(0.14, 0.96, 0.66), vec3(0.58, 0.32, 1.0), smoothstep(0.12, 0.48, uv.y));
		sky += aur_col * band * rays * aurora_vis * 0.56;
	}

	// Swirling Deep-Space Cosmic Nebula (Orbital Exosphere -> Astral Nebula)
	float neb_vis = smoothstep(0.66, 0.82, loop_cycle) * (1.0 - smoothstep(0.94, 1.0, loop_cycle));
	if (neb_vis > 0.01) {
		vec2 n_uv = vec2(uv.x * 2.8 + sin(t * 0.04) * 0.12, uv.y * 2.4 + altitude_m * 0.00045);
		float n1 = fbm(n_uv);
		float n2 = fbm(n_uv * 1.8 + vec2(n1 * 0.9, -n1 * 0.6));
		float rib = smoothstep(0.38, 0.84, n1 * 0.6 + n2 * 0.52);
		vec3 neb_c = mix(vec3(0.16, 0.48, 0.96), vec3(0.88, 0.26, 0.76), smoothstep(0.35, 0.78, n2));
		neb_c = mix(neb_c, vec3(1.0, 0.78, 0.36), smoothstep(0.66, 0.92, n1 * n2 * 1.4));
		sky += neb_c * rib * neb_vis * 0.55;
	}

	// Celestial Sky Veil Portal Shimmer near 6,000m endless loop boundary!
	float veil = smoothstep(0.91, 0.985, loop_cycle) + (1.0 - smoothstep(0.0, 0.045, loop_cycle)) * step(1.5, realm_loop);
	if (veil > 0.01) {
		float vx = uv.x - 0.5;
		float vd = (uv.y - 0.16 + (vx * vx) * 0.65) * 6.5;
		float arch = exp(-(vd * vd));
		float shimmer = 0.7 + 0.3 * sin(uv.x * 28.0 + t * 2.4);
		sky += vec3(1.0, 0.90, 0.58) * arch * shimmer * clamp(veil, 0.0, 1.0) * 0.62;
	}

	// Storm lightning flash illumination
	if (lightning_flash > 0.001) {
		sky += vec3(0.75, 0.86, 1.0) * lightning_flash * 0.42;
	}

	// Royal Fever warm golden atmospheric pulse
	if (frenzy_amount > 0.001) {
		float edge = smoothstep(0.18, 0.82, length(uv - vec2(0.5)));
		sky += vec3(1.0, 0.76, 0.24) * edge * frenzy_amount * 0.22;
	}

	COLOR = vec4(clamp(sky, 0.0, 1.0), 1.0);
}
