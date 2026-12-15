class_name PCBEditorModal
extends Control

signal repaired(comp_id: String, hints_used: int)
signal closed_cancelled
signal trace_lab_next_requested(difficulty: String)

var _comp_id: String = ""
var _puzzle: Dictionary = {}
var _is_trace_lab: bool = false
var _trace_lab_diff: String = "medium"

var _title_lbl: Label
var _subtitle_lbl: Label
var _status_lbl: Label
var _net_pills_box: HBoxContainer
var _board_canvas: Control
var _undo_btn: Button
var _clear_btn: Button
var _hint_btn: Button
var _close_btn: Button
var _next_lab_btn: Button
var _diff_bar: HBoxContainer

# Board logical state
var _cols: int = 5
var _rows: int = 5
var _obstacles: Dictionary = {} # Vector2i -> true
var _nets: Array = []
var _paths: Dictionary = {} # net_id -> Array[Vector2i]
var _hinted_nets: Dictionary = {} # net_id -> true
var _undo_stack: Array = []
var _hints_used: int = 0

# Drag state
var _drawing_net_id: String = ""
var _solved: bool = false
var _solve_timer: float = 0.0
var _anim_time: float = 0.0
var _short_flash_pos: Vector2 = Vector2.ZERO
var _short_flash_timer: float = 0.0
var _sparks: Array = [] # { "pos": Vector2, "vel": Vector2, "life": float, "col": Color }

