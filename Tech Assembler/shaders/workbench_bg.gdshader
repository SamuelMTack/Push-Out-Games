shader_type canvas_item;

uniform vec4 base_color : source_color = vec4(0.055, 0.135, 0.145, 1.0);
uniform vec4 grid_minor : source_color = vec4(0.11, 0.25, 0.27, 0.35);
uniform vec4 grid_major : source_color = vec4(0.18, 0.42, 0.44, 0.55);
uniform vec4 lamp_tint : source_color = vec4(0.95, 0.88, 0.72, 0.10);
uniform float time_scale : hint_range(0.0, 2.0) = 0.25;

void fragment() {
	vec2 uv = UV;
	vec2 px = FRAGCOORD.xy;

	// Subtle overhead workbench lamp radial illumination
	vec2 center = vec2(0.50, 0.44);
	float dist = length((uv - center) * vec2(1.45, 1.0));
	float vignette = clamp(1.0 - dist * 0.52, 0.35, 1.0);
	float lamp = exp(-dist * dist * 2.4);

	vec3 col = base_color.rgb * vignette + lamp_tint.rgb * lamp;

	// Anti-static ESD cutting mat millimeter & centimeter grid
	float minor_step = 24.0;
	float major_step = 120.0;
	vec2 m_mod = abs(fract(px / minor_step - 0.5) - 0.5) * minor_step;
	vec2 M_mod = abs(fract(px / major_step - 0.5) - 0.5) * major_step;

	float minor_line = 1.0 - smoothstep(0.45, 1.15, min(m_mod.x, m_mod.y));
	float major_line = 1.0 - smoothstep(0.75, 1.65, min(M_mod.x, M_mod.y));

	// Crosshair ticks at major intersections
	float cross_x = (1.0 - smoothstep(0.8, 1.5, M_mod.x)) * (1.0 - smoothstep(4.0, 6.0, M_mod.y));
	float cross_y = (1.0 - smoothstep(0.8, 1.5, M_mod.y)) * (1.0 - smoothstep(4.0, 6.0, M_mod.x));
	float cross_mark = max(cross_x, cross_y);

	col = mix(col, grid_minor.rgb, minor_line * grid_minor.a);
	col = mix(col, grid_major.rgb, major_line * grid_major.a);
	col += grid_major.rgb * cross_mark * 0.22;

	// Very subtle animated diagnostic shimmer across mat
	float wave = sin(uv.x * 6.0 - TIME * time_scale + uv.y * 2.5) * 0.5 + 0.5;
	col += grid_major.rgb * wave * 0.018;

	// Subtle mat surface grain
	float grain = fract(sin(dot(floor(px * 0.5), vec2(12.9898, 78.233))) * 43758.5453);
	col += (grain - 0.5) * 0.015;

	COLOR = vec4(col, 1.0);
}
