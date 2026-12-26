shader_type canvas_item;

uniform vec4 sky_top : source_color = vec4(0.05, 0.02, 0.14, 1.0);
uniform vec4 sky_mid : source_color = vec4(0.18, 0.04, 0.28, 1.0);
uniform vec4 horizon_glow : source_color = vec4(0.95, 0.22, 0.65, 1.0);
uniform vec4 grid_color : source_color = vec4(0.12, 0.90, 1.0, 1.0);
uniform vec4 mist_tint : source_color = vec4(0.35, 0.85, 1.0, 1.0);
uniform float hype_level : hint_range(0.0, 1.0) = 0.2;
uniform float time_scale : hint_range(0.0, 3.0) = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		v += amp * noise(p);
		p = p * 2.03 + vec2(13.1, 7.7);
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * time_scale;
	float horizon = 0.62;

	// Sky gradient
	vec3 col = mix(sky_top.rgb, sky_mid.rgb, smoothstep(0.0, horizon, uv.y));
	float glow_band = exp(-abs(uv.y - horizon) * 14.0);
	col += horizon_glow.rgb * glow_band * (0.45 + hype_level * 0.35);

	// Retro synthwave sun behind arena
	vec2 sun_uv = vec2((uv.x - 0.5) * 1.77, uv.y - 0.42);
	float sun_dist = length(sun_uv);
	float sun_mask = smoothstep(0.24, 0.225, sun_dist);
	if (sun_mask > 0.001 && uv.y < horizon) {
		float stripes = step(0.18, fract((uv.y - 0.22) * 26.0 - t * 0.15));
		float stripe_blend = mix(1.0, stripes, smoothstep(0.38, 0.62, uv.y));
		vec3 sun_col = mix(vec3(1.0, 0.88, 0.30), horizon_glow.rgb, smoothstep(0.20, 0.60, uv.y));
		col = mix(col, sun_col, sun_mask * stripe_blend * 0.62);
	}

	// Stage floor perspective synthwave grid
	if (uv.y >= horizon) {
		float dy = max(uv.y - horizon, 0.004);
		float z = 0.18 / dy;
		float x = (uv.x - 0.5) * z * 2.6;
		float gz = z + t * (1.2 + hype_level * 1.4);

		float gx = abs(fract(x - 0.5) - 0.5) / max(fwidth(x), 0.015);
		float gy = abs(fract(gz - 0.5) - 0.5) / max(fwidth(gz), 0.015);
		float line = 1.0 - min(min(gx, gy), 1.0);
		float depth_fade = smoothstep(0.0, 0.18, dy) * (1.0 - smoothstep(0.32, 0.45, dy) * 0.35);

		vec3 floor_base = mix(sky_top.rgb * 0.6, sky_mid.rgb * 0.45, smoothstep(horizon, 1.0, uv.y));
		col = mix(floor_base, col, exp(-dy * 18.0));
		col += grid_color.rgb * line * depth_fade * (0.55 + hype_level * 0.45);
	}

	// Drifting volumetric stage mist
	float mist1 = fbm(vec2(uv.x * 3.2 - t * 0.14, uv.y * 2.4 + t * 0.05));
	float mist2 = fbm(vec2(uv.x * 5.0 + t * 0.09, uv.y * 3.5 - t * 0.06));
	float mist = smoothstep(0.35, 0.85, mist1 * 0.65 + mist2 * 0.35);
	float mist_zone = smoothstep(0.12, 0.72, uv.y) * (1.0 - smoothstep(0.82, 1.0, uv.y) * 0.3);
	col += mist_tint.rgb * mist * mist_zone * (0.16 + hype_level * 0.18);

	// Subtle vignette
	float vig = smoothstep(1.15, 0.32, length((uv - 0.5) * vec2(1.3, 1.05)));
	col *= mix(0.68, 1.0, vig);

	COLOR = vec4(col, 1.0);
}
