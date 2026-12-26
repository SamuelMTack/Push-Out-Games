extends Control
class_name TimelineCanvas

## Glowing Arcade Piano-Roll Timeline implementing all 6 distinct quantize mechanics:
## 0. Kick & Snare    -> Hard Magnetic 1/4 & 1/8 Grid Snap
## 1. Hi-Hats         -> 1/16 Subdivision + Live Bent Swing Tilt Grid
## 2. Bassline        -> Glowing Off-Grid Micro-Pocket Zones (Laid-Back / Driving)
## 3. Electric Piano  -> Diagonal Strum-Cascade Fan Grid + Vertical Strum Swipe
## 4. Horns / Synth   -> Dual-Grid Polyrhythm (3:4 Triplets / Euclidean Ring Visualizer)
## 5. Solo Sax        -> Master De-Quantize / Humanize Brush over Soulful Breath Ribbon

signal note_modified(inst_id: String, note_status: String, live_pulse_bonus: bool)

const GUTTER_W: float = 82.0
const RULER_H: float = 30.0
const PAD_RIGHT: float = 20.0
const PAD_BOTTOM: float = 14.0

var active_inst_id: String = "drums"
var tracks: Dictionary = {} # inst_id -> Array[Dictionary]
var playhead_beat: float = 0.0
var is_playing: bool = true

var _time: float = 0.0
var _dragging_note: Dictionary = {}
var _drag_active: bool = false
var _brushing: bool = false
var _strumming: bool = false
var _mouse_pos: Vector2 = Vector2.ZERO
var _mouse_inside: bool = false
var _strum_trail: Array[Vector2] = []
var _ripples: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _lane_flash: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func() -> void: _mouse_inside = true)
	mouse_exited.connect(func() -> void:
		_mouse_inside = false
		_brushing = false
		_strumming = false
	)


func _process(delta: float) -> void:
	_time += delta
	for i in range(_lane_flash.size()):
		_lane_flash[i] = maxf(0.0, _lane_flash[i] - delta * 3.8)

	# Decay note flashes on active track
	var active_notes: Array = tracks.get(active_inst_id, [])
	for n in active_notes:
		var fl: float = float(n.get("flash", 0.0))
		if fl > 0.0:
			n["flash"] = maxf(0.0, fl - delta * 3.4)

	# Update ripples
	for i in range(_ripples.size() - 1, -1, -1):
		var r: Dictionary = _ripples[i]
		r["age"] = float(r["age"]) + delta
		if float(r["age"]) >= float(r["life"]):
			_ripples.remove_at(i)

	# Update floating callout popups
	for i in range(_popups.size() - 1, -1, -1):
		var p: Dictionary = _popups[i]
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) >= float(p["life"]):
			_popups.remove_at(i)
			continue
		p["pos"] = p["pos"] + Vector2(0.0, -34.0) * delta

	if _strum_trail.size() > 14:
		_strum_trail.pop_front()
	elif not _strumming and _strum_trail.size() > 0:
		_strum_trail.pop_front()

	queue_redraw()


func notify_note_triggered(inst_id: String, note: Dictionary) -> void:
	if inst_id != active_inst_id:
		return
	note["flash"] = 1.0
	var lane: int = clampi(int(note.get("lane", 0)), 0, _lane_flash.size() - 1)
	_lane_flash[lane] = 1.0
	var pos := _note_screen_pos(note)
	var st: String = str(note.get("status", "messy"))
	var col := _status_color(st, GrooveData.get_instrument(inst_id)["color"])
	_ripples.append({
		"pos": pos,
		"radius": 10.0,
		"max_r": 46.0 if st == "locked" else 28.0,
		"color": col,
		"age": 0.0,
		"life": 0.36 if st == "locked" else 0.25,
	})


func add_popup(pos: Vector2, txt: String, col: Color) -> void:
	_popups.append({
		"pos": pos,
		"text": txt,
		"color": col,
		"age": 0.0,
		"life": 0.95,
	})


