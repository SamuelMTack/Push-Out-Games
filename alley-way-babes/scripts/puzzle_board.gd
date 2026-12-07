class_name PuzzleBoard
extends Node2D
## Manages the jigsaw puzzle tabletop, board frame, ghost guide, piece spawning,
## smart margin scattering, smooth drag-and-drop picking, magnetic snapping,
## sparkle bursts, and victory confetti.

signal level_loaded(level_index: int, total_pieces: int)
signal progress_updated(snapped_count: int, total_pieces: int)
signal level_completed(elapsed_seconds: float, is_new_best: bool)

## Optional override texture for quick standalone scene testing.
## Leave empty during normal play to use `res://config/puzzle_pack.tres`.
@export var standalone_image_override: Texture2D

const HUD_TOP_MARGIN := 70.0
const OUTER_MARGIN := 18.0
const BOARD_FRAME_PAD := 14.0
const COMBO_WINDOW_SEC := 3.8

var level_index: int = 0
var puzzle_texture: Texture2D
var grid_dims: Vector2i = Vector2i(3, 3)
var board_rect: Rect2 = Rect2()
var cell_size: Vector2 = Vector2(100, 100)
var snap_threshold: float = 38.0
var ghost_enabled: bool = true
var input_locked: bool = false

var elapsed_seconds: float = 0.0
var is_timer_running: bool = false
var is_solved: bool = false

var _pieces_layer: Node2D
var _fx_layer: _BoardFxDrawer
var _pieces: Array[PuzzlePiece] = []
var _piece_local_targets: Array[Vector2] = []
var _interior_curves: Array[PackedVector2Array] = []

var _dragged_piece: PuzzlePiece = null
var _drag_offset: Vector2 = Vector2.ZERO
var _hovered_piece: PuzzlePiece = null
var _top_z: int = 10
var _snapped_count: int = 0
var _last_snap_time: float = -10.0
var _snap_combo: int = 0

var _sparks: Array[Dictionary] = []
var _confetti: Array[Dictionary] = []
var _last_viewport_size: Vector2 = Vector2.ZERO


func _ready() -> void:
	_pieces_layer = Node2D.new()
	_pieces_layer.name = "PiecesLayer"
	add_child(_pieces_layer)

	_fx_layer = _BoardFxDrawer.new()
	_fx_layer.name = "FxLayer"
	_fx_layer.z_index = 4090
	_fx_layer.board = self
	add_child(_fx_layer)

	ghost_enabled = GameState.ghost_guide_enabled
	_last_viewport_size = get_viewport_rect().size
	get_viewport().size_changed.connect(_on_viewport_resized)


func _process(delta: float) -> void:
	if is_timer_running and not is_solved and not input_locked:
		elapsed_seconds += delta

	var fx_dirty := false
	if not _sparks.is_empty():
		fx_dirty = true
		for i in range(_sparks.size() - 1, -1, -1):
			var s: Dictionary = _sparks[i]
			s["age"] = float(s["age"]) + delta
			if float(s["age"]) >= float(s["life"]):
				_sparks.remove_at(i)
				continue
			s["pos"] = (s["pos"] as Vector2) + (s["vel"] as Vector2) * delta
			s["vel"] = (s["vel"] as Vector2) * pow(0.08, delta)

	if not _confetti.is_empty():
		fx_dirty = true
		var vp_h := get_viewport_rect().size.y
		for i in range(_confetti.size() - 1, -1, -1):
			var c: Dictionary = _confetti[i]
			c["age"] = float(c["age"]) + delta
			var pos: Vector2 = c["pos"]
			var vel: Vector2 = c["vel"]
			vel.y += 420.0 * delta
			vel.x *= pow(0.65, delta)
			pos += vel * delta
			pos.x += sin(float(c["age"]) * 6.0 + float(c["phase"])) * 36.0 * delta
			c["pos"] = pos
			c["vel"] = vel
			c["rot"] = float(c["rot"]) + float(c["rot_speed"]) * delta
			if float(c["age"]) >= float(c["life"]) or pos.y > vp_h + 40.0:
				_confetti.remove_at(i)

	if fx_dirty:
		_fx_layer.queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and _dragged_piece != null:
		_release_dragged_piece()


