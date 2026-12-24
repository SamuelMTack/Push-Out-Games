shader_type canvas_item;
// Dynamic painterly atmosphere overlay for Still Worth the Morning.
// mode: 0 = morning sunbeams, 1 = coastal breeze shimmer, 2 = warm greenhouse rain,
//       3 = candlelit starlight lighthouse, 4 = floating golden lanterns & dawn glow.

uniform int mood_mode = 0;
uniform float intensity : hint_range(0.0, 1.5) = 1.0;
uniform float warmth : hint_range(0.0, 1.0) = 0.7;
uniform float reduced_motion = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * (1.0 - reduced_motion * 0.85);
	vec3 col = vec3(0.0);
	float alpha = 0.0;

	// Soft painterly vignette to frame the stage cleanly
	vec2 centered = uv - vec2(0.5, 0.48);
	float dist = length(centered * vec2(1.18, 1.0));
	float vig = smoothstep(0.42, 0.96, dist);
	vec3 vig_col = mix(vec3(0.07, 0.06, 0.11), vec3(0.11, 0.07, 0.05), warmth);
	col = vig_col;
	alpha = vig * 0.42;

	if (mood_mode == 0) {
		// Morning Sunbeams & gentle golden dust shimmer
		float diag = uv.x * 1.4 - uv.y * 0.85;
		float ray1 = pow(max(0.0, sin(diag * 7.5 + t * 0.28) * 0.5 + 0.5), 3.0);
		float ray2 = pow(max(0.0, sin(diag * 13.0 - t * 0.19 + 1.4) * 0.5 + 0.5), 4.0);
		float top_fade = smoothstep(0.95, 0.0, uv.y) * smoothstep(0.0, 0.75, 1.0 - uv.x * 0.45);
		float beam = (ray1 * 0.65 + ray2 * 0.35) * top_fade * 0.16 * intensity;
		col = mix(col, vec3(1.0, 0.90, 0.68), clamp(beam * 4.0, 0.0, 1.0));
		alpha = max(alpha, beam);
	} else if (mood_mode == 1) {
		// Coastal Breeze — airy sunlit shimmer at upper corners
		float glow = exp(-length((uv - vec2(0.78, 0.16)) * vec2(1.5, 1.1)) * 2.4);
		float wave_sparkle = sin(uv.x * 18.0 + t * 0.65) * sin(uv.y * 10.0 - t * 0.35) * 0.5 + 0.5;
		float shimmer = glow * (0.14 + 0.05 * wave_sparkle) * intensity;
		col = mix(col, vec3(1.0, 0.95, 0.80), clamp(shimmer * 4.5, 0.0, 1.0));
		alpha = max(alpha, shimmer);
	} else if (mood_mode == 2) {
		// Greenhouse Rain — slanted glistening raindrops + warm amber mist
		vec2 ruv = vec2(uv.x * 46.0 + uv.y * 9.0, uv.y * 12.0 - t * 3.4);
		vec2 cell = floor(ruv);
		vec2 frac = fract(ruv);
		float rnd = hash21(cell);
		float streak = smoothstep(0.14, 0.0, abs(frac.x - 0.5)) * smoothstep(0.0, 0.35, frac.y) * smoothstep(1.0, 0.65, frac.y);
		float drop = streak * step(0.68, rnd) * 0.24 * intensity;
		float amber_mist = smoothstep(0.85, 0.2, uv.y) * 0.07 * intensity;
		vec3 rain_col = vec3(0.86, 0.93, 0.98);
		col = mix(col, vec3(1.0, 0.80, 0.54), clamp(amber_mist * 3.0, 0.0, 1.0));
		col = mix(col, rain_col, clamp(drop * 3.5, 0.0, 1.0));
		alpha = max(alpha, drop + amber_mist);
	} else if (mood_mode == 3) {
		// Candlelit Starlight — warm golden hearth pulse in center, cool indigo borders
		float pulse = 0.92 + 0.08 * sin(t * 2.1) * sin(t * 1.3 + 0.7);
		float candle = exp(-length((uv - vec2(0.5, 0.42)) * vec2(1.4, 1.2)) * 2.6) * 0.16 * pulse * intensity;
		col = mix(col, vec3(1.0, 0.82, 0.48), clamp(candle * 4.5, 0.0, 1.0));
		alpha = max(alpha, candle);
	} else {
		// Floating Lanterns & Dawn Glow — rose-gold sunrise bloom + drifting golden bokeh
		float dawn = smoothstep(0.88, 0.25, uv.y) * 0.13 * intensity;
		vec3 dawn_col = mix(vec3(1.0, 0.74, 0.44), vec3(0.98, 0.62, 0.64), uv.y);
		col = mix(col, dawn_col, clamp(dawn * 3.5, 0.0, 1.0));
		alpha = max(alpha, dawn);
	}

	COLOR = vec4(col, clamp(alpha, 0.0, 0.72));
}
