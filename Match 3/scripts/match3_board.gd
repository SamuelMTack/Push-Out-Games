class_name Match3Board
extends Control
## Interactive Match-3 board supporting BOTH:
##   1. HuniePop-style Free Row/Column Slide with seamless toroidal wrap-around
##      and real-time match preview highlighting.
##   2. Classic Adjacent Tile Swap (drag or click-click).
## Features 4-match Line Blasts (+1 move), 5-match/L/T Nova Bombs (+2 moves),
## chain-detonating specials, cascades, floating score popups, idle hints, and
## guaranteed-solvable auto-reshuffling.

signal move_committed
signal match_resolved(payload: Dictionary)
signal turn_settled
signal board_reshuffled(automatic: bool)

enum Special {
	NONE = 0,
	LINE_H = 1,
	LINE_V = 2,
	NOVA = 3,
}

enum DragAxis {
	NONE = 0,
	HORIZONTAL = 1,
	VERTICAL = 2,
}

class Tile extends RefCounted:
	var kind: int = 0
	var special: int = Special.NONE
	var offset: Vector2 = Vector2.ZERO
	var scale: Vector2 = Vector2.ONE
	var flash: float = 0.0
	var vel_y: float = 0.0
	var falling: bool = false

	func _init(p_kind: int, p_special: int = Special.NONE) -> void:
		kind = p_kind
		special = p_special

var cols: int = 8
var rows: int = 7
var gem_count: int = 6
var favorite_gem: int = 0
var accent_color: Color = UiThemeFactory.ACCENT_ROSE
var slide_mode: bool = true
var auto_hints: bool = true
var input_locked: bool = false

var _passion_mult: float = 1.0
var _grid: Array = [] # Array of columns, each Array of Tile (or null)
var _rng := RandomNumberGenerator.new()

var _cell_size: float = 68.0
var _board_rect: Rect2 = Rect2(0, 0, 544, 476)
var _frame_pad: float = 12.0

var _anim_time: float = 0.0
var _shake_mag: float = 0.0
var _busy: bool = false
var _board_generation: int = 0

# Pointer / drag state
var _pressing: bool = false
var _press_cell: Vector2i = Vector2i(-1, -1)
var _press_pos: Vector2 = Vector2.ZERO
var _drag_axis: int = DragAxis.NONE
var _drag_px: float = 0.0
var _last_drag_step: int = 0
var _selected_cell: Vector2i = Vector2i(-1, -1)
var _hover_cell: Vector2i = Vector2i(-1, -1)
var _preview_match_cells: Dictionary = {} # Vector2i -> bool (in post-shift visual coords)
var _last_focus_cells: Array[Vector2i] = []

# Snap-back slide animation state
var _snap_anim_active: bool = false
var _snap_axis: int = DragAxis.NONE
var _snap_index: int = 0
var _snap_px: float = 0.0

# Hint state
var _idle_timer: float = 0.0
var _hint_active: bool = false
var _hint_info: Dictionary = {}

# FX arrays
var _particles: Array[Dictionary] = []
var _beams: Array[Dictionary] = []
var _popups: Array[Dictionary] = []

var _tile_clip: _TileClipLayer
var _fx_layer: _FxOverlayLayer


func _ready() -> void:
	_rng.randomize()
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	_tile_clip = _TileClipLayer.new()
	_tile_clip.board = self
	_tile_clip.clip_contents = true
	_tile_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tile_clip)

	_fx_layer = _FxOverlayLayer.new()
	_fx_layer.board = self
	_fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx_layer)

	resized.connect(_recalculate_layout)
	_recalculate_layout()


func setup_board(
	p_cols: int,
	p_rows: int,
	p_gem_count: int,
	p_favorite_gem: int,
	p_accent: Color,
	p_slide_mode: bool,
	p_auto_hints: bool
) -> void:
	_board_generation += 1
	cols = clampi(p_cols, 5, 10)
	rows = clampi(p_rows, 5, 9)
	gem_count = clampi(p_gem_count, 5, 7)
	favorite_gem = clampi(p_favorite_gem, 0, gem_count - 1)
	accent_color = p_accent
	slide_mode = p_slide_mode
	auto_hints = p_auto_hints
	input_locked = false
	_busy = false
	_passion_mult = 1.0

	_cancel_interaction()
	_clear_hint()
	_particles.clear()
	_beams.clear()
	_popups.clear()
	_shake_mag = 0.0

	_recalculate_layout()
	_generate_fresh_grid()

	# Smooth staggered drop-in entrance
	for c in range(cols):
		for r in range(rows):
			var t: Tile = _get_tile(c, r)
			if t != null:
				t.offset = Vector2(0.0, -_cell_size * (float(rows - r) * 0.35 + 1.2 + float(c) * 0.14))
				t.falling = true
				t.vel_y = 0.0
	_redraw_all()


func set_passion_multiplier(mult: float) -> void:
	_passion_mult = clampf(mult, 1.0, 4.0)


func set_slide_mode(enabled: bool) -> void:
	if slide_mode == enabled:
		return
	slide_mode = enabled
	_cancel_interaction()
	_clear_hint()
	if not _busy and _grid.size() == cols:
		if _find_best_valid_move().is_empty():
			_reshuffle_preserving_specials(true)
	_redraw_all()


func set_auto_hints(enabled: bool) -> void:
	auto_hints = enabled
	if not auto_hints:
		_clear_hint()


func is_busy() -> bool:
	return _busy


func show_hint() -> bool:
	if _busy or input_locked:
		return false
	var mv: Dictionary = _find_best_valid_move()
	if mv.is_empty():
		_reshuffle_preserving_specials(true)
		return false
	_hint_info = mv
	_hint_active = true
	_idle_timer = 0.0
	SfxPlayer.play_ui_click()
	_redraw_all()
	return true


func trigger_manual_shuffle() -> bool:
	if _busy or input_locked:
		return false
	_cancel_interaction()
	_clear_hint()
	_reshuffle_preserving_specials(false)
	return true


func spawn_bonus_firework(text_msg: String, col: Color) -> void:
	var pos := Vector2(
		_board_rect.position.x + _rng.randf_range(0.18, 0.82) * _board_rect.size.x,
		_board_rect.position.y + _rng.randf_range(0.18, 0.72) * _board_rect.size.y
	)
	_emit_gem_burst(pos, col, 10)
	_add_popup(pos, text_msg, col, 18)


func _recalculate_layout() -> void:
	var avail_w: float = maxf(240.0, size.x - _frame_pad * 2.0)
	var avail_h: float = maxf(240.0, size.y - _frame_pad * 2.0)
	_cell_size = floor(minf(avail_w / float(cols), avail_h / float(rows)))
	_cell_size = clampf(_cell_size, 36.0, 92.0)
	var bw: float = _cell_size * float(cols)
	var bh: float = _cell_size * float(rows)
	var ox: float = floor((size.x - bw) * 0.5)
	var oy: float = floor((size.y - bh) * 0.5)
	_board_rect = Rect2(ox, oy, bw, bh)
	if _tile_clip != null:
		_tile_clip.position = _board_rect.position
		_tile_clip.size = _board_rect.size
	_redraw_all()


