class_name BoardCanvas
extends Control
## Interactive 4K Tactical RPG Chessboard Renderer & VFX Stage for Crownfall RPG Chess.
## Handles click/hover tile selection, legal move & ability targeting overlays, smooth piece
## animations, radiant spell beams, shockwave rings, particles, and floating XP / Level-Up popups.

signal tile_clicked(sq: Vector2i, right_click: bool)
signal tile_hovered(sq: Vector2i)

var engine: ChessEngine = null
var selected_sq: Vector2i = Vector2i(-1, -1)
var hover_sq: Vector2i = Vector2i(-1, -1)
var ability_mode: bool = false
var legal_moves: Array[Dictionary] = []
var legal_abilities: Array[Dictionary] = []
var flipped: bool = false

var _time: float = 0.0
var _board_rect: Rect2 = Rect2()
var _tile_size: float = 64.0
var _shake: float = 0.0

# Visual FX queues
var _move_anims: Array[Dictionary] = []
var _beams: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _pillars: Array[Dictionary] = []
var _particles: Array[Dictionary] = []
var _popups: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	resized.connect(_recompute_geometry)
	_recompute_geometry()


func _recompute_geometry() -> void:
	var pad: float = 28.0
	var side_len: float = maxf(240.0, minf(size.x - pad * 2.0, size.y - pad * 2.0))
	_tile_size = floor(side_len / 8.0)
	var exact_side: float = _tile_size * 8.0
	var ox: float = floor((size.x - exact_side) * 0.5)
	var oy: float = floor((size.y - exact_side) * 0.5)
	_board_rect = Rect2(ox, oy, exact_side, exact_side)


func sq_to_screen_center(sq: Vector2i) -> Vector2:
	var dx: int = (7 - sq.x) if flipped else sq.x
	var dy: int = (7 - sq.y) if flipped else sq.y
	return _board_rect.position + Vector2((float(dx) + 0.5) * _tile_size, (float(dy) + 0.5) * _tile_size)


func screen_to_sq(pt: Vector2) -> Vector2i:
	if not _board_rect.has_point(pt) or _tile_size <= 1.0:
		return Vector2i(-1, -1)
	var lx: int = clampi(int(floor((pt.x - _board_rect.position.x) / _tile_size)), 0, 7)
	var ly: int = clampi(int(floor((pt.y - _board_rect.position.y) / _tile_size)), 0, 7)
	return Vector2i(7 - lx, 7 - ly) if flipped else Vector2i(lx, ly)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var sq: Vector2i = screen_to_sq(event.position)
		if sq != hover_sq:
			hover_sq = sq
			tile_hovered.emit(sq)
	elif event is InputEventMouseButton and event.pressed:
		var sq: Vector2i = screen_to_sq(event.position)
		if event.button_index == MOUSE_BUTTON_LEFT:
			tile_clicked.emit(sq, false)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			tile_clicked.emit(sq, true)
			accept_event()


