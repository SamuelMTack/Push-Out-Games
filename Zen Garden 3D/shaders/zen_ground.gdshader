shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Procedural Kyoto Temple Ground Shader.
// mode = 0: lush mottled velvet moss courtyard lawn
// mode = 1: wet dark river-pebble border trench with glossy mineral glints

uniform int ground_mode = 0;
uniform vec3 color_a : source_color = vec3(0.18, 0.31, 0.14);
uniform vec3 color_b : source_color = vec3(0.28, 0.42, 0.18);

varying vec3 v_world_pos;

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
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
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	if (ground_mode == 0) {
		// Organic dappled velvet temple moss lawn (fast 2-octave noise + micro speckle!)
		float n1 = noise2(wp * 0.75);
		float n2 = noise2(wp * 3.4);
		float grain = hash21(floor(wp * 24.0));
		float m = clamp(n1 * 0.60 + n2 * 0.30 + grain * 0.10, 0.0, 1.0);
		vec3 col = mix(color_a, color_b, m) * (0.90 + grain * 0.18);
		ALBEDO = col;
		ROUGHNESS = clamp(0.92 - n2 * 0.08, 0.78, 0.98);
		SPECULAR = 0.12;
	} else {
		// Rounded dark wet Kyoto river pebbles (Voronoi cell stones!)
		vec2 gp = wp * 6.8;
		vec2 cell = floor(gp);
		vec2 frac = fract(gp);
		float best_d = 8.0;
		float second_d = 8.0;
		float stone_id = 0.0;
		for (int oz = -1; oz <= 1; oz++) {
			for (int ox = -1; ox <= 1; ox++) {
				vec2 nb = vec2(float(ox), float(oz));
				vec2 rnd = hash22(cell + nb);
				vec2 diff = nb + (0.18 + 0.64 * rnd) - frac;
				float d = dot(diff, diff);
				if (d < best_d) {
					second_d = best_d;
					best_d = d;
					stone_id = rnd.x;
				} else if (d < second_d) {
					second_d = d;
				}
			}
		}
		float edge = smoothstep(0.02, 0.14, sqrt(second_d) - sqrt(best_d));
		float dome = clamp(1.0 - best_d * 1.4, 0.0, 1.0);
		vec3 rock = mix(color_a, color_b, stone_id) * (0.52 + 0.58 * dome);
		vec3 col = mix(color_a * 0.35, rock, edge);
		ALBEDO = col;
		ROUGHNESS = mix(0.90, 0.36 + stone_id * 0.22, edge);
		SPECULAR = mix(0.10, 0.55, edge);
		AO = 0.45 + 0.55 * edge;
	}
}