func _process(delta: float) -> void:
	_anim_time += delta
	var needs_redraw: bool = false

	# Gravity / landing spring for falling tiles
	if _grid.size() == cols:
		var gravity: float = _cell_size * 44.0
		for c in range(cols):
			for r in range(rows):
				var t: Tile = _get_tile(c, r)
				if t == null:
					continue
				if t.falling:
					t.vel_y += gravity * delta
					t.offset.y += t.vel_y * delta
					if t.offset.y >= 0.0:
						t.offset.y = 0.0
						t.vel_y = 0.0
						t.falling = false
						# Soft juicy squash on land
						t.scale = Vector2(1.14, 0.86)
					needs_redraw = true
				elif t.offset.length_squared() > 0.04 and not _busy:
					t.offset = t.offset.lerp(Vector2.ZERO, minf(1.0, delta * 22.0))
					if t.offset.length_squared() <= 0.16:
						t.offset = Vector2.ZERO
					needs_redraw = true

				if t.scale.distance_squared_to(Vector2.ONE) > 0.0002 and not _busy:
					t.scale = t.scale.lerp(Vector2.ONE, minf(1.0, delta * 15.0))
					if t.scale.distance_squared_to(Vector2.ONE) <= 0.0004:
						t.scale = Vector2.ONE
					needs_redraw = true
				if t.special != Special.NONE or t.kind == favorite_gem:
					needs_redraw = true

	# Smooth snap-back slide animation
	if _snap_anim_active:
		_snap_px = lerpf(_snap_px, 0.0, minf(1.0, delta * 24.0))
		if absf(_snap_px) < 0.8:
			_snap_px = 0.0
			_snap_anim_active = false
			_snap_axis = DragAxis.NONE
		needs_redraw = true

	# Screen shake decay
	if _shake_mag > 0.05:
		_shake_mag = maxf(0.0, _shake_mag - delta * 26.0)
		if _tile_clip != null:
			_tile_clip.position = _board_rect.position + Vector2(
				_rng.randf_range(-_shake_mag, _shake_mag),
				_rng.randf_range(-_shake_mag, _shake_mag)
			)
		needs_redraw = true
	elif _tile_clip != null and _tile_clip.position != _board_rect.position:
		_tile_clip.position = _board_rect.position

	# Particles
	for i in range(_particles.size() - 1, -1, -1):
		var p: Dictionary = _particles[i]
		p["life"] = float(p["life"]) + delta
		if float(p["life"]) >= float(p["dur"]):
			_particles.remove_at(i)
		else:
			var pos: Vector2 = p["pos"] as Vector2
			var vel: Vector2 = p["vel"] as Vector2
			vel.y += 380.0 * delta
			pos += vel * delta
			p["pos"] = pos
			p["vel"] = vel
			_particles[i] = p
		needs_redraw = true

	# Line / Nova blast beams
	for i in range(_beams.size() - 1, -1, -1):
		var b: Dictionary = _beams[i]
		b["life"] = float(b["life"]) + delta
		if float(b["life"]) >= float(b["dur"]):
			_beams.remove_at(i)
		else:
			_beams[i] = b
		needs_redraw = true

	# Floating score popups
	for i in range(_popups.size() - 1, -1, -1):
		var pop: Dictionary = _popups[i]
		pop["life"] = float(pop["life"]) + delta
		if float(pop["life"]) >= float(pop["dur"]):
			_popups.remove_at(i)
		else:
			var pos: Vector2 = pop["pos"] as Vector2
			pos.y -= float(pop["speed"]) * delta
			pop["pos"] = pos
			_popups[i] = pop
		needs_redraw = true

	# Idle hint timer
	if not _busy and not input_locked and not _pressing and _selected_cell.x < 0:
		if auto_hints and not _hint_active:
			_idle_timer += delta
			if _idle_timer >= 6.0:
				var mv: Dictionary = _find_best_valid_move()
				if not mv.is_empty():
					_hint_info = mv
					_hint_active = true
					needs_redraw = true
	else:
		_idle_timer = 0.0

	if _hint_active or _pressing or _selected_cell.x >= 0 or _busy:
		needs_redraw = true

	if needs_redraw:
		_redraw_all()


func _gui_input(event: InputEvent) -> void:
	if _busy or input_locked:
		return

	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var local_pos: Vector2 = mm.position
		var cell: Vector2i = _pos_to_cell(local_pos)
		if cell != _hover_cell:
			_hover_cell = cell
			_redraw_all()

		if _pressing:
			var delta_vec: Vector2 = local_pos - _press_pos
			if slide_mode:
				_handle_slide_motion(delta_vec)
			else:
				_handle_swap_motion(delta_vec)

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			if mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
				_cancel_interaction()
				_redraw_all()
			return
		if mb.pressed:
			var cell: Vector2i = _pos_to_cell(mb.position)
			if cell.x >= 0:
				_snap_anim_active = false
				_snap_axis = DragAxis.NONE
				_snap_px = 0.0
				_pressing = true
				_press_cell = cell
				_press_pos = mb.position
				_drag_axis = DragAxis.NONE
				_drag_px = 0.0
				_last_drag_step = 0
				_preview_match_cells.clear()
				_idle_timer = 0.0
				_redraw_all()
		else:
			if _pressing:
				_finish_pointer_press(mb.position)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover_cell = Vector2i(-1, -1)
		_redraw_all()


func _handle_slide_motion(delta_vec: Vector2) -> void:
	if _drag_axis == DragAxis.NONE:
		var dist: float = delta_vec.length()
		if dist >= 10.0:
			_clear_hint()
			_selected_cell = Vector2i(-1, -1)
			if absf(delta_vec.x) >= absf(delta_vec.y):
				_drag_axis = DragAxis.HORIZONTAL
			else:
				_drag_axis = DragAxis.VERTICAL
	if _drag_axis == DragAxis.NONE:
		return

	_drag_px = delta_vec.x if _drag_axis == DragAxis.HORIZONTAL else delta_vec.y
	var raw_step: int = int(round(_drag_px / _cell_size))
	if raw_step != _last_drag_step:
		_last_drag_step = raw_step
		SfxPlayer.play_slide_tick(raw_step)
		_update_slide_match_preview(raw_step)
	_redraw_all()


func _handle_swap_motion(delta_vec: Vector2) -> void:
	var threshold: float = _cell_size * 0.30
	if delta_vec.length() < threshold:
		return
	var dir := Vector2i.ZERO
	if absf(delta_vec.x) >= absf(delta_vec.y):
		dir.x = 1 if delta_vec.x > 0.0 else -1
	else:
		dir.y = 1 if delta_vec.y > 0.0 else -1
	var target: Vector2i = _press_cell + dir
	var origin: Vector2i = _press_cell
	_pressing = false
	_selected_cell = Vector2i(-1, -1)
	if _in_bounds(target.x, target.y):
		_clear_hint()
		_attempt_adjacent_swap(origin, target)


func _finish_pointer_press(release_pos: Vector2) -> void:
	var was_axis: int = _drag_axis
	var origin: Vector2i = _press_cell
	var drag_px: float = _drag_px
	_pressing = false
	_drag_axis = DragAxis.NONE
	_drag_px = 0.0
	_last_drag_step = 0
	_preview_match_cells.clear()

	if slide_mode and was_axis != DragAxis.NONE:
		var axis_len: int = cols if was_axis == DragAxis.HORIZONTAL else rows
		var raw_step: int = int(round(drag_px / _cell_size))
		var mod_step: int = posmod(raw_step, axis_len)
		if mod_step != 0:
			var test_kinds: Array = _snapshot_kinds()
			if was_axis == DragAxis.HORIZONTAL:
				_shift_row_in_array(test_kinds, origin.y, mod_step)
			else:
				_shift_col_in_array(test_kinds, origin.x, mod_step)
			var groups: Array[Dictionary] = _find_match_groups_on_kinds(test_kinds)
			if not groups.is_empty():
				var residual: float = drag_px - float(raw_step) * _cell_size
				_commit_slide(was_axis, origin, mod_step, residual)
				return
		# Invalid or zero shift -> spring smoothly back at no move cost!
		if absf(drag_px) > _cell_size * 0.25:
			SfxPlayer.play_invalid()
		_snap_anim_active = true
		_snap_axis = was_axis
		_snap_index = origin.y if was_axis == DragAxis.HORIZONTAL else origin.x
		var wrap_span: float = float(axis_len) * _cell_size
		_snap_px = fmod(drag_px, wrap_span)
		if _snap_px > wrap_span * 0.5:
			_snap_px -= wrap_span
		elif _snap_px < -wrap_span * 0.5:
			_snap_px += wrap_span
		_redraw_all()
		return

	# Treated as a click!
	var clicked: Vector2i = _pos_to_cell(release_pos)
	if clicked.x < 0:
		clicked = origin
	if _selected_cell.x < 0:
		_selected_cell = clicked
		SfxPlayer.play_ui_click()
	elif _selected_cell == clicked:
		_selected_cell = Vector2i(-1, -1)
	elif slide_mode:
		if clicked.y == _selected_cell.y:
			var step_h: int = posmod(clicked.x - _selected_cell.x, cols)
			var test_h: Array = _snapshot_kinds()
			_shift_row_in_array(test_h, clicked.y, step_h)
			if not _find_match_groups_on_kinds(test_h).is_empty():
				var from_cell: Vector2i = _selected_cell
				_selected_cell = Vector2i(-1, -1)
				_clear_hint()
				_commit_slide(DragAxis.HORIZONTAL, from_cell, step_h, -float(clicked.x - from_cell.x) * _cell_size * 0.45)
				return
			SfxPlayer.play_invalid()
			_selected_cell = clicked
		elif clicked.x == _selected_cell.x:
			var step_v: int = posmod(clicked.y - _selected_cell.y, rows)
			var test_v: Array = _snapshot_kinds()
			_shift_col_in_array(test_v, clicked.x, step_v)
			if not _find_match_groups_on_kinds(test_v).is_empty():
				var from_cell_v: Vector2i = _selected_cell
				_selected_cell = Vector2i(-1, -1)
				_clear_hint()
				_commit_slide(DragAxis.VERTICAL, from_cell_v, step_v, -float(clicked.y - from_cell_v.y) * _cell_size * 0.45)
				return
			SfxPlayer.play_invalid()
			_selected_cell = clicked
		else:
			_selected_cell = clicked
			SfxPlayer.play_ui_click()
	else:
		var diff: Vector2i = clicked - _selected_cell
		if absi(diff.x) + absi(diff.y) == 1:
			var a: Vector2i = _selected_cell
			_selected_cell = Vector2i(-1, -1)
			_clear_hint()
			_attempt_adjacent_swap(a, clicked)
		else:
			_selected_cell = clicked
			SfxPlayer.play_ui_click()
	_redraw_all()


