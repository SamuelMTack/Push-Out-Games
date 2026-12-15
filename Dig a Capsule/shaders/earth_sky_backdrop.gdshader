shader_type canvas_item;

uniform float time_sec = 0.0;
uniform float depth_norm = 0.0;
uniform vec2 lantern_uv = vec2(0.5, 0.5);
uniform float lantern_strength = 0.35;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;

	// Smoothly shift cutaway backdrop mood from sunlit earth to deep crystal/magma core
	vec3 top_col = vec3(0.18, 0.13, 0.10);
	vec3 mid_col = vec3(0.11, 0.12, 0.17);
	vec3 geode_col = vec3(0.13, 0.09, 0.21);
	vec3 core_col = vec3(0.21, 0.08, 0.07);

	vec3 base = mix(top_col, mid_col, smoothstep(0.05, 0.45, depth_norm));
	base = mix(base, geode_col, smoothstep(0.48, 0.76, depth_norm));
	base = mix(base, core_col, smoothstep(0.76, 1.0, depth_norm));

	// Subtle layered geological strata striations
	float strata = sin((uv.y * 18.0 + depth_norm * 30.0) + noise(vec2(uv.x * 3.0, uv.y * 4.0)) * 1.6);
	float grain = noise(uv * vec2(26.0, 18.0) + vec2(0.0, depth_norm * 14.0));
	base *= 0.86 + strata * 0.06 + grain * 0.14;

	// Warm shifting magma glow near bottom of shaft
	float magma_wave = smoothstep(0.72, 1.0, depth_norm) * (0.45 + 0.55 * sin(time_sec * 1.8 + uv.x * 5.0));
	base += vec3(0.20, 0.06, 0.02) * magma_wave * (0.4 + 0.6 * uv.y);

	// Soft subterranean lantern halo following the shovel
	vec2 diff = (uv - lantern_uv) * vec2(1.25, 1.0);
	float dist = length(diff);
	float halo = smoothstep(0.55, 0.0, dist) * lantern_strength;
	vec3 lamp_tint = mix(vec3(1.0, 0.86, 0.56), vec3(0.85, 0.94, 1.0), smoothstep(0.45, 0.80, depth_norm));
	base += lamp_tint * halo * 0.26;

	// Subtle side retaining-wall shadow vignette
	float side_vig = smoothstep(0.0, 0.12, uv.x) * smoothstep(1.0, 0.88, uv.x);
	base *= mix(0.66, 1.0, side_vig);

	COLOR = vec4(base, 1.0);
}
