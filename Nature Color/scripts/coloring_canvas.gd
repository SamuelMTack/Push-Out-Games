class_name ColoringCanvas
extends Control

signal fills_changed(filled_count: int, total_count: int, newly_completed: bool)
signal hovered_region_changed(region_name: String, is_filled: bool)
signal color_picked(col: Color)
signal zoom_changed(zoom_val: float)
signal history_changed(can_undo: bool, can_redo: bool)

enum ToolMode { FILL, EYEDROPPER, ERASER, PAN }

const ART_W := 800.0
const ART_H := 600.0
const INK_COLOR := Color(0.14, 0.16, 0.145, 1.0)

var level_id: int = 1
var scene_data: Dictionary = {}
var regions: Array = []
# Map: int(region_idx) -> Color
var fills: Dictionary = {}

var tool_mode: ToolMode = ToolMode.FILL
var active_color: Color = Color("#58A852")
var show_guide: bool = false

var _zoom: float = 1.0
var _pan: Vector2 = Vector2.ZERO
var _is_panning: bool = false
var _pan_last_mouse: Vector2 = Vector2.ZERO
var _space_held: bool = false
var _hovered_idx: int = -1

var _undo_stack: Array[Dictionary] = []
var _redo_stack: Array[Dictionary] = []

# Smooth fill bloom animations: int(idx) -> { "from": Color, "to": Color, "t": float }
var _region_anims: Dictionary = {}
# Expanding watercolor ripple rings: Array[{ "pos": Vector2, "color": Color, "t": float }]
var _ripples: Array[Dictionary] = []
# Tiny paint sparkles: Array[{ "pos": Vector2, "vel": Vector2, "color": Color, "t": float, "r": float }]
var _sparkles: Array[Dictionary] = []
var _pulse_time: float = 0.0


func _ready() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_CLICK
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	set_process(true)


func load_level(lv: int) -> void:
	level_id = clampi(lv, 1, 60)
	scene_data = NatureSceneFactory.get_scene(level_id)
	regions = scene_data["regions"]
	fills.clear()

	var saved := GameState.get_level_fills(level_id)
	for k in saved.keys():
		var idx := int(k)
		if idx >= 0 and idx < regions.size():
			fills[idx] = Color(str(saved[k]))

	_undo_stack.clear()
	_redo_stack.clear()
	_region_anims.clear()
	_ripples.clear()
	_sparkles.clear()
	_hovered_idx = -1
	reset_view()

	var palette: Array = scene_data.get("palette", [])
	if not palette.is_empty():
		active_color = palette[0]

	history_changed.emit(false, false)
	fills_changed.emit(fills.size(), regions.size(), false)
	queue_redraw()


func set_tool_mode(mode: ToolMode) -> void:
	tool_mode = mode
	match tool_mode:
		ToolMode.FILL:
			mouse_default_cursor_shape = Control.CURSOR_CROSS
		ToolMode.EYEDROPPER:
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		ToolMode.ERASER:
			mouse_default_cursor_shape = Control.CURSOR_CROSS
		ToolMode.PAN:
			mouse_default_cursor_shape = Control.CURSOR_MOVE
	queue_redraw()


func set_active_color(col: Color) -> void:
	active_color = col
	queue_redraw()


func set_show_guide(enabled: bool) -> void:
	show_guide = enabled
	queue_redraw()


func zoom_in() -> void:
	_apply_zoom(_zoom * 1.25, size * 0.5)


func zoom_out() -> void:
	_apply_zoom(_zoom / 1.25, size * 0.5)


func reset_view() -> void:
	_zoom = 1.0
	_pan = Vector2.ZERO
	zoom_changed.emit(_zoom)
	queue_redraw()


func get_zoom() -> float:
	return _zoom


func can_undo() -> bool:
	return not _undo_stack.is_empty()


func can_redo() -> bool:
	return not _redo_stack.is_empty()


func undo() -> void:
	if _undo_stack.is_empty():
		return
	_redo_stack.append(fills.duplicate())
	fills = _undo_stack.pop_back()
	_region_anims.clear()
	SfxPlayer.play_click()
	_persist_and_notify()


func redo() -> void:
	if _redo_stack.is_empty():
		return
	_undo_stack.append(fills.duplicate())
	fills = _redo_stack.pop_back()
	_region_anims.clear()
	SfxPlayer.play_click()
	_persist_and_notify()


