shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_burley, specular_schlick_ggx;
// Flowing animated Waterfall Curtain shader with downward streaking foam and sunlit sheen.

uniform vec3 water_tint : source_color = vec3(0.38, 0.76, 0.84);
uniform vec3 foam_tint : source_color = vec3(0.92, 0.97, 0.99);
uniform float cascade_speed : hint_range(0.5, 6.0) = 2.6;

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
	// Subtle organic rippling displacement across the falling sheet
	float wave = sin(UV.y * 14.0 - TIME * cascade_speed * 2.4 + UV.x * 6.0) * 0.012;
	VERTEX.z += wave;
}

void fragment() {
	float t = TIME * cascade_speed;
	float s1 = sin(v_uv.x * 26.0 + sin(v_uv.y * 8.0 - t * 2.2) * 1.4) * 0.5 + 0.5;
	float s2 = sin(v_uv.x * 42.0 - t * 0.4 + v_uv.y * 18.0 - t * 3.6) * 0.5 + 0.5;
	float streak = pow(s1 * 0.55 + s2 * 0.45, 2.1);

	// Extra frothy white water at top crest & bottom splash zone
	float crest_foam = smoothstep(0.18, 0.0, v_uv.y) * 0.65 + smoothstep(0.78, 1.0, v_uv.y) * 0.72;
	float edge_soft = smoothstep(0.0, 0.16, v_uv.x) * smoothstep(1.0, 0.84, v_uv.x);
	float foam = clamp(streak * 0.72 + crest_foam, 0.0, 1.0);

	vec3 col = mix(water_tint, foam_tint, foam);
	ALBEDO = col;
	EMISSION = foam_tint * foam * 0.16;
	ROUGHNESS = mix(0.10, 0.42, foam);
	SPECULAR = 0.82;
	ALPHA = clamp((0.58 + foam * 0.36) * edge_soft, 0.0, 0.92);
}
