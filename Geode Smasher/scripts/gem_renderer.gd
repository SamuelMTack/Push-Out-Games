class_name GemRenderer
extends RefCounted
## Pure 4K procedural faceted crystal renderer for Geode Smasher.
## Renders all 12 distinct gem shapes with mathematically faceted pavilion/crown geometry,
## live mouse/tilt directional lighting, spectral fire dispersion, mineral shaders/effects
## (bi-color, opalescent, iridescent, color-shifting, prismatic, void plasma), and star sparkles.


static func draw_gem(
	canvas: CanvasItem,
	center: Vector2,
	radius: float,
	gem: Dictionary,
	time_sec: float,
	light_dir: Vector2 = Vector2(-0.55, -0.78),
	alpha: float = 1.0,
	show_aura: bool = true,
	rotation_rad: float = 0.0
) -> void:
	if radius <= 1.5 or alpha <= 0.01:
		return

	var mineral := GemData.get_mineral(String(gem.get("mineral_id", "quartz")))
	var shape_id: String = String(gem.get("shape_id", "diamond"))
	var luster := GemData.get_luster(String(gem.get("luster_id", "raw")))
	var special: String = String(mineral.get("special", "none"))
	var hue_shift: float = float(gem.get("hue_shift", 0.0))
	var seed_val: int = int(gem.get("seed", 1))
	var sparkle_power: float = float(luster.get("sparkle", 1.0))
	var is_prismatic: bool = (String(gem.get("luster_id", "")) == "prismatic" or special == "prismatic")

	var ldir := light_dir.normalized()
	if ldir.length_squared() < 0.01:
		ldir = Vector2(-0.55, -0.78).normalized()

	# Resolve dynamic mineral palette (supports color-shifting, prismatic, diamond fire, etc.)
	var p_col: Color = mineral["primary"]
	var s_col: Color = mineral["secondary"]
	var h_col: Color = mineral["highlight"]
	var g_col: Color = mineral["glow"]

	if absf(hue_shift) > 0.001 and special == "none":
		p_col = Color.from_hsv(fposmod(p_col.h + hue_shift, 1.0), p_col.s, p_col.v, 1.0)

	if special == "prismatic" or is_prismatic:
		var ph: float = fposmod(time_sec * 0.28 + ldir.x * 0.25 + float(seed_val % 97) * 0.01, 1.0)
		var prism_a := Color.from_hsv(ph, 0.78, 1.0, 1.0)
		var prism_b := Color.from_hsv(fposmod(ph + 0.36, 1.0), 0.85, 0.72, 1.0)
		var mix_w: float = 0.78 if special == "prismatic" else 0.42
		p_col = p_col.lerp(prism_a, mix_w)
		s_col = s_col.lerp(prism_b, mix_w * 0.85)
		g_col = g_col.lerp(prism_a, 0.65)
	elif special == "color_shift":
		var shift_t: float = 0.5 + 0.5 * sin(time_sec * 1.4 + ldir.x * 2.8 + ldir.y * 1.8)
		var orig_p := p_col
		p_col = orig_p.lerp(s_col.lightened(0.28), shift_t * 0.82)
		s_col = s_col.lerp(orig_p.darkened(0.45), shift_t * 0.75)
		g_col = p_col.lightened(0.15)
	elif special == "iridescent":
		var fire_h: float = fposmod(0.06 + 0.14 * sin(time_sec * 2.2 + ldir.x * 3.0), 1.0)
		g_col = Color.from_hsv(fire_h, 0.92, 1.0, 1.0)
	elif special == "opalescent":
		var op_t: float = 0.5 + 0.5 * sin(time_sec * 1.9 + ldir.x * 3.4)
		g_col = Color("#7BE8FF").lerp(Color("#D8A6FF"), op_t)

	# 1. Soft Luminous Radial Aura behind gem
	if show_aura:
		var pulse: float = 0.92 + 0.08 * sin(time_sec * 3.2 + float(seed_val % 31))
		var aura_r: float = radius * (1.55 + sparkle_power * 0.18) * pulse
		canvas.draw_circle(center, aura_r, Color(g_col.r, g_col.g, g_col.b, 0.11 * alpha))
		canvas.draw_circle(center, aura_r * 0.68, Color(g_col.r, g_col.g, g_col.b, 0.19 * alpha))
		canvas.draw_circle(center, aura_r * 0.42, Color(h_col.r, h_col.g, h_col.b, 0.16 * alpha))

	# 2. Build Shape Geometry (outer hull, inner table, and facets)
	if shape_id == "cluster":
		_draw_cluster_shape(canvas, center, radius, p_col, s_col, h_col, g_col, special, is_prismatic, time_sec, ldir, alpha, rotation_rad, seed_val)
	elif shape_id == "crescent":
		_draw_crescent_shape(canvas, center, radius, p_col, s_col, h_col, g_col, special, is_prismatic, time_sec, ldir, alpha, rotation_rad)
	else:
		var geom := _build_faceted_shape(shape_id)
		var outer_pts: PackedVector2Array = _transform_pts(geom["outer"] as PackedVector2Array, center, radius, rotation_rad)
		var table_pts: PackedVector2Array = _transform_pts(geom["table"] as PackedVector2Array, center, radius, rotation_rad)
		var outer_n: int = outer_pts.size()
		var table_n: int = table_pts.size()

		# Subtle drop shadow underneath
		var shadow_pts := PackedVector2Array()
		for pt in outer_pts:
			shadow_pts.append(pt + Vector2(0.0, radius * 0.11))
		canvas.draw_colored_polygon(shadow_pts, Color(0.01, 0.01, 0.03, 0.36 * alpha))

		# Base solid silhouette so there are zero sub-pixel hairline gaps between facets
		canvas.draw_colored_polygon(outer_pts, Color(s_col.r, s_col.g, s_col.b, alpha))

		# Pavilion / Crown Ring Facets (connect outer ring to inner table with individual directional lighting!)
		for i in range(outer_n):
			var i_next: int = (i + 1) % outer_n
			var ti: int = int(floor(float(i) * float(table_n) / float(outer_n))) % table_n
			var ti_next: int = int(floor(float(i_next) * float(table_n) / float(outer_n))) % table_n

			var p0: Vector2 = outer_pts[i]
			var p1: Vector2 = outer_pts[i_next]
			var q0: Vector2 = table_pts[ti]
			var q1: Vector2 = table_pts[ti_next]

			if ti == ti_next:
				var tri := PackedVector2Array([p0, p1, q0])
				var fc := _shade_facet(tri, center, p_col, s_col, h_col, g_col, special, is_prismatic, time_sec, ldir, i, alpha, false)
				_draw_safe_tri(canvas, tri, fc)
			else:
				# Split quad into two crisp triangular facets for genuine jewel scintillation
				var tri_a := PackedVector2Array([p0, p1, q1])
				var tri_b := PackedVector2Array([p0, q1, q0])
				var fc_a := _shade_facet(tri_a, center, p_col, s_col, h_col, g_col, special, is_prismatic, time_sec, ldir, i * 2, alpha, false)
				var fc_b := _shade_facet(tri_b, center, p_col, s_col, h_col, g_col, special, is_prismatic, time_sec, ldir, i * 2 + 1, alpha, false)
				_draw_safe_tri(canvas, tri_a, fc_a)
				_draw_safe_tri(canvas, tri_b, fc_b)

		# Inner Table Facets (fan from subtle shifted table core for deep mirror brilliance)
		var table_center := Vector2.ZERO
		for pt in table_pts:
			table_center += pt
		table_center /= maxf(1.0, float(table_n))
		var shifted_core: Vector2 = table_center - ldir * (radius * 0.08)

		for i in range(table_n):
			var j: int = (i + 1) % table_n
			var tri := PackedVector2Array([shifted_core, table_pts[i], table_pts[j]])
			var fc := _shade_facet(tri, center, p_col, s_col, h_col, g_col, special, is_prismatic, time_sec, ldir, i + 40, alpha, true)
			_draw_safe_tri(canvas, tri, fc)

		# Extra Concentric Step Ring for Emerald Step-Cut & Antique Cushion
		if shape_id == "emerald_cut" or shape_id == "cushion":
			var mid_pts := PackedVector2Array()
			for i in range(table_n):
				mid_pts.append(table_center.lerp(table_pts[i], 0.56))
			var mid_col := p_col.lightened(0.24)
			if special == "bicolor":
				mid_col = p_col.lightened(0.20)
			elif special == "void_plasma":
				mid_col = Color("#130926")
			canvas.draw_colored_polygon(mid_pts, Color(mid_col.r, mid_col.g, mid_col.b, 0.85 * alpha))
			var mid_closed := _close_loop(mid_pts)
			canvas.draw_polyline(mid_closed, Color(h_col.r, h_col.g, h_col.b, 0.65 * alpha), maxf(1.0, radius * 0.025), true)

		# Internal Caustic Gleam / Specular Sweep Streak across Table
		var gleam_pos: Vector2 = table_center + ldir * (radius * 0.24)
		var gleam_col := Color(h_col.r, h_col.g, h_col.b, 0.42 * alpha)
		if special == "void_plasma":
			canvas.draw_circle(table_center, radius * 0.28, Color(0.28, 0.92, 1.0, 0.22 * alpha))
			canvas.draw_circle(table_center, radius * 0.14, Color(1.0, 0.84, 0.36, 0.45 * alpha))
		else:
			canvas.draw_circle(gleam_pos, radius * 0.16, gleam_col)

		# Crisp Facet Ridge Wireframe Highlights (makes gems read unmistakably sharp at 720p AND 4K!)
		var ridge_w: float = maxf(1.0, radius * 0.024)
		var edge_alpha: float = (0.58 if special != "void_plasma" else 0.86) * alpha
		for i in range(outer_n):
			var ti: int = int(floor(float(i) * float(table_n) / float(outer_n))) % table_n
			canvas.draw_line(outer_pts[i], table_pts[ti], Color(h_col.r, h_col.g, h_col.b, edge_alpha * 0.55), ridge_w * 0.8, true)

		var table_closed := _close_loop(table_pts)
		canvas.draw_polyline(table_closed, Color(h_col.r, h_col.g, h_col.b, edge_alpha * 0.82), ridge_w, true)

		var outer_closed := _close_loop(outer_pts)
		var rim_col: Color = h_col.lerp(g_col, 0.35)
		if is_prismatic or special == "diamond_fire":
			var rh: float = fposmod(time_sec * 0.55 + ldir.x * 0.4, 1.0)
			rim_col = Color.from_hsv(rh, 0.65, 1.0, 1.0)
		canvas.draw_polyline(outer_closed, Color(rim_col.r, rim_col.g, rim_col.b, 0.92 * alpha), maxf(1.4, radius * 0.036), true)

	# 3. Animated 4-Point Star Glints & Spectral Fire Sparkles
	var glint_count: int = int(clampi(roundi(2.0 + sparkle_power * 2.0), 2, 6))
	for k in range(glint_count):
		var phase: float = time_sec * (2.6 + float(k) * 0.65) + float(seed_val % 53) + float(k) * 1.9
		var twinkle: float = pow(maxf(0.0, sin(phase)), 3.2)
		if twinkle <= 0.04:
			continue
		var ang: float = float(k) * (TAU / float(glint_count)) + ldir.angle() * 0.45 + float(seed_val % 19) * 0.3
		var dist_frac: float = 0.28 + 0.52 * fposmod(float(k) * 0.37 + float(seed_val % 11) * 0.09, 1.0)
		var gp: Vector2 = center + Vector2(cos(ang), sin(ang)) * (radius * dist_frac)
		var gs: float = radius * (0.14 + 0.16 * twinkle) * clampf(sparkle_power * 0.72, 0.7, 1.45)
		var sc: Color = h_col
		if is_prismatic or special == "diamond_fire" or special == "iridescent":
			sc = Color.from_hsv(fposmod(time_sec * 0.7 + float(k) * 0.22, 1.0), 0.55, 1.0, 1.0)
		draw_star_glint(canvas, gp, gs, Color(sc.r, sc.g, sc.b, twinkle * 0.96 * alpha))


