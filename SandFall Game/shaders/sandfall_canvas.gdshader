shader_type canvas_item;
// GL-Compatibility-safe SandFall Renderer Shader:
//  - Crisp nearest-neighbor cellular grain sampling with subtle tactile micro-bevel
//  - Dynamic dual-ring linear bloom + colored bounce lighting on nearby matter
//  - Up to 4 simultaneous radial shockwave refraction rings
//  - Atmospheric dark obsidian backdrop with subtle distant stars & optional blueprint grid
//  - Optional scientific Thermal Vision false-color overlay

uniform sampler2D albedo_tex : filter_nearest, repeat_disable;
uniform sampler2D glow_tex : filter_linear, repeat_disable;
uniform sampler2D heat_tex : filter_linear, repeat_disable;

uniform vec2 grid_size = vec2(256.0, 144.0);
uniform float time_sec = 0.0;
uniform float bloom_strength : hint_range(0.0, 2.4) = 1.15;
uniform float show_grid : hint_range(0.0, 1.0) = 0.0;
uniform float thermal_mode : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_tint = vec4(0.0, 0.0, 0.0, 0.0);

// Shockwaves: xy = uv center, z = uv radius, w = strength (0 = inactive)
uniform vec4 shock0 = vec4(0.0);
uniform vec4 shock1 = vec4(0.0);
uniform vec4 shock2 = vec4(0.0);
uniform vec4 shock3 = vec4(0.0);

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.53);
	return fract(p.x * p.y);
}

vec2 apply_shock(vec2 uv, vec4 sw, float aspect, inout float ring_glow) {
	if (sw.w <= 0.0001) {
		return vec2(0.0);
	}
	vec2 delta = uv - sw.xy;
	vec2 scaled = vec2(delta.x * aspect, delta.y);
	float dist = length(scaled);
	float band = dist - sw.z;
	float width = 0.028 + sw.z * 0.14;
	float envelope = exp(-(band * band) / max(0.00015, width * width * 0.25));
	vec2 dir = dist > 0.0001 ? (delta / dist) : vec2(0.0);
	ring_glow += envelope * sw.w * 8.5;
	return dir * sin(band * 52.0) * envelope * sw.w;
}

vec3 thermal_ramp(float t) {
	// t = 0.0 (-196C Cryo) .. 0.376 (22C Ambient) .. 1.0 (1250C Lava/Plasma)
	vec3 c_cryo = vec3(0.28, 0.96, 1.0);
	vec3 c_cold = vec3(0.06, 0.24, 0.68);
	vec3 c_amb  = vec3(0.07, 0.05, 0.16);
	vec3 c_warm = vec3(0.68, 0.14, 0.42);
	vec3 c_hot  = vec3(1.0, 0.50, 0.08);
	vec3 c_peak = vec3(1.0, 0.98, 0.82);

	if (t < 0.18) {
		return mix(c_cryo, c_cold, t / 0.18);
	} else if (t < 0.38) {
		return mix(c_cold, c_amb, (t - 0.18) / 0.20);
	} else if (t < 0.58) {
		return mix(c_amb, c_warm, (t - 0.38) / 0.20);
	} else if (t < 0.80) {
		return mix(c_warm, c_hot, (t - 0.58) / 0.22);
	} else {
		return mix(c_hot, c_peak, (t - 0.80) / 0.20);
	}
}

