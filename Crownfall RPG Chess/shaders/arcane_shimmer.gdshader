shader_type canvas_item;
// Crisp 4K diagonal metallic sheen overlay for primary CTA & Cast Ability buttons.

uniform vec4 sheen_color : source_color = vec4(1.0, 0.88, 0.48, 1.0);
uniform float speed = 0.52;
uniform float intensity = 0.26;

void fragment() {
	float diag = UV.x * 0.72 + UV.y * 0.34;
	float sweep = fract(TIME * speed);
	float band = exp(-pow((diag - sweep * 1.65 + 0.32) * 8.5, 2.0));
	float core = exp(-pow((diag - sweep * 1.65 + 0.32) * 22.0, 2.0)) * 0.55;
	COLOR = vec4(sheen_color.rgb, clamp((band + core) * intensity * COLOR.a, 0.0, 0.85));
}