func _update_slide_match_preview(raw_step: int) -> void:
	_preview_match_cells.clear()
	if _drag_axis == DragAxis.NONE or _press_cell.x < 0:
		return
	var axis_len: int = cols if _drag_axis == DragAxis.HORIZONTAL else rows
	var mod_step: int = posmod(raw_step, axis_len)
	if mod_step == 0:
		return
	var test_kinds: Array = _snapshot_kinds()
	if _drag_axis == DragAxis.HORIZONTAL:
		_shift_row_in_array(test_kinds, _press_cell.y, mod_step)
	else:
		_shift_col_in_array(test_kinds, _press_cell.x, mod_step)
	var groups: Array[Dictionary] = _find_match_groups_on_kinds(test_kinds)
	for g in groups:
		var cells: Array = g["cells"] as Array
		for cell_v in cells:
			_preview_match_cells[cell_v as Vector2i] = true


func _commit_slide(axis: int, origin: Vector2i, mod_step: int, residual_px: float) -> void:
	_busy = true
	var gen: int = _board_generation
	_last_focus_cells.clear()

	if axis == DragAxis.HORIZONTAL:
		var r: int = origin.y
		var shifted: Array = []
		shifted.resize(cols)
		for c in range(cols):
			var dst_c: int = posmod(c + mod_step, cols)
			shifted[dst_c] = _get_tile(c, r)
		for c in range(cols):
			var t: Tile = shifted[c] as Tile
			_set_tile(c, r, t)
			if t != null:
				t.offset.x = residual_px
		_last_focus_cells.append(Vector2i(posmod(origin.x + mod_step, cols), r))
	else:
		var c: int = origin.x
		var shifted_v: Array = []
		shifted_v.resize(rows)
		for r in range(rows):
			var dst_r: int = posmod(r + mod_step, rows)
			shifted_v[dst_r] = _get_tile(c, r)
		for r in range(rows):
			var t: Tile = shifted_v[r] as Tile
			_set_tile(c, r, t)
			if t != null:
				t.offset.y = residual_px
		_last_focus_cells.append(Vector2i(c, posmod(origin.y + mod_step, rows)))

	SfxPlayer.play_swap()
	move_committed.emit()

	# Smoothly settle sub-cell drag residual
	if absf(residual_px) > 1.0:
		var settle_dur: float = 0.085
		var elapsed: float = 0.0
		while elapsed < settle_dur:
			if not is_inside_tree() or gen != _board_generation:
				return
			await get_tree().process_frame
			elapsed += get_process_delta_time()
			var k: float = 1.0 - clampf(elapsed / settle_dur, 0.0, 1.0)
			if axis == DragAxis.HORIZONTAL:
				for cx in range(cols):
					var t: Tile = _get_tile(cx, origin.y)
					if t != null:
						t.offset.x = residual_px * k
			else:
				for ry in range(rows):
					var t: Tile = _get_tile(origin.x, ry)
					if t != null:
						t.offset.y = residual_px * k
			_redraw_all()
	_zero_all_offsets()
	_resolve_cascades(gen)


func _attempt_adjacent_swap(a: Vector2i, b: Vector2i) -> void:
	_busy = true
	var gen: int = _board_generation
	var ta: Tile = _get_tile(a.x, a.y)
	var tb: Tile = _get_tile(b.x, b.y)
	if ta == null or tb == null:
		_busy = false
		return

	SfxPlayer.play_swap()
	var dir_px: Vector2 = Vector2(float(b.x - a.x), float(b.y - a.y)) * _cell_size
	await _animate_swap_pair(ta, tb, Vector2.ZERO, dir_px, 0.12, gen)
	if not is_inside_tree() or gen != _board_generation:
		return

	_set_tile(a.x, a.y, tb)
	_set_tile(b.x, b.y, ta)
	ta.offset = Vector2.ZERO
	tb.offset = Vector2.ZERO

	var groups: Array[Dictionary] = _find_match_groups_on_kinds(_snapshot_kinds())
	if groups.is_empty():
		SfxPlayer.play_invalid()
		await _animate_swap_pair(tb, ta, Vector2.ZERO, dir_px, 0.13, gen)
		if not is_inside_tree() or gen != _board_generation:
			return
		_set_tile(a.x, a.y, ta)
		_set_tile(b.x, b.y, tb)
		ta.offset = Vector2.ZERO
		tb.offset = Vector2.ZERO
		_busy = false
		_redraw_all()
		return

	_last_focus_cells.clear()
	_last_focus_cells.append(a)
	_last_focus_cells.append(b)
	move_committed.emit()
	_resolve_cascades(gen)


func _animate_swap_pair(t_from: Tile, t_to: Tile, start_off: Vector2, end_off: Vector2, dur: float, gen: int) -> void:
	var elapsed: float = 0.0
	while elapsed < dur:
		if not is_inside_tree() or gen != _board_generation:
			return
		await get_tree().process_frame
		elapsed += get_process_delta_time()
		var u: float = clampf(elapsed / dur, 0.0, 1.0)
		var ease_u: float = 1.0 - pow(1.0 - u, 3.0)
		var cur: Vector2 = start_off.lerp(end_off, ease_u)
		t_from.offset = cur
		t_to.offset = -cur
		_redraw_all()


