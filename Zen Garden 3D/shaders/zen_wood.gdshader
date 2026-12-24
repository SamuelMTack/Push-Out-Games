shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Procedural Japanese Hinoki Cedar & Aged Temple Wood Grain Shader.

uniform vec3 wood_light : source_color = vec3(0.48, 0.33, 0.20);
uniform vec3 wood_dark : source_color = vec3(0.28, 0.18, 0.11);
uniform float grain_scale : hint_range(1.0, 20.0) = 6.5;
uniform float plank_freq : hint_range(0.0, 12.0) = 0.0;
uniform float base_roughness : hint_range(0.2, 0.95) = 0.64;

varying vec3 v_obj_pos;
varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	v_obj_pos = VERTEX;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 pos = (plank_freq > 0.01) ? v_world_pos : v_obj_pos;
	vec2 p = vec2(pos.x + pos.y * 0.4, pos.z + pos.y * 0.6);
	float warp = noise2(p * 1.8) * 2.2 + noise2(p * 5.2) * 0.65;
	float rings = sin((p.y * grain_scale + warp) * 5.2) * 0.5 + 0.5;
	float fine = noise2(vec2(p.x * 16.0, p.y * 4.0));
	float g = clamp(rings * 0.72 + fine * 0.28, 0.0, 1.0);

	vec3 col = mix(wood_dark, wood_light, g);

	// Optional subtle architectural veranda plank groove seams
	if (plank_freq > 0.01) {
		float plank_idx = floor(v_world_pos.x * plank_freq);
		float seam_d = abs(fract(v_world_pos.x * plank_freq) - 0.5);
		float groove = smoothstep(0.47, 0.50, seam_d);
		float plank_var = (hash21(vec2(plank_idx, 3.7)) - 0.5) * 0.08;
		col = (col + vec3(plank_var)) * (1.0 - groove * 0.42);
	}

	ALBEDO = clamp(col, vec3(0.04), vec3(0.95));
	ROUGHNESS = clamp(base_roughness + (1.0 - g) * 0.18, 0.28, 0.92);
	SPECULAR = 0.28;
}
