shader_type spatial;
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;
// Crystal-clear organic water shader for Koi Pond, Winding Brook, Bamboo Fountain, and Lotus Basin.
// Uses smooth multi-directional wave normals, Fresnel sky/sun reflection, depth absorption, and caustics.

uniform vec3 shallow_color : source_color = vec3(0.18, 0.56, 0.58);
uniform vec3 deep_color : source_color = vec3(0.05, 0.21, 0.29);
uniform vec3 foam_color : source_color = vec3(0.86, 0.95, 0.97);
uniform float flow_speed : hint_range(0.0, 4.0) = 0.75;
uniform float ripple_scale : hint_range(1.0, 24.0) = 9.5;
uniform float radius_norm : hint_range(0.1, 2.0) = 0.5;
uniform float edge_fade : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;
varying vec2 v_local_xz;

float wave_h(vec2 p, float t) {
	float w1 = sin(dot(p, vec2(1.0, 0.42)) * ripple_scale + t * 2.1);
	float w2 = sin(dot(p, vec2(-0.68, 0.85)) * (ripple_scale * 1.37) - t * 1.7);
	float w3 = sin(dot(p, vec2(0.32, -0.94)) * (ripple_scale * 2.05) + t * 2.6) * 0.55;
	float w4 = cos(length(v_local_xz) * 18.0 - t * 2.4) * 0.45 * exp(-length(v_local_xz) * 1.4);
	return (w1 + w2 + w3 + w4) * 0.018;
}

void vertex() {
	v_local_xz = VERTEX.xz;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Subtle living surface undulation
	VERTEX.y += wave_h(v_world_pos.xz, TIME * flow_speed) * 0.35;
}

void fragment() {
	float t = TIME * flow_speed;
	vec2 wp = v_world_pos.xz;
	float eps = 0.04;
	float h0 = wave_h(wp, t);
	float hx = wave_h(wp + vec2(eps, 0.0), t);
	float hz = wave_h(wp + vec2(0.0, eps), t);

	// Analytical animated liquid surface normal in view space
	vec3 n_world = normalize(vec3((h0 - hx) / eps * 1.35, 1.0, (h0 - hz) / eps * 1.35));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);

	// Smooth organic depth gradient from center to rim (no harsh ring banding)
	float r_frac = clamp(length(v_local_xz) / max(0.08, radius_norm), 0.0, 1.0);
	float depth_mix = smoothstep(0.05, 0.92, 1.0 - r_frac * 0.78);
	vec3 water_col = mix(shallow_color, deep_color, depth_mix);

	// Gentle underwater sunlit caustics shimmer
	float c1 = sin(wp.x * 11.0 + sin(wp.y * 8.0 + t * 1.3) + t * 1.1);
	float c2 = cos(wp.y * 12.5 - cos(wp.x * 9.0 - t * 1.5) - t * 0.9);
	float caustic = pow(clamp((c1 * c2) * 0.5 + 0.5, 0.0, 1.0), 4.0) * 0.24 * (1.0 - depth_mix * 0.45);
	water_col += vec3(0.24, 0.46, 0.48) * caustic;

	// Physical Fresnel sky sheen at grazing camera angles
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.2);
	water_col = mix(water_col, foam_color * 0.85, fresnel * 0.42);

	// Delicate pale shoreline contact rim
	float rim = smoothstep(0.84, 0.99, r_frac) * 0.25;
	water_col = mix(water_col, foam_color, rim);

	ALBEDO = clamp(water_col, vec3(0.02), vec3(0.98));
	ROUGHNESS = clamp(0.06 + rim * 0.25, 0.04, 0.35);
	METALLIC = 0.08;
	SPECULAR = 0.85;
	ALPHA = clamp(mix(0.76, 0.92, depth_mix + fresnel * 0.25) * (1.0 - edge_fade * smoothstep(0.88, 1.0, r_frac)), 0.15, 0.94);
}