static func draw_star_glint(canvas: CanvasItem, pos: Vector2, size: float, col: Color) -> void:
	if size <= 1.0 or col.a <= 0.02:
		return
	var thin: float = size * 0.20
	var diag: float = size * 0.46
	var pts := PackedVector2Array([
		pos + Vector2(0.0, -size),
		pos + Vector2(thin, -thin),
		pos + Vector2(size, 0.0),
		pos + Vector2(thin, thin),
		pos + Vector2(0.0, size),
		pos + Vector2(-thin, thin),
		pos + Vector2(-size, 0.0),
		pos + Vector2(-thin, -thin),
	])
	canvas.draw_circle(pos, size * 0.34, Color(col.r, col.g, col.b, col.a * 0.32))
	canvas.draw_colored_polygon(pts, col)
	canvas.draw_line(pos + Vector2(-diag, -diag), pos + Vector2(diag, diag), Color(1.0, 1.0, 1.0, col.a * 0.55), maxf(1.0, size * 0.08), true)
	canvas.draw_line(pos + Vector2(diag, -diag), pos + Vector2(-diag, diag), Color(1.0, 1.0, 1.0, col.a * 0.55), maxf(1.0, size * 0.08), true)


static func _shade_facet(
	tri: PackedVector2Array,
	center: Vector2,
	p_col: Color,
	s_col: Color,
	h_col: Color,
	g_col: Color,
	special: String,
	is_prismatic: bool,
	time_sec: float,
	ldir: Vector2,
	facet_idx: int,
	alpha: float,
	is_table: bool
) -> Color:
	var centroid: Vector2 = (tri[0] + tri[1] + tri[2]) / 3.0
	var fdir: Vector2 = (centroid - center)
	if fdir.length_squared() < 0.0001:
		fdir = Vector2(0.0, -1.0)
	else:
		fdir = fdir.normalized()

	# Synthetic 3D tilt normal for realistic crisp light catching per facet
	var angle_jitter: float = sin(float(facet_idx) * 2.37) * 0.28
	var n2d: Vector2 = fdir.rotated(angle_jitter)
	var dot_l: float = n2d.dot(ldir)
	var lit: float = clampf(0.50 + dot_l * 0.55, 0.0, 1.0)

	# Sharp specular flash when a facet aligns directly with light!
	var spec: float = pow(clampf(dot_l * 0.85 + 0.25, 0.0, 1.0), 5.0)
	var rim_spark: float = pow(clampf(-dot_l * 0.72 + 0.15, 0.0, 1.0), 4.0) * 0.35

	var base: Color
	if special == "bicolor":
		# Pink core (table) + Emerald outer pavilion!
		var core_c := p_col
		var rind_c := s_col
		if is_table:
			base = core_c.darkened(0.22).lerp(core_c.lightened(0.28), lit)
		else:
			base = rind_c.darkened(0.32).lerp(rind_c.lightened(0.30), lit)
	elif special == "metallic":
		# High-contrast stepped metallic mirror bands
		var band: float = 0.5 + 0.5 * sin(dot_l * 5.2 + float(facet_idx) * 0.7)
		base = s_col.lerp(p_col, band * 0.85).lerp(h_col, pow(band, 4.0) * 0.65)
	elif special == "void_plasma":
		base = s_col.lerp(p_col, lit * 0.85)
		var plasma: float = pow(clampf(sin(dot_l * 4.0 + time_sec * 2.4 + float(facet_idx)), 0.0, 1.0), 3.0)
		base = base.lerp(g_col, plasma * 0.58)
	else:
		if is_table:
			base = p_col.darkened(0.12).lerp(p_col.lightened(0.26), lit)
		else:
			base = s_col.lerp(p_col.lightened(0.15), lit)

	# Rainbow fire dispersion on individual facets for Diamonds, Opals, and Prismatic gems!
	if is_prismatic or special == "diamond_fire" or special == "iridescent":
		var disp_h: float = fposmod(float(facet_idx) * 0.17 + time_sec * 0.35 + dot_l * 0.45, 1.0)
		var disp_col := Color.from_hsv(disp_h, 0.85, 1.0, 1.0)
		var disp_amt: float = (0.34 if is_prismatic else 0.24) * (0.4 + spec * 0.9)
		base = base.lerp(disp_col, disp_amt)
	elif special == "opalescent":
		var op_amt: float = pow(clampf(0.5 + 0.5 * sin(dot_l * 4.5 + time_sec * 1.8), 0.0, 1.0), 2.0) * 0.36
		base = base.lerp(g_col, op_amt)

	# Add specular flash + crisp back-bounce internal fire
	base = base.lerp(h_col, clampf(spec * (0.78 if is_table else 0.92), 0.0, 0.95))
	base = base.lerp(g_col.lightened(0.35), rim_spark)
	return Color(base.r, base.g, base.b, alpha)


