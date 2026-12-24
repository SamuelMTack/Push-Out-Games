shader_type canvas_item;
// Kintsugi liquid-gold shimmer overlay for CTA buttons and keepsake accents.
// Apply strictly on a clipped child ColorRect (mouse_filter = IGNORE) so text UVs stay crisp.

uniform vec4 sheen_color : source_color = vec4(1.0, 0.92, 0.68, 0.34);
uniform float speed = 0.55;
uniform float band_width = 0.16;

void fragment() {
	float diag = UV.x * 0.85 - UV.y * 0.45;
	float sweep = fract(TIME * speed) * 2.2 - 0.6;
	float d = abs(diag - sweep);
	float band = smoothstep(band_width, 0.0, d);
	float edge_fade = smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x);
	float a = band * sheen_color.a * edge_fade;
	COLOR = vec4(sheen_color.rgb, a);
}