func load_level(index: int) -> void:
	_clear_pieces()
	level_index = index
	is_solved = false
	elapsed_seconds = 0.0
	is_timer_running = true
	_snapped_count = 0
	_top_z = 10
	_snap_combo = 0
	_last_snap_time = -10.0
	_sparks.clear()
	_confetti.clear()
	_fx_layer.queue_redraw()

	if standalone_image_override != null:
		puzzle_texture = standalone_image_override
	else:
		puzzle_texture = GameState.get_level_texture(index)

	grid_dims = GameState.get_level_grid(index)
	ghost_enabled = GameState.ghost_guide_enabled

	var vp_size := get_viewport_rect().size
	_last_viewport_size = vp_size
	board_rect = _compute_board_rect(vp_size, puzzle_texture.get_size())

	var layout := JigsawGeometry.build_puzzle_grid(grid_dims.x, grid_dims.y, board_rect.size)
	cell_size = layout["cell_size"] as Vector2
	_interior_curves.assign(layout["interior_curves"])
	snap_threshold = GameState.get_snap_distance(index, cell_size)

	var piece_entries: Array = layout["pieces"]
	for i in range(piece_entries.size()):
		var data: Dictionary = piece_entries[i]
		var piece := PuzzlePiece.new()
		piece.name = "Piece_%d_%d" % [int(data["col"]), int(data["row"])]
		piece.setup(data, puzzle_texture, board_rect.position)
		piece.z_index = _top_z + i
		_pieces_layer.add_child(piece)
		_pieces.append(piece)
		_piece_local_targets.append(data["target_local_pos"] as Vector2)

	_top_z += _pieces.size() + 1
	scatter_loose_pieces(false)

	# Gentle staggered pop-in entrance for loose pieces.
	for i in range(_pieces.size()):
		var delay := minf(float(i) * 0.012, 0.25)
		_pieces[i].play_spawn_animation(delay)

	queue_redraw()
	level_loaded.emit(level_index, _pieces.size())
	progress_updated.emit(0, _pieces.size())


func set_ghost_enabled(enabled: bool) -> void:
	ghost_enabled = enabled
	queue_redraw()


func scatter_loose_pieces(animate: bool = true) -> void:
	var loose: Array[PuzzlePiece] = []
	for p in _pieces:
		if not p.is_locked and p != _dragged_piece:
			loose.append(p)
	if loose.is_empty():
		return

	loose.shuffle()
	var vp := get_viewport_rect().size
	var play_top := HUD_TOP_MARGIN + OUTER_MARGIN
	var play_bottom := vp.y - OUTER_MARGIN
	var play_left := OUTER_MARGIN
	var play_right := vp.x - OUTER_MARGIN

	var frame_outer := board_rect.grow(BOARD_FRAME_PAD + 10.0)

	var left_zone := Rect2(
		Vector2(play_left, play_top),
		Vector2(maxf(0.0, frame_outer.position.x - play_left - 6.0), maxf(0.0, play_bottom - play_top))
	)
	var right_zone := Rect2(
		Vector2(frame_outer.end.x + 6.0, play_top),
		Vector2(maxf(0.0, play_right - frame_outer.end.x - 6.0), maxf(0.0, play_bottom - play_top))
	)
	var bottom_zone := Rect2(
		Vector2(frame_outer.position.x, frame_outer.end.y + 6.0),
		Vector2(frame_outer.size.x, maxf(0.0, play_bottom - frame_outer.end.y - 6.0))
	)

	# Build evenly distributed candidate tray slots across left, right, and (when roomy) bottom zones.
	var zones: Array[Rect2] = []
	if left_zone.size.x >= 56.0 and left_zone.size.y >= 56.0:
		zones.append(left_zone)
	if right_zone.size.x >= 56.0 and right_zone.size.y >= 56.0:
		zones.append(right_zone)
	if bottom_zone.size.y >= maxf(58.0, cell_size.y * 0.55) and loose.size() > 10:
		zones.append(bottom_zone)

	if zones.is_empty():
		zones.append(Rect2(Vector2(play_left + 40.0, play_top + 40.0), vp - Vector2(80.0, play_top + 80.0)))

	# Allocate pieces proportional to zone area so trays look balanced.
	var total_area := 0.0
	for z in zones:
		total_area += maxf(1.0, z.size.x * z.size.y)

	var counts: Array[int] = []
	var assigned := 0
	for zi in range(zones.size()):
		if zi == zones.size() - 1:
			counts.append(loose.size() - assigned)
		else:
			var share := int(round(float(loose.size()) * (zones[zi].size.x * zones[zi].size.y) / total_area))
			share = clampi(share, 0, loose.size() - assigned)
			counts.append(share)
			assigned += share

	var cursor := 0
	for zi in range(zones.size()):
		var cnt := counts[zi]
		if cnt <= 0:
			continue
		var z := zones[zi]
		var aspect := maxf(0.2, z.size.x / maxf(1.0, z.size.y))
		var z_cols := maxi(1, int(round(sqrt(float(cnt) * aspect))))
		var z_rows := maxi(1, int(ceil(float(cnt) / float(z_cols))))
		var slot_w := z.size.x / float(z_cols)
		var slot_h := z.size.y / float(z_rows)

		var slots: Array[Vector2] = []
		for r in range(z_rows):
			for c in range(z_cols):
				var sx := z.position.x + (float(c) + 0.5) * slot_w
				var sy := z.position.y + (float(r) + 0.5) * slot_h
				sx += randf_range(-slot_w * 0.16, slot_w * 0.16)
				sy += randf_range(-slot_h * 0.16, slot_h * 0.16)
				slots.append(Vector2(sx, sy))
		slots.shuffle()

		for k in range(cnt):
			var piece := loose[cursor]
			cursor += 1
			var dest := _clamp_piece_to_viewport(piece, slots[k])
			# Keep slightly clear of its exact snapped target so pieces never start auto-aligned.
			if dest.distance_to(piece.target_position) < snap_threshold * 1.4:
				dest.x = play_left + 60.0 if piece.target_position.x > vp.x * 0.5 else play_right - 60.0
				dest = _clamp_piece_to_viewport(piece, dest)
			if animate:
				piece.move_smoothly_to(dest, randf_range(0.24, 0.36))
			else:
				piece.position = dest

	if animate:
		SfxPlayer.play_scatter()


