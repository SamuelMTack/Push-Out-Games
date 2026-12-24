shader_type spatial;
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;
// Dynamic Custom Pond & Channel Water Surface Shader coupled to WaterSimulation ArrayMesh.
// Vertex COLOR encodes: R = normalized water depth (0..1), G = flow velocity (0..1), B = wave energy (0..1), A = alpha feather (0..1).

uniform vec3 shallow_color : source_color = vec3(0.24, 0.62, 0.64);
uniform vec3 deep_color : source_color = vec3(0.05, 0.22, 0.32);
uniform vec3 foam_color : source_color = vec3(0.90, 0.97, 0.99);

varying vec3 v_world_pos;
varying vec4 v_col;

float surf_wave(vec2 p, float t, float energy) {
	float w1 = sin(dot(p, vec2(1.0, 0.38)) * 8.2 + t * 2.0);
	float w2 = sin(dot(p, vec2(-0.62, 0.86)) * 11.4 - t * 1.65);
	float w3 = cos(dot(p, vec2(0.45, -0.89)) * 16.0 + t * 2.45) * 0.55;
	return (w1 + w2 + w3) * (0.011 + energy * 0.018);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_col = COLOR;
}

void fragment() {
	float depth01 = clamp(v_col.r, 0.0, 1.0);
	float flow01 = clamp(v_col.g, 0.0, 1.0);
	float wave01 = clamp(v_col.b, 0.0, 1.0);
	float edge_alpha = clamp(v_col.a, 0.0, 1.0);

	float t = TIME * (1.0 + flow01 * 0.85);
	vec2 wp = v_world_pos.xz;
	float eps = 0.045;
	float h0 = surf_wave(wp, t, wave01 + flow01 * 0.5);
	float hx = surf_wave(wp + vec2(eps, 0.0), t, wave01 + flow01 * 0.5);
	float hz = surf_wave(wp + vec2(0.0, eps), t, wave01 + flow01 * 0.5);

	// Blend physical mesh wave normal with animated micro-ripple normal
	vec3 ripple_n = normalize(vec3((h0 - hx) / eps * 1.25, 1.0, (h0 - hz) / eps * 1.25));
	vec3 view_ripple = normalize((VIEW_MATRIX * vec4(ripple_n, 0.0)).xyz);
	NORMAL = normalize(mix(NORMAL, view_ripple, 0.72));

	// Realistic shallow-to-deep turquoise-indigo absorption
	vec3 water_col = mix(shallow_color, deep_color, smoothstep(0.04, 0.78, depth01));

	// Shimmering sunlit caustics in shallow zones
	float c1 = sin(wp.x * 10.5 + sin(wp.y * 7.5 + t * 1.2) + t);
	float c2 = cos(wp.y * 11.8 - cos(wp.x * 8.2 - t * 1.3) - t * 0.8);
	float caustic = pow(clamp(c1 * c2 * 0.5 + 0.5, 0.0, 1.0), 4.0) * 0.28 * (1.0 - depth01 * 0.5);
	water_col += vec3(0.28, 0.50, 0.52) * caustic;

	// Flowing whitewater & shoreline meniscus foam
	float shore_foam = smoothstep(0.14, 0.02, depth01) * (0.28 + 0.16 * sin(wp.x * 14.0 + wp.y * 14.0 + t * 2.0));
	float flow_foam = smoothstep(0.25, 0.90, flow01 + wave01 * 0.6) * 0.42;
	float total_foam = clamp(shore_foam + flow_foam, 0.0, 0.75);
	water_col = mix(water_col, foam_color, total_foam);

	// Physical Fresnel sky reflection
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.0);
	water_col = mix(water_col, foam_color * 0.9, fresnel * 0.45);

	ALBEDO = clamp(water_col, vec3(0.02), vec3(0.98));
	ROUGHNESS = clamp(0.05 + total_foam * 0.35, 0.04, 0.42);
	METALLIC = 0.06;
	SPECULAR = 0.88;
	ALPHA = clamp((0.36 + depth01 * 0.56 + fresnel * 0.22 + total_foam * 0.20) * edge_alpha, 0.0, 0.92);
}
