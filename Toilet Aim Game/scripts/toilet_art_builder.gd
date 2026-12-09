class_name ToiletArtBuilder
extends RefCounted
## High-resolution procedural Toilet geometry/shading texture generator and
## built-in designer Toilet Skin generator (zero external asset dependencies).
##
## Produces two perfectly aligned textures:
##  1. base_porcelain_tex (RGBA8): Glossy 3D-shaded white ceramic toilet + chrome hardware
##     with crisp anti-aliased silhouette and transparent opening over the water pool.
##  2. surface_mask_tex (RGBA8):
##     R = 3D Ceramic Shading/AO luminance (preserves lid, rim & basin curvature under skins)
##     G = Specular porcelain glaze highlight map
##     B = Zone ID (0.35=inner bowl, 0.72=outer rim/tank/body, 0.96=chrome hardware)
##     A = Exact ceramic silhouette alpha

const TEX_W := 440
const TEX_H := 520

# Shared normalized UV geometry constants (used by both shader & ToiletArena hit detection!)
const WATER_CENTER_UV := Vector2(0.50, 0.655)
const WATER_RADII_UV := Vector2(0.202, 0.162)

const INNER_BOWL_CENTER_UV := Vector2(0.50, 0.640)
const INNER_BOWL_RADII_UV := Vector2(0.285, 0.236)

const OUTER_RIM_CENTER_UV := Vector2(0.50, 0.635)
const OUTER_RIM_RADII_UV := Vector2(0.372, 0.304)

const BULLSEYE_UV := Vector2(0.50, 0.655)

const TANK_CENTER_UV := Vector2(0.50, 0.175)
const TANK_HALF_UV := Vector2(0.345, 0.112)