func _resolve_cascades(gen: int) -> void:
	var combo_step: int = 0
	while true:
		if not is_inside_tree() or gen != _board_generation:
			return
		var groups: Array[Dictionary] = _find_match_groups_on_kinds(_snapshot_kinds())
		if groups.is_empty():
			break

		combo_step += 1
		var matched_map: Dictionary = {}  # Vector2i -> bool
		var spawn_map: Dictionary = {}    # Vector2i -> {"kind": int, "special": int}
		var base_points: float = 0.0
		var has_favorite: bool = false
		var sentiment_count: int = 0
		var romance_count: int = 0
		var extra_moves: int = 0
		var specials_spawned: int = 0
		var cluster_sum := Vector2.ZERO
		var cluster_cnt: int = 0
		var primary_kind: int = 0

		for g in groups:
			var g_kind: int = int(g["kind"])
			primary_kind = g_kind
			var cells: Array = g["cells"] as Array
			var n: int = cells.size()
			var max_h: int = int(g["max_h"])
			var max_v: int = int(g["max_v"])
			var is_lt: bool = bool(g["is_lt"])

			var per_gem: float = 30.0
			var spawn_sp: int = Special.NONE
			if max_h >= 5 or max_v >= 5 or is_lt:
				per_gem = 58.0
				spawn_sp = Special.NOVA
				extra_moves += 2
			elif max_h == 4:
				per_gem = 42.0
				spawn_sp = Special.LINE_H
				extra_moves += 1
			elif max_v == 4:
				per_gem = 42.0
				spawn_sp = Special.LINE_V
				extra_moves += 1

			var fav_mult: float = 1.5 if g_kind == favorite_gem else 1.0
			if g_kind == favorite_gem:
				has_favorite = true
			if g_kind == Match3LevelData.GemKind.SENTIMENT:
				sentiment_count += n
			elif g_kind == Match3LevelData.GemKind.ROMANCE:
				romance_count += n

			base_points += float(n) * per_gem * fav_mult

			for cv in cells:
				var cell: Vector2i = cv as Vector2i
				matched_map[cell] = true
				cluster_sum += _cell_center_board(cell.x, cell.y)
				cluster_cnt += 1

			if spawn_sp != Special.NONE:
				var anchor: Vector2i = _pick_special_anchor(g)
				spawn_map[anchor] = {"kind": g_kind, "special": spawn_sp}
				specials_spawned += 1

		# Chain-detonate any Special gems inside matched cells (BFS)
		var clear_map: Dictionary = matched_map.duplicate()
		var queue: Array[Vector2i] = []
		var detonated: Dictionary = {}
		for kv in matched_map.keys():
			var pos: Vector2i = kv as Vector2i
			var t: Tile = _get_tile(pos.x, pos.y)
			if t != null and t.special != Special.NONE:
				queue.append(pos)

		var specials_blasted: int = 0
		var blast_bonus: float = 0.0
		while not queue.is_empty():
			var cur: Vector2i = queue.pop_front()
			if bool(detonated.get(cur, false)):
				continue
			detonated[cur] = true
			var st: Tile = _get_tile(cur.x, cur.y)
			if st == null or st.special == Special.NONE:
				continue
			specials_blasted += 1
			var sp_col: Color = GemTextureFactory.get_light_color(st.kind)
			var targets: Array[Vector2i] = []
			if st.special == Special.LINE_H:
				_add_beam("h", cur, sp_col)
				for cx in range(cols):
					targets.append(Vector2i(cx, cur.y))
			elif st.special == Special.LINE_V:
				_add_beam("v", cur, sp_col)
				for ry in range(rows):
					targets.append(Vector2i(cur.x, ry))
			elif st.special == Special.NOVA:
				_add_beam("nova", cur, sp_col)
				for dx in range(-1, 2):
					for dy in range(-1, 2):
						if _in_bounds(cur.x + dx, cur.y + dy):
							targets.append(Vector2i(cur.x + dx, cur.y + dy))
				var cross_offsets: Array[Vector2i] = [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(0, 2)]
				for ext in cross_offsets:
					var ep: Vector2i = cur + ext
					if _in_bounds(ep.x, ep.y):
						targets.append(ep)

			for tg in targets:
				if not bool(clear_map.get(tg, false)):
					clear_map[tg] = true
					var tt: Tile = _get_tile(tg.x, tg.y)
					if tt != null:
						var f_m: float = 1.5 if tt.kind == favorite_gem else 1.0
						if tt.kind == favorite_gem:
							has_favorite = true
						if tt.kind == Match3LevelData.GemKind.SENTIMENT:
							sentiment_count += 1
						elif tt.kind == Match3LevelData.GemKind.ROMANCE:
							romance_count += 1
						blast_bonus += 35.0 * f_m
						if tt.special != Special.NONE and not bool(detonated.get(tg, false)):
							queue.append(tg)

		var cascade_mult: float = 1.0 + float(combo_step - 1) * 0.35
		var mode_mult: float = 1.0 if slide_mode else 1.12
		var step_points: int = int(round((base_points + blast_bonus) * cascade_mult * _passion_mult * mode_mult))

		# Audio + screen shake feedback
		SfxPlayer.play_match(combo_step, has_favorite)
		if specials_blasted > 0:
			SfxPlayer.play_special_blast()
			_shake_mag = maxf(_shake_mag, 7.5 if specials_blasted == 1 else 11.0)
		elif combo_step >= 3:
			_shake_mag = maxf(_shake_mag, 4.5)
		if specials_spawned > 0:
			SfxPlayer.play_special_spawn()
		if extra_moves > 0:
			SfxPlayer.play_extra_move()

		# Animate flash + pop-shrink of cleared tiles
		var pop_dur: float = 0.17
		var elapsed: float = 0.0
		while elapsed < pop_dur:
			if not is_inside_tree() or gen != _board_generation:
				return
			await get_tree().process_frame
			elapsed += get_process_delta_time()
			var u: float = clampf(elapsed / pop_dur, 0.0, 1.0)
			for kv in clear_map.keys():
				var cell: Vector2i = kv as Vector2i
				var t: Tile = _get_tile(cell.x, cell.y)
				if t != null:
					t.flash = sin(u * PI)
					if spawn_map.has(cell):
						var s: float = lerpf(1.0, 1.32, sin(u * PI))
						t.scale = Vector2(s, s)
					else:
						var s2: float = lerpf(1.0, 1.18, minf(1.0, u * 2.5)) if u < 0.4 else lerpf(1.18, 0.05, (u - 0.4) / 0.6)
						t.scale = Vector2(s2, s2)
			_redraw_all()

		# Collect global orb origin positions & burst particles
		var orb_origins: Array[Vector2] = []
		var board_global_tl: Vector2 = get_global_rect().position + _board_rect.position
		var sample_stride: int = maxi(1, int(ceil(float(clear_map.size()) / 6.0)))
		var idx_counter: int = 0
		for kv in clear_map.keys():
			var cell: Vector2i = kv as Vector2i
			var old_t: Tile = _get_tile(cell.x, cell.y)
			var c_col: Color = GemTextureFactory.get_color(old_t.kind if old_t != null else 0)
			var local_center: Vector2 = _board_rect.position + _cell_center_board(cell.x, cell.y)
			_emit_gem_burst(local_center, c_col, 7 if specials_blasted > 0 else 5)
			if idx_counter % sample_stride == 0:
				orb_origins.append(board_global_tl + _cell_center_board(cell.x, cell.y))
			idx_counter += 1

			if spawn_map.has(cell):
				var sp_info: Dictionary = spawn_map[cell] as Dictionary
				var spawned := Tile.new(int(sp_info["kind"]), int(sp_info["special"]))
				spawned.scale = Vector2(1.38, 1.38)
				_set_tile(cell.x, cell.y, spawned)
			else:
				_set_tile(cell.x, cell.y, null)

		# Floating score / perk popups
		var popup_anchor: Vector2 = _board_rect.position + (
			cluster_sum / float(maxi(1, cluster_cnt))
		)
		popup_anchor.x = clampf(popup_anchor.x, _board_rect.position.x + 56.0, _board_rect.end.x - 56.0)
		popup_anchor.y = clampf(popup_anchor.y, _board_rect.position.y + 34.0, _board_rect.end.y - 34.0)
		var pt_col: Color = UiThemeFactory.ACCENT_GOLD_HOVER if has_favorite or combo_step >= 2 else Color("#FFFFFF")
		var label_str: String = "+%s" % UiThemeFactory.format_points(step_points)
		if combo_step >= 2:
			label_str += "  %d×!" % combo_step
		_add_popup(popup_anchor, label_str, pt_col, 20 if combo_step >= 2 else 17)
		if has_favorite:
			_add_popup(popup_anchor + Vector2(0.0, -24.0), "♥ FAVORITE +50%", accent_color.lightened(0.35), 13)
		if extra_moves > 0:
			_add_popup(popup_anchor + Vector2(0.0, 22.0), "+%d MOVE%s!" % [extra_moves, "S" if extra_moves > 1 else ""], UiThemeFactory.ACCENT_EMERALD, 15)

		match_resolved.emit({
			"points": step_points,
			"combo_step": combo_step,
			"cleared_count": clear_map.size(),
			"has_favorite": has_favorite,
			"sentiment_count": sentiment_count,
			"romance_count": romance_count,
			"extra_moves": extra_moves,
			"specials_spawned": specials_spawned,
			"specials_blasted": specials_blasted,
			"orb_origins": orb_origins,
			"accent_color": GemTextureFactory.get_color(primary_kind),
		})

		_last_focus_cells.clear()
		_collapse_and_refill()
		_redraw_all()

		# Wait for falling tiles to land cleanly
		var safety: float = 0.0
		while _any_tile_falling() and safety < 0.72:
			if not is_inside_tree() or gen != _board_generation:
				return
			await get_tree().process_frame
			safety += get_process_delta_time()

		# Brief tactile pause before checking next cascade
		var pause_t: float = 0.06
		while pause_t > 0.0:
			if not is_inside_tree() or gen != _board_generation:
				return
			await get_tree().process_frame
			pause_t -= get_process_delta_time()

	# Normalize scales/offsets
	for c in range(cols):
		for r in range(rows):
			var t: Tile = _get_tile(c, r)
			if t != null:
				t.offset = Vector2.ZERO
				t.falling = false
				t.vel_y = 0.0

	# Guarantee at least one valid move remains!
	if _find_best_valid_move().is_empty():
		_reshuffle_preserving_specials(true)

	_busy = false
	_idle_timer = 0.0
	_redraw_all()
	turn_settled.emit()


