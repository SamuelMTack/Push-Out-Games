shader_type canvas_item;
// Cozy Sunlit Afternoon Room & Twilight Nap Atmosphere Shader for My Shadow & Me.

uniform float sun_angle : hint_range(-1.0, 1.0) = 0.28;
uniform float nap_dim : hint_range(0.0, 1.0) = 0.0;
uniform float stage_warmth : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	// Warm golden-hour diagonal sunbeam slanting across the wooden room
	float slant = 0.42 + sun_angle * 0.32;
	float diag = (uv.x - (0.36 + sun_angle * 0.08)) - (uv.y - 0.16) * slant;
	float beam = exp(-pow(diag * 4.2, 2.0)) * smoothstep(0.08, 0.26, uv.y) * smoothstep(0.98, 0.60, uv.y);

	vec3 day_sun = mix(vec3(1.0, 0.90, 0.66), vec3(1.0, 0.78, 0.46), stage_warmth);
	vec3 nap_moon = vec3(0.56, 0.66, 0.92);
	vec3 beam_col = mix(day_sun, nap_moon, nap_dim);

	float beam_a = beam * mix(0.24, 0.14, nap_dim);

	// Soft twilight bedtime dimming & warm corner vignette
	vec2 vc = (uv - 0.5) * 1.2;
	float vig = smoothstep(0.32, 0.96, dot(vc, vc));
	vec3 dark_tint = mix(vec3(0.10, 0.07, 0.06), vec3(0.05, 0.06, 0.14), nap_dim);
	float dark_a = nap_dim * 0.48 + vig * (0.18 + nap_dim * 0.16);

	float out_a = clamp(beam_a + dark_a, 0.0, 0.76);
	vec3 out_rgb = mix(beam_col, dark_tint, clamp(dark_a / max(0.001, out_a), 0.0, 1.0));
	COLOR = vec4(out_rgb, out_a);
}