func get_total_pieces() -> int:
	return _pieces.size()


func get_snapped_count() -> int:
	return _snapped_count


func _unhandled_input(event: InputEvent) -> void:
	if input_locked or is_solved:
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var board_pt := to_local(get_global_mouse_position())
			var picked := _pick_top_loose_piece(board_pt)
			if picked != null:
				_begin_drag(picked, board_pt)
				get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if _dragged_piece != null:
		if event is InputEventMouseMotion:
			var board_pt := to_local(get_global_mouse_position())
			_dragged_piece.position = _clamp_piece_to_viewport(_dragged_piece, board_pt + _drag_offset)
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
				_release_dragged_piece()
				get_viewport().set_input_as_handled()
				return
	elif not input_locked and not is_solved and event is InputEventMouseMotion:
		var mouse_pos := get_viewport().get_mouse_position()
		if mouse_pos.y < HUD_TOP_MARGIN:
			_set_hovered_piece(null)
			return
		var hovered_ctrl := get_viewport().gui_get_hovered_control()
		if hovered_ctrl != null and hovered_ctrl.mouse_filter == Control.MOUSE_FILTER_STOP:
			_set_hovered_piece(null)
			return
		var board_pt := to_local(get_global_mouse_position())
		_set_hovered_piece(_pick_top_loose_piece(board_pt))


func _begin_drag(piece: PuzzlePiece, board_pt: Vector2) -> void:
	_dragged_piece = piece
	_drag_offset = piece.position - board_pt
	if _top_z > 3000:
		_normalize_loose_z_indices()
	_top_z += 1
	piece.z_index = _top_z
	_set_hovered_piece(piece)
	piece.start_drag()
	Input.set_default_cursor_shape(Input.CURSOR_DRAG)
	SfxPlayer.play_pickup()


func _normalize_loose_z_indices() -> void:
	var loose: Array[PuzzlePiece] = []
	for p in _pieces:
		if not p.is_locked:
			loose.append(p)
	loose.sort_custom(func(a: PuzzlePiece, b: PuzzlePiece) -> bool: return a.z_index < b.z_index)
	for i in range(loose.size()):
		loose[i].z_index = 10 + i
	_top_z = 10 + loose.size()


func _release_dragged_piece() -> void:
	var piece := _dragged_piece
	_dragged_piece = null
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if piece == null or not is_instance_valid(piece):
		return

	piece.position = _clamp_piece_to_viewport(piece, piece.position)
	var dist := piece.position.distance_to(piece.target_position)
	if dist <= snap_threshold:
		_snap_piece(piece)
	else:
		piece.end_drag()
		SfxPlayer.play_drop()