static func _draw_cluster_shape(
	canvas: CanvasItem,
	center: Vector2,
	radius: float,
	p_col: Color,
	s_col: Color,
	h_col: Color,
	g_col: Color,
	special: String,
	is_prismatic: bool,
	time_sec: float,
	ldir: Vector2,
	alpha: float,
	rotation_rad: float,
	seed_val: int
) -> void:
	# 5 jutting crystal spires fanning out from a crystalline base!
	var spires := [
		{"ang": -0.68, "len": 0.72, "w": 0.23, "off": Vector2(-0.24, 0.26)},
		{"ang": 0.66, "len": 0.74, "w": 0.23, "off": Vector2(0.24, 0.26)},
		{"ang": -0.32, "len": 0.90, "w": 0.26, "off": Vector2(-0.12, 0.28)},
		{"ang": 0.30, "len": 0.88, "w": 0.25, "off": Vector2(0.13, 0.28)},
		{"ang": 0.0 + sin(float(seed_val)) * 0.05, "len": 1.08, "w": 0.30, "off": Vector2(0.0, 0.34)},
	]
	for idx in range(spires.size()):
		var sp: Dictionary = spires[idx]
		var ang: float = float(sp["ang"]) + rotation_rad
		var slen: float = float(sp["len"]) * radius
		var sw: float = float(sp["w"]) * radius
		var base_p: Vector2 = center + (sp["off"] as Vector2).rotated(rotation_rad) * radius
		var dir: Vector2 = Vector2(sin(ang), -cos(ang))
		var perp: Vector2 = Vector2(-dir.y, dir.x)

		var tip: Vector2 = base_p + dir * slen
		var sh_l: Vector2 = base_p + dir * (slen * 0.72) - perp * sw
		var sh_r: Vector2 = base_p + dir * (slen * 0.72) + perp * sw
		var b_l: Vector2 = base_p - perp * (sw * 0.82)
		var b_r: Vector2 = base_p + perp * (sw * 0.82)
		var mid_top: Vector2 = base_p + dir * (slen * 0.74)
		var mid_bot: Vector2 = base_p + dir * (slen * 0.08)

		var facets := [
			PackedVector2Array([tip, sh_l, mid_top]),
			PackedVector2Array([tip, mid_top, sh_r]),
			PackedVector2Array([sh_l, b_l, mid_bot]),
			PackedVector2Array([sh_l, mid_bot, mid_top]),
			PackedVector2Array([mid_top, mid_bot, b_r]),
			PackedVector2Array([mid_top, b_r, sh_r]),
		]
		for f_i in range(facets.size()):
			var fc := _shade_facet(facets[f_i], base_p + dir * (slen * 0.45), p_col, s_col, h_col, g_col, special, is_prismatic, time_sec, ldir, idx * 8 + f_i, alpha, f_i < 2)
			_draw_safe_tri(canvas, facets[f_i], fc)

		var outline := PackedVector2Array([b_l, sh_l, tip, sh_r, b_r, b_l])
		canvas.draw_line(mid_bot, tip, Color(h_col.r, h_col.g, h_col.b, 0.65 * alpha), maxf(1.0, radius * 0.022), true)
		canvas.draw_polyline(outline, Color(h_col.r, h_col.g, h_col.b, 0.88 * alpha), maxf(1.2, radius * 0.028), true)