func spawn_celebration_burst() -> void:
	var inst_col: Color = GrooveData.get_instrument(active_inst_id)["color"]
	var area := _grid_rect()
	for i in range(6):
		var px: float = area.position.x + area.size.x * (float(i + 1) / 7.0)
		var py: float = area.position.y + area.size.y * randf_range(0.25, 0.75)
		_ripples.append({
			"pos": Vector2(px, py),
			"radius": 14.0,
			"max_r": 120.0,
			"color": Color(1.0, 0.90, 0.28) if i % 2 == 0 else inst_col,
			"age": 0.0,
			"life": 0.65,
		})
	add_popup(area.get_center() + Vector2(-90.0, -10.0), "TRACK LOCKED IN THE POCKET!!", Color(1.0, 0.92, 0.30))


## Rhythmic SPACEBAR Pulse-Snap: snaps/humanizes the nearest un-locked note near the live playhead!
func pulse_snap_at_playhead() -> bool:
	var notes: Array = tracks.get(active_inst_id, [])
	if notes.is_empty():
		return false
	var total_b: float = GrooveData.total_loop_beats()
	var best_note: Dictionary = {}
	var best_dist: float = 0.34 # generous rhythmic tap window around live playhead

	for n in notes:
		if str(n.get("status", "")) == "locked":
			continue
		var cb: float = float(n["current_beat"])
		var d: float = absf(cb - playhead_beat)
		d = minf(d, total_b - d)
		if d < best_dist:
			best_dist = d
			best_note = n

	if best_note.is_empty():
		# Fallback: if no un-locked note is close to playhead, check target_beat near playhead
		for n in notes:
			if str(n.get("status", "")) == "locked":
				continue
			var tb: float = float(n["target_beat"])
			var d: float = absf(tb - playhead_beat)
			d = minf(d, total_b - d)
			if d < 0.38:
				best_note = n
				break

	if best_note.is_empty():
		return false

	# For Hi-Hats, pulse-snap snaps onto the ACTIVE swing gridline (so you still must tilt swing!)
	if active_inst_id == "hats" and bool(best_note.get("is_offbeat", false)):
		best_note["current_beat"] = GrooveData.get_active_hat_grid_beat(best_note)
	else:
		best_note["current_beat"] = float(best_note["target_beat"])

	GrooveData.evaluate_track(active_inst_id, notes)
	var st: String = str(best_note["status"])
	var pos := _note_screen_pos(best_note)
	_spawn_feedback_for_note(best_note, pos, true)
	note_modified.emit(active_inst_id, st, true)
	return true


func _grid_rect() -> Rect2:
	return Rect2(GUTTER_W, RULER_H, maxf(100.0, size.x - GUTTER_W - PAD_RIGHT), maxf(100.0, size.y - RULER_H - PAD_BOTTOM))


func _beat_to_x(beat: float) -> float:
	var r := _grid_rect()
	var total_b: float = maxf(GrooveData.total_loop_beats(), 1.0)
	return r.position.x + (fposmod(beat, total_b) / total_b) * r.size.x


func _x_to_beat(x: float) -> float:
	var r := _grid_rect()
	var total_b: float = GrooveData.total_loop_beats()
	var frac: float = clampf((x - r.position.x) / maxf(r.size.x, 1.0), 0.0, 0.999)
	return frac * total_b


func _lane_count() -> int:
	var lanes: Array = GrooveData.get_instrument(active_inst_id).get("lanes", ["A", "B", "C"])
	return maxi(lanes.size(), 1)


func _lane_to_y(lane: int) -> float:
	var r := _grid_rect()
	var cnt: int = _lane_count()
	var row_h: float = r.size.y / float(cnt)
	# Lane 0 at bottom, highest lane at top (classic piano roll!)
	var visual_row: int = (cnt - 1) - clampi(lane, 0, cnt - 1)
	return r.position.y + (float(visual_row) + 0.5) * row_h


func _note_screen_pos(n: Dictionary) -> Vector2:
	return Vector2(_beat_to_x(float(n["current_beat"])), _lane_to_y(int(n["lane"])))