func _snap_piece(piece: PuzzlePiece) -> void:
	# Push snapped pieces onto z_index = 1 so loose pieces always drag cleanly above them.
	piece.z_index = 1
	_snapped_count += 1
	_set_hovered_piece(null)

	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_snap_time <= COMBO_WINDOW_SEC:
		_snap_combo = mini(_snap_combo + 1, 8)
	else:
		_snap_combo = 0
	_last_snap_time = now

	SfxPlayer.play_snap(_snap_combo)
	_spawn_snap_sparks(piece.target_position, minf(cell_size.x, cell_size.y) * 0.42)
	piece.snap_to_target()
	progress_updated.emit(_snapped_count, _pieces.size())

	if _snapped_count >= _pieces.size():
		_handle_level_solved()


func _handle_level_solved() -> void:
	is_solved = true
	is_timer_running = false
	for p in _pieces:
		p.fade_seam_for_victory()
	_spawn_victory_confetti()
	queue_redraw()
	SfxPlayer.play_victory()
	var is_new_best := GameState.record_level_completion(level_index, elapsed_seconds)
	level_completed.emit(elapsed_seconds, is_new_best)


func _pick_top_loose_piece(board_pt: Vector2) -> PuzzlePiece:
	var best: PuzzlePiece = null
	var best_z := -999999
	for p in _pieces:
		if p.is_locked:
			continue
		if p.z_index >= best_z and p.contains_board_point(board_pt):
			best = p
			best_z = p.z_index
	return best


func _set_hovered_piece(piece: PuzzlePiece) -> void:
	if _hovered_piece == piece:
		return
	if _hovered_piece != null and is_instance_valid(_hovered_piece):
		_hovered_piece.set_hovered(false)
	_hovered_piece = piece
	if _hovered_piece != null:
		_hovered_piece.set_hovered(true)
		if _dragged_piece == null:
			Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
	elif _dragged_piece == null:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func _compute_board_rect(vp_size: Vector2, tex_size: Vector2) -> Rect2:
	var avail_w := maxf(300.0, vp_size.x - OUTER_MARGIN * 2.0)
	var avail_h := maxf(240.0, vp_size.y - HUD_TOP_MARGIN - OUTER_MARGIN * 2.0)

	# Leave generous left & right tray wings for scattered loose pieces.
	var width_ratio := 0.48 if grid_dims.x <= 2 else 0.56
	var max_w := avail_w * width_ratio
	var max_h := avail_h * 0.78
	var safe_tex := Vector2(maxf(1.0, tex_size.x), maxf(1.0, tex_size.y))
	var img_aspect := safe_tex.x / safe_tex.y

	var bw := max_w
	var bh := bw / img_aspect
	if bh > max_h:
		bh = max_h
		bw = bh * img_aspect

	var bx := (vp_size.x - bw) * 0.5
	var by := HUD_TOP_MARGIN + (vp_size.y - HUD_TOP_MARGIN - bh) * 0.44
	return Rect2(Vector2(bx, by), Vector2(bw, bh))


func _clamp_piece_to_viewport(piece: PuzzlePiece, pos: Vector2) -> Vector2:
	var vp := get_viewport_rect().size
	var pad := 8.0
	var b := piece.local_bounds
	var min_x := pad - b.position.x
	var max_x := vp.x - pad - b.end.x
	var min_y := HUD_TOP_MARGIN + pad - b.position.y
	var max_y := vp.y - pad - b.end.y

	if min_x > max_x:
		var mid_x := vp.x * 0.5
		min_x = mid_x
		max_x = mid_x
	if min_y > max_y:
		var mid_y := (HUD_TOP_MARGIN + vp.y) * 0.5
		min_y = mid_y
		max_y = mid_y

	return Vector2(clampf(pos.x, min_x, max_x), clampf(pos.y, min_y, max_y))


func _on_viewport_resized() -> void:
	var new_vp := get_viewport_rect().size
	if new_vp.x < 100.0 or new_vp.y < 100.0 or puzzle_texture == null:
		return
	var old_origin := board_rect.position
	# Keep board dimensions stable during an active puzzle so pieces remain exact size,
	# while cleanly re-centering the board and keeping all loose pieces in bounds.
	var new_x := (new_vp.x - board_rect.size.x) * 0.5
	var new_y := HUD_TOP_MARGIN + (new_vp.y - HUD_TOP_MARGIN - board_rect.size.y) * 0.44
	board_rect.position = Vector2(new_x, new_y)
	var delta_origin := board_rect.position - old_origin

	for i in range(_pieces.size()):
		var p := _pieces[i]
		p.update_target_origin(board_rect.position, _piece_local_targets[i])
		if not p.is_locked:
			p.position = _clamp_piece_to_viewport(p, p.position + delta_origin)

	_last_viewport_size = new_vp
	queue_redraw()