static func _draw_crescent_shape(
	canvas: CanvasItem,
	center: Vector2,
	radius: float,
	p_col: Color,
	s_col: Color,
	h_col: Color,
	g_col: Color,
	special: String,
	is_prismatic: bool,
	time_sec: float,
	ldir: Vector2,
	alpha: float,
	rotation_rad: float
) -> void:
	# Faceted lunar crescent built from outer & inner arcs + central ridge
	var segs: int = 12
	var start_a: float = -2.25
	var end_a: float = 2.25
	var outer_arc := PackedVector2Array()
	var inner_arc := PackedVector2Array()
	var ridge_arc := PackedVector2Array()

	for i in range(segs + 1):
		var t: float = float(i) / float(segs)
		var a: float = lerpf(start_a, end_a, t)
		var taper: float = sin(t * PI)
		var op := Vector2(cos(a), sin(a)) * radius
		var inner_shift: float = lerpf(0.0, 0.38, taper)
		var ip := Vector2(cos(a) * lerpf(1.0, 0.56, taper) + inner_shift, sin(a) * lerpf(1.0, 0.72, taper)) * radius
		var rp := op.lerp(ip, 0.46)
		outer_arc.append(center + op.rotated(rotation_rad))
		inner_arc.append(center + ip.rotated(rotation_rad))
		ridge_arc.append(center + rp.rotated(rotation_rad))

	for i in range(segs):
		if i == 0:
			var tip_a := PackedVector2Array([outer_arc[0], outer_arc[1], ridge_arc[1]])
			var tip_b := PackedVector2Array([outer_arc[0], ridge_arc[1], inner_arc[1]])
			_draw_safe_tri(canvas, tip_a, _shade_facet(tip_a, center, p_col, s_col, h_col, g_col, special, is_prismatic, time_sec, ldir, 0, alpha, false))
			_draw_safe_tri(canvas, tip_b, _shade_facet(tip_b, center, p_col, s_col, h_col, g_col, special, is_prismatic, time_sec, ldir, 1, alpha, true))
		elif i == segs - 1:
			var tail_a := PackedVector2Array([outer_arc[i], outer_arc[i + 1], ridge_arc[i]])
			var tail_b := PackedVector2Array([ridge_arc[i], outer_arc[i + 1], inner_arc[i]])
			_draw_safe_tri(canvas, tail_a, _shade_facet(tail_a, center, p_col, s_col, h_col, g_col, special, is_prismatic, time_sec, ldir, i * 4, alpha, false))
			_draw_safe_tri(canvas, tail_b, _shade_facet(tail_b, center, p_col, s_col, h_col, g_col, special, is_prismatic, time_sec, ldir, i * 4 + 1, alpha, true))
		else:
			var t1 := PackedVector2Array([outer_arc[i], outer_arc[i + 1], ridge_arc[i + 1]])
			var t2 := PackedVector2Array([outer_arc[i], ridge_arc[i + 1], ridge_arc[i]])
			var t3 := PackedVector2Array([ridge_arc[i], ridge_arc[i + 1], inner_arc[i + 1]])
			var t4 := PackedVector2Array([ridge_arc[i], inner_arc[i + 1], inner_arc[i]])
			_draw_safe_tri(canvas, t1, _shade_facet(t1, center, p_col, s_col, h_col, g_col, special, is_prismatic, time_sec, ldir, i * 4, alpha, false))
			_draw_safe_tri(canvas, t2, _shade_facet(t2, center, p_col, s_col, h_col, g_col, special, is_prismatic, time_sec, ldir, i * 4 + 1, alpha, true))
			_draw_safe_tri(canvas, t3, _shade_facet(t3, center, p_col, s_col, h_col, g_col, special, is_prismatic, time_sec, ldir, i * 4 + 2, alpha, true))
			_draw_safe_tri(canvas, t4, _shade_facet(t4, center, p_col, s_col, h_col, g_col, special, is_prismatic, time_sec, ldir, i * 4 + 3, alpha, false))

	canvas.draw_polyline(ridge_arc, Color(h_col.r, h_col.g, h_col.b, 0.72 * alpha), maxf(1.0, radius * 0.025), true)
	canvas.draw_polyline(outer_arc, Color(h_col.r, h_col.g, h_col.b, 0.92 * alpha), maxf(1.4, radius * 0.034), true)
	canvas.draw_polyline(inner_arc, Color(h_col.r, h_col.g, h_col.b, 0.85 * alpha), maxf(1.2, radius * 0.030), true)