func _gui_input(event: InputEvent) -> void:
	var notes: Array = tracks.get(active_inst_id, [])
	if notes.is_empty():
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		_mouse_pos = mb.position

		if mb.pressed:
			# MASTER TIER: Solo Sax uses the Golden De-Quantize / Humanize Brush!
			if active_inst_id == "sax":
				_brushing = true
				_apply_humanize_brush(mb.position, 0.42)
				return

			# Check direct note hit first
			var hit := _find_note_at(mb.position, notes)
			if not hit.is_empty():
				_dragging_note = hit
				_drag_active = true
				AudioSynth.play_sample(str(hit["sample"]), 0.65)
				return

			# Electric Piano: clicking & swiping vertically across a chord strums all 4 notes!
			if active_inst_id == "epiano":
				_strumming = true
				_strum_trail.clear()
				_strum_trail.append(mb.position)
				_apply_strum_swipe(mb.position, notes)
				return
		else:
			if _drag_active and not _dragging_note.is_empty():
				var st: String = str(_dragging_note.get("status", "messy"))
				_spawn_feedback_for_note(_dragging_note, _note_screen_pos(_dragging_note), false)
				note_modified.emit(active_inst_id, st, false)
			_drag_active = false
			_dragging_note = {}
			_brushing = false
			_strumming = false

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		_mouse_pos = mm.position

		if _brushing and active_inst_id == "sax":
			var speed: float = clampf(mm.relative.length() * 0.015, 0.05, 0.35)
			_apply_humanize_brush(mm.position, speed)
		elif _strumming and active_inst_id == "epiano":
			_strum_trail.append(mm.position)
			_apply_strum_swipe(mm.position, notes)
		elif _drag_active and not _dragging_note.is_empty():
			_drag_note_to_x(_dragging_note, mm.position.x, notes)


func _find_note_at(pos: Vector2, notes: Array) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = 34.0
	for n in notes:
		var np := _note_screen_pos(n)
		var d: float = pos.distance_to(np)
		if d < best_d:
			best_d = d
			best = n
	return best


func _drag_note_to_x(n: Dictionary, mx: float, notes: Array) -> void:
	var prev_status: String = str(n.get("status", "messy"))
	var raw_beat: float = _x_to_beat(mx)
	var total_b: float = GrooveData.total_loop_beats()
	var snapped_beat: float = raw_beat

	# Instrument-specific magnetic snapping feel!
	match active_inst_id:
		"drums":
			var nearest_8th: float = snappedf(raw_beat, 0.5)
			if absf(raw_beat - nearest_8th) <= 0.065:
				snapped_beat = nearest_8th
		"hats":
			var target_line: float = GrooveData.get_active_hat_grid_beat(n)
			var d_line: float = absf(raw_beat - target_line)
			if d_line <= 0.065:
				snapped_beat = target_line
		"bass":
			# Gentle magnetic pull ONLY inside the Micro-Pocket Zone (NOT the stiff drum bar!)
			var tb: float = float(n["target_beat"])
			if absf(raw_beat - tb) <= 0.042:
				snapped_beat = tb
		"epiano":
			var tb: float = float(n["target_beat"])
			if absf(raw_beat - tb) <= 0.048:
				snapped_beat = tb
		"horns":
			var poly := GrooveData.get_poly_beats()
			for pb in poly:
				if absf(raw_beat - pb) <= 0.065:
					snapped_beat = pb
					break

	n["current_beat"] = fposmod(snapped_beat, total_b)
	GrooveData.evaluate_track(active_inst_id, notes)
	var new_status: String = str(n.get("status", "messy"))
	if new_status == "locked" and prev_status != "locked":
		_spawn_feedback_for_note(n, _note_screen_pos(n), false)
		note_modified.emit(active_inst_id, new_status, false)


func _apply_strum_swipe(pos: Vector2, notes: Array) -> void:
	var changed_any := false
	for n in notes:
		var np := _note_screen_pos(n)
		if absf(pos.x - np.x) <= 68.0 and absf(pos.y - np.y) <= 28.0:
			var prev_st: String = str(n["status"])
			var tb: float = float(n["target_beat"])
			n["current_beat"] = lerpf(float(n["current_beat"]), tb, 0.65)
			if absf(float(n["current_beat"]) - tb) <= 0.025:
				n["current_beat"] = tb
			GrooveData.evaluate_track("epiano", notes)
			if str(n["status"]) == "locked" and prev_st != "locked":
				AudioSynth.play_sample(str(n["sample"]), 0.8)
				_spawn_feedback_for_note(n, _note_screen_pos(n), false)
				changed_any = true
	if changed_any:
		note_modified.emit("epiano", "locked", false)


