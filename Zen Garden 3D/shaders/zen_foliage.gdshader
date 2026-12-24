shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Painterly Botanical Foliage & Velvet Moss Shader with dappled organic leaf variation
// and warm backlit rim sheen so trees, bonsai, and moss mounds look rich and natural.

uniform vec3 color_base : source_color = vec3(0.20, 0.42, 0.18);
uniform vec3 color_highlight : source_color = vec3(0.34, 0.58, 0.22);
uniform float leaf_scale : hint_range(2.0, 32.0) = 13.0;
uniform float subsurface_rim : hint_range(0.0, 0.6) = 0.22;
uniform float rough_val : hint_range(0.4, 1.0) = 0.84;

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
	float n000 = hash31(i);
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	return mix(
		mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
		mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y),
		f.z
	);
}

void vertex() {
	v_obj_pos = VERTEX;
	v_obj_norm = normalize(NORMAL);
}

void fragment() {
	float n1 = noise3(v_obj_pos * leaf_scale);
	float n2 = hash31(floor(v_obj_pos * (leaf_scale * 2.8)));
	float up = clamp(v_obj_norm.y * 0.5 + 0.5, 0.0, 1.0);

	float m = clamp(n1 * 0.52 + n2 * 0.24 + up * 0.34 - 0.12, 0.0, 1.0);
	vec3 col = mix(color_base, color_highlight, m);

	// Soft translucent backlit leaf rim sheen
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 2.6) * subsurface_rim * (0.45 + 0.55 * up);
	col += color_highlight * rim;

	ALBEDO = clamp(col, vec3(0.03), vec3(1.0));
	ROUGHNESS = clamp(rough_val - n2 * 0.10, 0.45, 0.98);
	SPECULAR = 0.18;
	AO = clamp(0.55 + 0.45 * up + (n1 - 0.5) * 0.15, 0.38, 1.0);
}
