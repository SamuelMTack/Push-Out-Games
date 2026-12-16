shader_type canvas_item;

// Foreground Translucent Hero shader!
// Composites the entire SubViewport Hero at uniform hero_opacity so overlapping limbs
// never create murky double-alpha patches, while preserving a razor-sharp luminous
// silhouette rim so the Hero feels kinetic and readable over the Villain!
uniform float hero_opacity : hint_range(0.10, 1.0) = 0.48;
uniform vec4 rim_color : source_color = vec4(0.35, 0.90, 1.0, 1.0);
uniform float rim_boost : hint_range(0.0, 2.0) = 0.65;
uniform float action_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.85, 0.35, 1.0);
uniform float hurt_flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 s = texture(TEXTURE, UV);
	if (s.a <= 0.01) {
		COLOR = vec4(0.0);
	} else {
		// Detect clean silhouette rim on the composite hero render
		vec2 px = TEXTURE_PIXEL_SIZE * 3.0;
		float nb = min(
			min(texture(TEXTURE, clamp(UV + vec2(px.x, 0.0), 0.0, 1.0)).a,
				texture(TEXTURE, clamp(UV - vec2(px.x, 0.0), 0.0, 1.0)).a),
			min(texture(TEXTURE, clamp(UV + vec2(0.0, px.y), 0.0, 1.0)).a,
				texture(TEXTURE, clamp(UV - vec2(0.0, px.y), 0.0, 1.0)).a)
		);
		float edge = clamp(1.0 - nb, 0.0, 1.0);

		vec3 col = s.rgb;
		col = mix(col, rim_color.rgb * 1.25, edge * (0.48 + 0.35 * rim_boost));
		col = mix(col, flash_color.rgb, action_flash * 0.45);
		col = mix(col, vec3(1.0, 0.18, 0.28), hurt_flash * 0.72);

		// Keep silhouette rim slightly more legible than interior fill for crisp Punch-Out readability!
		float dynamic_alpha = clamp(hero_opacity + action_flash * 0.18 + edge * 0.24, 0.14, 0.96);
		COLOR = vec4(col, s.a * dynamic_alpha);
	}
}