func trigger_action_vfx(events: Array[Dictionary]) -> void:
	var low_vfx: bool = GameSettings.reduce_vfx
	for ev in events:
		var etype: String = String(ev.get("type", ""))
		match etype:
			"move":
				var f: Vector2i = ev["from"]
				var t: Vector2i = ev["to"]
				var piece: Variant = engine.get_piece(t) if engine != null else null
				var p_id: int = int(piece["id"]) if piece != null else -1
				_move_anims.append({
					"id": p_id, "from": f, "to": t, "age": 0.0, "dur": 0.20,
					"arc": 0.35 if (piece != null and String(piece["type"]) == RpgData.TYPE_KNIGHT) else 0.0,
				})
				if bool(ev.get("capture", false)):
					_spawn_ring(t, UiTheme.ACCENT_CRIMSON, _tile_size * 0.95)
					_spawn_particles(t, UiTheme.ACCENT_GOLD, 16 if not low_vfx else 6)
					if not low_vfx:
						_shake = maxf(_shake, 0.55)
			"ability":
				var ab: String = String(ev["ability"])
				var f: Vector2i = ev["from"]
				var t: Vector2i = ev["to"]
				var col: Color = ev.get("color", UiTheme.ACCENT_PURPLE)
				var piece: Variant = engine.get_piece(t) if engine != null else null
				if piece != null and f != t and ab in ["pawn_bash", "knight_trample", "queen_blink", "rook_swap"]:
					_move_anims.append({
						"id": int(piece["id"]), "from": f, "to": t, "age": 0.0, "dur": 0.24,
						"arc": 0.60 if ab in ["knight_trample", "queen_blink"] else 0.15,
					})
				if f != t:
					_beams.append({"from": f, "to": t, "col": col, "age": 0.0, "life": 0.42})
				_spawn_ring(t, col, _tile_size * (1.8 if ab in ["king_rally", "queen_blink", "knight_trample"] else 1.1))
				_spawn_particles(t, col, 22 if not low_vfx else 8)
				if not low_vfx:
					_shake = maxf(_shake, 0.75)
			"shield_break":
				var p: Vector2i = ev["pos"]
				_spawn_ring(p, UiTheme.ACCENT_CYAN, _tile_size * 1.15)
				_spawn_particles(p, UiTheme.ACCENT_CYAN, 18 if not low_vfx else 6)
				_spawn_popup(p, "SHIELD BROKEN!", UiTheme.ACCENT_CYAN, 13)
			"shield_gain":
				var p: Vector2i = ev["pos"]
				_spawn_ring(p, UiTheme.ACCENT_CYAN, _tile_size * 0.90)
				_spawn_popup(p, "+SHIELD", UiTheme.ACCENT_CYAN, 12)
			"stun":
				var p: Vector2i = ev["pos"]
				_spawn_ring(p, Color("#7AE8FF"), _tile_size * 0.85)
				_spawn_popup(p, "STUNNED!", Color("#7AE8FF"), 12)
			"rally_buff":
				var p: Vector2i = ev["pos"]
				_spawn_ring(p, UiTheme.ACCENT_GOLD, _tile_size * 0.85)
				_spawn_popup(p, "CD RESET!", UiTheme.ACCENT_GOLD, 11)
			"xp":
				var p: Vector2i = ev["pos"]
				_spawn_popup(p, "+%d XP" % int(ev["amount"]), UiTheme.ACCENT_GOLD, 13)
			"level_up":
				var p: Vector2i = ev["pos"]
				_pillars.append({"pos": p, "col": UiTheme.ACCENT_GOLD, "age": 0.0, "life": 1.05})
				_spawn_ring(p, UiTheme.ACCENT_GOLD, _tile_size * 1.45)
				_spawn_particles(p, UiTheme.ACCENT_GOLD, 24 if not low_vfx else 8)
				_spawn_popup(p, "LEVEL %d!" % int(ev["level"]), UiTheme.ACCENT_GOLD, 16)
			"promote":
				var p: Vector2i = ev["pos"]
				_pillars.append({"pos": p, "col": UiTheme.ACCENT_PURPLE, "age": 0.0, "life": 1.15})
				_spawn_popup(p, "PROMOTED!", UiTheme.ACCENT_PURPLE, 15)
			"check":
				var p: Vector2i = ev["pos"]
				_spawn_ring(p, UiTheme.ACCENT_CRIMSON, _tile_size * 1.50)
				_spawn_popup(p, "CHECK!", UiTheme.ACCENT_CRIMSON, 17)
				if not low_vfx:
					_shake = maxf(_shake, 0.70)


func _spawn_ring(sq: Vector2i, col: Color, max_r: float) -> void:
	_rings.append({"pos": sq, "col": col, "max_r": max_r, "age": 0.0, "life": 0.48})


func _spawn_particles(sq: Vector2i, col: Color, count: int) -> void:
	var c: Vector2 = sq_to_screen_center(sq)
	for _i in range(count):
		var a: float = randf() * TAU
		var sp: float = randf_range(45.0, 190.0)
		_particles.append({
			"pos": c,
			"vel": Vector2(cos(a), sin(a)) * sp,
			"col": col.lightened(randf_range(-0.1, 0.25)),
			"r": randf_range(2.2, 5.0),
			"age": 0.0,
			"life": randf_range(0.32, 0.65),
		})