static func build_toilet_textures() -> Dictionary:
	var total: int = TEX_W * TEX_H
	var base_bytes := PackedByteArray()
	base_bytes.resize(total * 4)
	var mask_bytes := PackedByteArray()
	mask_bytes.resize(total * 4)

	var inv_w: float = 1.0 / float(TEX_W - 1)
	var inv_h: float = 1.0 / float(TEX_H - 1)
	var light_dir := Vector2(-0.55, -0.78).normalized()

	for y in range(TEX_H):
		var v: float = float(y) * inv_h
		var row_off: int = y * TEX_W
		for x in range(TEX_W):
			var u: float = float(x) * inv_w
			var p := Vector2(u, v)

			# --- Analytic Signed Distances (negative = inside) ---
			# 1. Tank (Cistern) body & slightly wider lid
			var d_tank_body: float = _sd_round_box(p - Vector2(0.50, 0.192), Vector2(0.332, 0.108), 0.052)
			var d_tank_lid: float = _sd_round_box(p - Vector2(0.50, 0.156), Vector2(0.348, 0.095), 0.054)
			var d_tank: float = minf(d_tank_body, d_tank_lid)

			# 2. Porcelain Neck connecting Tank to Bowl
			var d_neck: float = _sd_round_box(p - Vector2(0.50, 0.336), Vector2(0.215, 0.070), 0.036)

			# 3. Outer Bowl / Rim Silhouette + subtle lower pedestal base
			var bowl_e: float = _ellipse_norm(p, OUTER_RIM_CENTER_UV, OUTER_RIM_RADII_UV)
			var d_bowl_outer: float = (bowl_e - 1.0) * 0.32

			var base_e: float = _ellipse_norm(p, Vector2(0.50, 0.720), Vector2(0.295, 0.250))
			var d_pedestal: float = (base_e - 1.0) * 0.28

			# 4. Inner Bowl Basin edge & Water Pool cutout
			var inner_e: float = _ellipse_norm(p, INNER_BOWL_CENTER_UV, INNER_BOWL_RADII_UV)
			var water_e: float = _ellipse_norm(p, WATER_CENTER_UV, WATER_RADII_UV)

			# 5. Chrome Flush Lever on top-left of tank & 2 Chrome Seat Hinges
			var d_handle_base: float = (p - Vector2(0.205, 0.256)).length() - 0.022
			var d_handle_bar: float = _sd_round_box(p - Vector2(0.150, 0.256), Vector2(0.052, 0.011), 0.008)
			var d_handle: float = minf(d_handle_base, d_handle_bar)

			var d_hinge_l: float = _sd_round_box(p - Vector2(0.390, 0.342), Vector2(0.024, 0.014), 0.007)
			var d_hinge_r: float = _sd_round_box(p - Vector2(0.610, 0.342), Vector2(0.024, 0.014), 0.007)
			var d_hinges: float = minf(d_hinge_l, d_hinge_r)

			# Subtle raised seat edge resting against tank lower front
			var d_seat_back: float = _sd_round_box(p - Vector2(0.50, 0.296), Vector2(0.210, 0.024), 0.016)

			# Combined outer toilet ceramic silhouette
			var d_ceramic: float = minf(minf(d_tank, d_neck), minf(d_bowl_outer, d_pedestal))
			var d_all: float = minf(d_ceramic, d_handle)

			# Anti-aliased silhouette alpha
			var sil_a: float = clampf(0.5 - d_all * 260.0, 0.0, 1.0)

			# Transparent hole over water pool so animated water shader sits cleanly inside basin!
			var water_cutout: float = clampf((water_e - 0.965) * 28.0, 0.0, 1.0)
			var final_a: float = sil_a * water_cutout

			var o: int = (row_off + x) * 4
			if final_a <= 0.002:
				base_bytes[o] = 0
				base_bytes[o + 1] = 0
				base_bytes[o + 2] = 0
				base_bytes[o + 3] = 0
				mask_bytes[o] = 0
				mask_bytes[o + 1] = 0
				mask_bytes[o + 2] = 0
				mask_bytes[o + 3] = 0
				continue

			# Determine primary surface region, 3D shade luminance, specular glaze, and zone ID
			var shade: float = 0.86
			var spec: float = 0.0
			var zone: float = 0.72
			var col_r: float = 0.95
			var col_g: float = 0.97
			var col_b: float = 0.99

			# --- Layer A: Pedestal Lower Skirt (lowest depth) ---
			if d_pedestal < 0.0 and d_bowl_outer >= 0.0:
				var ped_grad: float = clampf((v - 0.76) / 0.22, 0.0, 1.0)
				shade = lerpf(0.56, 0.74, 1.0 - absf(u - 0.50) * 2.2) - ped_grad * 0.14
				spec = maxf(0.0, 1.0 - absf(u - 0.42) * 5.0) * 0.15
				zone = 0.68

			# --- Layer B: Porcelain Neck Bridge ---
			if d_neck < 0.006:
				var nx: float = (u - 0.50) / 0.22
				shade = 0.82 - nx * nx * 0.16 - clampf((0.36 - v) * 2.2, 0.0, 0.15)
				spec = maxf(0.0, 1.0 - absf(nx + 0.25) * 2.6) * 0.24
				zone = 0.72

			# --- Layer C: Main Bowl Exterior, Thick Rounded Rim & Inner Basin ---
			if d_bowl_outer < 0.006:
				var rad_vec: Vector2 = Vector2(
					(u - OUTER_RIM_CENTER_UV.x) / OUTER_RIM_RADII_UV.x,
					(v - OUTER_RIM_CENTER_UV.y) / OUTER_RIM_RADII_UV.y
				)
				var rad_dir: Vector2 = rad_vec.normalized() if rad_vec.length() > 0.0001 else Vector2(0.0, -1.0)
				var ndotl: float = rad_dir.dot(light_dir)

				if inner_e < 1.0:
					# INNER CURVED PORCELAIN BASIN SLOPE descending toward water
					var depth_t: float = clampf((inner_e - 0.70) / 0.30, 0.0, 1.0) # 0 near water, 1 at rim lip
					# Basin concave normal points INWARD (-rad_dir), so top-left rim casts soft shadow
					var concave_lit: float = (-rad_dir).dot(light_dir)
					shade = 0.62 + depth_t * 0.22 + concave_lit * 0.14
					# Subtle shadow right under rim lip overhang
					var ov_d: float = (inner_e - 0.965) * 18.0
					var overhang: float = exp(-(ov_d * ov_d)) * 0.22
					shade -= overhang
					# Water reflection brightness right along waterline
					var wl_d: float = (water_e - 1.03) * 14.0
					var wet_line: float = exp(-(wl_d * wl_d))
					spec = maxf(0.0, concave_lit) * 0.22 * depth_t + wet_line * 0.35
					zone = 0.38
				else:
					# THICK SCULPTED 3D PORCELAIN RIM (torus profile between inner_e=1 and bowl_e=1)
					# Map t_rim from 0 (inner edge) to 1 (outer edge)
					var t_rim: float = clampf((bowl_e - 0.76) / 0.24, 0.0, 1.0)
					var crest: float = maxf(0.0, sin(t_rim * PI)) # 1.0 right along top crest of rim
					shade = 0.70 + crest * 0.24 + ndotl * (0.14 * (1.0 - crest * 0.45))
					# Sharp crisp bevel line along inner lip & outer contour
					var il_d: float = (inner_e - 1.02) * 24.0
					var inner_lip_hi: float = exp(-(il_d * il_d))
					var outer_edge_ao: float = smoothstep(0.88, 1.0, bowl_e) * 0.24
					shade = shade + inner_lip_hi * 0.08 - outer_edge_ao
					# Glossy ceramic specular band running along upper-left rim arc
					var spec_arc: float = pow(maxf(0.0, ndotl * 0.55 + 0.55), 3.0) * pow(maxf(0.0, crest), 2.2)
					spec = clampf(spec_arc * 0.85 + inner_lip_hi * 0.22, 0.0, 1.0)
					zone = 0.74

			# --- Layer D: Raised Seat Edge & Chrome Hinges ---
			if d_seat_back < 0.004:
				var seat_s: float = clampf(0.5 - d_seat_back * 260.0, 0.0, 1.0)
				var s_grad: float = clampf((0.32 - v) / 0.05, 0.0, 1.0)
				var seat_shade: float = 0.74 + s_grad * 0.20 - absf(u - 0.50) * 0.25
				var st_d: float = (v - 0.285) * 90.0
				var seat_spec: float = exp(-(st_d * st_d)) * 0.55
				shade = lerpf(shade, seat_shade, seat_s)
				spec = lerpf(spec, seat_spec, seat_s)
				zone = lerpf(zone, 0.76, seat_s)

			# --- Layer E: Porcelain Tank (Cistern) Body & Lid ---
			if d_tank_body < 0.005:
				var tb_s: float = clampf(0.5 - d_tank_body * 260.0, 0.0, 1.0)
				var tx: float = (u - 0.50) / 0.34
				var front_face: float = clampf((v - 0.245) / 0.058, 0.0, 1.0)
				var tb_shade: float = (0.80 - front_face * 0.16) - tx * tx * 0.10 - tx * 0.06
				var tb_spec: float = maxf(0.0, 1.0 - absf(tx + 0.38) * 3.0) * 0.26 * (1.0 - front_face * 0.5)
				shade = lerpf(shade, tb_shade, tb_s)
				spec = lerpf(spec, tb_spec, tb_s)
				zone = lerpf(zone, 0.78, tb_s)

			if d_tank_lid < 0.005:
				var lid_s: float = clampf(0.5 - d_tank_lid * 260.0, 0.0, 1.0)
				var lx: float = (u - 0.50) / 0.35
				var ly: float = (v - 0.156) / 0.095
				# Smooth pillowed lid top with crisp bevel rim
				var edge_d: float = clampf(-d_tank_lid * 32.0, 0.0, 1.0)
				var bevel: float = smoothstep(0.0, 0.55, edge_d)
				var lid_shade: float = 0.78 + bevel * 0.16 - lx * 0.05 - ly * 0.08
				# Subtle recessed lid groove shadow along bottom lip of lid
				if v > 0.236:
					lid_shade -= clampf((v - 0.236) * 14.0, 0.0, 0.22)
				# Diagonal glossy ceramic tank highlight
				var gd: float = (u - 0.36) * 2.1 + (v - 0.12) * 3.2
				var gloss_diag: float = exp(-(gd * gd) * 3.5) * bevel
				var lid_spec: float = clampf(gloss_diag * 0.75 + (1.0 - bevel) * maxf(0.0, -ly) * 0.38, 0.0, 1.0)
				shade = lerpf(shade, lid_shade, lid_s)
				spec = lerpf(spec, lid_spec, lid_s)
				zone = lerpf(zone, 0.80, lid_s)

			# --- Layer F: Chrome Hardware (Flush Handle & Seat Hinges) ---
			var d_chrome: float = minf(d_handle, d_hinges)
			if d_chrome < 0.004:
				var ch_s: float = clampf(0.5 - d_chrome * 280.0, 0.0, 1.0)
				var metal_band: float = 0.55 + 0.42 * sin((u * 26.0 + v * 34.0))
				col_r = lerpf(col_r, 0.74 * metal_band + 0.22, ch_s)
				col_g = lerpf(col_g, 0.80 * metal_band + 0.20, ch_s)
				col_b = lerpf(col_b, 0.88 * metal_band + 0.16, ch_s)
				shade = lerpf(shade, clampf(metal_band, 0.45, 1.0), ch_s)
				spec = lerpf(spec, 0.90, ch_s)
				zone = lerpf(zone, 0.96, ch_s)

			# Outer dark crisp porcelain contour stroke so silhouette pops cleanly against bathroom tiles
			var outline_k: float = smoothstep(-0.009, 0.0, d_all)
			shade *= (1.0 - outline_k * 0.36)

			# Combine into glossy cool-ivory porcelain base RGB
			var lum: float = clampf(shade, 0.18, 1.0)
			var out_r: float = clampf(col_r * lum + spec * 0.24, 0.0, 1.0)
			var out_g: float = clampf(col_g * lum + spec * 0.25, 0.0, 1.0)
			var out_b: float = clampf(col_b * (lum * 0.98 + 0.02) + spec * 0.26, 0.0, 1.0)

			base_bytes[o] = int(round(out_r * 255.0))
			base_bytes[o + 1] = int(round(out_g * 255.0))
			base_bytes[o + 2] = int(round(out_b * 255.0))
			base_bytes[o + 3] = int(round(final_a * 255.0))

			mask_bytes[o] = int(round(clampf(shade, 0.0, 1.0) * 255.0))
			mask_bytes[o + 1] = int(round(clampf(spec, 0.0, 1.0) * 255.0))
			mask_bytes[o + 2] = int(round(clampf(zone, 0.0, 1.0) * 255.0))
			mask_bytes[o + 3] = int(round(final_a * 255.0))

	var base_img: Image = Image.create_from_data(TEX_W, TEX_H, false, Image.FORMAT_RGBA8, base_bytes)
	var mask_img: Image = Image.create_from_data(TEX_W, TEX_H, false, Image.FORMAT_RGBA8, mask_bytes)
	return {
		"base_tex": ImageTexture.create_from_image(base_img),
		"mask_tex": ImageTexture.create_from_image(mask_img),
	}