func _collapse_and_refill() -> void:
	for c in range(cols):
		var write_r: int = rows - 1
		for r in range(rows - 1, -1, -1):
			var t: Tile = _get_tile(c, r)
			if t != null:
				if r != write_r:
					_set_tile(c, write_r, t)
					_set_tile(c, r, null)
					t.offset.y = -float(write_r - r) * _cell_size
					t.falling = true
					t.vel_y = _cell_size * 2.5
				write_r -= 1
		var spawn_above: int = 1
		for r in range(write_r, -1, -1):
			var nt := Tile.new(_rng.randi_range(0, gem_count - 1), Special.NONE)
			nt.offset.y = -float(write_r - r + spawn_above) * _cell_size
			nt.falling = true
			nt.vel_y = _cell_size * 1.5
			_set_tile(c, r, nt)
			spawn_above += 1


func _any_tile_falling() -> bool:
	for c in range(cols):
		for r in range(rows):
			var t: Tile = _get_tile(c, r)
			if t != null and t.falling:
				return true
	return false


func _generate_fresh_grid() -> void:
	_grid.clear()
	for c in range(cols):
		var col_arr: Array = []
		col_arr.resize(rows)
		_grid.append(col_arr)

	for attempt in range(40):
		for c in range(cols):
			for r in range(rows):
				var banned: Array[int] = []
				if c >= 2:
					var k1: int = _get_tile_kind(c - 1, r)
					var k2: int = _get_tile_kind(c - 2, r)
					if k1 == k2 and k1 >= 0:
						banned.append(k1)
				if r >= 2:
					var k3: int = _get_tile_kind(c, r - 1)
					var k4: int = _get_tile_kind(c, r - 2)
					if k3 == k4 and k3 >= 0 and not banned.has(k3):
						banned.append(k3)
				var choices: Array[int] = []
				for k in range(gem_count):
					if not banned.has(k):
						choices.append(k)
				var picked: int = choices[_rng.randi_range(0, choices.size() - 1)]
				_set_tile(c, r, Tile.new(picked, Special.NONE))
		if not _find_best_valid_move().is_empty():
			return


func _reshuffle_preserving_specials(automatic: bool) -> void:
	var pool: Array[Tile] = []
	for c in range(cols):
		for r in range(rows):
			var t: Tile = _get_tile(c, r)
			if t != null:
				t.offset = Vector2.ZERO
				t.falling = false
				t.flash = 0.0
				pool.append(t)

	var placed_ok: bool = false
	for attempt in range(50):
		# Fisher-Yates shuffle
		for i in range(pool.size() - 1, 0, -1):
			var j: int = _rng.randi_range(0, i)
			var tmp: Tile = pool[i]
			pool[i] = pool[j]
			pool[j] = tmp
		var idx: int = 0
		for c in range(cols):
			for r in range(rows):
				_set_tile(c, r, pool[idx])
				idx += 1
		var groups: Array[Dictionary] = _find_match_groups_on_kinds(_snapshot_kinds())
		if groups.is_empty() and not _find_best_valid_move().is_empty():
			placed_ok = true
			break

	if not placed_ok:
		var saved_specials: Array[Dictionary] = []
		for t in pool:
			if t.special != Special.NONE:
				saved_specials.append({"kind": t.kind, "special": t.special})
		_generate_fresh_grid()
		for i in range(mini(saved_specials.size(), cols * rows)):
			@warning_ignore("integer_division")
			var rc: int = i % cols
			@warning_ignore("integer_division")
			var rr: int = i / cols
			var st_ref: Tile = _get_tile(rc, rr)
			if st_ref != null:
				st_ref.special = int(saved_specials[i]["special"])

	# Pop scale animation on every tile
	for c in range(cols):
		for r in range(rows):
			var t: Tile = _get_tile(c, r)
			if t != null:
				t.scale = Vector2(0.55, 0.55)
	SfxPlayer.play_shuffle()
	_add_popup(
		_board_rect.get_center(),
		"NO MOVES • SHUFFLED!" if automatic else "BOARD SHUFFLED!",
		UiThemeFactory.ACCENT_CYAN,
		18
	)
	board_reshuffled.emit(automatic)
	_redraw_all()


func _find_best_valid_move() -> Dictionary:
	var base: Array = _snapshot_kinds()
	var best: Dictionary = {}
	var best_score: float = -1.0

	if slide_mode:
		for r in range(rows):
			for step in range(1, cols):
				var test: Array = _clone_kinds(base)
				_shift_row_in_array(test, r, step)
				var groups: Array[Dictionary] = _find_match_groups_on_kinds(test)
				if not groups.is_empty():
					var sc: float = _score_hint_groups(groups) - float(mini(step, cols - step)) * 0.25
					if sc > best_score:
						best_score = sc
						var signed_step: int = step if step <= cols - step else (step - cols)
						best = {"mode": "slide", "axis": DragAxis.HORIZONTAL, "index": r, "step": signed_step, "cells": _flatten_group_cells(groups)}
		for c in range(cols):
			for step in range(1, rows):
				var test_v: Array = _clone_kinds(base)
				_shift_col_in_array(test_v, c, step)
				var groups_v: Array[Dictionary] = _find_match_groups_on_kinds(test_v)
				if not groups_v.is_empty():
					var sc_v: float = _score_hint_groups(groups_v) - float(mini(step, rows - step)) * 0.25
					if sc_v > best_score:
						best_score = sc_v
						var signed_v: int = step if step <= rows - step else (step - rows)
						best = {"mode": "slide", "axis": DragAxis.VERTICAL, "index": c, "step": signed_v, "cells": _flatten_group_cells(groups_v)}
	else:
		for c in range(cols):
			for r in range(rows):
				if c + 1 < cols:
					var tmp_h: int = int((base[c] as Array)[r])
					var nxt_h: int = int((base[c + 1] as Array)[r])
					if tmp_h != nxt_h:
						(base[c] as Array)[r] = nxt_h
						(base[c + 1] as Array)[r] = tmp_h
						var gh: Array[Dictionary] = _find_match_groups_on_kinds(base)
						(base[c] as Array)[r] = tmp_h
						(base[c + 1] as Array)[r] = nxt_h
						if not gh.is_empty():
							var sch: float = _score_hint_groups(gh)
							if sch > best_score:
								best_score = sch
								best = {"mode": "swap", "a": Vector2i(c, r), "b": Vector2i(c + 1, r)}
				if r + 1 < rows:
					var tmp_v: int = int((base[c] as Array)[r])
					var nxt_v: int = int((base[c] as Array)[r + 1])
					if tmp_v != nxt_v:
						(base[c] as Array)[r] = nxt_v
						(base[c] as Array)[r + 1] = tmp_v
						var gv: Array[Dictionary] = _find_match_groups_on_kinds(base)
						(base[c] as Array)[r] = tmp_v
						(base[c] as Array)[r + 1] = nxt_v
						if not gv.is_empty():
							var scv: float = _score_hint_groups(gv)
							if scv > best_score:
								best_score = scv
								best = {"mode": "swap", "a": Vector2i(c, r), "b": Vector2i(c, r + 1)}
	return best


func _score_hint_groups(groups: Array[Dictionary]) -> float:
	var sc: float = 0.0
	for g in groups:
		var cells: Array = g["cells"] as Array
		var n: int = cells.size()
		sc += float(n) * (2.5 if n >= 5 else (1.8 if n == 4 else 1.0))
		if int(g["kind"]) == favorite_gem:
			sc += 2.2
	return sc