func _apply_humanize_brush(pos: Vector2, strength: float) -> void:
	var notes: Array = tracks.get("sax", [])
	var total_b: float = GrooveData.total_loop_beats()
	var newly_locked := false
	for n in notes:
		var np := _note_screen_pos(n)
		if pos.distance_to(np) <= 58.0:
			var prev_st: String = str(n["status"])
			var cb: float = float(n["current_beat"])
			var tb: float = float(n["target_beat"])
			# Gently brush rigid notes off-grid into the wavy Soulful Breath curve!
			var next_b: float = lerpf(cb, tb, clampf(strength, 0.08, 0.45))
			n["current_beat"] = fposmod(next_b, total_b)
			GrooveData.evaluate_track("sax", notes)
			if str(n["status"]) == "locked" and prev_st != "locked":
				AudioSynth.play_sample(str(n["sample"]), 0.90)
				_spawn_feedback_for_note(n, _note_screen_pos(n), false)
				newly_locked = true
	if newly_locked:
		note_modified.emit("sax", "locked", false)


func _spawn_feedback_for_note(n: Dictionary, pos: Vector2, pulse_bonus: bool) -> void:
	var st: String = str(n.get("status", "messy"))
	var msg := ""
	var col := Color(0.32, 1.0, 0.68)
	if st == "locked":
		AudioSynth.play_ui("snap_perfect" if pulse_bonus else "snap_ok", randf_range(0.96, 1.08))
		match active_inst_id:
			"drums": msg = "LOCKED!"
			"hats": msg = "SWING BOUNCE!"
			"bass": msg = "IN THE POCKET!"
			"epiano": msg = "SILKY STRUM!"
			"horns": msg = "POLY LOCK!"
			"sax": msg = "SOULFUL BREATH!"
		if pulse_bonus:
			msg += " +25%"
		col = Color(1.0, 0.92, 0.28)
	elif st == "stiff":
		AudioSynth.play_ui("snap_stiff")
		match active_inst_id:
			"hats": msg = "TOO STRAIGHT! TILT SWING!"
			"bass": msg = "ON-GRID! NUDGE TO POCKET!"
			"epiano": msg = "FLAT CHORD! FAN STRUM!"
			"sax": msg = "ROBOTIC! USE BRUSH!"
			_: msg = "STIFF!"
		col = Color(1.0, 0.48, 0.36)
	else:
		return

	_ripples.append({
		"pos": pos,
		"radius": 10.0,
		"max_r": 64.0 if st == "locked" else 34.0,
		"color": col,
		"age": 0.0,
		"life": 0.45,
	})
	add_popup(pos + Vector2(-58.0, -24.0), msg, col)


func _status_color(st: String, inst_col: Color) -> Color:
	match st:
		"locked": return Color(0.28, 1.0, 0.68)
		"good": return inst_col
		"stiff": return Color(0.62, 0.68, 0.84)
		_: return Color(1.0, 0.34, 0.46)


