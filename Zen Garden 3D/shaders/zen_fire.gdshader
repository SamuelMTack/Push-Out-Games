shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_never;
// Volumetric animated 3D Zen Flame Shader with upward-licking turbulence,
// courtyard wind bend, white-gold core, amber body, crimson tips, and HDR bloom.

uniform vec2 wind_dir = vec2(0.18, 0.06);
uniform float intensity : hint_range(0.0, 2.0) = 1.0;
uniform float flame_speed : hint_range(1.0, 10.0) = 5.4;

varying vec2 v_uv;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_uv = UV;
	// UV.y = 0 at top tip, UV.y = 1 at bottom base on Godot PlaneMesh/QuadMesh
	float h_up = clamp(1.0 - UV.y, 0.0, 1.0);
	float t = TIME * flame_speed;
	float flutter = sin(t * 2.3 + h_up * 5.2 + VERTEX.x * 6.0) * 0.045 * h_up;
	float gust = cos(t * 1.4 - h_up * 3.8) * 0.03 * h_up;
	// Physically lean flame plume in the live courtyard wind direction
	VERTEX.x += (wind_dir.x * 0.34 * h_up * h_up) + flutter;
	VERTEX.z += (wind_dir.y * 0.34 * h_up * h_up) + gust;
	VERTEX.y *= clamp(0.75 + 0.25 * intensity + sin(t * 3.1) * 0.06, 0.0, 1.45);
}

void fragment() {
	float h_up = clamp(1.0 - v_uv.y, 0.0, 1.0);
	float x_centered = (v_uv.x - 0.5) * 2.0;
	float t = TIME * flame_speed;

	float n1 = noise2(vec2(v_uv.x * 4.5, v_uv.y * 4.2 + t * 0.95));
	float n2 = noise2(vec2(v_uv.x * 9.5 - 1.7, v_uv.y * 8.0 + t * 1.65));
	float turb = n1 * 0.65 + n2 * 0.35;

	// Taper flame smoothly into flickering licking tongues toward the top
	float width_profile = mix(0.86, 0.06, pow(h_up, 0.82));
	float dist_edge = abs(x_centered + (turb - 0.5) * 0.55 * h_up);
	float shape = smoothstep(width_profile, width_profile * 0.22, dist_edge);
	shape *= smoothstep(0.0, 0.14, h_up) * smoothstep(1.0, 0.72, h_up + (turb - 0.45) * 0.32);

	// Temperature gradient: scorching white-gold core -> amber-orange -> crimson tips
	vec3 col_core = vec3(1.0, 0.96, 0.76);
	vec3 col_mid = vec3(1.0, 0.54, 0.12);
	vec3 col_tip = vec3(0.88, 0.16, 0.04);

	float core_mask = smoothstep(0.55, 0.05, h_up) * smoothstep(0.50, 0.0, abs(x_centered));
	vec3 col = mix(col_mid, col_tip, smoothstep(0.45, 0.92, h_up));
	col = mix(col, col_core, clamp(core_mask * 1.15, 0.0, 1.0));

	float alpha = clamp(shape * intensity * 1.15, 0.0, 0.95);
	ALBEDO = col * (1.75 + core_mask * 1.1) * max(0.2, intensity);
	ALPHA = alpha;
}
