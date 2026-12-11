class_name TowerArtBuilder
extends RefCounted
## High-resolution procedural masonry stone brick texture atlas generator.
## Pre-bakes 12 architectural eras × 6 hand-chiselled brick variants (72 unique blocks)
## into a crisp RGBA8 ImageTexture with 3D beveled edges, sedimentary strata, marble veining,
## moss crevices, frost glaze, brass rivets, carved gold frames, glowing runes, and filigree.

const BRICK_W := 88
const BRICK_H := 40
const VARIANTS := 6
const ERA_COUNT := 12

static var _cached_atlas: ImageTexture = null
static var _cached_logo: Texture2D = null


static func get_brick_atlas() -> ImageTexture:
	if _cached_atlas != null:
		return _cached_atlas
	_cached_atlas = _build_brick_atlas()
	return _cached_atlas


static func get_brick_region(era_index: int, variant_index: int) -> Rect2:
	var e: int = clampi(era_index, 0, ERA_COUNT - 1)
	var v: int = posmod(variant_index, VARIANTS)
	return Rect2(float(v * BRICK_W), float(e * BRICK_H), float(BRICK_W), float(BRICK_H))


static func load_brand_logo() -> Texture2D:
	if _cached_logo != null:
		return _cached_logo
	const LOGO_PATH := "res://assets/branding/PushOutGames Logo.png"
	if ResourceLoader.exists(LOGO_PATH):
		var res := load(LOGO_PATH)
		if res is Texture2D:
			_cached_logo = res as Texture2D
			return _cached_logo
	var abs_path: String = ProjectSettings.globalize_path(LOGO_PATH)
	if FileAccess.file_exists(abs_path):
		var img := Image.new()
		if img.load(abs_path) == OK:
			_cached_logo = ImageTexture.create_from_image(img)
			return _cached_logo
	return null