func _spawn_popup(sq: Vector2i, text: String, col: Color, fsz: int) -> void:
	var jitter_y: float = float(_popups.size() % 3) * -14.0
	_popups.append({
		"pos": sq_to_screen_center(sq) + Vector2(randf_range(-10.0, 10.0), -_tile_size * 0.30 + jitter_y),
		"text": text,
		"col": col,
		"size": fsz,
		"age": 0.0,
		"life": 1.18,
	})


func _process(delta: float) -> void:
	_time += delta
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 4.5)

	for i in range(_move_anims.size() - 1, -1, -1):
		_move_anims[i]["age"] = float(_move_anims[i]["age"]) + delta
		if float(_move_anims[i]["age"]) >= float(_move_anims[i]["dur"]):
			_move_anims.remove_at(i)

	for i in range(_beams.size() - 1, -1, -1):
		_beams[i]["age"] = float(_beams[i]["age"]) + delta
		if float(_beams[i]["age"]) >= float(_beams[i]["life"]):
			_beams.remove_at(i)

	for i in range(_rings.size() - 1, -1, -1):
		_rings[i]["age"] = float(_rings[i]["age"]) + delta
		if float(_rings[i]["age"]) >= float(_rings[i]["life"]):
			_rings.remove_at(i)

	for i in range(_pillars.size() - 1, -1, -1):
		_pillars[i]["age"] = float(_pillars[i]["age"]) + delta
		if float(_pillars[i]["age"]) >= float(_pillars[i]["life"]):
			_pillars.remove_at(i)

	for i in range(_particles.size() - 1, -1, -1):
		var pt: Dictionary = _particles[i]
		pt["age"] = float(pt["age"]) + delta
		pt["pos"] = (pt["pos"] as Vector2) + (pt["vel"] as Vector2) * delta
		pt["vel"] = (pt["vel"] as Vector2) * pow(0.08, delta)
		if float(pt["age"]) >= float(pt["life"]):
			_particles.remove_at(i)

	for i in range(_popups.size() - 1, -1, -1):
		var pp: Dictionary = _popups[i]
		pp["age"] = float(pp["age"]) + delta
		pp["pos"] = (pp["pos"] as Vector2) + Vector2(0.0, -30.0 * delta)
		if float(pp["age"]) >= float(pp["life"]):
			_popups.remove_at(i)

	queue_redraw()