func _clear_pieces() -> void:
	_dragged_piece = null
	_hovered_piece = null
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	for p in _pieces:
		if is_instance_valid(p):
			p.visible = false
			p.queue_free()
	_pieces.clear()
	_piece_local_targets.clear()
	_interior_curves.clear()


func _spawn_snap_sparks(center: Vector2, radius: float) -> void:
	var colors: Array[Color] = [
		Color("#FFE48F"), Color("#F2A93B"), Color("#FFFFFF"), Color("#5EE8A5")
	]
	for i in range(14):
		var angle := (TAU * float(i) / 14.0) + randf_range(-0.18, 0.18)
		var speed := randf_range(75.0, 185.0)
		var origin := center + Vector2(cos(angle), sin(angle)) * (radius * randf_range(0.25, 0.72))
		_sparks.append({
			"pos": origin,
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"size": randf_range(3.0, 6.2),
			"age": 0.0,
			"life": randf_range(0.32, 0.56),
			"color": colors[i % colors.size()],
		})
	_fx_layer.queue_redraw()


func _spawn_victory_confetti() -> void:
	var palette: Array[Color] = [
		Color("#F2A93B"), Color("#FF595E"), Color("#3CC682"),
		Color("#4CC9F0"), Color("#C77DFF"), Color("#FFE66D"), Color("#FFFFFF"),
	]
	var center := board_rect.get_center()
	for i in range(95):
		var spawn_x := randf_range(board_rect.position.x - 40.0, board_rect.end.x + 40.0)
		var spawn_y := randf_range(board_rect.position.y - 25.0, center.y)
		_confetti.append({
			"pos": Vector2(spawn_x, spawn_y),
			"vel": Vector2(randf_range(-240.0, 240.0), randf_range(-340.0, -90.0)),
			"w": randf_range(7.0, 13.0),
			"h": randf_range(4.0, 8.0),
			"rot": randf_range(0.0, TAU),
			"rot_speed": randf_range(-9.0, 9.0),
			"phase": randf_range(0.0, TAU),
			"age": 0.0,
			"life": randf_range(2.2, 3.6),
			"color": palette[i % palette.size()],
		})
	_fx_layer.queue_redraw()