func _flatten_group_cells(groups: Array[Dictionary]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for g in groups:
		var cells: Array = g["cells"] as Array
		for cv in cells:
			var v: Vector2i = cv as Vector2i
			if not out.has(v):
				out.append(v)
	return out


func _find_match_groups_on_kinds(kinds: Array) -> Array[Dictionary]:
	var h_runs: Array[Dictionary] = []
	var v_runs: Array[Dictionary] = []

	for r in range(rows):
		var c: int = 0
		while c < cols:
			var k: int = int((kinds[c] as Array)[r])
			if k < 0:
				c += 1
				continue
			var run_end: int = c + 1
			while run_end < cols and int((kinds[run_end] as Array)[r]) == k:
				run_end += 1
			var length: int = run_end - c
			if length >= 3:
				var run_cells: Array[Vector2i] = []
				for x in range(c, run_end):
					run_cells.append(Vector2i(x, r))
				h_runs.append({"kind": k, "len": length, "cells": run_cells, "horiz": true})
			c = run_end

	for c in range(cols):
		var col_a: Array = kinds[c] as Array
		var r: int = 0
		while r < rows:
			var k: int = int(col_a[r])
			if k < 0:
				r += 1
				continue
			var run_end: int = r + 1
			while run_end < rows and int(col_a[run_end]) == k:
				run_end += 1
			var length: int = run_end - r
			if length >= 3:
				var run_cells: Array[Vector2i] = []
				for y in range(r, run_end):
					run_cells.append(Vector2i(c, y))
				v_runs.append({"kind": k, "len": length, "cells": run_cells, "horiz": false})
			r = run_end

	var all_runs: Array[Dictionary] = []
	all_runs.append_array(h_runs)
	all_runs.append_array(v_runs)
	if all_runs.is_empty():
		return []

	# Merge intersecting runs of the same gem kind
	var visited: Array[bool] = []
	visited.resize(all_runs.size())
	visited.fill(false)

	var groups: Array[Dictionary] = []
	for i in range(all_runs.size()):
		if visited[i]:
			continue
		visited[i] = true
		var kind_i: int = int(all_runs[i]["kind"])
		var comp_queue: Array[int] = [i]
		var cell_counts: Dictionary = {} # Vector2i -> int
		var max_h: int = 0
		var max_v: int = 0

		while not comp_queue.is_empty():
			var ri: int = comp_queue.pop_front()
			var run: Dictionary = all_runs[ri]
			if bool(run["horiz"]):
				max_h = maxi(max_h, int(run["len"]))
			else:
				max_v = maxi(max_v, int(run["len"]))
			var r_cells: Array = run["cells"] as Array
			for cv in r_cells:
				var v: Vector2i = cv as Vector2i
				cell_counts[v] = int(cell_counts.get(v, 0)) + 1

			for j in range(all_runs.size()):
				if visited[j] or int(all_runs[j]["kind"]) != kind_i:
					continue
				var other_cells: Array = all_runs[j]["cells"] as Array
				var overlaps: bool = false
				for ocv in other_cells:
					if cell_counts.has(ocv as Vector2i):
						overlaps = true
						break
				if overlaps:
					visited[j] = true
					comp_queue.append(j)

		var merged_cells: Array[Vector2i] = []
		var intersection_cell := Vector2i(-1, -1)
		for kv in cell_counts.keys():
			var cell_v: Vector2i = kv as Vector2i
			merged_cells.append(cell_v)
			if int(cell_counts[kv]) >= 2 and intersection_cell.x < 0:
				intersection_cell = cell_v

		groups.append({
			"kind": kind_i,
			"cells": merged_cells,
			"max_h": max_h,
			"max_v": max_v,
			"is_lt": (max_h >= 3 and max_v >= 3),
			"intersection": intersection_cell,
		})
	return groups


func _pick_special_anchor(group: Dictionary) -> Vector2i:
	var cells: Array = group["cells"] as Array
	for fc in _last_focus_cells:
		if cells.has(fc):
			return fc
	var inter: Vector2i = group["intersection"] as Vector2i
	if inter.x >= 0:
		return inter
	@warning_ignore("integer_division")
	return cells[cells.size() / 2] as Vector2i


func _snapshot_kinds() -> Array:
	var out: Array = []
	for c in range(cols):
		var col_a: Array = []
		col_a.resize(rows)
		for r in range(rows):
			var t: Tile = _get_tile(c, r)
			col_a[r] = t.kind if t != null else -1
		out.append(col_a)
	return out


func _clone_kinds(src: Array) -> Array:
	var out: Array = []
	for c in range(src.size()):
		out.append((src[c] as Array).duplicate())
	return out


func _shift_row_in_array(kinds: Array, r: int, step: int) -> void:
	var buf: Array[int] = []
	buf.resize(cols)
	for c in range(cols):
		buf[posmod(c + step, cols)] = int((kinds[c] as Array)[r])
	for c in range(cols):
		(kinds[c] as Array)[r] = buf[c]


func _shift_col_in_array(kinds: Array, c: int, step: int) -> void:
	var col_a: Array = kinds[c] as Array
	var buf: Array[int] = []
	buf.resize(rows)
	for r in range(rows):
		buf[posmod(r + step, rows)] = int(col_a[r])
	for r in range(rows):
		col_a[r] = buf[r]


func _get_tile(c: int, r: int) -> Tile:
	if not _in_bounds(c, r) or _grid.size() != cols:
		return null
	var v: Variant = (_grid[c] as Array)[r]
	return v as Tile if v is Tile else null


func _set_tile(c: int, r: int, t: Tile) -> void:
	if _in_bounds(c, r) and _grid.size() == cols:
		(_grid[c] as Array)[r] = t


func _get_tile_kind(c: int, r: int) -> int:
	var t: Tile = _get_tile(c, r)
	return t.kind if t != null else -1


func _in_bounds(c: int, r: int) -> bool:
	return c >= 0 and c < cols and r >= 0 and r < rows


func _pos_to_cell(local_pos: Vector2) -> Vector2i:
	if not _board_rect.has_point(local_pos):
		return Vector2i(-1, -1)
	var c: int = int(floor((local_pos.x - _board_rect.position.x) / _cell_size))
	var r: int = int(floor((local_pos.y - _board_rect.position.y) / _cell_size))
	if _in_bounds(c, r):
		return Vector2i(c, r)
	return Vector2i(-1, -1)


func _cell_center_board(c: int, r: int) -> Vector2:
	return Vector2((float(c) + 0.5) * _cell_size, (float(r) + 0.5) * _cell_size)


func _zero_all_offsets() -> void:
	for c in range(cols):
		for r in range(rows):
			var t: Tile = _get_tile(c, r)
			if t != null:
				t.offset = Vector2.ZERO


func _cancel_interaction() -> void:
	_pressing = false
	_drag_axis = DragAxis.NONE
	_drag_px = 0.0
	_last_drag_step = 0
	_selected_cell = Vector2i(-1, -1)
	_preview_match_cells.clear()
	_snap_anim_active = false
	_snap_axis = DragAxis.NONE
	_snap_px = 0.0


func _clear_hint() -> void:
	_hint_active = false
	_hint_info.clear()
	_idle_timer = 0.0


func _emit_gem_burst(pos: Vector2, col: Color, count: int) -> void:
	for i in range(count):
		var ang: float = _rng.randf_range(0.0, TAU)
		var spd: float = _rng.randf_range(65.0, 220.0)
		_particles.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd + Vector2(0.0, -55.0),
			"sz": _rng.randf_range(4.0, 8.5),
			"color": col.lightened(_rng.randf_range(0.05, 0.45)),
			"life": 0.0,
			"dur": _rng.randf_range(0.32, 0.58),
		})


func _add_beam(kind_str: String, cell: Vector2i, col: Color) -> void:
	_beams.append({
		"kind": kind_str,
		"cell": cell,
		"color": col,
		"life": 0.0,
		"dur": 0.30,
	})


func _add_popup(pos: Vector2, text_str: String, col: Color, font_size: int) -> void:
	_popups.append({
		"pos": pos,
		"text": text_str,
		"color": col,
		"size": font_size,
		"life": 0.0,
		"dur": 0.92,
		"speed": 48.0,
	})


func _redraw_all() -> void:
	queue_redraw()
	if _tile_clip != null:
		_tile_clip.queue_redraw()
	if _fx_layer != null:
		_fx_layer.queue_redraw()


func _draw() -> void:
	# Outer velvet shadow & jewel border frame around the grid
	var outer := _board_rect.grow(_frame_pad)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#1B122C", 0.96)
	sb.border_color = accent_color.darkened(0.18)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(18)
	sb.shadow_color = Color(0.02, 0.0, 0.06, 0.55)
	sb.shadow_size = 18
	sb.shadow_offset = Vector2(0.0, 7.0)
	draw_style_box(sb, outer)

	# Delicate inner rim around tile clip rect
	draw_rect(_board_rect.grow(1.5), Color(1.0, 1.0, 1.0, 0.14), false, 1.5)