void fragment() {
	vec2 uv = UV;
	float aspect = grid_size.x / max(1.0, grid_size.y);

	// 1. Shockwave UV distortion rings
	float ring_glow = 0.0;
	vec2 disp = vec2(0.0);
	disp += apply_shock(uv, shock0, aspect, ring_glow);
	disp += apply_shock(uv, shock1, aspect, ring_glow);
	disp += apply_shock(uv, shock2, aspect, ring_glow);
	disp += apply_shock(uv, shock3, aspect, ring_glow);
	vec2 suv = clamp(uv + disp, vec2(0.0005), vec2(0.9995));

	// 2. Atmospheric obsidian backdrop
	vec3 bg_top = vec3(0.024, 0.032, 0.068);
	vec3 bg_mid = vec3(0.038, 0.052, 0.102);
	vec3 bg_bot = vec3(0.058, 0.072, 0.125);
	vec3 bg = suv.y < 0.55
		? mix(bg_top, bg_mid, suv.y / 0.55)
		: mix(bg_mid, bg_bot, (suv.y - 0.55) / 0.45);

	// Subtle radial workshop lamp warmth from top center
	float lamp = exp(-length((suv - vec2(0.5, 0.12)) * vec2(1.2, 1.5)) * 2.1);
	bg += vec3(0.026, 0.034, 0.062) * lamp;

	// Subtle distant twinkling night stars (upper 75% of chamber)
	if (suv.y < 0.78) {
		vec2 sgrid = suv * vec2(54.0, 30.0);
		vec2 scell = floor(sgrid);
		vec2 sloc = fract(sgrid) - vec2(0.5);
		float h = hash21(scell);
		if (h > 0.90) {
			float tw = 0.58 + 0.42 * sin(time_sec * (1.6 + h * 3.8) + h * 47.0);
			float st = smoothstep(0.14, 0.015, length(sloc)) * tw * (1.0 - smoothstep(0.50, 0.78, suv.y));
			vec3 scol = mix(vec3(0.75, 0.86, 1.0), vec3(1.0, 0.88, 0.65), fract(h * 17.3));
			bg += scol * st * 0.48;
		}
	}

	// Optional subtle 16x16 blueprint grid overlay
	if (show_grid > 0.01) {
		vec2 cell_uv = fract(suv * (grid_size / 16.0));
		float gx = step(cell_uv.x, 0.025) + step(0.975, cell_uv.x);
		float gy = step(cell_uv.y, 0.025) + step(0.975, cell_uv.y);
		float gl = clamp(gx + gy, 0.0, 1.0);
		bg = mix(bg, vec3(0.16, 0.25, 0.42), gl * 0.34 * show_grid);
	}

	// 3. Crisp nearest-neighbor cellular grain + subtle tactile micro-bevel
	vec4 cell = texture(albedo_tex, suv);
	vec2 local_px = fract(suv * grid_size);
	float bevel = 1.0 + (0.045 * (1.0 - local_px.y) + 0.025 * (1.0 - local_px.x) - 0.035);
	vec3 grain_col = cell.rgb * bevel;

	// Composite translucent liquids/gases cleanly over the dark backdrop
	vec3 col = mix(bg, grain_col, cell.a);

	// 4. Dual-ring real-time emissive bloom & dynamic bounce lighting
	if (bloom_strength > 0.01) {
		vec2 texel = 1.0 / grid_size;
		vec4 gc = texture(glow_tex, suv);
		vec3 glow_tight = gc.rgb * gc.a * 0.32;
		vec3 glow_wide = vec3(0.0);

		// Inner ring (tight crisp halo ~2.4 cells)
		vec2 r1 = texel * 2.4;
		vec4 s;
		s = texture(glow_tex, suv + vec2( r1.x,  0.0));  glow_tight += s.rgb * s.a * 0.11;
		s = texture(glow_tex, suv + vec2(-r1.x,  0.0));  glow_tight += s.rgb * s.a * 0.11;
		s = texture(glow_tex, suv + vec2( 0.0,  r1.y));  glow_tight += s.rgb * s.a * 0.11;
		s = texture(glow_tex, suv + vec2( 0.0, -r1.y));  glow_tight += s.rgb * s.a * 0.11;
		s = texture(glow_tex, suv + vec2( r1.x,  r1.y) * 0.72); glow_tight += s.rgb * s.a * 0.08;
		s = texture(glow_tex, suv + vec2(-r1.x,  r1.y) * 0.72); glow_tight += s.rgb * s.a * 0.08;
		s = texture(glow_tex, suv + vec2( r1.x, -r1.y) * 0.72); glow_tight += s.rgb * s.a * 0.08;
		s = texture(glow_tex, suv + vec2(-r1.x, -r1.y) * 0.72); glow_tight += s.rgb * s.a * 0.08;

		// Outer ring (soft atmospheric light scatter ~7.8 cells)
		vec2 r2 = texel * 7.8;
		s = texture(glow_tex, suv + vec2( r2.x,  0.0));  glow_wide += s.rgb * s.a * 0.125;
		s = texture(glow_tex, suv + vec2(-r2.x,  0.0));  glow_wide += s.rgb * s.a * 0.125;
		s = texture(glow_tex, suv + vec2( 0.0,  r2.y));  glow_wide += s.rgb * s.a * 0.125;
		s = texture(glow_tex, suv + vec2( 0.0, -r2.y));  glow_wide += s.rgb * s.a * 0.125;
		s = texture(glow_tex, suv + vec2( r2.x,  r2.y) * 0.72); glow_wide += s.rgb * s.a * 0.125;
		s = texture(glow_tex, suv + vec2(-r2.x,  r2.y) * 0.72); glow_wide += s.rgb * s.a * 0.125;
		s = texture(glow_tex, suv + vec2( r2.x, -r2.y) * 0.72); glow_wide += s.rgb * s.a * 0.125;
		s = texture(glow_tex, suv + vec2(-r2.x, -r2.y) * 0.72); glow_wide += s.rgb * s.a * 0.125;

		// Dynamic bounce light illuminates nearby non-emissive solid & liquid matter!
		float matter_mask = cell.a;
		vec3 bounce = grain_col * (glow_tight * 0.65 + glow_wide * 0.90) * matter_mask * bloom_strength;
		vec3 halo = (glow_tight * 0.44 + glow_wide * 0.36) * bloom_strength;
		col += bounce + halo;
	}

	// Shockwave luminous edge highlight
	if (ring_glow > 0.005) {
		col += vec3(0.75, 0.90, 1.0) * clamp(ring_glow, 0.0, 0.42);
	}

	// Global flash tint from huge detonations / fireworks
	col += flash_tint.rgb * flash_tint.a * 0.25;

	// 5. Optional Thermal Vision false-color view
	if (thermal_mode > 0.01) {
		float ht = texture(heat_tex, suv).r;
		vec3 tcol = thermal_ramp(ht);
		// Retain crisp silhouette edges of matter inside thermal view
		float lum = dot(cell.rgb, vec3(0.299, 0.587, 0.114));
		tcol = mix(tcol * 0.85, tcol * (0.78 + lum * 0.48), cell.a);
		col = mix(col, tcol, thermal_mode);
	}

	// Subtle soft vignette around chamber edges
	float vig = 1.0 - smoothstep(0.56, 1.04, length((uv - vec2(0.5)) * vec2(1.06, 1.02)));
	col *= mix(0.80, 1.0, vig);

	// Soft filmic tone-curve so stacked bright fireworks stay colorful instead of clipping flat
	col = col / (vec3(1.0) + col * 0.24);

	COLOR = vec4(col, 1.0);
}