static func _build_faceted_shape(shape_id: String) -> Dictionary:
	var outer := PackedVector2Array()
	var table := PackedVector2Array()

	match shape_id:
		"diamond":
			# Classic 10-sided brilliant round cut
			for i in range(10):
				var a: float = -PI * 0.5 + float(i) * (TAU / 10.0)
				outer.append(Vector2(cos(a), sin(a)))
				table.append(Vector2(cos(a), sin(a)) * 0.56)
		"prism":
			# Tall hexagonal crystal point with faceted crown
			outer = PackedVector2Array([
				Vector2(0.0, -1.08),
				Vector2(0.56, -0.58),
				Vector2(0.58, 0.56),
				Vector2(0.0, 1.04),
				Vector2(-0.58, 0.56),
				Vector2(-0.56, -0.58),
			])
			table = PackedVector2Array([
				Vector2(0.0, -0.64),
				Vector2(0.30, -0.34),
				Vector2(0.30, 0.34),
				Vector2(0.0, 0.62),
				Vector2(-0.30, 0.34),
				Vector2(-0.30, -0.34),
			])
		"teardrop":
			# Graceful pear/teardrop cut
			outer = PackedVector2Array([
				Vector2(0.0, -1.08),
				Vector2(0.36, -0.52),
				Vector2(0.68, 0.04),
				Vector2(0.64, 0.52),
				Vector2(0.36, 0.88),
				Vector2(0.0, 1.00),
				Vector2(-0.36, 0.88),
				Vector2(-0.64, 0.52),
				Vector2(-0.68, 0.04),
				Vector2(-0.36, -0.52),
			])
			for p in outer:
				table.append(Vector2(p.x * 0.54, p.y * 0.54 + 0.08))
		"emerald_cut":
			# Beveled octagonal step-cut rectangle
			outer = PackedVector2Array([
				Vector2(-0.46, -0.96),
				Vector2(0.46, -0.96),
				Vector2(0.76, -0.66),
				Vector2(0.76, 0.66),
				Vector2(0.46, 0.96),
				Vector2(-0.46, 0.96),
				Vector2(-0.76, 0.66),
				Vector2(-0.76, -0.66),
			])
			for p in outer:
				table.append(p * 0.66)
		"marquise":
			# Elongated royal pointed boat / navette cut
			outer = PackedVector2Array([
				Vector2(0.0, -1.10),
				Vector2(0.42, -0.56),
				Vector2(0.58, 0.0),
				Vector2(0.42, 0.56),
				Vector2(0.0, 1.10),
				Vector2(-0.42, 0.56),
				Vector2(-0.58, 0.0),
				Vector2(-0.42, -0.56),
			])
			for p in outer:
				table.append(p * 0.54)
		"heart":
			# Sculpted faceted royal heart
			outer = PackedVector2Array([
				Vector2(0.0, -0.44),
				Vector2(0.28, -0.82),
				Vector2(0.68, -0.86),
				Vector2(0.96, -0.52),
				Vector2(0.94, -0.06),
				Vector2(0.64, 0.42),
				Vector2(0.32, 0.76),
				Vector2(0.0, 1.02),
				Vector2(-0.32, 0.76),
				Vector2(-0.64, 0.42),
				Vector2(-0.94, -0.06),
				Vector2(-0.96, -0.52),
				Vector2(-0.68, -0.86),
				Vector2(-0.28, -0.82),
			])
			for p in outer:
				table.append(Vector2(p.x * 0.55, p.y * 0.55 + 0.04))
		"trillion":
			# Curved-edge sharp trillion triangle
			outer = PackedVector2Array([
				Vector2(0.0, -1.02),
				Vector2(0.54, -0.22),
				Vector2(0.96, 0.68),
				Vector2(0.48, 0.84),
				Vector2(0.0, 0.88),
				Vector2(-0.48, 0.84),
				Vector2(-0.96, 0.68),
				Vector2(-0.54, -0.22),
			])
			for p in outer:
				table.append(Vector2(p.x * 0.55, p.y * 0.55 + 0.08))
		"kite":
			# Asymmetric diamond spear / kite lozenge
			outer = PackedVector2Array([
				Vector2(0.0, -1.06),
				Vector2(0.76, -0.22),
				Vector2(0.44, 0.44),
				Vector2(0.0, 1.08),
				Vector2(-0.44, 0.44),
				Vector2(-0.76, -0.22),
			])
			for p in outer:
				table.append(Vector2(p.x * 0.52, p.y * 0.54 - 0.04))
		"cushion":
			# Pillow-rounded antique cushion square
			outer = PackedVector2Array([
				Vector2(-0.52, -0.88),
				Vector2(0.0, -0.96),
				Vector2(0.52, -0.88),
				Vector2(0.88, -0.52),
				Vector2(0.96, 0.0),
				Vector2(0.88, 0.52),
				Vector2(0.52, 0.88),
				Vector2(0.0, 0.96),
				Vector2(-0.52, 0.88),
				Vector2(-0.88, 0.52),
				Vector2(-0.96, 0.0),
				Vector2(-0.88, -0.52),
			])
			for p in outer:
				table.append(p * 0.58)
		"starburst":
			# Radiant 8-pointed imperial celestial star cut
			for i in range(16):
				var a: float = -PI * 0.5 + float(i) * (TAU / 16.0)
				var r_out: float = 1.08 if i % 2 == 0 else 0.54
				var r_in: float = 0.56 if i % 2 == 0 else 0.34
				outer.append(Vector2(cos(a), sin(a)) * r_out)
				table.append(Vector2(cos(a), sin(a)) * r_in)
		_:
			for i in range(8):
				var a: float = -PI * 0.5 + float(i) * (TAU / 8.0)
				outer.append(Vector2(cos(a), sin(a)))
				table.append(Vector2(cos(a), sin(a)) * 0.56)

	return {"outer": outer, "table": table}


static func _transform_pts(pts: PackedVector2Array, center: Vector2, radius: float, rot: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(center + p.rotated(rot) * radius)
	return out


static func _draw_safe_tri(canvas: CanvasItem, tri: PackedVector2Array, col: Color) -> void:
	if tri.size() != 3:
		return
	var area2: float = absf((tri[1] - tri[0]).cross(tri[2] - tri[0]))
	if area2 > 0.05:
		canvas.draw_colored_polygon(tri, col)


static func _close_loop(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array(pts)
	if pts.size() > 0:
		out.append(pts[0])
	return out