func _draw() -> void:
	var area := _grid_rect()
	var g := GrooveData.get_genre()
	var bpb: int = int(g["beats_per_bar"])
	var bars: int = int(g["bars"])
	var total_b: float = float(bpb * bars)
	var inst := GrooveData.get_instrument(active_inst_id)
	var inst_col: Color = inst["color"]
	var lanes: Array = inst["lanes"]
	var cnt: int = lanes.size()
	var row_h: float = area.size.y / float(cnt)
	var font: Font = ThemeDB.fallback_font

	# Main piano-roll housing background
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.12, 0.92), true)
	draw_rect(area, Color(0.07, 0.06, 0.16, 0.96), true)

	# Alternating subtle lane rows + Left Lane Headers
	for lane_i in range(cnt):
		var vrow: int = (cnt - 1) - lane_i
		var ry: float = area.position.y + float(vrow) * row_h
		var row_col := Color(0.10, 0.08, 0.21, 0.60) if (lane_i % 2 == 0) else Color(0.07, 0.05, 0.15, 0.55)
		draw_rect(Rect2(area.position.x, ry, area.size.x, row_h), row_col, true)
		draw_line(Vector2(area.position.x, ry), Vector2(area.end.x, ry), Color(0.22, 0.24, 0.38, 0.45), 1.0)

		# Left Lane Gutter Badge with live trigger LED
		var flash: float = _lane_flash[lane_i] if lane_i < _lane_flash.size() else 0.0
		var gut := Rect2(4.0, ry + 3.0, GUTTER_W - 10.0, row_h - 6.0)
		draw_rect(gut, Color(0.10, 0.08, 0.22).lerp(inst_col, flash * 0.45), true)
		draw_rect(gut, inst_col.lerp(Color(1.0, 1.0, 1.0), flash), false, 1.5 + flash * 1.5)
		if font:
			draw_string(font, Vector2(gut.position.x + 6.0, ry + row_h * 0.5 + 5.0), str(lanes[lane_i]), HORIZONTAL_ALIGNMENT_LEFT, gut.size.x - 10.0, 12, Color(0.95, 0.97, 1.0))

	# Top Bar & Beat Ruler
	draw_rect(Rect2(area.position.x, 0.0, area.size.x, RULER_H), Color(0.09, 0.07, 0.20, 0.95), true)
	for b in range(int(total_b)):
		var bx: float = _beat_to_x(float(b))
		var is_bar: bool = (b % bpb == 0)
		var is_group7: bool = (bpb == 7 and (b % 7 == 0 or b % 7 == 2 or b % 7 == 4))
		var line_col := Color(0.42, 0.72, 1.0, 0.55) if is_bar else (Color(1.0, 0.78, 0.30, 0.38) if is_group7 else Color(0.32, 0.36, 0.55, 0.35))
		if active_inst_id == "drums":
			line_col.a = minf(1.0, line_col.a + 0.32)
		elif active_inst_id == "horns":
			line_col.a *= 0.45 # Dim straight grid so Polyrhythm grid pops!
		draw_line(Vector2(bx, RULER_H), Vector2(bx, area.end.y), line_col, 2.2 if is_bar else 1.2)

		# Half-beat 1/8th line
		var hx: float = _beat_to_x(float(b) + 0.5)
		var h_alpha: float = 0.42 if active_inst_id == "drums" else 0.16
		draw_line(Vector2(hx, RULER_H), Vector2(hx, area.end.y), Color(0.30, 0.52, 0.76, h_alpha), 1.0)

		if font:
			var beat_in_bar: int = (b % bpb) + 1
			var lbl := "BAR %d.%d" % [(b / bpb) + 1, beat_in_bar] if is_bar else str(beat_in_bar)
			draw_string(font, Vector2(bx + 5.0, 20.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.90, 0.35) if is_bar else Color(0.70, 0.76, 0.90))

	# Faint ghost dots of OTHER unlocked tracks so you see the full band interlocking!
	for other_id in tracks.keys():
		if other_id == active_inst_id or not GrooveData.is_instrument_unlocked(other_id):
			continue
		var oc: Color = GrooveData.get_instrument(other_id)["color"]
		for on in tracks[other_id]:
			var ox: float = _beat_to_x(float(on["current_beat"]))
			var oy: float = area.position.y + area.size.y * 0.93
			draw_circle(Vector2(ox, oy), 3.0, Color(oc.r, oc.g, oc.b, 0.28))

	# --- UNIQUE VISUAL OVERLAY FOR EACH OF THE 6 QUANTIZE MECHANICS! ---
	var active_notes: Array = tracks.get(active_inst_id, [])
	match active_inst_id:
		"hats":
			_draw_swing_overlay(area, total_b, g)
		"bass":
			_draw_pocket_overlay(area, active_notes)
		"epiano":
			_draw_strum_fan_overlay(area, active_notes)
		"horns":
			_draw_polyrhythm_overlay(area, total_b)
		"sax":
			_draw_humanize_ribbon_overlay(area, active_notes)

	# --- DRAW ACTIVE TRACK NOTE PILLS ---
	for n in active_notes:
		_draw_note_pill(n, inst_col, row_h, font)

	# Strum Swipe Pick Trail (Electric Piano)
	if _strum_trail.size() >= 2:
		var pts := PackedVector2Array(_strum_trail)
		draw_polyline(pts, Color(0.45, 1.0, 0.78, 0.85), 5.0, true)
		draw_polyline(pts, Color(1.0, 1.0, 1.0, 0.8), 2.0, true)

	# Golden De-Quantize / Humanize Brush Cursor (Solo Sax)
	if active_inst_id == "sax" and _mouse_inside:
		var br_col := Color(1.0, 0.90, 0.28, 0.95) if _brushing else Color(1.0, 0.84, 0.35, 0.65)
		draw_circle(_mouse_pos, 42.0, Color(1.0, 0.86, 0.24, 0.14 if _brushing else 0.06))
		draw_arc(_mouse_pos, 42.0, 0.0, TAU, 32, br_col, 3.0 if _brushing else 2.0, true)

	# Expanding Sonic Ripples
	for r in _ripples:
		var p: float = clampf(float(r["age"]) / maxf(float(r["life"]), 0.01), 0.0, 1.0)
		var rad: float = lerpf(float(r["radius"]), float(r["max_r"]), p)
		var c: Color = r["color"]
		c.a = (1.0 - p) * 0.85
		draw_arc(r["pos"], rad, 0.0, TAU, 28, c, 3.0 * (1.0 - p * 0.5), true)

	# --- GLOWING LIVE PLAYHEAD LASER ---
	var px: float = _beat_to_x(playhead_beat)
	# Soft trailing glow behind playhead
	draw_rect(Rect2(maxf(area.position.x, px - 26.0), area.position.y, minf(26.0, px - area.position.x), area.size.y), Color(inst_col.r, inst_col.g, inst_col.b, 0.16), true)
	draw_line(Vector2(px, 0.0), Vector2(px, area.end.y), Color(1.0, 1.0, 1.0, 0.96), 2.8)
	draw_line(Vector2(px, 0.0), Vector2(px, area.end.y), Color(inst_col.r, inst_col.g, inst_col.b, 0.55), 8.0)
	# Playhead top triangle cap
	var cap := PackedVector2Array([Vector2(px - 7.0, 2.0), Vector2(px + 7.0, 2.0), Vector2(px, 14.0)])
	draw_colored_polygon(cap, Color(1.0, 0.90, 0.30))

	# Outer glossy frame border
	draw_rect(area, Color(inst_col.r, inst_col.g, inst_col.b, 0.65), false, 2.0)

	# Floating feedback popups
	if font:
		for pop in _popups:
			var p: float = clampf(float(pop["age"]) / maxf(float(pop["life"]), 0.01), 0.0, 1.0)
			var c: Color = pop["color"]
			c.a = 1.0 - p * p
			draw_string(font, pop["pos"] + Vector2(1.5, 1.5), str(pop["text"]), HORIZONTAL_ALIGNMENT_CENTER, 210.0, 14, Color(0.0, 0.0, 0.0, c.a * 0.85))
			draw_string(font, pop["pos"], str(pop["text"]), HORIZONTAL_ALIGNMENT_CENTER, 210.0, 14, c)


