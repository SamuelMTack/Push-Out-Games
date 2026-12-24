class_name PieceRenderer
extends RefCounted
## 4K Procedural Sculpted Gothic Chess Piece & RPG Status Renderer for Crownfall RPG Chess.
## Draws all 6 chess classes for Ivory Order and Obsidian Court with class auras (Lv 3-5),
## hexagonal 1-Hit Shield barriers, icy Stun overlays, ability-ready glints, level badges, and XP bars.


static func draw_piece(
	canvas: CanvasItem,
	center: Vector2,
	tile_size: float,
	piece: Dictionary,
	time_sec: float,
	show_hud: bool = true,
	alpha: float = 1.0
) -> void:
	if tile_size <= 8.0 or alpha <= 0.01:
		return

	var side: int = int(piece["side"])
	var ptype: String = String(piece["type"])
	var lv: int = int(piece["level"])
	var shielded: bool = bool(piece["shielded"])
	var stunned: int = int(piece["stunned"])
	var cd: int = int(piece["cd"])
	var cdef: Dictionary = RpgData.get_class_def(ptype)
	var class_col: Color = cdef["color"]

	var is_white: bool = (side == RpgData.SIDE_WHITE)
	var fill_main: Color = Color("#F5EFE2") if is_white else Color("#2C243E")
	var fill_shade: Color = Color("#D6C6A8") if is_white else Color("#181226")
	var trim_col: Color = Color("#E0B14C") if is_white else Color("#E84D6B")
	var outline_col: Color = Color("#342416") if is_white else Color("#0B0812")
	var gem_col: Color = class_col if is_white else class_col.lerp(Color("#FF4A6E"), 0.35)

	var s: float = tile_size * 0.42
	var base_c := center + Vector2(0.0, -tile_size * 0.04 if show_hud else 0.0)

	# 1. Lv 3-5 RPG Hero Aura Ring beneath the piece
	if lv >= 3:
		var pulse: float = 0.86 + 0.14 * sin(time_sec * 3.4 + float(int(piece["id"])))
		var aura_col: Color = UiTheme.ACCENT_CYAN if lv == 3 else (UiTheme.ACCENT_GOLD if lv == 4 else UiTheme.ACCENT_PURPLE)
		canvas.draw_circle(base_c + Vector2(0.0, s * 0.14), s * 1.02 * pulse, Color(aura_col.r, aura_col.g, aura_col.b, 0.15 * alpha))
		canvas.draw_arc(base_c + Vector2(0.0, s * 0.14), s * 0.94, 0.0, TAU, 32, Color(aura_col.r, aura_col.g, aura_col.b, 0.55 * alpha), maxf(1.5, tile_size * 0.025), true)
		if lv >= 5:
			canvas.draw_arc(base_c + Vector2(0.0, s * 0.14), s * 1.06, time_sec * 1.4, time_sec * 1.4 + PI * 1.35, 24, Color(1.0, 0.86, 0.38, 0.72 * alpha), maxf(1.5, tile_size * 0.025), true)

	# 2. Ground Shadow
	var sh_pts := _ellipse_pts(base_c + Vector2(0.0, s * 0.78), s * 0.76, s * 0.22, 18)
	canvas.draw_colored_polygon(sh_pts, Color(0.02, 0.01, 0.04, 0.44 * alpha))

	# 3. Sculpted Chess Class Silhouette
	var fm := Color(fill_main.r, fill_main.g, fill_main.b, alpha)
	var fs := Color(fill_shade.r, fill_shade.g, fill_shade.b, alpha)
	var tr := Color(trim_col.r, trim_col.g, trim_col.b, alpha)
	var ol := Color(outline_col.r, outline_col.g, outline_col.b, alpha)
	var gm := Color(gem_col.r, gem_col.g, gem_col.b, alpha)
	var lw: float = maxf(1.4, tile_size * 0.028)

	match ptype:
		RpgData.TYPE_PAWN:
			_draw_pawn(canvas, base_c, s, fm, fs, tr, ol, gm, lw)
		RpgData.TYPE_KNIGHT:
			_draw_knight(canvas, base_c, s, fm, fs, tr, ol, gm, lw, is_white)
		RpgData.TYPE_BISHOP:
			_draw_bishop(canvas, base_c, s, fm, fs, tr, ol, gm, lw)
		RpgData.TYPE_ROOK:
			_draw_rook(canvas, base_c, s, fm, fs, tr, ol, gm, lw)
		RpgData.TYPE_QUEEN:
			_draw_queen(canvas, base_c, s, fm, fs, tr, ol, gm, lw)
		RpgData.TYPE_KING:
			_draw_king(canvas, base_c, s, fm, fs, tr, ol, gm, lw)

	# 4. 1-Hit Arcane / Iron Shield Hexagonal Ward
	if shielded:
		var hex := PackedVector2Array()
		var hex_r: float = s * 1.06
		var rot: float = sin(time_sec * 1.8) * 0.08
		for k in range(6):
			var a: float = rot - PI * 0.5 + float(k) * (TAU / 6.0)
			hex.append(base_c + Vector2(cos(a), sin(a)) * hex_r)
		var hex_closed := PackedVector2Array(hex)
		hex_closed.append(hex[0])
		canvas.draw_colored_polygon(hex, Color(0.36, 0.90, 1.0, 0.14 * alpha))
		canvas.draw_polyline(hex_closed, Color(0.48, 0.95, 1.0, 0.88 * alpha), maxf(1.8, tile_size * 0.032), true)

	# 5. Stunned Frost Overlay
	if stunned > 0:
		canvas.draw_circle(base_c, s * 0.85, Color(0.42, 0.82, 1.0, 0.28 * alpha))
		canvas.draw_line(base_c + Vector2(-s * 0.55, -s * 0.55), base_c + Vector2(s * 0.55, s * 0.55), Color(0.75, 0.96, 1.0, 0.85 * alpha), maxf(1.6, tile_size * 0.03), true)
		canvas.draw_line(base_c + Vector2(s * 0.55, -s * 0.55), base_c + Vector2(-s * 0.55, s * 0.55), Color(0.75, 0.96, 1.0, 0.85 * alpha), maxf(1.6, tile_size * 0.03), true)

	if not show_hud:
		return

	# 6. Ability-Ready Glint Pip (top-right corner of tile)
	if cd == 0 and stunned == 0:
		var pip_pos := center + Vector2(tile_size * 0.34, -tile_size * 0.34)
		var pr: float = maxf(3.2, tile_size * 0.068)
		var pip_poly := PackedVector2Array([
			pip_pos + Vector2(0.0, -pr),
			pip_pos + Vector2(pr, 0.0),
			pip_pos + Vector2(0.0, pr),
			pip_pos + Vector2(-pr, 0.0),
		])
		canvas.draw_circle(pip_pos, pr * 1.45, Color(class_col.r, class_col.g, class_col.b, 0.28 * alpha))
		canvas.draw_colored_polygon(pip_poly, Color(class_col.r, class_col.g, class_col.b, 0.95 * alpha))

	# 7. Level Badge (top-left) & Mini XP Progress Bar (bottom of tile)
	var font: Font = ThemeDB.fallback_font
	var badge_r := Rect2(center.x - tile_size * 0.44, center.y - tile_size * 0.44, tile_size * 0.32, tile_size * 0.21)
	var badge_bg: Color = Color(0.08, 0.06, 0.14, 0.88 * alpha)
	var badge_border: Color = UiTheme.ACCENT_GOLD if lv >= 4 else (UiTheme.ACCENT_CYAN if lv >= 3 else UiTheme.BORDER_SLATE)
	canvas.draw_rect(badge_r, badge_bg, true)
	canvas.draw_rect(badge_r, Color(badge_border.r, badge_border.g, badge_border.b, 0.90 * alpha), false, 1.2)
	var fsz: int = maxi(9, int(tile_size * 0.155))
	var lv_txt: String = "L%d" % lv
	var tsz: Vector2 = font.get_string_size(lv_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
	canvas.draw_string(
		font,
		Vector2(badge_r.position.x + (badge_r.size.x - tsz.x) * 0.5, badge_r.position.y + badge_r.size.y * 0.78),
		lv_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz,
		Color(badge_border.r, badge_border.g, badge_border.b, alpha) if lv >= 3 else Color(0.95, 0.92, 0.88, alpha)
	)

	# Mini XP bar along bottom edge
	var xp_prog: Dictionary = RpgData.xp_progress(int(piece["xp"]))
	var bar_w: float = tile_size * 0.76
	var bar_h: float = maxf(3.5, tile_size * 0.065)
	var bar_r := Rect2(center.x - bar_w * 0.5, center.y + tile_size * 0.37, bar_w, bar_h)
	canvas.draw_rect(bar_r, Color(0.06, 0.04, 0.10, 0.85 * alpha), true)
	var fill_col: Color = UiTheme.ACCENT_PURPLE if bool(xp_prog["maxed"]) else UiTheme.ACCENT_GOLD
	canvas.draw_rect(Rect2(bar_r.position.x, bar_r.position.y, bar_w * float(xp_prog["ratio"]), bar_h), Color(fill_col.r, fill_col.g, fill_col.b, 0.95 * alpha), true)
	canvas.draw_rect(bar_r, Color(0.45, 0.38, 0.58, 0.70 * alpha), false, 1.0)


static func _draw_pedestal(canvas: CanvasItem, c: Vector2, s: float, w_scale: float, fm: Color, fs: Color, tr: Color, ol: Color, lw: float) -> void:
	var base := PackedVector2Array([
		c + Vector2(-s * 0.66 * w_scale, s * 0.78),
		c + Vector2(s * 0.66 * w_scale, s * 0.78),
		c + Vector2(s * 0.54 * w_scale, s * 0.52),
		c + Vector2(-s * 0.54 * w_scale, s * 0.52),
	])
	canvas.draw_colored_polygon(base, fs)
	canvas.draw_polyline(_close(base), ol, lw, true)
	canvas.draw_line(c + Vector2(-s * 0.50 * w_scale, s * 0.56), c + Vector2(s * 0.50 * w_scale, s * 0.56), tr, maxf(1.5, lw * 1.1), true)


static func _draw_pawn(canvas: CanvasItem, c: Vector2, s: float, fm: Color, fs: Color, tr: Color, ol: Color, gm: Color, lw: float) -> void:
	_draw_pedestal(canvas, c, s, 0.88, fm, fs, tr, ol, lw)
	var body := PackedVector2Array([
		c + Vector2(-s * 0.40, s * 0.54),
		c + Vector2(s * 0.40, s * 0.54),
		c + Vector2(s * 0.24, -s * 0.10),
		c + Vector2(-s * 0.24, -s * 0.10),
	])
	canvas.draw_colored_polygon(body, fm)
	canvas.draw_polyline(_close(body), ol, lw, true)
	# Vanguard Shield Emblem on chest
	var sh := PackedVector2Array([
		c + Vector2(0.0, s * 0.02),
		c + Vector2(s * 0.22, s * 0.14),
		c + Vector2(s * 0.16, s * 0.40),
		c + Vector2(0.0, s * 0.50),
		c + Vector2(-s * 0.16, s * 0.40),
		c + Vector2(-s * 0.22, s * 0.14),
	])
	canvas.draw_colored_polygon(sh, fs)
	canvas.draw_polyline(_close(sh), tr, maxf(1.2, lw * 0.8), true)
	# Helmet Head
	canvas.draw_circle(c + Vector2(0.0, -s * 0.36), s * 0.32, fm)
	canvas.draw_arc(c + Vector2(0.0, -s * 0.36), s * 0.32, 0.0, TAU, 20, ol, lw, true)
	canvas.draw_circle(c + Vector2(0.0, -s * 0.36), s * 0.11, gm)


static func _draw_knight(canvas: CanvasItem, c: Vector2, s: float, fm: Color, fs: Color, tr: Color, ol: Color, gm: Color, lw: float, face_right: bool) -> void:
	_draw_pedestal(canvas, c, s, 0.96, fm, fs, tr, ol, lw)
	var f: float = 1.0 if face_right else -1.0
	var horse := PackedVector2Array([
		c + Vector2(-s * 0.44 * f, s * 0.54),
		c + Vector2(s * 0.46 * f, s * 0.54),
		c + Vector2(s * 0.32 * f, s * 0.05),
		c + Vector2(s * 0.62 * f, -s * 0.16),
		c + Vector2(s * 0.58 * f, -s * 0.38),
		c + Vector2(s * 0.18 * f, -s * 0.62),
		c + Vector2(s * 0.02 * f, -s * 0.86),
		c + Vector2(-s * 0.18 * f, -s * 0.64),
		c + Vector2(-s * 0.48 * f, -s * 0.36),
		c + Vector2(-s * 0.52 * f, s * 0.14),
	])
	canvas.draw_colored_polygon(horse, fm)
	canvas.draw_polyline(_close(horse), ol, lw, true)
	# Armored Mane Crest
	var mane := PackedVector2Array([
		c + Vector2(-s * 0.18 * f, -s * 0.60),
		c + Vector2(-s * 0.46 * f, -s * 0.34),
		c + Vector2(-s * 0.48 * f, s * 0.14),
		c + Vector2(-s * 0.24 * f, s * 0.08),
		c + Vector2(-s * 0.24 * f, -s * 0.32),
	])
	canvas.draw_colored_polygon(mane, fs)
	canvas.draw_polyline(_close(mane), tr, maxf(1.2, lw * 0.75), true)
	# Glowing Warhorse Eye
	canvas.draw_circle(c + Vector2(s * 0.24 * f, -s * 0.36), s * 0.09, gm)


static func _draw_bishop(canvas: CanvasItem, c: Vector2, s: float, fm: Color, fs: Color, tr: Color, ol: Color, gm: Color, lw: float) -> void:
	_draw_pedestal(canvas, c, s, 0.94, fm, fs, tr, ol, lw)
	var robe := PackedVector2Array([
		c + Vector2(-s * 0.44, s * 0.54),
		c + Vector2(s * 0.44, s * 0.54),
		c + Vector2(s * 0.26, -s * 0.04),
		c + Vector2(-s * 0.26, -s * 0.04),
	])
	canvas.draw_colored_polygon(robe, fm)
	canvas.draw_polyline(_close(robe), ol, lw, true)
	# Gothic Mitre Crown
	var mitre := PackedVector2Array([
		c + Vector2(0.0, -s * 0.86),
		c + Vector2(s * 0.38, -s * 0.34),
		c + Vector2(s * 0.26, -s * 0.02),
		c + Vector2(-s * 0.26, -s * 0.02),
		c + Vector2(-s * 0.38, -s * 0.34),
	])
	canvas.draw_colored_polygon(mitre, fm)
	canvas.draw_polyline(_close(mitre), ol, lw, true)
	# Diagonal Cleft & Arcane Orb
	canvas.draw_line(c + Vector2(-s * 0.16, -s * 0.46), c + Vector2(s * 0.22, -s * 0.18), ol, maxf(1.6, lw * 1.05), true)
	canvas.draw_circle(c + Vector2(0.0, -s * 0.88), s * 0.13, gm)
	canvas.draw_line(c + Vector2(-s * 0.26, -s * 0.02), c + Vector2(s * 0.26, -s * 0.02), tr, maxf(1.6, lw), true)


static func _draw_rook(canvas: CanvasItem, c: Vector2, s: float, fm: Color, fs: Color, tr: Color, ol: Color, gm: Color, lw: float) -> void:
	_draw_pedestal(canvas, c, s, 1.0, fm, fs, tr, ol, lw)
	var tower := PackedVector2Array([
		c + Vector2(-s * 0.48, s * 0.54),
		c + Vector2(s * 0.48, s * 0.54),
		c + Vector2(s * 0.38, -s * 0.36),
		c + Vector2(s * 0.52, -s * 0.48),
		c + Vector2(s * 0.52, -s * 0.80),
		c + Vector2(s * 0.28, -s * 0.80),
		c + Vector2(s * 0.28, -s * 0.62),
		c + Vector2(s * 0.12, -s * 0.62),
		c + Vector2(s * 0.12, -s * 0.80),
		c + Vector2(-s * 0.12, -s * 0.80),
		c + Vector2(-s * 0.12, -s * 0.62),
		c + Vector2(-s * 0.28, -s * 0.62),
		c + Vector2(-s * 0.28, -s * 0.80),
		c + Vector2(-s * 0.52, -s * 0.80),
		c + Vector2(-s * 0.52, -s * 0.48),
		c + Vector2(-s * 0.38, -s * 0.36),
	])
	canvas.draw_colored_polygon(tower, fm)
	canvas.draw_polyline(_close(tower), ol, lw, true)
	canvas.draw_line(c + Vector2(-s * 0.38, -s * 0.34), c + Vector2(s * 0.38, -s * 0.34), tr, maxf(1.6, lw), true)
	# Glowing Fortress Embrasure Slit
	canvas.draw_rect(Rect2(c.x - s * 0.11, c.y - s * 0.14, s * 0.22, s * 0.42), fs, true)
	canvas.draw_rect(Rect2(c.x - s * 0.06, c.y - s * 0.08, s * 0.12, s * 0.28), gm, true)


static func _draw_queen(canvas: CanvasItem, c: Vector2, s: float, fm: Color, fs: Color, tr: Color, ol: Color, gm: Color, lw: float) -> void:
	_draw_pedestal(canvas, c, s, 1.02, fm, fs, tr, ol, lw)
	var gown := PackedVector2Array([
		c + Vector2(-s * 0.50, s * 0.54),
		c + Vector2(s * 0.50, s * 0.54),
		c + Vector2(s * 0.34, -s * 0.14),
		c + Vector2(s * 0.62, -s * 0.66),
		c + Vector2(s * 0.28, -s * 0.34),
		c + Vector2(0.0, -s * 0.86),
		c + Vector2(-s * 0.28, -s * 0.34),
		c + Vector2(-s * 0.62, -s * 0.66),
		c + Vector2(-s * 0.34, -s * 0.14),
	])
	canvas.draw_colored_polygon(gown, fm)
	canvas.draw_polyline(_close(gown), ol, lw, true)
	# Crown Jewels on spires
	for pt in [Vector2(-s * 0.62, -s * 0.68), Vector2(0.0, -s * 0.88), Vector2(s * 0.62, -s * 0.68)]:
		canvas.draw_circle(c + pt, s * 0.11, tr)
	canvas.draw_line(c + Vector2(-s * 0.34, -s * 0.12), c + Vector2(s * 0.34, -s * 0.12), tr, maxf(1.8, lw * 1.1), true)
	# Starlight Core Gem
	var gem := PackedVector2Array([
		c + Vector2(0.0, -s * 0.04),
		c + Vector2(s * 0.18, s * 0.18),
		c + Vector2(0.0, s * 0.40),
		c + Vector2(-s * 0.18, s * 0.18),
	])
	canvas.draw_colored_polygon(gem, gm)
	canvas.draw_polyline(_close(gem), tr, maxf(1.2, lw * 0.75), true)


static func _draw_king(canvas: CanvasItem, c: Vector2, s: float, fm: Color, fs: Color, tr: Color, ol: Color, gm: Color, lw: float) -> void:
	_draw_pedestal(canvas, c, s, 1.05, fm, fs, tr, ol, lw)
	var body := PackedVector2Array([
		c + Vector2(-s * 0.52, s * 0.54),
		c + Vector2(s * 0.52, s * 0.54),
		c + Vector2(s * 0.44, -s * 0.08),
		c + Vector2(s * 0.56, -s * 0.46),
		c + Vector2(s * 0.24, -s * 0.56),
		c + Vector2(0.0, -s * 0.42),
		c + Vector2(-s * 0.24, -s * 0.56),
		c + Vector2(-s * 0.56, -s * 0.46),
		c + Vector2(-s * 0.44, -s * 0.08),
	])
	canvas.draw_colored_polygon(body, fm)
	canvas.draw_polyline(_close(body), ol, lw, true)
	# Sovereign Crown Cross Finial
	var cross_w: float = maxf(2.4, s * 0.14)
	canvas.draw_line(c + Vector2(0.0, -s * 0.50), c + Vector2(0.0, -s * 0.96), tr, cross_w, true)
	canvas.draw_line(c + Vector2(-s * 0.22, -s * 0.78), c + Vector2(s * 0.22, -s * 0.78), tr, cross_w, true)
	# Royal Band & Heart Gem
	canvas.draw_line(c + Vector2(-s * 0.44, -s * 0.08), c + Vector2(s * 0.44, -s * 0.08), tr, maxf(2.0, lw * 1.2), true)
	canvas.draw_circle(c + Vector2(0.0, s * 0.20), s * 0.18, gm)
	canvas.draw_arc(c + Vector2(0.0, s * 0.20), s * 0.18, 0.0, TAU, 18, tr, maxf(1.2, lw * 0.8), true)


static func _ellipse_pts(center: Vector2, rx: float, ry: float, segs: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segs):
		var a: float = float(i) * (TAU / float(segs))
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


static func _close(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array(pts)
	if pts.size() > 0:
		out.append(pts[0])
	return out