func _draw_clipped_tiles(canvas: Control) -> void:
	if _grid.size() != cols:
		return

	# 1) Subtle checkerboard cells
	for c in range(cols):
		for r in range(rows):
			var is_alt: bool = (c + r) % 2 == 0
			var cell_col: Color = Color("#24183A") if is_alt else Color("#1D1330")
			var rect := Rect2(float(c) * _cell_size, float(r) * _cell_size, _cell_size, _cell_size)
			canvas.draw_rect(rect, cell_col, true)

	# 2) Active sliding row/col glowing rail
	var active_axis: int = _drag_axis if _pressing else (_snap_axis if _snap_anim_active else DragAxis.NONE)
	var active_idx: int = (_press_cell.y if active_axis == DragAxis.HORIZONTAL else _press_cell.x) if _pressing else _snap_index
	var active_px: float = _drag_px if _pressing else _snap_px
	var has_preview_match: bool = not _preview_match_cells.is_empty()

	if active_axis == DragAxis.HORIZONTAL:
		var rail_col: Color = Color(1.0, 0.84, 0.38, 0.22) if has_preview_match else Color(accent_color.r, accent_color.g, accent_color.b, 0.16)
		var r_rect := Rect2(0.0, float(active_idx) * _cell_size, _board_rect.size.x, _cell_size)
		canvas.draw_rect(r_rect, rail_col, true)
		canvas.draw_rect(r_rect, Color(1.0, 0.88, 0.55, 0.65) if has_preview_match else Color(1.0, 1.0, 1.0, 0.25), false, 2.0)
	elif active_axis == DragAxis.VERTICAL:
		var rail_col_v: Color = Color(1.0, 0.84, 0.38, 0.22) if has_preview_match else Color(accent_color.r, accent_color.g, accent_color.b, 0.16)
		var c_rect := Rect2(float(active_idx) * _cell_size, 0.0, _cell_size, _board_rect.size.y)
		canvas.draw_rect(c_rect, rail_col_v, true)
		canvas.draw_rect(c_rect, Color(1.0, 0.88, 0.55, 0.65) if has_preview_match else Color(1.0, 1.0, 1.0, 0.25), false, 2.0)

	# 3) Hover / Selected highlight
	if _hover_cell.x >= 0 and not _busy and not input_locked and active_axis == DragAxis.NONE:
		var h_rect := Rect2(float(_hover_cell.x) * _cell_size + 2.0, float(_hover_cell.y) * _cell_size + 2.0, _cell_size - 4.0, _cell_size - 4.0)
		canvas.draw_rect(h_rect, Color(1.0, 1.0, 1.0, 0.08), true)

	if _selected_cell.x >= 0 and not _busy:
		var pulse: float = 0.65 + 0.35 * sin(_anim_time * 6.5)
		var s_rect := Rect2(float(_selected_cell.x) * _cell_size + 2.5, float(_selected_cell.y) * _cell_size + 2.5, _cell_size - 5.0, _cell_size - 5.0)
		canvas.draw_rect(s_rect, Color(accent_color.r, accent_color.g, accent_color.b, 0.20), true)
		canvas.draw_rect(s_rect, Color(1.0, 0.90, 0.60, pulse), false, 2.8)
		if slide_mode:
			# Subtle row/col guides reminding player they can click along the same line
			canvas.draw_rect(Rect2(0.0, float(_selected_cell.y) * _cell_size, _board_rect.size.x, _cell_size), Color(1.0, 1.0, 1.0, 0.045), true)
			canvas.draw_rect(Rect2(float(_selected_cell.x) * _cell_size, 0.0, _cell_size, _board_rect.size.y), Color(1.0, 1.0, 1.0, 0.045), true)

	# 4) Hint highlight behind tiles
	if _hint_active and not _hint_info.is_empty() and not _busy:
		var hp: float = 0.5 + 0.5 * sin(_anim_time * 5.2)
		var hmode: String = str(_hint_info.get("mode", ""))
		if hmode == "slide":
			var h_axis: int = int(_hint_info["axis"])
			var h_idx: int = int(_hint_info["index"])
			var glow := Color(1.0, 0.85, 0.38, 0.14 + hp * 0.16)
			if h_axis == DragAxis.HORIZONTAL:
				canvas.draw_rect(Rect2(0.0, float(h_idx) * _cell_size, _board_rect.size.x, _cell_size), glow, true)
			else:
				canvas.draw_rect(Rect2(float(h_idx) * _cell_size, 0.0, _cell_size, _board_rect.size.y), glow, true)
		elif hmode == "swap":
			for key_name in ["a", "b"]:
				var hc: Vector2i = _hint_info[key_name] as Vector2i
				var hr := Rect2(float(hc.x) * _cell_size + 3.0, float(hc.y) * _cell_size + 3.0, _cell_size - 6.0, _cell_size - 6.0)
				canvas.draw_rect(hr, Color(1.0, 0.85, 0.38, 0.18 + hp * 0.22), true)
				canvas.draw_rect(hr, Color(1.0, 0.92, 0.58, 0.65 + hp * 0.35), false, 2.8)

	# 5) Draw all jewel tokens (with seamless toroidal wrap-around for sliding row/col!)
	for c in range(cols):
		for r in range(rows):
			var t: Tile = _get_tile(c, r)
			if t == null:
				continue
			var base_center: Vector2 = _cell_center_board(c, r) + t.offset
			if active_axis == DragAxis.HORIZONTAL and r == active_idx:
				var span_x: float = float(cols) * _cell_size
				var wrapped_x: float = fposmod(base_center.x + active_px, span_x)
				for wrap_copy in [-1, 0, 1]:
					var draw_pos := Vector2(wrapped_x + float(wrap_copy) * span_x, base_center.y)
					if draw_pos.x > -_cell_size and draw_pos.x < span_x + _cell_size:
						_draw_single_tile(canvas, t, draw_pos, c == _press_cell.x and _pressing)
			elif active_axis == DragAxis.VERTICAL and c == active_idx:
				var span_y: float = float(rows) * _cell_size
				var wrapped_y: float = fposmod(base_center.y + active_px, span_y)
				for wrap_copy in [-1, 0, 1]:
					var draw_pos_v := Vector2(base_center.x, wrapped_y + float(wrap_copy) * span_y)
					if draw_pos_v.y > -_cell_size and draw_pos_v.y < span_y + _cell_size:
						_draw_single_tile(canvas, t, draw_pos_v, r == _press_cell.y and _pressing)
			else:
				var is_grabbed: bool = (_pressing and c == _press_cell.x and r == _press_cell.y)
				_draw_single_tile(canvas, t, base_center, is_grabbed)

	# 6) Live match preview rings while sliding!
	if has_preview_match and _pressing and _drag_axis != DragAxis.NONE:
		var pulse_m: float = 0.65 + 0.35 * sin(_anim_time * 11.0)
		for kv in _preview_match_cells.keys():
			var mc: Vector2i = kv as Vector2i
			var m_center: Vector2 = _cell_center_board(mc.x, mc.y)
			canvas.draw_arc(m_center, _cell_size * 0.44, 0.0, TAU, 32, Color(1.0, 0.94, 0.56, 0.90 * pulse_m), 3.2, true)
			canvas.draw_circle(m_center + Vector2(_cell_size * 0.28, -_cell_size * 0.28), 4.0, Color("#FFF9D6"))

	# 7) Directional arrow overlay for slide hint
	if _hint_active and not _hint_info.is_empty() and str(_hint_info.get("mode", "")) == "slide" and not _busy:
		var h_axis: int = int(_hint_info["axis"])
		var h_idx: int = int(_hint_info["index"])
		var h_step: int = int(_hint_info["step"])
		var sign_dir: float = 1.0 if h_step > 0 else -1.0
		var bob: float = sin(_anim_time * 5.2) * 7.0 * sign_dir
		var col_arr := Color(1.0, 0.93, 0.55, 0.92)
		if h_axis == DragAxis.HORIZONTAL:
			var cy: float = (float(h_idx) + 0.5) * _cell_size
			for frac in [0.22, 0.50, 0.78]:
				var ax: float = _board_rect.size.x * frac + bob
				_draw_chevron(canvas, Vector2(ax, cy), Vector2(sign_dir, 0.0), 10.0, col_arr)
		else:
			var cx: float = (float(h_idx) + 0.5) * _cell_size
			for frac in [0.22, 0.50, 0.78]:
				var ay: float = _board_rect.size.y * frac + bob
				_draw_chevron(canvas, Vector2(cx, ay), Vector2(0.0, sign_dir), 10.0, col_arr)


