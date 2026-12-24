shader_type canvas_item;
// Circadian Warm Candlelight Filter & Gradual Bedtime Screen Dimming Overlay.
// Runs over the entire viewport (mouse_filter = IGNORE) with zero SCREEN_TEXTURE glitches.

uniform float warmth : hint_range(0.0, 1.0) = 0.25;
uniform float dim_amount : hint_range(0.0, 0.96) = 0.0;

void fragment() {
	vec2 vc = (UV - 0.5) * 1.2;
	float edge = smoothstep(0.18, 0.88, dot(vc, vc));

	// Warm amber candlelight wash (softens cool tones without washing out blacks)
	vec3 amber = vec3(0.86, 0.46, 0.14);
	// Mix between warm amber tint and deep midnight sleep darkness as dim_amount rises
	float warm_a = warmth * 0.24 * (1.0 - dim_amount * 0.75);
	float dark_a = clamp(dim_amount + edge * (0.08 + dim_amount * 0.14), 0.0, 0.96);

	float out_a = clamp(warm_a + dark_a * (1.0 - warm_a), 0.0, 0.97);
	vec3 out_col = mix(amber, vec3(0.02, 0.015, 0.03), clamp(dark_a / max(0.001, out_a), 0.0, 1.0));
	COLOR = vec4(out_col, out_a);
}