static func build_preset_skin_texture(preset_id: String) -> ImageTexture:
	## Procedural 256x256 designer toilet skins (used for built-in unlockable gallery skins).
	const S := 256
	var bytes := PackedByteArray()
	bytes.resize(S * S * 4)
	var inv: float = 1.0 / float(S - 1)

	for y in range(S):
		var v: float = float(y) * inv
		var row: int = y * S
		for x in range(S):
			var u: float = float(x) * inv
			var col := Color(0.95, 0.96, 0.98, 1.0)

			match preset_id:
				"golden_throne":
					var brush: float = sin(u * 48.0 + sin(v * 10.0) * 1.4) * 0.08 + sin((u + v) * 22.0) * 0.12
					var sheen: float = exp(-pow((u * 0.8 + v * 0.6 - 0.65) * 3.8, 2.0)) * 0.30
					var filigree: float = pow(absf(sin(u * PI * 8.0) * sin(v * PI * 8.0)), 3.0) * 0.14
					col = Color(
						clampf(0.94 + brush + sheen + filigree, 0.0, 1.0),
						clampf(0.75 + brush * 0.8 + sheen * 0.85 + filigree * 0.6, 0.0, 1.0),
						clampf(0.20 + brush * 0.3 + sheen * 0.55, 0.0, 1.0),
						1.0
					)

				"galaxy_nebula":
					var w1: float = sin(u * 9.0 + sin(v * 6.0) * 1.8) * 0.5 + 0.5
					var w2: float = cos(v * 11.0 - cos(u * 7.5) * 1.6) * 0.5 + 0.5
					var cloud: float = w1 * w2
					var deep := Color(0.06, 0.05, 0.22)
					var mag := Color(0.78, 0.16, 0.72)
					var cyan := Color(0.14, 0.82, 0.96)
					col = deep.lerp(mag, clampf(cloud * 1.35, 0.0, 1.0)).lerp(cyan, clampf(pow(w1 * (1.0 - w2), 1.6) * 1.7, 0.0, 1.0))
					var h: float = _hash2(floor(u * 64.0), floor(v * 64.0))
					if h > 0.982:
						var star: float = (h - 0.982) / 0.018
						col = col.lerp(Color(1.0, 0.98, 0.92), star)

				"retro_checker":
					var gx: int = int(floor(u * 10.0))
					var gy: int = int(floor(v * 10.0))
					var even: bool = ((gx + gy) & 1) == 0
					var fx: float = absf(fract_f(u * 10.0) - 0.5)
					var fy: float = absf(fract_f(v * 10.0) - 0.5)
					var grout: float = 1.0 if (fx > 0.46 or fy > 0.46) else 0.0
					var tile_c: Color = Color(0.14, 0.78, 0.74) if even else Color(0.98, 0.93, 0.82)
					if ((gx * 3 + gy * 7) % 11) == 0 and not even:
						tile_c = Color(0.98, 0.44, 0.52)
					col = tile_c.lerp(Color(0.24, 0.30, 0.34), grout * 0.55)

				"magma_core":
					var n1: float = sin(u * 14.0 + cos(v * 12.0) * 1.8)
					var n2: float = cos(v * 15.0 + sin(u * 11.0) * 1.9)
					var crack: float = 1.0 - clampf(absf(n1 + n2) * 1.65, 0.0, 1.0)
					crack = pow(crack, 2.2)
					var rock := Color(0.13, 0.11, 0.13)
					var lava := Color(1.0, 0.38, 0.04)
					var core := Color(1.0, 0.92, 0.34)
					col = rock.lerp(lava, clampf(crack * 1.6, 0.0, 1.0)).lerp(core, clampf(pow(crack, 3.0) * 1.4, 0.0, 1.0))

				"cyber_grid":
					var bg := Color(0.08, 0.04, 0.22).lerp(Color(0.26, 0.05, 0.38), v)
					var lx: float = absf(fract_f(u * 10.0) - 0.5)
					var ly: float = absf(fract_f(v * 10.0) - 0.5)
					var line_x: float = exp(-pow((0.5 - lx) * 28.0, 2.0))
					var line_y: float = exp(-pow((0.5 - ly) * 28.0, 2.0))
					var grid_c: Color = Color(0.14, 0.94, 1.0) * line_x + Color(1.0, 0.18, 0.72) * line_y
					var sun_d: float = (Vector2(u, v) - Vector2(0.5, 0.34)).length()
					var sun_m: float = (1.0 - smoothstep_f(0.16, 0.18, sun_d)) * (0.35 + 0.65 * step_f(0.32, fract_f(v * 24.0)))
					var sun_c: Color = Color(1.0, 0.84, 0.20).lerp(Color(1.0, 0.22, 0.56), clampf((v - 0.18) / 0.34, 0.0, 1.0))
					col = Color(
						clampf(bg.r + grid_c.r * 0.85, 0.0, 1.0),
						clampf(bg.g + grid_c.g * 0.85, 0.0, 1.0),
						clampf(bg.b + grid_c.b * 0.85, 0.0, 1.0),
						1.0
					).lerp(sun_c, sun_m)

				"royal_marble":
					var swirl: float = u * 5.0 + v * 3.5 + sin(u * 12.0 + v * 9.0) * 0.85 + cos(u * 19.0 - v * 14.0) * 0.42
					var vein: float = pow(1.0 - absf(sin(swirl * PI * 0.75)), 5.0)
					var gold_vein: float = pow(1.0 - absf(sin((swirl + 0.42) * PI * 1.15)), 11.0)
					var jade_dark := Color(0.06, 0.24, 0.20)
					var jade_mid := Color(0.14, 0.48, 0.39)
					var jade_lt := Color(0.68, 0.90, 0.82)
					col = jade_dark.lerp(jade_mid, 0.45 + 0.45 * sin(u * 4.5 + v * 5.2)).lerp(jade_lt, vein * 0.65).lerp(Color(0.98, 0.84, 0.34), gold_vein * 0.92)

				_:
					col = Color(0.95, 0.97, 0.99, 1.0)

			var o: int = (row + x) * 4
			bytes[o] = int(round(clampf(col.r, 0.0, 1.0) * 255.0))
			bytes[o + 1] = int(round(clampf(col.g, 0.0, 1.0) * 255.0))
			bytes[o + 2] = int(round(clampf(col.b, 0.0, 1.0) * 255.0))
			bytes[o + 3] = 255

	var img: Image = Image.create_from_data(S, S, false, Image.FORMAT_RGBA8, bytes)
	return ImageTexture.create_from_image(img)


static func _sd_round_box(p: Vector2, half_ext: Vector2, r: float) -> float:
	var q: Vector2 = Vector2(absf(p.x), absf(p.y)) - half_ext + Vector2(r, r)
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - r


static func _ellipse_norm(p: Vector2, c: Vector2, radii: Vector2) -> float:
	var dx: float = (p.x - c.x) / radii.x
	var dy: float = (p.y - c.y) / radii.y
	return sqrt(dx * dx + dy * dy)


static func _hash2(x: float, y: float) -> float:
	var h: float = sin(x * 127.1 + y * 311.7) * 43758.5453123
	return h - floor(h)


static func fract_f(x: float) -> float:
	return x - floor(x)


static func smoothstep_f(e0: float, e1: float, x: float) -> float:
	var t: float = clampf((x - e0) / maxf(0.0001, e1 - e0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func step_f(edge: float, x: float) -> float:
	return 1.0 if x >= edge else 0.0
