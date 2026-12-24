shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Silky-Smooth Anti-Aliased 3D Zen Sand Shader (Zero Pixelation, Soft Velvet Quartz Finish!)
// COLOR channels: R = trough/crest shading (0..1), G = fresh disturbance (0..1),
//                 B = stone contact shadow (0..1), A = moisture/wetness (0 = dry, 1 = soaked).

uniform vec3 sand_color_light : source_color = vec3(0.93, 0.91, 0.86);
uniform vec3 sand_color_trough : source_color = vec3(0.68, 0.64, 0.57);
uniform vec3 sand_color_sparkle : source_color = vec3(1.0, 0.99, 0.95);
uniform float grain_strength : hint_range(0.0, 1.0) = 0.22;

varying vec3 v_world_pos;
varying vec4 v_col;

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Smooth cubic-Hermite bilinear value noise (ZERO square pixel blocks at any zoom!)
float smooth_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_col = COLOR;
}

void fragment() {
	vec2 wp = v_world_pos.xz;

	// Screen-space derivative anti-aliasing: smoothly fades fine micro-texture with distance
	// so sand NEVER shimmers, aliases, or looks grainy/pixelated!
	float px_world = max(length(dFdx(wp)), length(dFdy(wp)));
	float med_aa = 1.0 - smoothstep(0.025, 0.095, px_world);
	float fine_aa = 1.0 - smoothstep(0.006, 0.032, px_world);

	// Soft interpolated silk-powder mineral layers
	float n_broad = smooth_noise(wp * 2.1);
	float n_med = smooth_noise(wp * 13.5);
	float n_fine = smooth_noise(wp * 42.0);

	float trough_factor = clamp(v_col.r, 0.0, 1.0);
	float disturb = clamp(v_col.g, 0.0, 1.0);
	float stone_ao = 1.0 - clamp(v_col.b, 0.0, 1.0) * 0.42;
	float wetness = clamp(v_col.a, 0.0, 1.0);

	vec3 base_col = mix(sand_color_trough, sand_color_light, trough_factor);

	// Gentle, velvety organic quartz tone variation (smooth, never harsh salt-and-pepper!)
	float silky_var = ((n_broad - 0.5) * 0.042
		+ (n_med - 0.5) * 0.038 * med_aa
		+ (n_fine - 0.5) * 0.032 * fine_aa) * (0.55 + grain_strength * 1.1) * (0.85 + disturb * 0.25);
	base_col += vec3(silky_var);

	// Soft luminous sunlit silk sheen along combed crests (smooth gradient, zero square sparkles!)
	float crest_sheen = smoothstep(0.58, 0.94, trough_factor) * (0.45 + 0.55 * n_med) * (1.0 - wetness * 0.9);
	base_col = mix(base_col, sand_color_sparkle, crest_sheen * 0.14);

	// Realistic wet sand darkening & glossy sheen where water meets sand
	vec3 wet_tint = base_col * vec3(0.55, 0.58, 0.60);
	base_col = mix(base_col, wet_tint, wetness * 0.80);

	ALBEDO = clamp(base_col * stone_ao, vec3(0.03), vec3(1.0));
	ROUGHNESS = clamp(mix(0.90 - crest_sheen * 0.08 - disturb * 0.03, 0.24, wetness), 0.22, 0.96);
	SPECULAR = mix(0.20 + crest_sheen * 0.14, 0.58, wetness);
	AO = clamp((0.56 + trough_factor * 0.44) * stone_ao, 0.36, 1.0);
}
