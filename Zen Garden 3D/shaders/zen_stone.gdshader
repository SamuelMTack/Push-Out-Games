shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Procedural Granite & Moss Zen Stone Shader.
// Blends natural speckled river/volcanic rock with velvety green moss on upward-facing facets.

uniform vec3 rock_color_a : source_color = vec3(0.32, 0.33, 0.35);
uniform vec3 rock_color_b : source_color = vec3(0.19, 0.20, 0.22);
uniform vec3 moss_color : source_color = vec3(0.24, 0.42, 0.19);
uniform float moss_amount : hint_range(0.0, 1.0) = 0.38;
uniform float rock_roughness : hint_range(0.2, 1.0) = 0.84;

varying vec3 v_obj_pos;
varying vec3 v_obj_norm;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

void vertex() {
	v_obj_pos = VERTEX;
	v_obj_norm = normalize(NORMAL);
}

void fragment() {
	float n1 = noise3(v_obj_pos * 5.2);
	float n2 = noise3(v_obj_pos * 18.5);
	float mineral = hash31(floor(v_obj_pos * 54.0));

	vec3 rock = mix(rock_color_b, rock_color_a, clamp(n1 * 0.72 + n2 * 0.28, 0.0, 1.0));
	rock += vec3((mineral - 0.5) * 0.09);

	// Upward-facing moss patches
	float up = clamp(v_obj_norm.y, 0.0, 1.0);
	float moss_mask = smoothstep(0.55 - moss_amount * 0.45, 0.85 - moss_amount * 0.25, up + (n1 - 0.5) * 0.35) * step(0.02, moss_amount);
	vec3 moss = moss_color * (0.82 + n2 * 0.34);

	ALBEDO = mix(rock, moss, moss_mask);
	ROUGHNESS = mix(rock_roughness, 0.94, moss_mask);
	SPECULAR = mix(0.28, 0.10, moss_mask);
}