# Computed board layout inside _board_canvas
var _cell_size: float = 64.0
var _board_origin: Vector2 = Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func open_for_component(comp_id: String, puzzle: Dictionary, is_trace_lab: bool = false, diff: String = "medium") -> void:
	_comp_id = comp_id
	_puzzle = puzzle.duplicate(true)
	_is_trace_lab = is_trace_lab
	_trace_lab_diff = diff
	_hints_used = 0
	_solved = false
	_solve_timer = 0.0
	_drawing_net_id = ""
	_undo_stack.clear()
	_hinted_nets.clear()
	_sparks.clear()

	_cols = int(_puzzle.get("cols", 5))
	_rows = int(_puzzle.get("rows", 5))
	_obstacles.clear()
	for o in _puzzle.get("obstacles", []):
		_obstacles[o] = true

	_nets = _puzzle.get("nets", [])
	_paths.clear()
	for net in _nets:
		_paths[str(net["id"])] = []

	_title_lbl.text = str(_puzzle.get("title", "PCB Trace Repair"))
	_subtitle_lbl.text = str(_puzzle.get("subtitle", "Drag from pin to pin to redraw severed copper traces."))
	_status_lbl.text = "Left-Drag from any gold pad to draw traces  •  Right-Click a trace to clear it"
	_status_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)

	_diff_bar.visible = _is_trace_lab
	_next_lab_btn.visible = false
	_close_btn.text = "Exit Trace Lab" if _is_trace_lab else "Back to Bench"
	_refresh_net_pills()
	_update_hint_button_text()
	visible = true
	_board_canvas.queue_redraw()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.05, 0.07, 0.84)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(780, 646)
	frame.add_theme_stylebox_override(
		"panel",
		UIThemeFactory.make_panel_style(Color(0.055, 0.088, 0.115, 0.98), Color(0.24, 0.82, 0.76, 0.88), 14, 2, 22, 16)
	)
	center.add_child(frame)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	frame.add_child(vbox)

	# Header bar
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	vbox.add_child(hdr)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	hdr.add_child(title_box)

	var scope_tag := Label.new()
	scope_tag.text = "MICROSCOPE TRACE REPAIR STATION  //  CONTINUITY MODE"
	scope_tag.add_theme_font_size_override("font_size", 11)
	scope_tag.add_theme_color_override("font_color", UIThemeFactory.COL_ACCENT)
	title_box.add_child(scope_tag)

	_title_lbl = Label.new()
	_title_lbl.text = "PCB Trace Repair"
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_TEXT)
	title_box.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.text = "Connect matching pins without crossing traces."
	_subtitle_lbl.add_theme_font_size_override("font_size", 13)
	_subtitle_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	title_box.add_child(_subtitle_lbl)

	# Trace Lab difficulty selector (visible only in Trace Lab mode)
	_diff_bar = HBoxContainer.new()
	_diff_bar.add_theme_constant_override("separation", 6)
	_diff_bar.visible = false
	hdr.add_child(_diff_bar)
	for d in ["easy", "medium", "hard", "expert"]:
		var dbtn := Button.new()
		dbtn.text = d.capitalize()
		UIThemeFactory.style_button(dbtn, UIThemeFactory.COL_AMBER if d == "expert" else UIThemeFactory.COL_ACCENT, false, 12)
		dbtn.pressed.connect(func() -> void:
			SfxPlayer.play("click")
			_trace_lab_diff = d
			trace_lab_next_requested.emit(d)
		)
		_diff_bar.add_child(dbtn)

	# Net status pills row
	_net_pills_box = HBoxContainer.new()
	_net_pills_box.add_theme_constant_override("separation", 8)
	_net_pills_box.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(_net_pills_box)

	# Interactive PCB Canvas
	_board_canvas = Control.new()
	_board_canvas.custom_minimum_size = Vector2(720, 420)
	_board_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_board_canvas.mouse_default_cursor_shape = Control.CURSOR_CROSS
	_board_canvas.draw.connect(_on_board_draw)
	_board_canvas.gui_input.connect(_on_board_gui_input)
	vbox.add_child(_board_canvas)

	# Status feedback label
	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 13)
	_status_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	vbox.add_child(_status_lbl)

	# Footer controls
	var ftr := HBoxContainer.new()
	ftr.add_theme_constant_override("separation", 10)
	vbox.add_child(ftr)

	_undo_btn = Button.new()
	_undo_btn.text = "Undo"
	UIThemeFactory.style_button(_undo_btn, UIThemeFactory.COL_ACCENT, false, 14)
	_undo_btn.pressed.connect(_on_undo)
	ftr.add_child(_undo_btn)

	_clear_btn = Button.new()
	_clear_btn.text = "Clear Board"
	UIThemeFactory.style_button(_clear_btn, UIThemeFactory.COL_DANGER, false, 14)
	_clear_btn.pressed.connect(_on_clear_board)
	ftr.add_child(_clear_btn)

	_hint_btn = Button.new()
	_hint_btn.text = "Schematic Hint"
	UIThemeFactory.style_button(_hint_btn, UIThemeFactory.COL_AMBER, false, 14)
	_hint_btn.pressed.connect(_on_hint)
	ftr.add_child(_hint_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ftr.add_child(spacer)

	_next_lab_btn = Button.new()
	_next_lab_btn.text = "Next PCB Board >>"
	UIThemeFactory.style_button(_next_lab_btn, UIThemeFactory.COL_SUCCESS, true, 15)
	_next_lab_btn.visible = false
	_next_lab_btn.pressed.connect(func() -> void:
		SfxPlayer.play("click")
		trace_lab_next_requested.emit(_trace_lab_diff)
	)
	ftr.add_child(_next_lab_btn)

	_close_btn = Button.new()
	_close_btn.text = "Back to Bench"
	UIThemeFactory.style_button(_close_btn, UIThemeFactory.COL_MUTED, false, 14)
	_close_btn.pressed.connect(func() -> void:
		SfxPlayer.play("click")
		visible = false
		closed_cancelled.emit()
	)
	ftr.add_child(_close_btn)


func _update_hint_button_text() -> void:
	if GameState.has_upgrade("thermal_scanner"):
		_hint_btn.text = "Thermal Hint (Free)"
	else:
		_hint_btn.text = "Schematic Hint"


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_time += delta
	if _short_flash_timer > 0.0:
		_short_flash_timer = maxf(0.0, _short_flash_timer - delta)

	# Update solder sparks
	var alive: Array = []
	for s in _sparks:
		s["life"] -= delta
		if s["life"] > 0.0:
			s["pos"] += s["vel"] * delta
			s["vel"] *= 0.92
			alive.append(s)
	_sparks = alive

	if _solved and not _is_trace_lab:
		_solve_timer += delta
		if _solve_timer >= 1.15:
			visible = false
			repaired.emit(_comp_id, _hints_used)
			return

	_board_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_Z and event.ctrl_pressed:
			_on_undo()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE and not _solved:
			visible = false
			closed_cancelled.emit()
			get_viewport().set_input_as_handled()


func _compute_board_metrics() -> void:
	var sz := _board_canvas.size
	var usable := sz - Vector2(72.0, 52.0)
	_cell_size = floorf(minf(usable.x / float(maxi(_cols, 1)), usable.y / float(maxi(_rows, 1))))
	_cell_size = clampf(_cell_size, 36.0, 74.0)
	var total := Vector2(float(_cols) * _cell_size, float(_rows) * _cell_size)
	_board_origin = (sz - total) * 0.5


func _cell_center(c: Vector2i) -> Vector2:
	return _board_origin + Vector2((float(c.x) + 0.5) * _cell_size, (float(c.y) + 0.5) * _cell_size)


func _pos_to_cell(pos: Vector2) -> Vector2i:
	var rel := pos - _board_origin
	var cx := int(floorf(rel.x / _cell_size))
	var cy := int(floorf(rel.y / _cell_size))
	if cx < 0 or cx >= _cols or cy < 0 or cy >= _rows:
		return Vector2i(-1, -1)
	return Vector2i(cx, cy)


func _get_net(net_id: String) -> Dictionary:
	for n in _nets:
		if str(n["id"]) == net_id:
			return n
	return {}


func _is_net_connected(net_id: String) -> bool:
	var net := _get_net(net_id)
	if net.is_empty():
		return false
	var path: Array = _paths.get(net_id, [])
	if path.size() < 2:
		return false
	var a: Vector2i = path[0]
	var b: Vector2i = path[path.size() - 1]
	return (a == net["start"] and b == net["end"]) or (a == net["end"] and b == net["start"])


func _find_endpoint_net(cell: Vector2i) -> String:
	for n in _nets:
		if n["start"] == cell or n["end"] == cell:
			return str(n["id"])
	return ""


func _find_path_owner(cell: Vector2i) -> String:
	for nid in _paths.keys():
		var p: Array = _paths[nid]
		if cell in p:
			return str(nid)
	return ""


func _push_undo_snapshot() -> void:
	var snap: Dictionary = {}
	for k in _paths.keys():
		snap[k] = (_paths[k] as Array).duplicate()
	_undo_stack.append(snap)
	if _undo_stack.size() > 40:
		_undo_stack.remove_at(0)


func _on_undo() -> void:
	if _solved or _undo_stack.is_empty():
		return
	var prev: Dictionary = _undo_stack.pop_back()
	_paths = prev
	_drawing_net_id = ""
	SfxPlayer.play("trace_erase")
	_refresh_net_pills()
	_board_canvas.queue_redraw()


func _on_clear_board() -> void:
	if _solved:
		return
	_push_undo_snapshot()
	for n in _nets:
		_paths[str(n["id"])] = []
	_drawing_net_id = ""
	SfxPlayer.play("trace_erase")
	_status_lbl.text = "Board cleared. Drag from any gold pin pad to begin routing."
	_status_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	_refresh_net_pills()
	_board_canvas.queue_redraw()


func _on_hint() -> void:
	if _solved:
		return
	for n in _nets:
		var nid := str(n["id"])
		if not _is_net_connected(nid) and not _hinted_nets.has(nid):
			_hinted_nets[nid] = true
			if not GameState.has_upgrade("thermal_scanner"):
				_hints_used += 1
			SfxPlayer.play("click")
			_status_lbl.text = "Schematic guide overlaid for net [%s] — follow the dashed copper line!" % str(n["label"])
			_status_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_AMBER)
			_board_canvas.queue_redraw()
			return
	_status_lbl.text = "All remaining nets already have schematic guides active."
	_status_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)


