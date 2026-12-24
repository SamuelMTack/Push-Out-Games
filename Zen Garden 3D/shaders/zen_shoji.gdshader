shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Authentic Japanese Washi Rice-Paper Shoji Screen Shader with warm interior lantern vignette.

uniform vec3 paper_color : source_color = vec3(0.95, 0.91, 0.82);
uniform vec3 glow_color : source_color = vec3(1.0, 0.78, 0.42);
uniform float glow_strength : hint_range(0.0, 3.0) = 0.45;

varying vec2 v_uv;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

void vertex() {
	v_uv = UV;
}

void fragment() {
	// Soft fibrous handmade washi paper grain
	float f1 = hash21(floor(v_uv * vec2(180.0, 180.0)));
	float f2 = hash21(floor(v_uv * vec2(60.0, 12.0)));
	float fiber = (f1 - 0.5) * 0.04 + (f2 - 0.5) * 0.03;

	// Warm interior tea-room glow radiating softly from lower-center of each shoji screen
	vec2 d = (v_uv - vec2(0.5, 0.58)) * vec2(1.15, 1.0);
	float warmth = exp(-dot(d, d) * 2.4);

	ALBEDO = clamp(paper_color + vec3(fiber), vec3(0.1), vec3(1.0));
	EMISSION = glow_color * (0.28 + 0.72 * warmth) * glow_strength;
	ROUGHNESS = 0.88;
	SPECULAR = 0.08;
}