func _draw_swing_overlay(area: Rect2, total_b: float, g: Dictionary) -> void:
	# Draw bent/tilted 1/16 swing lines for every off-beat!
	var swing: float = GrooveData.swing_amount
	var in_gold: bool = (swing >= float(g["swing_min"]) - 0.005 and swing <= float(g["swing_max"]) + 0.005)
	var line_col := Color(1.0, 0.88, 0.25, 0.88) if in_gold else Color(0.65, 0.72, 0.92, 0.55)
	var tilt_px: float = (swing - 0.50) * 68.0
	var steps: int = int(total_b * 2.0)
	for s in range(steps):
		if s % 2 == 0:
			continue
		var base_b: float = float(s) * 0.5
		var swung_b: float = base_b + (swing - 0.50) * 0.50
		var x_top: float = _beat_to_x(swung_b) + tilt_px * 0.12
		var x_bot: float = _beat_to_x(swung_b) - tilt_px * 0.12
		draw_line(Vector2(x_top, area.position.y), Vector2(x_bot, area.end.y), line_col, 2.4 if in_gold else 1.6, true)
		if in_gold:
			draw_rect(Rect2(_beat_to_x(swung_b) - 7.0, area.position.y, 14.0, area.size.y), Color(1.0, 0.86, 0.20, 0.10), true)