func _draw() -> void:
	var vp := get_viewport_rect().size
	# Deep cozy indigo-slate tabletop base
	draw_rect(Rect2(Vector2.ZERO, vp), Color("#151A28"), true)

	# Subtle warm ambient spotlight under the board
	var glow_center := board_rect.get_center() if board_rect.size.x > 0.0 else vp * 0.5
	for ring in range(6, 0, -1):
		var t := float(ring) / 6.0
		var r := maxf(vp.x, vp.y) * 0.52 * t
		draw_circle(glow_center, r, Color(0.22, 0.28, 0.42, 0.045 * (1.0 - t * 0.55)))

	# Faint tabletop felt dot weave
	var dot_col := Color(1.0, 1.0, 1.0, 0.024)
	var step := 32.0
	var y := HUD_TOP_MARGIN + 16.0
	while y < vp.y:
		var x := 16.0
		while x < vp.x:
			draw_rect(Rect2(x, y, 2.0, 2.0), dot_col, true)
			x += step
		y += step

	if board_rect.size.x <= 1.0 or board_rect.size.y <= 1.0:
		return

	# Subtle left/right tray mat hints
	var outer_frame := board_rect.grow(BOARD_FRAME_PAD)
	var tray_col := Color(0.06, 0.08, 0.14, 0.34)
	var tray_border := Color(0.32, 0.39, 0.55, 0.18)
	var tray_top := HUD_TOP_MARGIN + 14.0
	var tray_h := maxf(0.0, vp.y - tray_top - 14.0)
	if outer_frame.position.x > 70.0:
		var l_tray := Rect2(14.0, tray_top, outer_frame.position.x - 28.0, tray_h)
		_draw_rounded_rect(l_tray, tray_col, tray_border, 12.0, 1.0)
	if vp.x - outer_frame.end.x > 70.0:
		var r_tray := Rect2(outer_frame.end.x + 14.0, tray_top, vp.x - outer_frame.end.x - 28.0, tray_h)
		_draw_rounded_rect(r_tray, tray_col, tray_border, 12.0, 1.0)

	# Elevated puzzle board outer shadow & handcrafted frame
	_draw_rounded_rect(Rect2(outer_frame.position + Vector2(0, 10), outer_frame.size), Color(0.0, 0.0, 0.0, 0.42), Color.TRANSPARENT, 14.0, 0.0)
	var frame_border := Color("#F2A93B") if is_solved else Color("#4A5878")
	_draw_rounded_rect(outer_frame, Color("#242C42"), frame_border, 12.0, 2.5 if is_solved else 2.0)

	# Recessed dark felt puzzle well
	draw_rect(board_rect.grow(2.0), Color("#0A0E17"), true)
	draw_rect(board_rect, Color("#101522"), true)

	# Translucent ghost guide reference image + interlocking curve hints
	if ghost_enabled and puzzle_texture != null:
		draw_texture_rect(puzzle_texture, board_rect, false, Color(1.0, 1.0, 1.0, 0.22))
		var guide_col := Color(1.0, 1.0, 1.0, 0.14)
		for curve in _interior_curves:
			if curve.size() < 2:
				continue
			var shifted := PackedVector2Array()
			shifted.resize(curve.size())
			for i in range(curve.size()):
				shifted[i] = curve[i] + board_rect.position
			draw_polyline(shifted, guide_col, 1.2, true)
	else:
		# Minimal subtle rectangle grid tick border when ghost guide is off
		draw_rect(board_rect, Color(0.45, 0.52, 0.68, 0.16), false, 1.0)

	# Brass corner accents on outer frame
	var corner_len := 18.0
	var gold := Color("#F2A93B", 0.85 if is_solved else 0.55)
	var fl := outer_frame.position
	var fr := outer_frame.end
	draw_line(fl + Vector2(6, corner_len), fl + Vector2(6, 6), gold, 2.2, true)
	draw_line(fl + Vector2(6, 6), fl + Vector2(corner_len, 6), gold, 2.2, true)
	draw_line(Vector2(fr.x - corner_len, fl.y + 6), Vector2(fr.x - 6, fl.y + 6), gold, 2.2, true)
	draw_line(Vector2(fr.x - 6, fl.y + 6), Vector2(fr.x - 6, fl.y + corner_len), gold, 2.2, true)
	draw_line(Vector2(fl.x + 6, fr.y - corner_len), Vector2(fl.x + 6, fr.y - 6), gold, 2.2, true)
	draw_line(Vector2(fl.x + 6, fr.y - 6), Vector2(fl.x + corner_len, fr.y - 6), gold, 2.2, true)
	draw_line(Vector2(fr.x - corner_len, fr.y - 6), Vector2(fr.x - 6, fr.y - 6), gold, 2.2, true)
	draw_line(Vector2(fr.x - 6, fr.y - 6), Vector2(fr.x - 6, fr.y - corner_len), gold, 2.2, true)


func _draw_rounded_rect(rect: Rect2, fill: Color, stroke: Color, radius: float, stroke_w: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = stroke
	sb.set_border_width_all(int(round(stroke_w)))
	sb.set_corner_radius_all(int(round(radius)))
	draw_style_box(sb, rect)


func _draw_fx(canvas: CanvasItem) -> void:
	for s in _sparks:
		var t := float(s["age"]) / float(s["life"])
		var alpha := (1.0 - t) * (1.0 - t)
		var col: Color = s["color"]
		col.a = alpha
		var sz := float(s["size"]) * (1.0 - t * 0.45)
		var pos: Vector2 = s["pos"]
		var diamond := PackedVector2Array([
			pos + Vector2(0, -sz),
			pos + Vector2(sz * 0.72, 0),
			pos + Vector2(0, sz),
			pos + Vector2(-sz * 0.72, 0),
		])
		canvas.draw_colored_polygon(diamond, col)

	for c in _confetti:
		var t := float(c["age"]) / float(c["life"])
		var alpha := 1.0 if t < 0.7 else (1.0 - (t - 0.7) / 0.3)
		var col: Color = c["color"]
		col.a = clampf(alpha, 0.0, 1.0)
		var w := float(c["w"])
		var h := float(c["h"])
		var tumble := 0.35 + 0.65 * absf(cos(float(c["age"]) * 8.0 + float(c["phase"])))
		canvas.draw_set_transform(c["pos"] as Vector2, float(c["rot"]), Vector2(1.0, tumble))
		canvas.draw_rect(Rect2(-w * 0.5, -h * 0.5, w, h), col, true)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


class _BoardFxDrawer extends Node2D:
	var board: PuzzleBoard

	func _draw() -> void:
		if board != null:
			board._draw_fx(self)