func _on_board_gui_input(event: InputEvent) -> void:
	if _solved:
		return
	_compute_board_metrics()

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		var cell := _pos_to_cell(mb.position)
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			if cell.x >= 0:
				var owner := _find_path_owner(cell)
				if owner == "":
					owner = _find_endpoint_net(cell)
				if owner != "" and not (_paths[owner] as Array).is_empty():
					_push_undo_snapshot()
					_paths[owner] = []
					_drawing_net_id = ""
					SfxPlayer.play("trace_erase")
					_refresh_net_pills()
					_board_canvas.queue_redraw()
			return

		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if cell.x < 0:
					return
				var ep_net := _find_endpoint_net(cell)
				if ep_net != "":
					_push_undo_snapshot()
					_drawing_net_id = ep_net
					_paths[ep_net] = [cell]
					SfxPlayer.play_trace_step(0)
					_refresh_net_pills()
					_board_canvas.queue_redraw()
					return
				var owner := _find_path_owner(cell)
				if owner != "":
					_push_undo_snapshot()
					var p: Array = _paths[owner]
					var idx := p.find(cell)
					_paths[owner] = p.slice(0, idx + 1)
					_drawing_net_id = owner
					SfxPlayer.play_trace_step(idx)
					_refresh_net_pills()
					_board_canvas.queue_redraw()
			else:
				_drawing_net_id = ""

	elif event is InputEventMouseMotion and _drawing_net_id != "":
		var mm: InputEventMouseMotion = event
		var cell := _pos_to_cell(mm.position)
		if cell.x < 0:
			return
		_extend_trace_toward(cell)