func _draw() -> void:
	if _board_rect.size.x <= 10.0 or engine == null:
		return

	var shake_off := Vector2.ZERO
	if _shake > 0.01 and not GameSettings.reduce_vfx:
		shake_off = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * (_shake * 7.0)

	var ox: float = _board_rect.position.x + shake_off.x
	var oy: float = _board_rect.position.y + shake_off.y
	var bsize: float = _board_rect.size.x
	var ts: float = _tile_size

	# 1. Ornate Outer Gilded Frame & Drop Shadow
	draw_rect(Rect2(ox - 16.0, oy - 16.0, bsize + 32.0, bsize + 32.0), Color(0.04, 0.03, 0.07, 0.92), true)
	draw_rect(Rect2(ox - 14.0, oy - 14.0, bsize + 28.0, bsize + 28.0), Color("#1A1328"), true)
	draw_rect(Rect2(ox - 14.0, oy - 14.0, bsize + 28.0, bsize + 28.0), UiTheme.BORDER_GOLD, false, 2.5)
	draw_rect(Rect2(ox - 4.0, oy - 4.0, bsize + 8.0, bsize + 8.0), UiTheme.BORDER_BRONZE, false, 1.5)

	# 2. 8x8 Marble & Slate Tiles
	var light_col := Color("#D8CCB8")
	var dark_col := Color("#4B3F5E")
	var white_king_chk := engine.find_king(RpgData.SIDE_WHITE) if engine.is_in_check(RpgData.SIDE_WHITE) else Vector2i(-1, -1)
	var black_king_chk := engine.find_king(RpgData.SIDE_BLACK) if engine.is_in_check(RpgData.SIDE_BLACK) else Vector2i(-1, -1)

	for y in range(8):
		for x in range(8):
			var sq := Vector2i(x, y)
			var dx: int = (7 - x) if flipped else x
			var dy: int = (7 - y) if flipped else y
			var r := Rect2(ox + float(dx) * ts, oy + float(dy) * ts, ts, ts)
			var is_light: bool = ((x + y) % 2) == 0
			draw_rect(r, light_col if is_light else dark_col, true)

			# Last move warm gold wash
			if sq == engine.last_from or sq == engine.last_to:
				draw_rect(r, Color(0.95, 0.78, 0.25, 0.30), true)

			# Selected tile highlight
			if sq == selected_sq:
				var sel_col: Color = Color(0.78, 0.36, 1.0, 0.44) if ability_mode else Color(0.35, 0.88, 0.98, 0.38)
				draw_rect(r, sel_col, true)
				draw_rect(r, UiTheme.ACCENT_PURPLE if ability_mode else UiTheme.ACCENT_CYAN, false, 3.0)

			# King in Check crimson glow
			if sq == white_king_chk or sq == black_king_chk:
				var cp: float = 0.40 + 0.22 * sin(_time * 7.0)
				draw_rect(r, Color(0.98, 0.16, 0.26, cp), true)

			# Subtle hover outline
			if sq == hover_sq:
				draw_rect(r, Color(1.0, 0.96, 0.82, 0.28), false, 2.0)

	# 3. Coordinate Labels along borders
	var font: Font = ThemeDB.fallback_font
	var cfsz: int = maxi(10, int(ts * 0.17))
	var files := "abcdefgh"
	for i in range(8):
		var fx: int = (7 - i) if flipped else i
		var ry: int = (7 - i) if flipped else i
		draw_string(font, Vector2(ox + (float(i) + 0.44) * ts, oy + bsize + 12.0), files[fx], HORIZONTAL_ALIGNMENT_LEFT, -1, cfsz, UiTheme.TEXT_SOFT)
		draw_string(font, Vector2(ox - 11.0, oy + (float(i) + 0.58) * ts), str(8 - ry), HORIZONTAL_ALIGNMENT_LEFT, -1, cfsz, UiTheme.TEXT_SOFT)

	# 4. Target Highlights (Either Standard Legal Moves OR RPG Ability Targets)
	if not ability_mode:
		for mv in legal_moves:
			var dst: Vector2i = mv["to"]
			var c: Vector2 = sq_to_screen_center(dst) + shake_off
			if bool(mv.get("capture", false)):
				draw_arc(c, ts * 0.43, 0.0, TAU, 28, Color(0.98, 0.30, 0.40, 0.88), maxf(3.0, ts * 0.065), true)
			elif bool(mv.get("flank", false)) or String(mv.get("castle", "")) != "":
				draw_circle(c, ts * 0.17, Color(1.0, 0.84, 0.32, 0.85))
				draw_arc(c, ts * 0.26, 0.0, TAU, 20, Color(1.0, 0.84, 0.32, 0.65), 2.0, true)
			else:
				draw_circle(c, ts * 0.145, Color(0.16, 0.12, 0.24, 0.52))
				draw_circle(c, ts * 0.105, Color(0.45, 0.94, 0.72, 0.78))
	else:
		var pulse: float = 0.85 + 0.15 * sin(_time * 6.0)
		for ab in legal_abilities:
			var dst: Vector2i = ab["to"]
			var ab_id: String = String(ab["ability"])
			var col: Color = UiTheme.ACCENT_CYAN if ab_id in ["bishop_ward", "rook_swap"] else (UiTheme.ACCENT_GOLD if ab_id == "king_rally" else UiTheme.ACCENT_PURPLE)
			var c: Vector2 = sq_to_screen_center(dst) + shake_off
			var r := Rect2(c.x - ts * 0.48, c.y - ts * 0.48, ts * 0.96, ts * 0.96)
			draw_rect(r, Color(col.r, col.g, col.b, 0.26 * pulse), true)
			draw_rect(r, Color(col.r, col.g, col.b, 0.92), false, 2.6)
			# Draw targeting preview arc when hovering an ability target
			if dst == hover_sq and selected_sq.x >= 0 and dst != selected_sq:
				var src_c: Vector2 = sq_to_screen_center(selected_sq) + shake_off
				draw_line(src_c, c, Color(col.r, col.g, col.b, 0.75), 3.0, true)

	# 5. Render All Pieces (interpolated cleanly if animating!)
	var anim_by_id: Dictionary = {}
	for an in _move_anims:
		anim_by_id[int(an["id"])] = an

	for y in range(8):
		for x in range(8):
			var sq := Vector2i(x, y)
			var piece: Variant = engine.get_piece(sq)
			if piece == null:
				continue
			var draw_c: Vector2 = sq_to_screen_center(sq) + shake_off
			var pid: int = int(piece["id"])
			if anim_by_id.has(pid):
				var an: Dictionary = anim_by_id[pid]
				var t: float = clampf(float(an["age"]) / maxf(0.01, float(an["dur"])), 0.0, 1.0)
				var ease_t: float = 1.0 - pow(1.0 - t, 3.0)
				var fc: Vector2 = sq_to_screen_center(an["from"]) + shake_off
				var tc: Vector2 = sq_to_screen_center(an["to"]) + shake_off
				draw_c = fc.lerp(tc, ease_t)
				var arc_h: float = float(an["arc"]) * ts * sin(t * PI)
				draw_c.y -= arc_h
			PieceRenderer.draw_piece(self, draw_c, ts, piece, _time, true, 1.0)

	# 6. Level-Up Light Pillars
	for pl in _pillars:
		var t: float = clampf(float(pl["age"]) / float(pl["life"]), 0.0, 1.0)
		var a: float = (1.0 - t) * 0.55
		var c: Vector2 = sq_to_screen_center(pl["pos"]) + shake_off
		var col: Color = pl["col"]
		var w: float = ts * (0.45 + 0.35 * sin(t * PI))
		draw_rect(Rect2(c.x - w * 0.5, oy, w, (c.y - oy) + ts * 0.4), Color(col.r, col.g, col.b, a), true)

	# 7. Spell Beams
	for bm in _beams:
		var t: float = clampf(float(bm["age"]) / float(bm["life"]), 0.0, 1.0)
		var a: float = 1.0 - t
		var p0: Vector2 = sq_to_screen_center(bm["from"]) + shake_off
		var p1: Vector2 = sq_to_screen_center(bm["to"]) + shake_off
		var col: Color = bm["col"]
		draw_line(p0, p1, Color(col.r, col.g, col.b, a * 0.40), 12.0 * a + 2.0, true)
		draw_line(p0, p1, Color(1.0, 1.0, 1.0, a * 0.90), 3.6 * a + 1.0, true)

	# 8. Expanding Shockwave Rings
	for rg in _rings:
		var t: float = clampf(float(rg["age"]) / float(rg["life"]), 0.0, 1.0)
		var c: Vector2 = sq_to_screen_center(rg["pos"]) + shake_off
		var col: Color = rg["col"]
		var rad: float = lerpf(ts * 0.18, float(rg["max_r"]), 1.0 - pow(1.0 - t, 2.0))
		draw_arc(c, rad, 0.0, TAU, 32, Color(col.r, col.g, col.b, (1.0 - t) * 0.88), maxf(1.5, 4.5 * (1.0 - t)), true)

	# 9. Sparks / Particles
	for pt in _particles:
		var t: float = clampf(float(pt["age"]) / float(pt["life"]), 0.0, 1.0)
		var col: Color = pt["col"]
		draw_circle(pt["pos"], float(pt["r"]) * (1.0 - t * 0.6), Color(col.r, col.g, col.b, 1.0 - t))

	# 10. Floating XP / Level-Up / Status Popups
	for pp in _popups:
		var t: float = clampf(float(pp["age"]) / float(pp["life"]), 0.0, 1.0)
		var a: float = 1.0 if t < 0.65 else maxf(0.0, 1.0 - (t - 0.65) / 0.35)
		var col: Color = pp["col"]
		var txt: String = String(pp["text"])
		var fsz: int = int(pp["size"])
		var tsz: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
		var pos: Vector2 = (pp["pos"] as Vector2) - Vector2(tsz.x * 0.5, 0.0)
		draw_string(font, pos + Vector2(1.5, 1.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.03, 0.01, 0.06, a * 0.90))
		draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(col.r, col.g, col.b, a))