func _draw_pocket_overlay(area: Rect2, notes: Array) -> void:
	# Glowing amber/cyan Micro-Pocket Zones offset behind (or ahead of) each drum bar!
	var pocket_col := Color(1.0, 0.62, 0.22) if GrooveData.pocket_mode > 0 else Color(0.22, 0.96, 1.0)
	var drawn_beats: Dictionary = {}
	for n in notes:
		var tb: float = float(n["target_beat"])
		var key := int(round(tb * 100.0))
		if drawn_beats.has(key):
			continue
		drawn_beats[key] = true
		var tx: float = _beat_to_x(tb)
		var gx: float = _beat_to_x(float(n["grid_beat"]))
		# Faint red X/stiff warning along drum bar, lush glowing Micro-Pocket Zone at target!
		draw_line(Vector2(gx, area.position.y), Vector2(gx, area.end.y), Color(0.85, 0.88, 0.98, 0.45), 1.6)
		draw_rect(Rect2(tx - 11.0, area.position.y, 22.0, area.size.y), Color(pocket_col.r, pocket_col.g, pocket_col.b, 0.20), true)
		draw_line(Vector2(tx, area.position.y), Vector2(tx, area.end.y), Color(pocket_col.r, pocket_col.g, pocket_col.b, 0.90), 2.4)


func _draw_strum_fan_overlay(area: Rect2, notes: Array) -> void:
	# Diagonal Strum-Cascade Fan lines anchored on each chord root!
	var groups: Dictionary = {}
	for n in notes:
		var cg: int = int(n["chord_group"])
		if not groups.has(cg):
			groups[cg] = []
		groups[cg].append(n)

	for cg in groups.keys():
		var chord: Array = groups[cg]
		var pts := PackedVector2Array()
		for rank in range(4):
			for cn in chord:
				if int(cn["chord_rank"]) == rank:
					pts.append(Vector2(_beat_to_x(float(cn["target_beat"])), _lane_to_y(rank)))
		if pts.size() >= 2:
			# Glowing slanted fan ribbon!
			draw_polyline(pts, Color(0.35, 1.0, 0.68, 0.22), 20.0, true)
			draw_polyline(pts, Color(0.45, 1.0, 0.78, 0.92), 3.0, true)
			for pt in pts:
				draw_circle(pt, 5.0, Color(1.0, 0.92, 0.35, 0.85))
	var _u := area


func _draw_polyrhythm_overlay(area: Rect2, total_b: float) -> void:
	var poly := GrooveData.get_poly_beats()
	for pb in poly:
		var px: float = _beat_to_x(pb)
		draw_rect(Rect2(px - 8.0, area.position.y, 16.0, area.size.y), Color(0.95, 0.26, 0.86, 0.12), true)
		draw_line(Vector2(px, area.position.y), Vector2(px, area.end.y), Color(0.98, 0.36, 0.88, 0.88), 2.2)

	# Live Spinning Euclidean / Polyrhythm Ring Visualizer in top-right corner!
	var ring_c := Vector2(area.end.x - 62.0, area.position.y + 62.0)
	var ring_r: float = 44.0
	draw_circle(ring_c, ring_r + 10.0, Color(0.05, 0.03, 0.14, 0.88))
	draw_arc(ring_c, ring_r, 0.0, TAU, 36, Color(0.45, 0.30, 0.68, 0.8), 2.5, true)

	# Draw polygon connecting polyrhythm pulses around 1 bar!
	var g := GrooveData.get_genre()
	var bpb: float = float(g["beats_per_bar"])
	var bar_pts := PackedVector2Array()
	for pb in poly:
		if pb < bpb - 0.01:
			var ang: float = -PI * 0.5 + (pb / bpb) * TAU
			var pt := ring_c + Vector2(cos(ang), sin(ang)) * ring_r
			bar_pts.append(pt)
	if bar_pts.size() >= 3:
		var closed := bar_pts.duplicate()
		closed.append(bar_pts[0])
		draw_polyline(closed, Color(0.98, 0.35, 0.88, 0.78), 2.2, true)
		for pt in bar_pts:
			draw_circle(pt, 5.2, Color(1.0, 0.88, 0.28))

	# Live rotating playhead hand inside ring!
	var hand_ang: float = -PI * 0.5 + (fposmod(playhead_beat, bpb) / bpb) * TAU
	var hand_end := ring_c + Vector2(cos(hand_ang), sin(hand_ang)) * (ring_r + 3.0)
	draw_line(ring_c, hand_end, Color(0.32, 0.96, 1.0), 2.8)
	draw_circle(hand_end, 4.5, Color(1.0, 1.0, 1.0))
	var _u := total_b