func _draw_single_tile(canvas: Control, t: Tile, center: Vector2, emphasized: bool) -> void:
	var scale_v: Vector2 = t.scale * (1.07 if emphasized else 1.0)
	var icon_sz: Vector2 = Vector2(_cell_size * 0.84, _cell_size * 0.84) * scale_v

	# Subtle warm favorite-gem aura dot
	if t.kind == favorite_gem:
		var fav_a: float = 0.14 + 0.08 * sin(_anim_time * 3.4 + center.x * 0.02)
		var gc: Color = GemTextureFactory.get_light_color(t.kind)
		canvas.draw_circle(center, _cell_size * 0.38 * scale_v.x, Color(gc.r, gc.g, gc.b, fav_a))

	# Special power-gem halo behind token
	if t.special == Special.NOVA:
		var nr: float = _cell_size * (0.43 + 0.04 * sin(_anim_time * 7.0)) * scale_v.x
		canvas.draw_circle(center, nr, Color(1.0, 0.90, 0.50, 0.30))
		canvas.draw_arc(center, nr, 0.0, TAU, 28, Color("#FFE985"), 2.8, true)
	elif t.special == Special.LINE_H or t.special == Special.LINE_V:
		var lr: float = _cell_size * 0.42 * scale_v.x
		canvas.draw_arc(center, lr, 0.0, TAU, 24, Color(1.0, 0.95, 0.75, 0.82), 2.2, true)

	var tex: Texture2D = GemTextureFactory.get_texture(t.kind)
	var dst := Rect2(center - icon_sz * 0.5, icon_sz)
	var mod_col: Color = Color(1.0, 1.0, 1.0, 1.0)
	if t.flash > 0.01:
		mod_col = Color(1.0 + t.flash * 0.9, 1.0 + t.flash * 0.9, 1.0 + t.flash * 0.9, 1.0)
	canvas.draw_texture_rect(tex, dst, false, mod_col)

	# Tiny golden crown sparkle on Favorite Gem
	if t.kind == favorite_gem and t.special == Special.NONE and t.scale.x > 0.65:
		var dot_pos: Vector2 = center + Vector2(_cell_size * 0.28, -_cell_size * 0.28)
		canvas.draw_circle(dot_pos, 4.2, Color("#FFF2A8", 0.92))
		canvas.draw_circle(dot_pos, 2.2, Color("#FFAE1F"))

	# Crisp directional chevrons / star badge for Special gems
	if t.special == Special.LINE_H:
		var sep: float = _cell_size * 0.26 * scale_v.x
		_draw_chevron(canvas, center + Vector2(-sep, 0.0), Vector2(-1.0, 0.0), 6.5, Color("#FFFFFF", 0.95))
		_draw_chevron(canvas, center + Vector2(sep, 0.0), Vector2(1.0, 0.0), 6.5, Color("#FFFFFF", 0.95))
	elif t.special == Special.LINE_V:
		var sep_v: float = _cell_size * 0.26 * scale_v.y
		_draw_chevron(canvas, center + Vector2(0.0, -sep_v), Vector2(0.0, -1.0), 6.5, Color("#FFFFFF", 0.95))
		_draw_chevron(canvas, center + Vector2(0.0, sep_v), Vector2(0.0, 1.0), 6.5, Color("#FFFFFF", 0.95))
	elif t.special == Special.NOVA:
		var sr: float = _cell_size * 0.18 * scale_v.x
		var rot: float = _anim_time * 2.4
		var pts := PackedVector2Array()
		for i in range(8):
			var a: float = rot + float(i) * (PI * 0.25)
			var rad: float = sr if i % 2 == 0 else sr * 0.36
			pts.append(center + Vector2(cos(a) * rad, sin(a) * rad))
		canvas.draw_colored_polygon(pts, Color("#FFFBE0", 0.96))


func _draw_chevron(canvas: Control, pos: Vector2, dir: Vector2, sz: float, col: Color) -> void:
	var perp := Vector2(-dir.y, dir.x)
	var pts := PackedVector2Array([
		pos - dir * sz * 0.55 + perp * sz * 0.65,
		pos + dir * sz * 0.55,
		pos - dir * sz * 0.55 - perp * sz * 0.65,
	])
	canvas.draw_polyline(pts, Color("#150A24", 0.55), 4.2, true)
	canvas.draw_polyline(pts, col, 2.4, true)


func _draw_fx_overlay(canvas: Control) -> void:
	# Line / Nova blast beams
	for b in _beams:
		var t: float = clampf(float(b["life"]) / float(b["dur"]), 0.0, 1.0)
		var alpha: float = (1.0 - t) * 0.85
		var c: Color = b["color"] as Color
		c.a = alpha
		var cell: Vector2i = b["cell"] as Vector2i
		var center: Vector2 = _board_rect.position + _cell_center_board(cell.x, cell.y)
		var kind_s: String = str(b["kind"])
		if kind_s == "h":
			var bh: float = _cell_size * lerpf(0.68, 0.08, t)
			canvas.draw_rect(Rect2(_board_rect.position.x, center.y - bh * 0.5, _board_rect.size.x, bh), c, true)
			canvas.draw_rect(Rect2(_board_rect.position.x, center.y - bh * 0.2, _board_rect.size.x, bh * 0.4), Color(1.0, 1.0, 1.0, alpha), true)
		elif kind_s == "v":
			var bw: float = _cell_size * lerpf(0.68, 0.08, t)
			canvas.draw_rect(Rect2(center.x - bw * 0.5, _board_rect.position.y, bw, _board_rect.size.y), c, true)
			canvas.draw_rect(Rect2(center.x - bw * 0.2, _board_rect.position.y, bw * 0.4, _board_rect.size.y), Color(1.0, 1.0, 1.0, alpha), true)
		else:
			var rad: float = _cell_size * lerpf(0.4, 2.35, 1.0 - pow(1.0 - t, 2.6))
			canvas.draw_circle(center, rad * 0.72, Color(c.r, c.g, c.b, alpha * 0.35))
			canvas.draw_arc(center, rad, 0.0, TAU, 36, Color(1.0, 0.96, 0.78, alpha), lerpf(10.0, 1.5, t), true)

	# Burst shard particles
	for p in _particles:
		var t: float = clampf(float(p["life"]) / float(p["dur"]), 0.0, 1.0)
		var c: Color = p["color"] as Color
		c.a = 1.0 - pow(t, 1.6)
		var pos: Vector2 = p["pos"] as Vector2
		var sz: float = float(p["sz"]) * (1.0 - t * 0.55)
		var pts := PackedVector2Array([
			pos + Vector2(0.0, -sz),
			pos + Vector2(sz * 0.75, 0.0),
			pos + Vector2(0.0, sz),
			pos + Vector2(-sz * 0.75, 0.0),
		])
		canvas.draw_colored_polygon(pts, c)

	# Floating score & bonus popups
	var font: Font = ThemeDB.fallback_font
	for pop in _popups:
		var t: float = clampf(float(pop["life"]) / float(pop["dur"]), 0.0, 1.0)
		var alpha: float = clampf(minf(t * 7.0, 1.0) * (1.0 - pow(maxf(0.0, t - 0.35) / 0.65, 1.8)), 0.0, 1.0)
		var txt: String = str(pop["text"])
		var fsize: int = int(pop["size"])
		var pos: Vector2 = pop["pos"] as Vector2
		var col: Color = pop["color"] as Color
		col.a = alpha
		var shadow := Color(0.05, 0.02, 0.10, alpha * 0.88)
		var text_w: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1.0, fsize).x
		var draw_pt := Vector2(pos.x - text_w * 0.5, pos.y)
		canvas.draw_string(font, draw_pt + Vector2(0.0, 2.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsize, shadow)
		canvas.draw_string(font, draw_pt + Vector2(1.5, 0.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsize, shadow)
		canvas.draw_string(font, draw_pt + Vector2(-1.5, 0.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsize, shadow)
		canvas.draw_string(font, draw_pt, txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsize, col)


class _TileClipLayer extends Control:
	var board: Match3Board

	func _draw() -> void:
		if board != null:
			board._draw_clipped_tiles(self)


class _FxOverlayLayer extends Control:
	var board: Match3Board

	func _draw() -> void:
		if board != null:
			board._draw_fx_overlay(self)