func _extend_trace_toward(target_cell: Vector2i) -> void:
	var path: Array = _paths.get(_drawing_net_id, [])
	if path.is_empty():
		return

	# Allow smooth multi-step catch-up if cursor moves rapidly horizontally or vertically
	var guard := 0
	while guard < 6:
		guard += 1
		var head: Vector2i = path[path.size() - 1]
		if target_cell == head:
			break

		var step := target_cell
		var diff := target_cell - head
		if absi(diff.x) + absi(diff.y) > 1:
			if absi(diff.x) >= absi(diff.y):
				step = head + Vector2i(signi(diff.x), 0)
			else:
				step = head + Vector2i(0, signi(diff.y))

		# Backtracking onto own previous cell
		if path.size() >= 2 and step == path[path.size() - 2]:
			path.pop_back()
			SfxPlayer.play("trace_erase")
			_refresh_net_pills()
			_board_canvas.queue_redraw()
			continue

		# Already complete net: prevent over-extending beyond matching endpoint
		if _is_net_connected(_drawing_net_id):
			break

		# Prevent looping onto self
		if step in path:
			break

		# Obstacle check
		if _obstacles.has(step):
			_trigger_short_warning(step, "Obstacle keepout! Route around IC chips and burnt pads.")
			break

		# Other net endpoint check
		var ep := _find_endpoint_net(step)
		if ep != "" and ep != _drawing_net_id:
			_trigger_short_warning(step, "Pin conflict! Cannot short across a different signal pin.")
			break

		# Other net trace collision check
		var other := _find_path_owner(step)
		if other != "" and other != _drawing_net_id:
			_trigger_short_warning(step, "Trace short blocked! Right-click a trace to clear it.")
			break

		path.append(step)
		if _is_net_connected(_drawing_net_id):
			var net := _get_net(_drawing_net_id)
			SfxPlayer.play("net_connect")
			_spawn_sparks(_cell_center(step), net["color"], 14)
			_drawing_net_id = ""
			_refresh_net_pills()
			_check_all_solved()
			break
		else:
			SfxPlayer.play_trace_step(path.size())

	_board_canvas.queue_redraw()


