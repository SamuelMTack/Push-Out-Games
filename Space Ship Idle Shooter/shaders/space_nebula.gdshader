shader_type canvas_item;
// GL-Compatibility-safe deep-space scrolling cosmic nebula & subtle grid vignette.

uniform vec4 bg_deep : source_color = vec4(0.020, 0.031, 0.075, 1.0);
uniform vec4 nebula_primary : source_color = vec4(0.09, 0.34, 0.56, 1.0);
uniform vec4 nebula_secondary : source_color = vec4(0.32, 0.12, 0.48, 1.0);
uniform float time_offset = 0.0;
uniform float overdrive_amount : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float total = 0.0;
	float amp = 0.52;
	mat2 rot = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		total += value_noise(p) * amp;
		p = rot * p * 2.02 + vec2(17.1, 31.7);
		amp *= 0.5;
	}
	return total;
}

void fragment() {
	vec2 uv = UV;
	float t = time_offset;

	// Vertical cosmic drift upward->downward (ship flying forward through space)
	vec2 drift_a = vec2(uv.x * 2.7 + sin(t * 0.05) * 0.14, uv.y * 2.4 - t * 0.055);
	vec2 drift_b = vec2(uv.x * 4.2 - cos(t * 0.04) * 0.10, uv.y * 3.8 - t * 0.095);

	float n1 = fbm(drift_a);
	float n2 = fbm(drift_b + vec2(n1 * 0.85, -n1 * 0.55));
	float ribbon = smoothstep(0.36, 0.82, n1 * 0.62 + n2 * 0.52);
	float ridge = smoothstep(0.54, 0.90, n2);

	vec3 col = bg_deep.rgb;
	col += nebula_primary.rgb * ribbon * 0.38;
	col += nebula_secondary.rgb * ridge * 0.34;

	// Soft luminous core bloom in upper third
	vec2 bloom_pos = vec2(0.5 + sin(t * 0.08) * 0.16, 0.28 + cos(t * 0.06) * 0.06);
	float d_bloom = length((uv - bloom_pos) * vec2(1.15, 0.95));
	col += mix(nebula_primary.rgb, nebula_secondary.rgb, 0.45) * exp(-d_bloom * 3.2) * 0.22;

	// Subtle tactical horizon scanlines (very faint for crisp depth)
	float scan = 0.985 + 0.015 * sin(uv.y * 260.0 - t * 3.0);
	col *= scan;

	// Overdrive warm golden-cyan edge energy surge
	if (overdrive_amount > 0.001) {
		float edge = smoothstep(0.28, 0.78, length(uv - vec2(0.5)));
		vec3 od_col = vec3(1.0, 0.80, 0.32);
		col += od_col * edge * overdrive_amount * 0.26;
		col += vec3(0.18, 0.55, 0.85) * ridge * overdrive_amount * 0.18;
	}

	// Crisp subtle corner vignette so ships, bullets, and aliens pop
	float vig = 1.0 - smoothstep(0.46, 0.98, length((uv - vec2(0.5)) * vec2(1.05, 1.02)));
	col *= mix(0.62, 1.0, vig);

	COLOR = vec4(col, 1.0);
}
