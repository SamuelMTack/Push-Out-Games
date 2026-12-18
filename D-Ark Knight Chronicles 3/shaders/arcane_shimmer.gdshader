shader_type canvas_item;
// Crisp 4K diagonal golden-cyan metallic sheen sweep overlay for legendary buttons & [D] Keystrike Console.
// Place on a full-rect ColorRect overlay (mouse_filter = IGNORE) inside a clipped Control.

uniform vec4 sheen_color : source_color = vec4(0.55, 0.95, 1.0, 1.0);
uniform float speed = 0.55;
uniform float intensity = 0.28;

void fragment() {
	float diag = UV.x * 0.72 + UV.y * 0.34;
	float sweep = fract(TIME * speed);
	float band = exp(-pow((diag - sweep * 1.65 + 0.32) * 8.5, 2.0));
	float core = exp(-pow((diag - sweep * 1.65 + 0.32) * 22.0, 2.0)) * 0.6;
	COLOR = vec4(sheen_color.rgb, clamp((band + core) * intensity * COLOR.a, 0.0, 0.85));
}