func _trigger_short_warning(cell: Vector2i, msg: String) -> void:
	if _short_flash_timer <= 0.12:
		SfxPlayer.play("spark")
		_spawn_sparks(_cell_center(cell), Color(1.0, 0.56, 0.20, 1.0), 8)
	_short_flash_pos = _cell_center(cell)
	_short_flash_timer = 0.42
	_status_lbl.text = msg
	_status_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_DANGER)


func _spawn_sparks(pos: Vector2, col: Color, count: int) -> void:
	for _i in range(count):
		var ang := randf() * TAU
		var spd := randf_range(45.0, 165.0)
		_sparks.append({
			"pos": pos,
			"vel": Vector2.from_angle(ang) * spd,
			"life": randf_range(0.25, 0.55),
			"col": col.lightened(0.25),
		})


func _check_all_solved() -> void:
	for n in _nets:
		if not _is_net_connected(str(n["id"])):
			return
	_solved = true
	_solve_timer = 0.0
	SfxPlayer.play("pcb_fixed")
	for n in _nets:
		_spawn_sparks(_cell_center(n["end"]), n["color"], 12)

	if _is_trace_lab:
		var earned := GameState.record_trace_lab_win(_trace_lab_diff)
		_status_lbl.text = "CONTINUITY PASS!  +%d Workshop Credits  (Total Lab Boards Solved: %d)" % [earned, GameState.trace_lab_solved]
		_status_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_SUCCESS)
		_next_lab_btn.visible = true
	else:
		_status_lbl.text = "CONTINUITY PASS — SOLDER LOCKED! Returning repaired board to workbench..."
		_status_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_SUCCESS)


func _refresh_net_pills() -> void:
	for ch in _net_pills_box.get_children():
		ch.queue_free()
	for n in _nets:
		var nid := str(n["id"])
		var ok := _is_net_connected(nid)
		var col: Color = n["color"]
		var badge := UIThemeFactory.make_badge(
			"%s  %s" % [str(n["label"]), "OK" if ok else "OPEN"],
			col if ok else col.darkened(0.32),
			12
		)
		_net_pills_box.add_child(badge)