static func _build_brick_atlas() -> ImageTexture:
	var atlas_w: int = BRICK_W * VARIANTS
	var atlas_h: int = BRICK_H * ERA_COUNT
	var bytes := PackedByteArray()
	bytes.resize(atlas_w * atlas_h * 4)

	var inv_w: float = 1.0 / float(BRICK_W - 1)
	var inv_h: float = 1.0 / float(BRICK_H - 1)

	for era_idx in range(ERA_COUNT):
		var era: Dictionary = TowerEras.ERAS[era_idx]
		var base_c: Color = era["stone_base"]
		var hi_c: Color = era["stone_hi"]
		var lo_c: Color = era["stone_lo"]
		var mortar_c: Color = era["mortar"]
		var accent_c: Color = era["accent"]
		var style: int = int(era["grain_style"])

		for var_idx in range(VARIANTS):
			var seed_val: float = float(era_idx * 37 + var_idx * 13 + 7)
			var tone_shift: float = (_hash1(seed_val * 1.7) - 0.5) * 0.14
			var chip_corner: int = int(floor(_hash1(seed_val * 3.1) * 4.0))
			var ox: int = var_idx * BRICK_W
			var oy: int = era_idx * BRICK_H

			for y in range(BRICK_H):
				var v: float = float(y) * inv_h
				var py: int = oy + y
				var row_base: int = py * atlas_w
				for x in range(BRICK_W):
					var u: float = float(x) * inv_w
					var px: int = ox + x

					# Organic hand-hewn edge wobble (stronger on rough stone, crisp on marble/gold)
					var wobble_amp: float = 0.022 if style == 0 else (0.011 if style <= 3 else 0.004)
					var edge_wob: float = (_vnoise(u * 7.0 + seed_val, v * 4.0 + seed_val * 0.5) - 0.5) * wobble_amp

					# Signed distance inside brick face (negative = inside, 0 = mortar seam)
					var dx: float = absf(u - 0.5) - 0.455 + edge_wob
					var dy: float = absf(v - 0.5) - 0.415 + edge_wob
					var corner_r: float = 0.060 if style == 0 else (0.036 if style <= 3 else 0.024)
					var qx: float = maxf(dx + corner_r, 0.0)
					var qy: float = maxf(dy + corner_r, 0.0)
					var sd: float = sqrt(qx * qx + qy * qy) + minf(maxf(dx + corner_r, dy + corner_r), 0.0) - corner_r

					# Optional subtle chipped corner on fieldstone / limestone / slate
					if style <= 3:
						var cu: float = u if (chip_corner == 0 or chip_corner == 2) else (1.0 - u)
						var cv: float = v if (chip_corner == 0 or chip_corner == 1) else (1.0 - v)
						var chip_d: float = (cu + cv * 0.65) - 0.11
						if chip_d < 0.0:
							sd = maxf(sd, -chip_d * 0.85)

					# Mortar blend factor (0 = pure mortar seam, 1 = stone face)
					var face_mask: float = clampf((-sd) * 26.0, 0.0, 1.0)

					# 3D directional bevel lighting from top-left
					var bevel_l: float = clampf((u - 0.035) * 9.5, 0.0, 1.0)
					var bevel_t: float = clampf((v - 0.055) * 6.8, 0.0, 1.0)
					var bevel_r: float = clampf((0.965 - u) * 9.5, 0.0, 1.0)
					var bevel_b: float = clampf((0.945 - v) * 6.8, 0.0, 1.0)

					var hi_rim: float = (1.0 - bevel_t) * 0.65 + (1.0 - bevel_l) * 0.42
					var lo_rim: float = (1.0 - bevel_b) * 0.68 + (1.0 - bevel_r) * 0.48
					var center_crown: float = sin(u * PI) * sin(v * PI) * 0.14

					# Multi-scale procedural rock grain
					var n_coarse: float = _vnoise(u * 5.2 + seed_val, v * 2.8 + seed_val * 1.3)
					var n_mid: float = _vnoise(u * 13.5 + seed_val * 2.1, v * 7.5 + seed_val * 0.7)
					var n_fine: float = _vnoise(u * 29.0 + seed_val * 0.9, v * 15.0 + seed_val * 2.3)
					var grain: float = (n_coarse * 0.50 + n_mid * 0.33 + n_fine * 0.17) - 0.5

					# Start from blended stone tone
					var col: Color = base_c
					var shade: float = 0.5 + tone_shift + center_crown + grain * 0.28 + hi_rim * 0.34 - lo_rim * 0.36
					if shade >= 0.5:
						col = base_c.lerp(hi_c, clampf((shade - 0.5) * 1.85, 0.0, 1.0))
					else:
						col = base_c.lerp(lo_c, clampf((0.5 - shade) * 1.85, 0.0, 1.0))

					# --- Material Era-Specific Surface Craftsmanship ---
					match style:
						0:
							# Mossy Fieldstone: coarse speckles + mortar-edge emerald moss tufts
							var speck: float = _hash2(float(x) + seed_val * 5.0, float(y) + seed_val * 3.0)
							if speck > 0.90:
								col = col.darkened(0.18)
							elif speck < 0.08:
								col = col.lightened(0.14)
							var moss_n: float = _vnoise(u * 9.0 + seed_val * 2.7, v * 5.0 + seed_val)
							var near_edge: float = clampf((0.26 - v) * 4.0, 0.0, 1.0) + clampf((v - 0.78) * 4.5, 0.0, 1.0) * 0.65
							if moss_n * near_edge > 0.44 and var_idx % 2 == 0:
								var mf: float = clampf((moss_n * near_edge - 0.44) * 3.8, 0.0, 0.88)
								col = col.lerp(accent_c.lightened((n_fine - 0.4) * 0.3), mf)
						1:
							# Dressed Limestone: warm ashlar chisel strokes + subtle crack
							var chisel: float = sin((u * 38.0 + v * 6.0) + seed_val) * 0.035
							col = col.lightened(chisel) if chisel > 0.0 else col.darkened(-chisel)
							if var_idx == 2 or var_idx == 5:
								var crack: float = absf((u - 0.62) * 1.4 + (v - 0.5) * 0.6 + (n_mid - 0.5) * 0.18)
								if crack < 0.018 and v > 0.2 and v < 0.85:
									col = col.darkened(0.28)
						2:
							# Sandstone Bastion: rich wavy sedimentary strata bands
							var strata: float = sin(v * 20.0 + n_coarse * 3.4 + seed_val) * 0.5 + 0.5
							col = col.lerp(hi_c, strata * 0.16).lerp(lo_c, (1.0 - strata) * 0.14)
						3:
							# Slate Keep: sharp diagonal cleavage ridges & metallic sheen
							var cleave: float = _vnoise(u * 8.0 + v * 6.0 + seed_val, v * 14.0 - u * 4.0)
							if cleave > 0.64:
								col = col.lightened(0.12)
							elif cleave < 0.34:
								col = col.darkened(0.14)
						4:
							# White Marble Spire: graceful diagonal veined marble + specular gleam
							var vein_t: float = absf(sin((u * 5.2 + v * 3.1 + n_coarse * 1.85 + seed_val) * PI))
							var vein: float = pow(clampf(1.0 - vein_t, 0.0, 1.0), 6.0)
							col = col.lerp(Color("#8E9CB8"), vein * 0.52)
							var gold_vein: float = pow(clampf(1.0 - absf(sin((u * 3.5 - v * 2.4 + n_mid * 1.6 + seed_val) * PI)), 0.0, 1.0), 10.0)
							col = col.lerp(accent_c, gold_vein * 0.38)
							var spec_m: float = exp(-pow((u - 0.32) * 3.5, 2.0) - pow((v - 0.28) * 3.5, 2.0))
							col = col.lightened(spec_m * 0.22)
						5:
							# Obsidian & Brass: glossy dark facets + hammered brass corner rivets & trim bar
							var facet: float = floor(n_mid * 5.0) * 0.045 - 0.09
							col = col.lightened(facet) if facet > 0.0 else col.darkened(-facet)
							var brass_frame: bool = (absf(u - 0.5) > 0.385 and absf(u - 0.5) < 0.425 and absf(v - 0.5) < 0.36) or (absf(v - 0.5) > 0.32 and absf(v - 0.5) < 0.37 and absf(u - 0.5) < 0.41)
							if brass_frame:
								col = col.lerp(accent_c.lightened(hi_rim * 0.35), 0.72)
							# 4 corner brass rivets
							var rx: float = minf(absf(u - 0.14), absf(u - 0.86))
							var ry: float = minf(absf(v - 0.22), absf(v - 0.78))
							var rdist: float = sqrt(rx * rx * 4.5 + ry * ry)
							if rdist < 0.075:
								col = accent_c.lightened(0.32 - rdist * 3.0)
						6:
							# Glacial Alabaster: translucent ice facets + frosty snow crown on top edge
							var crystal: float = absf(sin((u * 11.0 - v * 7.0 + n_mid * 2.0) * PI))
							col = col.lerp(accent_c, (1.0 - crystal) * 0.16)
							var frost_top: float = clampf((0.26 - v + (n_mid - 0.5) * 0.12) * 5.0, 0.0, 1.0)
							col = col.lerp(Color("#F2FDFF"), frost_top * 0.65)
						7:
							# Sunforged Gold: metallic sheen, recessed gilded inner panel & lapis center gem
							var sheen: float = exp(-pow((u - 0.35 - v * 0.22) * 3.2, 2.0)) * 0.35
							col = col.lightened(sheen)
							var panel_edge: bool = (absf(absf(u - 0.5) - 0.33) < 0.022 and absf(v - 0.5) < 0.27) or (absf(absf(v - 0.5) - 0.26) < 0.032 and absf(u - 0.5) < 0.34)
							if panel_edge:
								col = hi_c if v < 0.5 else lo_c
							if var_idx % 2 == 1:
								var d_gem: float = sqrt(pow((u - 0.5) * 2.3, 2.0) + pow((v - 0.5) * 1.15, 2.0))
								if d_gem < 0.19:
									col = accent_c.lightened(clampf((0.19 - d_gem) * 3.2, 0.0, 0.55))
						8:
							# Starlight Aetherium: star-flecked sapphire + glowing cyan arcane runes
							var star_h: float = _hash2(float(x) * 1.3 + seed_val, float(y) * 1.7 + seed_val)
							if star_h > 0.975:
								col = Color("#D8FFFF")
							var rune_bar: bool = (absf(v - 0.5) < 0.042 and absf(u - 0.5) < 0.30)
							var rune_diamond: float = absf(absf(u - 0.5) * 2.2 + absf(v - 0.5) - 0.28)
							if rune_bar or rune_diamond < 0.042:
								col = col.lerp(accent_c, 0.85)
						9:
							# Celestial Moonstone: iridescent pearlescent shimmer + silver border
							var pearl: float = sin((u * 4.5 + v * 3.0 + n_coarse * 2.0) * PI) * 0.5 + 0.5
							col = col.lerp(Color("#D8F0FF"), pearl * 0.20).lerp(Color("#F0C4FF"), (1.0 - pearl) * 0.14)
							if absf(v - 0.5) > 0.31 and absf(v - 0.5) < 0.36 and absf(u - 0.5) < 0.41:
								col = col.lerp(Color("#FFFFFF"), 0.55)
						10:
							# Nebula Prismstone: vivid prismatic cosmic crystal with luminous energy veins
							var swirl: float = sin((u * 6.5 - v * 4.2 + n_coarse * 3.2 + seed_val) * PI) * 0.5 + 0.5
							var prism_c: Color = Color("#4CEBFF").lerp(Color("#FF68D6"), swirl)
							col = col.lerp(prism_c, 0.28)
							var vein_p: float = pow(clampf(1.0 - absf(sin((u * 4.0 + v * 4.0 + n_mid * 2.2) * PI)), 0.0, 1.0), 7.0)
							col = col.lerp(Color("#FFE8FF"), vein_p * 0.72)
						11:
							# Eternity Crownstone: divine ivory-gold stone with starfire filigree border & bright core
							var fil: bool = (absf(absf(u - 0.5) - 0.36) < 0.024 and absf(v - 0.5) < 0.31) or (absf(absf(v - 0.5) - 0.29) < 0.032 and absf(u - 0.5) < 0.37)
							if fil:
								col = accent_c.lightened(0.24)
							var glow_c: float = exp(-pow((u - 0.5) * 3.2, 2.0) - pow((v - 0.5) * 2.4, 2.0))
							col = col.lerp(Color("#FFF6C4"), glow_c * 0.42)

					# Blend cleanly into recessed mortar bed along seams
					var mortar_grain: Color = mortar_c.lightened((n_fine - 0.5) * 0.12)
					# Glowing mortar on Starlight / Nebula / Eternity eras!
					if style >= 8:
						mortar_grain = mortar_grain.lerp(accent_c, 0.26)
					var final_c: Color = mortar_grain.lerp(col, face_mask)

					var idx: int = (row_base + px) * 4
					bytes[idx] = int(clampf(final_c.r * 255.0, 0.0, 255.0))
					bytes[idx + 1] = int(clampf(final_c.g * 255.0, 0.0, 255.0))
					bytes[idx + 2] = int(clampf(final_c.b * 255.0, 0.0, 255.0))
					bytes[idx + 3] = 255

	var img := Image.create_from_data(atlas_w, atlas_h, false, Image.FORMAT_RGBA8, bytes)
	return ImageTexture.create_from_image(img)


static func _hash1(x: float) -> float:
	var s: float = sin(x * 127.1 + 311.7) * 43758.5453
	return s - floor(s)


static func _hash2(x: float, y: float) -> float:
	var s: float = sin(x * 127.1 + y * 311.7) * 43758.5453
	return s - floor(s)


static func _vnoise(x: float, y: float) -> float:
	var ix: float = floor(x)
	var iy: float = floor(y)
	var fx: float = x - ix
	var fy: float = y - iy
	var ux: float = fx * fx * (3.0 - 2.0 * fx)
	var uy: float = fy * fy * (3.0 - 2.0 * fy)
	var a: float = _hash2(ix, iy)
	var b: float = _hash2(ix + 1.0, iy)
	var c: float = _hash2(ix, iy + 1.0)
	var d: float = _hash2(ix + 1.0, iy + 1.0)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uy)