func _draw_humanize_ribbon_overlay(area: Rect2, notes: Array) -> void:
	# Glowing wavy golden "Soulful Breath" targets curving off the cold robotic grid!
	for n in notes:
		var gx: float = _beat_to_x(float(n["grid_beat"]))
		var tx: float = _beat_to_x(float(n["target_beat"]))
		var ny: float = _lane_to_y(int(n["lane"]))
		# Cold grey rigid bar tick
		draw_line(Vector2(gx, ny - 22.0), Vector2(gx, ny + 22.0), Color(0.55, 0.62, 0.78, 0.55), 2.0)
		# Curved golden organic target zone!
		draw_line(Vector2(gx, ny), Vector2(tx, ny), Color(1.0, 0.86, 0.28, 0.55), 3.0)
		var wave_r: float = 16.0 + sin(_time * 4.5 + float(n["id"])) * 2.5
		draw_circle(Vector2(tx, ny), wave_r, Color(1.0, 0.86, 0.28, 0.22))
		draw_arc(Vector2(tx, ny), wave_r, 0.0, TAU, 24, Color(1.0, 0.90, 0.35, 0.88), 2.2, true)
	var _u := area


func _draw_note_pill(n: Dictionary, inst_col: Color, row_h: float, font: Font) -> void:
	var pos := _note_screen_pos(n)
	var target_x: float = _beat_to_x(float(n["target_beat"]))
	var st: String = str(n.get("status", "messy"))
	var flash: float = float(n.get("flash", 0.0))
	var is_dragged: bool = (_drag_active and not _dragging_note.is_empty() and int(_dragging_note["id"]) == int(n["id"]))

	# Faint elastic tether showing distance to groove target (when not yet locked!)
	if st != "locked":
		var tether_col := Color(1.0, 0.48, 0.42, 0.42) if st == "messy" else Color(1.0, 0.84, 0.28, 0.55)
		draw_line(pos, Vector2(target_x, pos.y), tether_col, 2.0)
		draw_circle(Vector2(target_x, pos.y), 4.0, tether_col)

	var col := _status_color(st, inst_col)
	if flash > 0.01:
		col = col.lerp(Color(1.0, 1.0, 1.0), flash * 0.75)

	var pill_w: float = 34.0 if active_inst_id == "epiano" or active_inst_id == "sax" else 26.0
	var pill_h: float = minf(row_h * 0.58, 32.0)
	var rect := Rect2(pos.x - pill_w * 0.5, pos.y - pill_h * 0.5, pill_w, pill_h)

	# Outer glow when locked, dragged, or flashing
	if st == "locked" or is_dragged or flash > 0.1:
		var glow_r := rect.grow(5.0 + flash * 6.0)
		draw_rect(glow_r, Color(col.r, col.g, col.b, 0.28 + flash * 0.35), true)

	draw_rect(rect, col, true)
	draw_rect(rect, Color(1.0, 1.0, 1.0, 0.92 if is_dragged else 0.65), false, 2.4 if is_dragged else 1.6)

	# Inner crisp indicator symbol
	if font:
		var sym := "OK" if st == "locked" else ("!" if st == "stiff" else "~")
		draw_string(font, Vector2(rect.position.x, pos.y + 4.5), sym, HORIZONTAL_ALIGNMENT_CENTER, pill_w, 11, Color(0.05, 0.04, 0.12))