func _on_board_draw() -> void:
	if _nets.is_empty():
		return
	_compute_board_metrics()
	var font := ThemeDB.fallback_font
	var board_sz := Vector2(float(_cols) * _cell_size, float(_rows) * _cell_size)
	var board_rect := Rect2(_board_origin, board_sz)
	var mask_col: Color = _puzzle.get("mask_color", Color(0.08, 0.30, 0.18, 1.0))

	# Outer PCB fiberglass substrate with chamfered gold edge
	var outer_rect := board_rect.grow(18.0)
	ComponentRenderer.draw_rounded_box(_board_canvas, Rect2(outer_rect.position + Vector2(6, 9), outer_rect.size), Color(0, 0, 0, 0.45), Color.TRANSPARENT, 14.0, 0.0)
	ComponentRenderer.draw_rounded_box(_board_canvas, outer_rect, mask_col, mask_col.lightened(0.38), 12.0, 3.0)

	# Corner PCB mounting holes (copper annular rings)
	for corner in [
		outer_rect.position + Vector2(10, 10),
		outer_rect.position + Vector2(outer_rect.size.x - 10, 10),
		outer_rect.position + Vector2(10, outer_rect.size.y - 10),
		outer_rect.position + Vector2(outer_rect.size.x - 10, outer_rect.size.y - 10),
	]:
		_board_canvas.draw_circle(corner, 6.0, Color(0.86, 0.72, 0.30, 0.9))
		_board_canvas.draw_circle(corner, 3.0, Color(0.04, 0.06, 0.08, 1.0))

	# PCB Grid cells & subtle copper via dots
	for y in range(_rows):
		for x in range(_cols):
			var c := Vector2i(x, y)
			var cr := Rect2(_board_origin + Vector2(x * _cell_size, y * _cell_size), Vector2(_cell_size, _cell_size))
			_board_canvas.draw_rect(cr, Color(1, 1, 1, 0.045), false, 1.0)
			if not _obstacles.has(c):
				_board_canvas.draw_circle(cr.get_center(), 2.2, mask_col.lightened(0.24))

	# Optional burnt-trace ghost hints (Level 1 tutorial OR player-requested Schematic Hint)
	var show_all_ghost: bool = bool(_puzzle.get("show_ghost_hint", false))
	for n in _nets:
		var nid := str(n["id"])
		if show_all_ghost or _hinted_nets.has(nid):
			var sol: Array = n.get("solution", [])
			if sol.size() >= 2:
				var col: Color = n["color"]
				var pts := PackedVector2Array()
				for cell in sol:
					pts.append(_cell_center(cell))
				_board_canvas.draw_polyline(pts, col * Color(1, 1, 1, 0.28), _cell_size * 0.16, true)

	# Draw IC Chip blocks (multi-cell obstacle packages)
	var ic_cells: Dictionary = {}
	for ic in _puzzle.get("ic_blocks", []):
		var r2: Rect2i = ic["rect"]
		for iy in range(r2.position.y, r2.position.y + r2.size.y):
			for ix in range(r2.position.x, r2.position.x + r2.size.x):
				ic_cells[Vector2i(ix, iy)] = true
		var px_rect := Rect2(
			_board_origin + Vector2(r2.position.x * _cell_size + 5.0, r2.position.y * _cell_size + 5.0),
			Vector2(r2.size.x * _cell_size - 10.0, r2.size.y * _cell_size - 10.0)
		)
		# Metallic gull-wing IC pins
		for p_i in range(r2.size.x * 2):
			var px := px_rect.position.x + 8.0 + float(p_i) * ((px_rect.size.x - 16.0) / float(maxi(r2.size.x * 2 - 1, 1)))
			_board_canvas.draw_line(Vector2(px, px_rect.position.y - 4.0), Vector2(px, px_rect.position.y + 3.0), Color(0.84, 0.88, 0.94, 0.85), 3.0)
			_board_canvas.draw_line(Vector2(px, px_rect.end.y - 3.0), Vector2(px, px_rect.end.y + 4.0), Color(0.84, 0.88, 0.94, 0.85), 3.0)
		ComponentRenderer.draw_rounded_box(_board_canvas, px_rect, Color(0.11, 0.12, 0.15, 1.0), Color(0.55, 0.62, 0.70, 0.85), 6.0, 2.0)
		_board_canvas.draw_circle(px_rect.position + Vector2(10, 10), 3.0, Color(0.45, 0.50, 0.56, 0.7))
		_board_canvas.draw_string(
			font,
			Vector2(px_rect.position.x + 4, px_rect.get_center().y + 5),
			str(ic.get("label", "IC")),
			HORIZONTAL_ALIGNMENT_CENTER,
			px_rect.size.x - 8,
			13,
			Color(0.86, 0.90, 0.95, 0.92)
		)

	# Standalone burnt / damaged keepout pads
	for o_cell in _obstacles.keys():
		if ic_cells.has(o_cell):
			continue
		var cc := _cell_center(o_cell)
		var rad := _cell_size * 0.34
		_board_canvas.draw_circle(cc, rad, Color(0.10, 0.06, 0.06, 0.92))
		_board_canvas.draw_arc(cc, rad, 0.0, TAU, 20, Color(0.88, 0.34, 0.24, 0.85), 2.2)
		_board_canvas.draw_line(cc + Vector2(-rad * 0.48, -rad * 0.48), cc + Vector2(rad * 0.48, rad * 0.48), Color(0.95, 0.40, 0.28, 0.9), 2.8)
		_board_canvas.draw_line(cc + Vector2(rad * 0.48, -rad * 0.48), cc + Vector2(-rad * 0.48, rad * 0.48), Color(0.95, 0.40, 0.28, 0.9), 2.8)

	# Draw player-routed copper traces!
	var trace_w := _cell_size * 0.28
	for n in _nets:
		var nid := str(n["id"])
		var p: Array = _paths.get(nid, [])
		if p.size() < 2:
			continue
		var col: Color = n["color"]
		var connected := _is_net_connected(nid)
		var pts := PackedVector2Array()
		for c in p:
			pts.append(_cell_center(c))

		# Outer metallic glow / copper sheath
		var glow_a := 0.32 if connected else 0.16
		_board_canvas.draw_polyline(pts, col * Color(1, 1, 1, glow_a), trace_w + 10.0, true)
		_board_canvas.draw_polyline(pts, col.darkened(0.28), trace_w + 2.5, true)
		_board_canvas.draw_polyline(pts, col, trace_w * 0.72, true)
		# Round joint solder vias at every corner
		for pt in pts:
			_board_canvas.draw_circle(pt, trace_w * 0.44, col)

		# Live electric current pulse traveling along connected trace!
		if connected:
			var seg_count := pts.size() - 1
			var flow := fposmod(_anim_time * 2.4, float(seg_count))
			var s_idx := clampi(int(floorf(flow)), 0, seg_count - 1)
			var frac := flow - float(s_idx)
			var pulse_pt := pts[s_idx].lerp(pts[s_idx + 1], frac)
			_board_canvas.draw_circle(pulse_pt, trace_w * 0.42, Color(1.0, 1.0, 1.0, 0.95))

	# Draw gold-plated endpoint pin pads
	var pad_r := _cell_size * 0.34
	for n in _nets:
		var nid := str(n["id"])
		var col: Color = n["color"]
		var connected := _is_net_connected(nid)
		var label := str(n["label"])
		for ep in [n["start"], n["end"]]:
			var center := _cell_center(ep)
			# Gold outer annular ring
			_board_canvas.draw_circle(center, pad_r + 3.0, Color(0.92, 0.76, 0.28, 0.95))
			# Net-colored pad core
			_board_canvas.draw_circle(center, pad_r - 1.5, col.darkened(0.32) if not connected else col)
			# Pulse highlight if active drawing net
			if _drawing_net_id == nid:
				var ring := 0.65 + 0.35 * sin(_anim_time * 9.0)
				_board_canvas.draw_arc(center, pad_r + 7.0, 0.0, TAU, 24, col * Color(1, 1, 1, ring), 2.5)
			if GameState.show_pin_labels:
				var fsz := 11 if _cell_size >= 52.0 else 9
				_board_canvas.draw_string(
					font,
					Vector2(center.x - pad_r, center.y + 4.0),
					label,
					HORIZONTAL_ALIGNMENT_CENTER,
					pad_r * 2.0,
					fsz,
					Color(0.04, 0.06, 0.08, 0.96) if connected else Color(0.96, 0.98, 1.0, 0.96)
				)

	# Short-circuit flash indicator
	if _short_flash_timer > 0.0:
		var r_s := (0.45 - _short_flash_timer) * 65.0 + 14.0
		_board_canvas.draw_arc(_short_flash_pos, r_s, 0.0, TAU, 24, Color(1.0, 0.34, 0.22, _short_flash_timer * 2.2), 3.0)

	# Solder sparks
	for s in _sparks:
		_board_canvas.draw_circle(s["pos"], clampf(float(s["life"]) * 8.0, 1.5, 4.5), s["col"])

	# Solved overlay ribbon
	if _solved:
		var banner_r := Rect2(Vector2(_board_canvas.size.x * 0.5 - 210, _board_canvas.size.y * 0.5 - 32), Vector2(420, 64))
		ComponentRenderer.draw_rounded_box(_board_canvas, banner_r, Color(0.05, 0.18, 0.12, 0.94), UIThemeFactory.COL_SUCCESS, 12.0, 3.0)
		_board_canvas.draw_string(
			font,
			Vector2(banner_r.position.x + 10, banner_r.position.y + 40),
			"CONTINUITY PASS  //  TRACES VERIFIED",
			HORIZONTAL_ALIGNMENT_CENTER,
			banner_r.size.x - 20,
			18,
			UIThemeFactory.COL_SUCCESS.lightened(0.25)
		)
