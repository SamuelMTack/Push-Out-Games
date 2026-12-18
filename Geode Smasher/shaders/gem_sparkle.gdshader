shader_type canvas_item;
// Crisp 4K prismatic crystal sheen sweep overlay for shiny buttons, surge bar, and rare cards.
// Place on a ColorRect (mouse_filter = IGNORE) inside a clipped Control.

uniform vec4 sheen_color : source_color = vec4(0.72, 0.94, 1.0, 1.0);
uniform float speed = 0.52;
uniform float intensity = 0.30;
uniform bool rainbow_mode = false;

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	float diag = UV.x * 0.72 + UV.y * 0.36;
	float sweep = fract(TIME * speed);
	float band = exp(-pow((diag - sweep * 1.68 + 0.34) * 8.2, 2.0));
	float core = exp(-pow((diag - sweep * 1.68 + 0.34) * 20.0, 2.0)) * 0.65;
	vec3 col = sheen_color.rgb;
	if (rainbow_mode) {
		col = hsv2rgb(vec3(fract(diag * 0.9 + TIME * 0.35), 0.72, 1.0));
	}
	COLOR = vec4(col, clamp((band + core) * intensity * COLOR.a, 0.0, 0.88));
}