func clear_canvas() -> void:
	if fills.is_empty():
		return
	_push_undo()
	fills.clear()
	_region_anims.clear()
	SfxPlayer.play_erase()
	GameState.clear_level_fills(level_id)
	history_changed.emit(can_undo(), can_redo())
	fills_changed.emit(0, regions.size(), false)
	queue_redraw()


func count_unfilled_matching(target_col: Color) -> int:
	var count := 0
	for i in range(regions.size()):
		if fills.has(i):
			continue
		var hc: Color = regions[i]["hint_color"]
		if _colors_close(hc, target_col):
			count += 1
	return count


func _colors_close(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.025 and absf(a.g - b.g) < 0.025 and absf(a.b - b.b) < 0.025


func _push_undo() -> void:
	_undo_stack.append(fills.duplicate())
	if _undo_stack.size() > 80:
		_undo_stack.pop_front()
	_redo_stack.clear()


func _persist_and_notify() -> void:
	var newly_completed := GameState.save_level_fills(level_id, fills, regions.size())
	history_changed.emit(can_undo(), can_redo())
	fills_changed.emit(fills.size(), regions.size(), newly_completed)
	queue_redraw()


func _get_fit_transform() -> Dictionary:
	var pad := 22.0
	var avail_w := maxf(size.x - pad * 2.0, 100.0)
	var avail_h := maxf(size.y - pad * 2.0, 100.0)
	var base_scale := minf(avail_w / ART_W, avail_h / ART_H)
	var final_scale := base_scale * _zoom
	var sheet_size := Vector2(ART_W * final_scale, ART_H * final_scale)
	var origin := (size - sheet_size) * 0.5 + _pan
	return {
		"scale": final_scale,
		"origin": origin,
		"rect": Rect2(origin, sheet_size),
	}


func _screen_to_art(screen_pos: Vector2) -> Vector2:
	var xf := _get_fit_transform()
	return (screen_pos - (xf["origin"] as Vector2)) / float(xf["scale"])


func _apply_zoom(new_zoom: float, focal_screen: Vector2) -> void:
	var clamped := clampf(new_zoom, 0.85, 4.2)
	if absf(clamped - _zoom) < 0.001:
		return
	var art_before := _screen_to_art(focal_screen)
	_zoom = clamped
	var xf := _get_fit_transform()
	var screen_after := (xf["origin"] as Vector2) + art_before * float(xf["scale"])
	_pan += (focal_screen - screen_after)
	_clamp_pan()
	zoom_changed.emit(_zoom)
	queue_redraw()


func _clamp_pan() -> void:
	var max_x := maxf(size.x * 0.45 * _zoom, 120.0)
	var max_y := maxf(size.y * 0.45 * _zoom, 120.0)
	_pan.x = clampf(_pan.x, -max_x, max_x)
	_pan.y = clampf(_pan.y, -max_y, max_y)


func _process(delta: float) -> void:
	_pulse_time += delta
	var dirty := false

	if show_guide:
		dirty = true

	if not _region_anims.is_empty():
		var done_keys: Array = []
		for k in _region_anims.keys():
			var anim: Dictionary = _region_anims[k]
			anim["t"] = float(anim["t"]) + delta / 0.20
			if float(anim["t"]) >= 1.0:
				done_keys.append(k)
		for k in done_keys:
			_region_anims.erase(k)
		dirty = true

	if not _ripples.is_empty():
		for i in range(_ripples.size() - 1, -1, -1):
			_ripples[i]["t"] = float(_ripples[i]["t"]) + delta / 0.38
			if float(_ripples[i]["t"]) >= 1.0:
				_ripples.remove_at(i)
		dirty = true

	if not _sparkles.is_empty():
		for i in range(_sparkles.size() - 1, -1, -1):
			var sp: Dictionary = _sparkles[i]
			sp["t"] = float(sp["t"]) + delta / 0.48
			sp["pos"] = (sp["pos"] as Vector2) + (sp["vel"] as Vector2) * delta
			sp["vel"] = (sp["vel"] as Vector2) * (1.0 - delta * 4.5)
			if float(sp["t"]) >= 1.0:
				_sparkles.remove_at(i)
		dirty = true

	if dirty:
		queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.keycode == KEY_SPACE:
			_space_held = ke.pressed
			if not ke.pressed:
				_is_panning = false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_apply_zoom(_zoom * 1.15, mb.position)
			accept_event()
			return
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_apply_zoom(_zoom / 1.15, mb.position)
			accept_event()
			return
		elif mb.button_index == MOUSE_BUTTON_MIDDLE or (mb.button_index == MOUSE_BUTTON_LEFT and (tool_mode == ToolMode.PAN or _space_held)):
			_is_panning = mb.pressed
			_pan_last_mouse = mb.position
			accept_event()
			return
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_do_eyedropper(mb.position)
			accept_event()
			return
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			match tool_mode:
				ToolMode.FILL:
					_do_fill(mb.position)
				ToolMode.EYEDROPPER:
					_do_eyedropper(mb.position)
				ToolMode.ERASER:
					_do_erase(mb.position)
			accept_event()
			return

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _is_panning:
			_pan += mm.position - _pan_last_mouse
			_pan_last_mouse = mm.position
			_clamp_pan()
			queue_redraw()
			accept_event()
			return
		var art_pt := _screen_to_art(mm.position)
		var hit := NatureSceneFactory.hit_test(regions, art_pt)
		if hit != _hovered_idx:
			_hovered_idx = hit
			if hit >= 0:
				hovered_region_changed.emit(str(regions[hit]["name"]), fills.has(hit))
			else:
				hovered_region_changed.emit("", false)
			queue_redraw()


func _do_fill(screen_pos: Vector2) -> void:
	var art_pt := _screen_to_art(screen_pos)
	var hit := NatureSceneFactory.hit_test(regions, art_pt)
	if hit < 0:
		return
	var prev_col: Color = fills.get(hit, GameState.get_paper_color())
	if fills.has(hit) and _colors_close(prev_col, active_color):
		# Tiny tactile ripple even when re-tapping same color
		_spawn_fill_fx(art_pt, active_color)
		SfxPlayer.play_pick()
		return

	_push_undo()
	fills[hit] = active_color
	_region_anims[hit] = {"from": prev_col, "to": active_color, "t": 0.0}
	_spawn_fill_fx(art_pt, active_color)

	var ratio := float(fills.size()) / float(maxi(regions.size(), 1))
	SfxPlayer.play_fill(ratio)
	hovered_region_changed.emit(str(regions[hit]["name"]), true)
	_persist_and_notify()


func _do_erase(screen_pos: Vector2) -> void:
	var art_pt := _screen_to_art(screen_pos)
	var hit := NatureSceneFactory.hit_test(regions, art_pt)
	if hit < 0 or not fills.has(hit):
		return
	var prev_col: Color = fills[hit]
	_push_undo()
	fills.erase(hit)
	_region_anims[hit] = {"from": prev_col, "to": GameState.get_paper_color(), "t": 0.0}
	SfxPlayer.play_erase()
	hovered_region_changed.emit(str(regions[hit]["name"]), false)
	_persist_and_notify()


func _do_eyedropper(screen_pos: Vector2) -> void:
	var art_pt := _screen_to_art(screen_pos)
	var hit := NatureSceneFactory.hit_test(regions, art_pt)
	if hit < 0:
		return
	var picked: Color
	if fills.has(hit):
		picked = fills[hit]
	elif show_guide:
		picked = regions[hit]["hint_color"]
	else:
		return
	active_color = picked
	SfxPlayer.play_pick()
	color_picked.emit(picked)
	queue_redraw()


func _spawn_fill_fx(art_pt: Vector2, col: Color) -> void:
	_ripples.append({"pos": art_pt, "color": col, "t": 0.0})
	for i in range(7):
		var ang := TAU * float(i) / 7.0 + randf_range(-0.28, 0.28)
		var spd := randf_range(55.0, 130.0)
		_sparkles.append({
			"pos": art_pt,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"color": col.lightened(0.22),
			"t": 0.0,
			"r": randf_range(3.0, 6.0),
		})


func _draw() -> void:
	if regions.is_empty():
		return
	var xf := _get_fit_transform()
	var sc: float = xf["scale"]
	var org: Vector2 = xf["origin"]
	var art_rect: Rect2 = xf["rect"]
	var paper := GameState.get_paper_color()
	var line_w := GameState.get_outline_width()

	# Sketchbook mat border + soft drop shadow behind the sheet
	var mat_pad := 14.0 * clampf(_zoom, 0.9, 1.6)
	var sheet_rect := Rect2(art_rect.position - Vector2(mat_pad, mat_pad), art_rect.size + Vector2(mat_pad * 2.0, mat_pad * 2.0))
	draw_rect(Rect2(sheet_rect.position + Vector2(4, 7), sheet_rect.size), Color(0.10, 0.14, 0.11, 0.18), true)
	draw_rect(sheet_rect, Color(0.992, 0.988, 0.975, 1.0), true)
	draw_rect(sheet_rect, UIThemeFactory.COL_BORDER, false, 2.0, true)

	# Transform into canonical 800x600 art space
	draw_set_transform(org, 0.0, Vector2(sc, sc))

	# Base paper fill inside frame
	draw_rect(Rect2(0.0, 0.0, ART_W, ART_H), paper, true)

	# Draw all regions strictly back-to-front!
	var guide_pulse := 0.5 + 0.5 * sin(_pulse_time * 4.2)
	for i in range(regions.size()):
		var reg: Dictionary = regions[i]
		var poly: PackedVector2Array = reg["poly"]
		var col: Color
		if _region_anims.has(i):
			var anim: Dictionary = _region_anims[i]
			var ease_t := 1.0 - pow(1.0 - clampf(float(anim["t"]), 0.0, 1.0), 3.0)
			col = (anim["from"] as Color).lerp(anim["to"] as Color, ease_t)
		elif fills.has(i):
			col = fills[i]
		else:
			col = paper

		# Color Guide gentle highlight for matching uncolored regions
		if show_guide and not fills.has(i) and _colors_close(reg["hint_color"], active_color):
			col = col.lerp(active_color, 0.14 + 0.12 * guide_pulse)

		# Live Hover Preview (respects painter's order naturally!)
		if i == _hovered_idx:
			if tool_mode == ToolMode.FILL:
				col = col.lerp(active_color, 0.28)
			elif tool_mode == ToolMode.ERASER and fills.has(i):
				col = col.lerp(paper, 0.45)

		draw_colored_polygon(poly, col)

		# Crisp antialiased closed ink outline
		var outline := PackedVector2Array(poly)
		outline.append(poly[0])
		draw_polyline(outline, INK_COLOR, line_w, true)

	# Color Guide Hint Dots on unobstructed interior anchors of uncolored regions
	if show_guide:
		for i in range(regions.size()):
			if fills.has(i):
				continue
			var reg: Dictionary = regions[i]
			var anc: Vector2 = reg["anchor"]
			var hc: Color = reg["hint_color"]
			var is_match := _colors_close(hc, active_color)
			var dot_r := (9.5 + 2.0 * guide_pulse) if is_match else 6.8
			draw_circle(anc, dot_r + 2.0, Color(0.14, 0.16, 0.145, 0.85))
			draw_circle(anc, dot_r, hc)
			if is_match:
				draw_arc(anc, dot_r + 5.0, 0.0, TAU, 20, Color(1.0, 1.0, 1.0, 0.85), 2.0, true)

	# Crisp outer art frame border
	draw_rect(Rect2(0.0, 0.0, ART_W, ART_H), INK_COLOR, false, line_w + 1.0, true)

	# Watercolor fill ripples & sparkles
	for rp in _ripples:
		var t: float = rp["t"]
		var ease_t := 1.0 - pow(1.0 - t, 2.5)
		var r_col: Color = rp["color"]
		r_col.a = (1.0 - t) * 0.65
		draw_arc(rp["pos"], 12.0 + ease_t * 68.0, 0.0, TAU, 28, r_col, 3.5 * (1.0 - t * 0.5), true)

	for sp in _sparkles:
		var t: float = sp["t"]
		var s_col: Color = sp["color"]
		s_col.a = (1.0 - t) * 0.90
		draw_circle(sp["pos"], float(sp["r"]) * (1.0 - t * 0.55), s_col)

	# Reset transform
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# =================== DESKTOP HIGH-RES PNG EXPORTER ===================

class _ExportArtNode extends Node2D:
	var regions: Array = []
	var fills: Dictionary = {}
	var paper_color: Color = Color(0.985, 0.976, 0.955, 1.0)
	var line_width: float = 2.45
	var export_scale: float = 2.0
	var pad_px: float = 48.0

	func _draw() -> void:
		var full_w := ART_W * export_scale + pad_px * 2.0
		var full_h := ART_H * export_scale + pad_px * 2.0
		# Warm archival museum mat border
		draw_rect(Rect2(0.0, 0.0, full_w, full_h), Color(0.988, 0.982, 0.966, 1.0), true)
		draw_rect(Rect2(14.0, 14.0, full_w - 28.0, full_h - 28.0), Color(0.82, 0.80, 0.75, 1.0), false, 2.5, true)

		draw_set_transform(Vector2(pad_px, pad_px), 0.0, Vector2(export_scale, export_scale))
		draw_rect(Rect2(0.0, 0.0, ART_W, ART_H), paper_color, true)
		for i in range(regions.size()):
			var poly: PackedVector2Array = regions[i]["poly"]
			var col: Color = fills.get(i, paper_color)
			draw_colored_polygon(poly, col)
			var outline := PackedVector2Array(poly)
			outline.append(poly[0])
			draw_polyline(outline, INK_COLOR, line_width, true)
		draw_rect(Rect2(0.0, 0.0, ART_W, ART_H), INK_COLOR, false, line_width + 1.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func export_to_desktop(custom_dir: String = "") -> Dictionary:
	var target_dir := custom_dir if not custom_dir.is_empty() else GameState.get_desktop_directory()
	var title_slug := _sanitize_filename(str(scene_data.get("title", "Nature_Scene")))
	var dt := Time.get_datetime_dict_from_system()
	var stamp := "%04d%02d%02d_%02d%02d%02d" % [
		int(dt["year"]), int(dt["month"]), int(dt["day"]),
		int(dt["hour"]), int(dt["minute"]), int(dt["second"]),
	]
	var filename := "NatureColor_Lv%02d_%s_%s.png" % [level_id, title_slug, stamp]
	var out_path := target_dir.path_join(filename)

	var export_scale := 2.0
	var pad_px := 48.0
	var out_w := int(ART_W * export_scale + pad_px * 2.0) # 1696
	var out_h := int(ART_H * export_scale + pad_px * 2.0) # 1296

	var img: Image = null

	# Primary High-Res GPU SubViewport Render (4x MSAA, razor-sharp curves & ink outlines)
	if DisplayServer.get_name() != "headless":
		var vp := SubViewport.new()
		vp.size = Vector2i(out_w, out_h)
		vp.disable_3d = true
		vp.transparent_bg = false
		vp.msaa_2d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE

		var art := _ExportArtNode.new()
		art.regions = regions
		art.fills = fills.duplicate()
		art.paper_color = GameState.get_paper_color()
		art.line_width = GameState.get_outline_width()
		art.export_scale = export_scale
		art.pad_px = pad_px
		vp.add_child(art)
		add_child(vp)

		await get_tree().process_frame
		await get_tree().process_frame
		var tex := vp.get_texture()
		if tex != null:
			img = tex.get_image()
		vp.queue_free()

	# Clean software rasterizer fallback (ensures export works even in headless/CI mode)
	if img == null or img.is_empty():
		img = _software_render_image(800, 600)

	var err := img.save_png(out_path)
	if err != OK:
		return {"ok": false, "path": out_path, "filename": filename, "error": "Failed to write PNG (err %d)" % err}

	GameState.record_export()
	SfxPlayer.play_save()
	return {"ok": true, "path": out_path, "filename": filename, "error": ""}


func _software_render_image(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var paper := GameState.get_paper_color()
	img.fill(paper)
	for i in range(regions.size()):
		var poly: PackedVector2Array = regions[i]["poly"]
		var bbox: Rect2 = regions[i]["bbox"]
		var col: Color = fills.get(i, paper)
		var x0 := clampi(int(floorf(bbox.position.x)), 0, w - 1)
		var y0 := clampi(int(floorf(bbox.position.y)), 0, h - 1)
		var x1 := clampi(int(ceilf(bbox.position.x + bbox.size.x)), 0, w - 1)
		var y1 := clampi(int(ceilf(bbox.position.y + bbox.size.y)), 0, h - 1)
		for py in range(y0, y1 + 1):
			for px in range(x0, x1 + 1):
				if Geometry2D.is_point_in_polygon(Vector2(float(px) + 0.5, float(py) + 0.5), poly):
					img.set_pixel(px, py, col)
	return img


static func _sanitize_filename(raw: String) -> String:
	var out := ""
	for i in range(raw.length()):
		var ch := raw[i]
		if (ch >= "A" and ch <= "Z") or (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
		elif ch == " " or ch == "-" or ch == "_":
			out += "_"
	return out if not out.is_empty() else "Artwork"
