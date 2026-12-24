class_name OfficeScene
extends Control
## Interactive Painterly 2D Home Office & Minimalist Soundscape Canvas (4K Vector Art).
## Draws all 18 clickable sound-emitting objects with lively cluttered animations when present,
## acoustic soundwave ripples, smooth fade-out declutter poofs, drifting sunlit dust motes,
## and crisp editorial hover outlines + sound tooltips.

signal object_clicked(oid: String)

var show_sound_waves: bool = true
var light_mode: int = 0   # 0=Auto Calm, 1=Morning, 2=Golden Hour, 3=Quiet Evening

var _atmo_rect: ColorRect
var _atmo_mat: ShaderMaterial

var _time: float = 0.0
var _smooth_calm: float = 0.0
var _vis: Dictionary = {}            # oid -> float 0..1 animated presence
var _hover_lift: Dictionary = {}     # oid -> float 0..1 smooth hover scale/lift
var _hovered_id: String = ""
var _mouse_pos := Vector2.ZERO

# Gentle atmospheric particles (sunbeam dust motes, vanishing rings, coffee/tea steam, rain streaks)
var _dust: Array[Dictionary] = []
var _poofs: Array[Dictionary] = []
var _rain_drops: Array[Dictionary] = []
var _cars: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	for o in RoomData.OBJECTS:
		var oid: String = String(o["id"])
		var on: bool = RoomAudio.is_present(oid)
		_vis[oid] = 1.0 if on else 0.0
		_hover_lift[oid] = 0.0

	for _i in range(34):
		_dust.append({
			"x": randf_range(0.28, 0.82),
			"y": randf_range(0.18, 0.85),
			"ph": randf_range(0.0, TAU),
			"r": randf_range(1.4, 3.0),
			"spd": randf_range(0.004, 0.011),
		})
	for _r in range(38):
		_rain_drops.append({
			"u": randf_range(0.04, 0.96),
			"v": randf_range(0.0, 1.0),
			"spd": randf_range(0.32, 0.58),
			"len": randf_range(0.05, 0.11),
		})
	for c_i in range(4):
		_cars.append({
			"u": float(c_i) * 0.27,
			"spd": randf_range(0.14, 0.24) * (1.0 if (c_i % 2) == 0 else -1.0),
			"col": Color(0.75, 0.30, 0.26) if (c_i % 2) == 0 else Color(0.84, 0.68, 0.26),
		})

	# Fullscreen atmosphere overlay sits above our _draw() cleanly!
	_atmo_mat = ShaderMaterial.new()
	_atmo_mat.shader = load("res://shaders/room_atmosphere.gdshader")
	_atmo_rect = ColorRect.new()
	_atmo_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_atmo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_atmo_rect.material = _atmo_mat
	add_child(_atmo_rect)


func spawn_declutter_poof(oid: String, restored: bool) -> void:
	var obj: Dictionary = RoomData.get_obj(oid)
	if obj.is_empty():
		return
	var p: Vector2 = obj["pos"]
	_poofs.append({
		"pos": Vector2(p.x * size.x, p.y * size.y),
		"r": 12.0,
		"max_r": 95.0 if not restored else 68.0,
		"col": Color(0.95, 0.88, 0.72) if not restored else Color(0.68, 0.84, 0.76),
		"life": 0.95,
		"max_life": 0.95,
	})


func _get_obj_rect(obj: Dictionary) -> Rect2:
	var p: Vector2 = obj["pos"]
	var s: Vector2 = obj["size"]
	var w: float = s.x * size.x
	var h: float = s.y * size.y
	return Rect2(p.x * size.x - w * 0.5, p.y * size.y - h * 0.5, w, h)


func _pick_object_at(pt: Vector2) -> String:
	# Front-to-back priority so desk items sit cleanly in front of the wall & window;
	# On the window itself, open city traffic intercepts clicks BEFORE closed window rain!
	var order := [
		"smartphone", "candle", "kettle_steam", "desk_fountain", "keyboard_rig", "desk_fan",
		"coffee_maker", "mini_fridge", "pc_tower", "printer", "tv_news", "vinyl_player",
		"window_chime", "loud_clock", "neon_sign", "fluorescent", "city_traffic", "window_rain",
	]
	for oid in order:
		if not RoomAudio.is_present(oid):
			continue
		var obj: Dictionary = RoomData.get_obj(oid)
		if obj.is_empty():
			continue
		var r: Rect2 = _get_obj_rect(obj).grow(6.0)
		if r.has_point(pt):
			return oid
	return ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse_pos = (event as InputEventMouseMotion).position
		_hovered_id = _pick_object_at(_mouse_pos)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_mouse_pos = mb.position
			var hit_id: String = _pick_object_at(mb.position)
			if not hit_id.is_empty():
				object_clicked.emit(hit_id)
				_hovered_id = _pick_object_at(_mouse_pos)
				accept_event()


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_time += dt

	var target_calm: float = RoomAudio.get_calmness()
	_smooth_calm = lerpf(_smooth_calm, target_calm, minf(1.0, dt * 2.4))

	for o in RoomData.OBJECTS:
		var oid: String = String(o["id"])
		var target_v: float = 1.0 if RoomAudio.is_present(oid) else 0.0
		_vis[oid] = lerpf(float(_vis[oid]), target_v, minf(1.0, dt * 6.5))
		var target_h: float = 1.0 if (_hovered_id == oid and RoomAudio.is_present(oid)) else 0.0
		_hover_lift[oid] = lerpf(float(_hover_lift[oid]), target_h, minf(1.0, dt * 12.0))

	for d in _dust:
		d["x"] = float(d["x"]) + float(d["spd"]) * dt
		d["y"] = float(d["y"]) - float(d["spd"]) * 0.45 * dt
		if float(d["x"]) > 0.88 or float(d["y"]) < 0.14:
			d["x"] = randf_range(0.26, 0.64)
			d["y"] = randf_range(0.32, 0.84)

	for rn in _rain_drops:
		rn["v"] = float(rn["v"]) + float(rn["spd"]) * dt
		rn["u"] = float(rn["u"]) - float(rn["spd"]) * 0.12 * dt
		if float(rn["v"]) > 1.05:
			rn["v"] = -0.08
			rn["u"] = randf_range(0.05, 1.05)

	for c in _cars:
		var nu: float = float(c["u"]) + float(c["spd"]) * dt
		if nu > 1.15:
			nu = -0.15
		elif nu < -0.15:
			nu = 1.15
		c["u"] = nu

	var pi: int = _poofs.size() - 1
	while pi >= 0:
		var pf: Dictionary = _poofs[pi]
		pf["life"] = float(pf["life"]) - dt
		if float(pf["life"]) <= 0.0:
			_poofs.remove_at(pi)
		else:
			var u_p: float = 1.0 - float(pf["life"]) / float(pf["max_life"])
			pf["r"] = lerpf(12.0, float(pf["max_r"]), 1.0 - (1.0 - u_p) * (1.0 - u_p))
		pi -= 1

	# Feed atmospheric shader
	_atmo_mat.set_shader_parameter("calm_level", _smooth_calm)
	_atmo_mat.set_shader_parameter("fluorescent_on", float(_vis.get("fluorescent", 0.0)))
	_atmo_mat.set_shader_parameter("neon_on", float(_vis.get("neon_sign", 0.0)))
	_atmo_mat.set_shader_parameter("candle_on", float(_vis.get("candle", 0.0)))
	_atmo_mat.set_shader_parameter("light_mode", light_mode)

	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 20.0 or h < 20.0:
		return

	# 1. Room Architecture (Back Wall, Baseboard, Light Oak Floorboards, Rug, Shelves)
	_draw_room_shell(w, h)

	# 2. Large Back Window + City Skyline / Open Traffic Sash / Rain-Streaked Glass
	_draw_window_area(w, h)

	# 3. Wall Clutter & Wall Objects (Sticky Notes, Fluorescent Light, Clock, Neon Sign, Chime, Shelves)
	_draw_background_clutter(w, h)
	_draw_obj_fluorescent(w, h)
	_draw_obj_clock(w, h)
	_draw_obj_neon(w, h)
	_draw_obj_chime(w, h)
	_draw_obj_printer(w, h)
	_draw_obj_tv(w, h)
	_draw_obj_vinyl(w, h)

	# 4. Left Side Counter, Mini-Fridge & Coffee Maker
	_draw_obj_mini_fridge(w, h)
	_draw_obj_coffee_maker(w, h)

	# 5. Minimalist Potted Plant (permanent calm anchor on floor far-right/left) & Scandinavian Oak Desk
	_draw_oak_desk(w, h)
	_draw_obj_pc_tower(w, h)

	# 6. Desk Objects (Tea Kettle, Smartphone, Candle, Monitor/Keyboard, Bamboo Fountain, Desk Fan)
	_draw_obj_kettle(w, h)
	_draw_obj_candle(w, h)
	_draw_obj_smartphone(w, h)
	_draw_obj_keyboard_rig(w, h)
	_draw_obj_fountain(w, h)
	_draw_obj_desk_fan(w, h)

	# 7. Visual Acoustic Soundscape Ripples (see the noise shrink as you declutter!)
	if show_sound_waves:
		_draw_acoustic_waves(w, h)

	# 8. Drifting Sunbeam Dust Motes (appear peacefully as room calms!)
	if _smooth_calm > 0.15:
		for d in _dust:
			var a_d: float = (_smooth_calm - 0.15) * (0.28 + 0.20 * sin(_time * 1.4 + float(d["ph"])))
			draw_circle(Vector2(float(d["x"]) * w, float(d["y"]) * h), float(d["r"]), Color(1.0, 0.94, 0.78, a_d))

	# 9. Declutter Relief Poof Rings
	for pf in _poofs:
		var lf: float = clampf(float(pf["life"]) / float(pf["max_life"]), 0.0, 1.0)
		var pc: Color = pf["col"]
		pc.a = lf * lf * 0.58
		draw_arc(pf["pos"], float(pf["r"]), 0.0, TAU, 44, pc, 2.2, true)

	# 10. Crisp Minimalist Hover Outline & Floating Sound Tag Tooltip
	if not _hovered_id.is_empty() and RoomAudio.is_present(_hovered_id):
		_draw_hover_indicator(w, h, _hovered_id)


func _draw_room_shell(w: float, h: float) -> void:
	# Wall shifts subtly from cool sterile office grey toward warm oat plaster as clutter clears
	var wall_busy := Color(0.75, 0.78, 0.82)
	var wall_calm := Color(0.91, 0.87, 0.80)
	var wall_col: Color = wall_busy.lerp(wall_calm, _smooth_calm)
	var floor_y: float = h * 0.74

	# Back wall + gentle ceiling shade gradient
	draw_rect(Rect2(0.0, 0.0, w, floor_y), wall_col, true)
	draw_rect(Rect2(0.0, 0.0, w, h * 0.11), wall_col.darkened(0.09), true)
	# Subtle corner walls for spatial room depth
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w * 0.05, h * 0.06), Vector2(w * 0.05, floor_y), Vector2(0, h * 0.80)]), wall_col.darkened(0.10))
	draw_colored_polygon(PackedVector2Array([Vector2(w, 0), Vector2(w * 0.95, h * 0.06), Vector2(w * 0.95, floor_y), Vector2(w, h * 0.80)]), wall_col.darkened(0.12))
	# Clean white-oak baseboard
	draw_rect(Rect2(0.0, floor_y - 12.0, w, 14.0), wall_col.darkened(0.16), true)

	# Warm oak hardwood floorboards
	var floor_c: Color = Color(0.56, 0.48, 0.40).lerp(Color(0.72, 0.58, 0.43), _smooth_calm)
	draw_rect(Rect2(0.0, floor_y, w, h - floor_y), floor_c, true)
	for p_i in range(9):
		var py: float = floor_y + float(p_i) * ((h - floor_y) / 8.0)
		draw_line(Vector2(0.0, py), Vector2(w, py), floor_c.darkened(0.14), 1.4, true)
	for v_i in range(7):
		var vx: float = w * (0.08 + float(v_i) * 0.14)
		draw_line(Vector2(vx, floor_y), Vector2(vx + (vx - w * 0.5) * 0.45, h), floor_c.darkened(0.12), 1.2, true)

	# Cozy woven minimalist oat-linen rug beneath the desk
	var rug_poly := PackedVector2Array([
		Vector2(w * 0.24, h * 0.80), Vector2(w * 0.78, h * 0.80),
		Vector2(w * 0.84, h * 0.98), Vector2(w * 0.18, h * 0.98),
	])
	draw_colored_polygon(rug_poly, Color(0.78, 0.74, 0.67).lerp(Color(0.86, 0.82, 0.75), _smooth_calm))
	draw_polyline(rug_poly, Color(0.62, 0.57, 0.49, 0.55), 2.0, true)

	# Floating light-oak wall shelves (left & right of window)
	var oak := Color(0.64, 0.49, 0.34)
	draw_rect(Rect2(w * 0.08, h * 0.495, w * 0.19, 12.0), oak, true)
	draw_rect(Rect2(w * 0.08, h * 0.495 + 12.0, w * 0.19, 5.0), oak.darkened(0.24), true)
	draw_rect(Rect2(w * 0.64, h * 0.435, w * 0.28, 12.0), oak, true)
	draw_rect(Rect2(w * 0.64, h * 0.435 + 12.0, w * 0.28, 5.0), oak.darkened(0.24), true)

	# Left low cabinet under coffee maker
	draw_rect(Rect2(w * 0.04, h * 0.655, w * 0.13, h * 0.24), Color(0.72, 0.68, 0.62), true)
	draw_rect(Rect2(w * 0.036, h * 0.645, w * 0.138, 12.0), oak, true)

	# Minimalist potted olive/ficus plant on far-right floor (pure serene visual anchor)
	var px: float = w * 0.925
	var py_p: float = h * 0.78
	draw_colored_polygon(PackedVector2Array([Vector2(px - 18, py_p), Vector2(px + 18, py_p), Vector2(px + 14, py_p + 34), Vector2(px - 14, py_p + 34)]), Color(0.76, 0.54, 0.42))
	var sw: float = sin(_time * 1.0) * 3.0
	draw_line(Vector2(px, py_p), Vector2(px + sw * 0.4, py_p - 68.0), Color(0.36, 0.29, 0.22), 4.0, true)
	for lf in [Vector2(-18, -32), Vector2(16, -42), Vector2(-14, -56), Vector2(14, -64), Vector2(0, -76)]:
		draw_circle(Vector2(px + lf.x + sw, py_p + lf.y), 13.0, Color(0.38, 0.53, 0.39))


func _draw_window_area(w: float, h: float) -> void:
	var wr := Rect2(w * 0.34, h * 0.17, w * 0.26, h * 0.27)
	var traf_v: float = float(_vis.get("city_traffic", 0.0))
	var rain_v: float = float(_vis.get("window_rain", 0.0))

	# Sky outside window shifts from overcast grey -> tranquil rain slate -> warm golden sky!
	var sky_c: Color = Color(0.54, 0.61, 0.69)
	if light_mode == 3:
		sky_c = Color(0.12, 0.16, 0.28)
	elif rain_v > 0.3:
		sky_c = Color(0.46, 0.54, 0.62).lerp(Color(0.56, 0.64, 0.70), _smooth_calm)
	else:
		sky_c = Color(0.58, 0.66, 0.74).lerp(Color(0.95, 0.83, 0.65), _smooth_calm)
	draw_rect(wr, sky_c, true)

	# Distant muted city skyline rooftops
	var bld_c: Color = sky_c.darkened(0.24)
	for b_i in range(7):
		var bx: float = wr.position.x + float(b_i) * (wr.size.x / 7.0)
		var bh: float = wr.size.y * (0.24 + fmod(float(b_i * 19 + 7), 10.0) * 0.032)
		draw_rect(Rect2(bx + 2.0, wr.end.y - bh, wr.size.x / 7.0 - 4.0, bh), bld_c, true)

	# Moving street cars visible outside when City Traffic window is open!
	if traf_v > 0.04:
		var road_y: float = wr.end.y - 12.0
		draw_rect(Rect2(wr.position.x, road_y - 4.0, wr.size.x, 16.0), Color(0.25, 0.27, 0.30, traf_v), true)
		for car in _cars:
			var cx: float = wr.position.x + clampf(float(car["u"]), 0.04, 0.94) * wr.size.x
			var cc: Color = car["col"]
			cc.a = traf_v * 0.92
			draw_rect(Rect2(cx - 11.0, road_y - 7.0, 22.0, 8.0), cc, true)

	# Soft rain streaks sliding peacefully down the glass when Window Rain is active!
	if rain_v > 0.04:
		for rn in _rain_drops:
			var rx: float = wr.position.x + float(rn["u"]) * wr.size.x
			var ry: float = wr.position.y + float(rn["v"]) * wr.size.y
			var rlen: float = float(rn["len"]) * wr.size.y
			if ry >= wr.position.y and ry + rlen <= wr.end.y:
				draw_line(Vector2(rx, ry), Vector2(rx - rlen * 0.14, ry + rlen), Color(0.92, 0.96, 1.0, rain_v * 0.44), 1.4, true)

	# Sliding lower window sash (lifted UP when open/city_traffic, smoothly slides SHUT when cleared!)
	var sash_open_px: float = traf_v * wr.size.y * 0.40
	var sash_y: float = wr.position.y + wr.size.y * 0.50 - sash_open_px
	var frame_c := Color(0.96, 0.94, 0.90)
	draw_rect(Rect2(wr.position.x, sash_y, wr.size.x, 8.0), frame_c, true)
	draw_rect(Rect2(wr.position.x + wr.size.x * 0.5 - 3.0, wr.position.y, 6.0, wr.size.y), frame_c, true)
	# Crisp outer window casing + wooden windowsill
	draw_rect(wr, frame_c, false, 9.0)
	draw_rect(Rect2(wr.position.x - 10.0, wr.end.y, wr.size.x + 20.0, 11.0), Color(0.84, 0.76, 0.65), true)


func _draw_background_clutter(w: float, h: float) -> void:
	# Chaotic sticky notes & tangled desk wires fade away organically as room calms!
	var clutter_a: float = clampf(1.0 - _smooth_calm * 1.15, 0.0, 1.0)
	if clutter_a > 0.02:
		var notes := [
			[Vector2(0.28, 0.34), Color(0.98, 0.88, 0.38)],
			[Vector2(0.305, 0.37), Color(0.98, 0.56, 0.62)],
			[Vector2(0.275, 0.40), Color(0.62, 0.88, 0.96)],
			[Vector2(0.64, 0.29), Color(0.98, 0.88, 0.38)],
			[Vector2(0.665, 0.315), Color(0.98, 0.68, 0.42)],
		]
		for nt in notes:
			var np: Vector2 = nt[0]
			var nc: Color = nt[1]
			nc.a = clutter_a * 0.90
			draw_rect(Rect2(np.x * w, np.y * h, 20.0, 20.0), nc, true)

	# Tangled dark power cables beneath desk vanish once PC & Keyboard rig are cleared
	var wire_a: float = maxf(float(_vis.get("pc_tower", 0.0)), float(_vis.get("keyboard_rig", 0.0)))
	if wire_a > 0.03:
		var wc := Color(0.14, 0.15, 0.18, wire_a * 0.85)
		draw_line(Vector2(w * 0.52, h * 0.66), Vector2(w * 0.65, h * 0.80), wc, 3.0, true)
		draw_line(Vector2(w * 0.65, h * 0.80), Vector2(w * 0.82, h * 0.84), wc, 3.0, true)
		draw_line(Vector2(w * 0.48, h * 0.66), Vector2(w * 0.56, h * 0.84), wc, 2.5, true)


func _draw_oak_desk(w: float, h: float) -> void:
	var oak_top := Color(0.75, 0.59, 0.42)
	var oak_edge := Color(0.60, 0.45, 0.31)
	var oak_leg := Color(0.52, 0.39, 0.27)

	# Tapered Scandinavian legs
	draw_line(Vector2(w * 0.24, h * 0.67), Vector2(w * 0.22, h * 0.90), oak_leg, 13.0, true)
	draw_line(Vector2(w * 0.78, h * 0.67), Vector2(w * 0.80, h * 0.90), oak_leg, 13.0, true)
	draw_line(Vector2(w * 0.29, h * 0.67), Vector2(w * 0.28, h * 0.83), oak_leg.darkened(0.14), 9.0, true)
	draw_line(Vector2(w * 0.73, h * 0.67), Vector2(w * 0.74, h * 0.83), oak_leg.darkened(0.14), 9.0, true)

	# Wide tabletop surface (perspective trapezoid + front thickness bevel)
	var top_poly := PackedVector2Array([
		Vector2(w * 0.23, h * 0.595), Vector2(w * 0.79, h * 0.595),
		Vector2(w * 0.83, h * 0.675), Vector2(w * 0.19, h * 0.675),
	])
	draw_colored_polygon(top_poly, oak_top)
	draw_rect(Rect2(w * 0.19, h * 0.675, w * 0.64, 15.0), oak_edge, true)
	# Subtle minimalist felt desk pad in the center
	var pad := PackedVector2Array([
		Vector2(w * 0.39, h * 0.612), Vector2(w * 0.65, h * 0.612),
		Vector2(w * 0.67, h * 0.662), Vector2(w * 0.37, h * 0.662),
	])
	draw_colored_polygon(pad, Color(0.32, 0.35, 0.38, 0.42))


func _obj_xform(oid: String, w: float, h: float) -> Dictionary:
	var v: float = float(_vis.get(oid, 0.0))
	var obj: Dictionary = RoomData.get_obj(oid)
	var base: Vector2 = obj["pos"]
	var lift: float = float(_hover_lift.get(oid, 0.0)) * 5.0 + (1.0 - v) * 26.0
	return {
		"v": v,
		"pos": Vector2(base.x * w, base.y * h - lift),
		"sc": 0.72 + 0.28 * v + float(_hover_lift.get(oid, 0.0)) * 0.035,
	}


func _draw_obj_fluorescent(w: float, h: float) -> void:
	var xf: Dictionary = _obj_xform("fluorescent", w, h)
	var v: float = float(xf["v"])
	if v < 0.02:
		return
	var p: Vector2 = xf["pos"]
	var tw: float = w * 0.25 * float(xf["sc"])
	var flk: float = 0.78 + 0.22 * (0.0 if (sin(_time * 3.1) > 0.90 and sin(_time * 27.0) > 0.2) else 1.0)
	draw_rect(Rect2(p.x - tw * 0.5, p.y - 16.0, tw, 12.0), Color(0.76, 0.79, 0.82, v), true)
	draw_rect(Rect2(p.x - tw * 0.46, p.y - 4.0, tw * 0.92, 11.0), Color(0.86, 0.96, 1.0, v * flk), true)
	draw_rect(Rect2(p.x - tw * 0.48, p.y - 8.0, tw * 0.96, 22.0), Color(0.78, 0.92, 1.0, v * 0.22 * flk), true)


func _draw_obj_clock(w: float, h: float) -> void:
	var xf: Dictionary = _obj_xform("loud_clock", w, h)
	var v: float = float(xf["v"])
	if v < 0.02:
		return
	var p: Vector2 = xf["pos"]
	var r: float = 34.0 * float(xf["sc"])
	draw_circle(p, r + 4.0, Color(0.22, 0.24, 0.28, v))
	draw_circle(p, r, Color(0.97, 0.96, 0.94, v))
	# Rigid 1-second anxious quartz tick jump!
	var sec_ang: float = floor(_time) * (TAU / 60.0) - PI * 0.5
	var min_ang: float = _time * 0.015 - PI * 0.5
	draw_line(p, p + Vector2(cos(min_ang), sin(min_ang)) * r * 0.62, Color(0.18, 0.18, 0.20, v), 3.0, true)
	draw_line(p, p + Vector2(cos(sec_ang), sin(sec_ang)) * r * 0.82, Color(0.88, 0.22, 0.20, v), 1.8, true)
	draw_circle(p, 3.2, Color(0.18, 0.18, 0.20, v))


func _draw_obj_neon(w: float, h: float) -> void:
	var xf: Dictionary = _obj_xform("neon_sign", w, h)
	var v: float = float(xf["v"])
	if v < 0.02:
		return
	var p: Vector2 = xf["pos"]
	var sc: float = float(xf["sc"])
	var flk: float = 0.86 + 0.14 * sin(_time * 17.0)
	var rw: float = 148.0 * sc
	var rh: float = 50.0 * sc
	draw_rect(Rect2(p.x - rw * 0.5, p.y - rh * 0.5, rw, rh), Color(0.12, 0.10, 0.16, v * 0.90), true)
	draw_rect(Rect2(p.x - rw * 0.5, p.y - rh * 0.5, rw, rh), Color(0.98, 0.26, 0.66, v * flk), false, 3.2)
	var fnt: Font = ThemeDB.fallback_font
	draw_string(fnt, Vector2(p.x - rw * 0.5, p.y + 8.0 * sc), "HUSTLE!", HORIZONTAL_ALIGNMENT_CENTER, rw, int(22 * sc), Color(1.0, 0.45, 0.78, v * flk))


func _draw_obj_chime(w: float, h: float) -> void:
	var xf: Dictionary = _obj_xform("window_chime", w, h)
	var v: float = float(xf["v"])
	if v < 0.02:
		return
	var p: Vector2 = xf["pos"]
	var sway: float = sin(_time * 1.15) * 6.0
	var brass := Color(0.84, 0.71, 0.42, v)
	draw_line(p + Vector2(0.0, -48.0), p + Vector2(0.0, -28.0), Color(0.55, 0.46, 0.34, v), 1.8, true)
	draw_rect(Rect2(p.x - 20.0, p.y - 30.0, 40.0, 6.0), Color(0.54, 0.40, 0.27, v), true)
	for k in range(4):
		var tx: float = p.x - 14.0 + float(k) * 9.3
		var tl: float = 34.0 + float((k * 7) % 4) * 9.0
		var sw_k: float = sway * (0.7 + float(k) * 0.18)
		draw_line(Vector2(tx, p.y - 24.0), Vector2(tx + sw_k, p.y - 24.0 + tl), brass, 3.2, true)


func _draw_obj_printer(w: float, h: float) -> void:
	var xf: Dictionary = _obj_xform("printer", w, h)
	var v: float = float(xf["v"])
	if v < 0.02:
		return
	var p: Vector2 = xf["pos"]
	var sc: float = float(xf["sc"])
	var jitter_x: float = sin(_time * 28.0) * 1.8 if fmod(_time, 4.0) < 2.6 else 0.0
	var pw: float = 128.0 * sc
	var ph: float = 52.0 * sc
	# Paper sticking out top & tray
	draw_rect(Rect2(p.x - 32.0 * sc + jitter_x, p.y - ph * 0.85, 64.0 * sc, 28.0 * sc), Color(0.96, 0.96, 0.94, v), true)
	draw_rect(Rect2(p.x - pw * 0.5 + jitter_x, p.y - ph * 0.35, pw, ph * 0.85), Color(0.32, 0.34, 0.38, v), true)
	draw_rect(Rect2(p.x - pw * 0.44 + jitter_x, p.y - ph * 0.15, pw * 0.88, 12.0 * sc), Color(0.18, 0.19, 0.22, v), true)
	# Blinking amber jam LED
	var led_a: float = 0.4 + 0.6 * step(0.0, sin(_time * 8.0))
	draw_circle(p + Vector2(pw * 0.35 + jitter_x, -ph * 0.08), 4.0 * sc, Color(1.0, 0.52, 0.16, v * led_a))


func _draw_obj_tv(w: float, h: float) -> void:
	var xf: Dictionary = _obj_xform("tv_news", w, h)
	var v: float = float(xf["v"])
	if v < 0.02:
		return
	var p: Vector2 = xf["pos"]
	var sc: float = float(xf["sc"])
	var tw: float = 128.0 * sc
	var th: float = 78.0 * sc
	draw_rect(Rect2(p.x - tw * 0.5, p.y - th * 0.5, tw, th), Color(0.14, 0.15, 0.18, v), true)
	var sc_r := Rect2(p.x - tw * 0.45, p.y - th * 0.42, tw * 0.90, th * 0.78)
	var flash: float = 0.85 + 0.15 * sin(_time * 9.5)
	draw_rect(sc_r, Color(0.24, 0.42, 0.68, v * flash), true)
	# Red "BREAKING" news ticker bar at bottom of TV screen
	draw_rect(Rect2(sc_r.position.x, sc_r.end.y - 13.0 * sc, sc_r.size.x, 13.0 * sc), Color(0.86, 0.18, 0.18, v), true)
	var tick_x: float = fmod(_time * 42.0, sc_r.size.x - 24.0)
	draw_rect(Rect2(sc_r.position.x + tick_x, sc_r.end.y - 8.5 * sc, 22.0, 4.0), Color(1.0, 0.95, 0.90, v), true)


func _draw_obj_vinyl(w: float, h: float) -> void:
	var xf: Dictionary = _obj_xform("vinyl_player", w, h)
	var v: float = float(xf["v"])
	if v < 0.02:
		return
	var p: Vector2 = xf["pos"]
	var sc: float = float(xf["sc"])
	var vw: float = 114.0 * sc
	var vh: float = 42.0 * sc
	draw_rect(Rect2(p.x - vw * 0.5, p.y - vh * 0.2, vw, vh * 0.85), Color(0.46, 0.30, 0.19, v), true)
	# Spinning matte-black vinyl LP + warm label + brass tonearm
	var lp_c := p + Vector2(-12.0 * sc, -4.0 * sc)
	draw_circle(lp_c, 26.0 * sc, Color(0.12, 0.12, 0.14, v))
	draw_arc(lp_c, 18.0 * sc, _time * 1.4, _time * 1.4 + 1.8, 16, Color(0.36, 0.36, 0.40, v * 0.6), 1.4, true)
	draw_circle(lp_c, 9.0 * sc, Color(0.84, 0.46, 0.28, v))
	draw_line(p + Vector2(36.0 * sc, -14.0 * sc), lp_c + Vector2(14.0 * sc, 4.0 * sc), Color(0.86, 0.76, 0.46, v), 2.5, true)


func _draw_obj_mini_fridge(w: float, h: float) -> void:
	var xf: Dictionary = _obj_xform("mini_fridge", w, h)
	var v: float = float(xf["v"])
	if v < 0.02:
		return
	var p: Vector2 = xf["pos"]
	var sc: float = float(xf["sc"])
	var vib: float = sin(_time * 42.0) * 1.2
	var fw: float = 104.0 * sc
	var fh: float = 132.0 * sc
	draw_rect(Rect2(p.x - fw * 0.5 + vib, p.y - fh * 0.5, fw, fh), Color(0.76, 0.79, 0.82, v), true)
	draw_rect(Rect2(p.x - fw * 0.5 + vib, p.y - fh * 0.5, fw, fh), Color(0.44, 0.47, 0.50, v), false, 2.2)
	draw_line(Vector2(p.x - fw * 0.45 + vib, p.y - fh * 0.15), Vector2(p.x + fw * 0.45 + vib, p.y - fh * 0.15), Color(0.45, 0.48, 0.52, v), 2.0)
	draw_rect(Rect2(p.x + fw * 0.28 + vib, p.y - fh * 0.06, 7.0 * sc, 32.0 * sc), Color(0.38, 0.40, 0.44, v), true)


func _draw_obj_coffee_maker(w: float, h: float) -> void:
	var xf: Dictionary = _obj_xform("coffee_maker", w, h)
	var v: float = float(xf["v"])
	if v < 0.02:
		return
	var p: Vector2 = xf["pos"]
	var sc: float = float(xf["sc"])
	draw_rect(Rect2(p.x - 32.0 * sc, p.y - 40.0 * sc, 64.0 * sc, 80.0 * sc), Color(0.20, 0.21, 0.24, v), true)
	# Glass coffee pot with bubbling dark coffee
	draw_rect(Rect2(p.x - 16.0 * sc, p.y - 2.0 * sc, 36.0 * sc, 36.0 * sc), Color(0.28, 0.16, 0.10, v), true)
	draw_circle(p + Vector2(-20.0 * sc, -26.0 * sc), 3.8 * sc, Color(0.95, 0.25, 0.20, v))
	# Sputtering harsh steam puffs
	var sy: float = fmod(_time * 28.0, 24.0)
	draw_circle(p + Vector2(4.0, -44.0 * sc - sy), 6.0 * sc, Color(0.92, 0.94, 0.96, v * (1.0 - sy / 24.0) * 0.55))


func _draw_obj_pc_tower(w: float, h: float) -> void:
	var xf: Dictionary = _obj_xform("pc_tower", w, h)
	var v: float = float(xf["v"])
	if v < 0.02:
		return
	var p: Vector2 = xf["pos"]
	var sc: float = float(xf["sc"])
	var pw: float = 84.0 * sc
	var ph: float = 142.0 * sc
	draw_rect(Rect2(p.x - pw * 0.5, p.y - ph * 0.5, pw, ph), Color(0.14, 0.15, 0.18, v), true)
	# Pulsing bright RGB cooling fan rings!
	var hue: float = fmod(_time * 0.35, 1.0)
	var rgb_c: Color = Color.from_hsv(hue, 0.80, 0.95, v * 0.90)
	for f_i in range(3):
		var fc := Vector2(p.x, p.y - 36.0 * sc + float(f_i) * 38.0 * sc)
		draw_arc(fc, 14.0 * sc, 0.0, TAU, 24, rgb_c, 3.0, true)
		var ang: float = _time * 14.0 + float(f_i)
		draw_line(fc - Vector2(cos(ang), sin(ang)) * 11.0 * sc, fc + Vector2(cos(ang), sin(ang)) * 11.0 * sc, Color(0.4, 0.45, 0.5, v), 2.0)


func _draw_obj_smartphone(w: float, h: float) -> void:
	var xf: Dictionary = _obj_xform("smartphone", w, h)
	var v: float = float(xf["v"])
	if v < 0.02:
		return
	var p: Vector2 = xf["pos"]
	var sc: float = float(xf["sc"])
	var buzz: float = sin(_time * 52.0) * 2.4 if fmod(_time, 3.0) < 0.45 else 0.0
	var r := Rect2(p.x - 16.0 * sc + buzz, p.y - 10.0 * sc, 32.0 * sc, 20.0 * sc)
	draw_rect(r, Color(0.14, 0.15, 0.19, v), true)
	draw_rect(r.grow(-2.5), Color(0.76, 0.88, 1.0, v), true)
	# Anxious red notification bubble popping above phone!
	var pop: float = 0.5 + 0.5 * sin(_time * 4.2)
	draw_circle(Vector2(r.end.x, r.position.y - 6.0 * pop), 6.5 * sc, Color(0.95, 0.24, 0.26, v))


func _draw_obj_keyboard_rig(w: float, h: float) -> void:
	var xf: Dictionary = _obj_xform("keyboard_rig", w, h)
	var v: float = float(xf["v"])
	if v < 0.02:
		return
	var p: Vector2 = xf["pos"]
	var sc: float = float(xf["sc"])
	var mw: float = 178.0 * sc
	var mh: float = 104.0 * sc
	# Monitor stand & glaring busy screen
	draw_rect(Rect2(p.x - 14.0 * sc, p.y + 8.0 * sc, 28.0 * sc, 28.0 * sc), Color(0.24, 0.25, 0.28, v), true)
	draw_rect(Rect2(p.x - 42.0 * sc, p.y + 32.0 * sc, 84.0 * sc, 7.0 * sc), Color(0.24, 0.25, 0.28, v), true)
	draw_rect(Rect2(p.x - mw * 0.5, p.y - mh + 16.0 * sc, mw, mh), Color(0.16, 0.17, 0.20, v), true)
	var scr := Rect2(p.x - mw * 0.46, p.y - mh + 22.0 * sc, mw * 0.92, mh * 0.86)
	draw_rect(scr, Color(0.88, 0.93, 0.98, v), true)
	# Busy spreadsheet / chat notification rows
	for ln in range(5):
		var ly: float = scr.position.y + 12.0 + float(ln) * 14.0 * sc
		draw_rect(Rect2(scr.position.x + 10.0, ly, scr.size.x * (0.45 + float((ln * 3) % 4) * 0.12), 6.0 * sc), Color(0.62, 0.68, 0.78, v), true)
		if (ln + int(_time * 2.0)) % 3 == 0:
			draw_circle(Vector2(scr.end.x - 14.0, ly + 3.0), 4.0 * sc, Color(0.92, 0.28, 0.26, v))
	# Chunky mechanical keyboard in front of monitor
	draw_rect(Rect2(p.x - 68.0 * sc, p.y + 44.0 * sc, 136.0 * sc, 20.0 * sc), Color(0.22, 0.23, 0.26, v), true)
	for k_i in range(9):
		var kx: float = p.x - 58.0 * sc + float(k_i) * 13.5 * sc
		var press_y: float = 2.0 if int(_time * 11.0 + float(k_i) * 3.0) % 7 == 0 else 0.0
		draw_rect(Rect2(kx, p.y + 48.0 * sc + press_y, 10.0 * sc, 9.0 * sc), Color(0.76, 0.78, 0.82, v), true)


func _draw_obj_desk_fan(w: float, h: float) -> void:
	var xf: Dictionary = _obj_xform("desk_fan", w, h)
	var v: float = float(xf["v"])
	if v < 0.02:
		return
	var p: Vector2 = xf["pos"]
	var sc: float = float(xf["sc"])
	var osc: float = sin(_time * 1.25) * 7.0 * sc
	draw_rect(Rect2(p.x - 24.0 * sc, p.y + 30.0 * sc, 48.0 * sc, 10.0 * sc), Color(0.78, 0.80, 0.82, v), true)
	draw_rect(Rect2(p.x - 5.0 * sc, p.y + 4.0 * sc, 10.0 * sc, 28.0 * sc), Color(0.68, 0.70, 0.73, v), true)
	var fc := p + Vector2(osc, -12.0 * sc)
	draw_circle(fc, 34.0 * sc, Color(0.84, 0.86, 0.88, v * 0.45))
	# Rapidly spinning plastic fan blades
	for b_i in range(3):
		var ang: float = _time * 19.0 + float(b_i) * (TAU / 3.0)
		draw_line(fc, fc + Vector2(cos(ang), sin(ang)) * 28.0 * sc, Color(0.32, 0.48, 0.62, v * 0.82), 8.0 * sc, true)
	draw_arc(fc, 34.0 * sc, 0.0, TAU, 28, Color(0.48, 0.50, 0.54, v), 2.5, true)


func _draw_obj_kettle(w: float, h: float) -> void:
	var xf: Dictionary = _obj_xform("kettle_steam", w, h)
	var v: float = float(xf["v"])
	if v < 0.02:
		return
	var p: Vector2 = xf["pos"]
	var sc: float = float(xf["sc"])
	# Matte oatmeal stoneware Japanese teapot + wood handle + curling gentle steam
	draw_circle(p + Vector2(0.0, 6.0 * sc), 24.0 * sc, Color(0.86, 0.82, 0.74, v))
	draw_rect(Rect2(p.x - 13.0 * sc, p.y - 19.0 * sc, 26.0 * sc, 7.0 * sc), Color(0.72, 0.66, 0.58, v), true)
	draw_arc(p + Vector2(0.0, -8.0 * sc), 22.0 * sc, PI, TAU, 16, Color(0.45, 0.34, 0.24, v), 3.2, true)
	draw_line(p + Vector2(20.0 * sc, 4.0 * sc), p + Vector2(34.0 * sc, -10.0 * sc), Color(0.84, 0.80, 0.72, v), 5.5 * sc, true)
	# Delicate curling steam ribbons
	for s_i in range(3):
		var u_s: float = fmod(_time * 0.38 + float(s_i) * 0.33, 1.0)
		var sx: float = p.x + 34.0 * sc + sin(_time * 1.8 + u_s * 6.0) * 6.0
		var sy: float = p.y - 14.0 * sc - u_s * 42.0 * sc
		draw_circle(Vector2(sx, sy), (3.5 + u_s * 5.0) * sc, Color(1.0, 0.98, 0.94, v * sin(u_s * PI) * 0.42))


func _draw_obj_candle(w: float, h: float) -> void:
	var xf: Dictionary = _obj_xform("candle", w, h)
	var v: float = float(xf["v"])
	if v < 0.02:
		return
	var p: Vector2 = xf["pos"]
	var sc: float = float(xf["sc"])
	# Ceramic saucer + warm beeswax pillar + dancing flame
	draw_rect(Rect2(p.x - 16.0 * sc, p.y + 18.0 * sc, 32.0 * sc, 5.0 * sc), Color(0.56, 0.50, 0.44, v), true)
	draw_rect(Rect2(p.x - 10.0 * sc, p.y - 10.0 * sc, 20.0 * sc, 28.0 * sc), Color(0.95, 0.85, 0.62, v), true)
	var flk: float = sin(_time * 7.5) * 1.8
	var tip := p + Vector2(flk, -28.0 * sc)
	draw_circle(p + Vector2(0.0, -18.0 * sc), 24.0 * sc, Color(1.0, 0.78, 0.36, v * 0.22))
	var flame := PackedVector2Array([p + Vector2(-4.5 * sc, -13.0 * sc), tip, p + Vector2(4.5 * sc, -13.0 * sc), p + Vector2(0.0, -10.0 * sc)])
	draw_colored_polygon(flame, Color(1.0, 0.80, 0.30, v))
	draw_circle(p + Vector2(flk * 0.4, -16.0 * sc), 3.0 * sc, Color(1.0, 0.97, 0.82, v))


func _draw_obj_fountain(w: float, h: float) -> void:
	var xf: Dictionary = _obj_xform("desk_fountain", w, h)
	var v: float = float(xf["v"])
	if v < 0.02:
		return
	var p: Vector2 = xf["pos"]
	var sc: float = float(xf["sc"])
	# Matte dark slate bowl + shimmering turquoise water + bamboo spout
	draw_rect(Rect2(p.x - 32.0 * sc, p.y + 6.0 * sc, 64.0 * sc, 22.0 * sc), Color(0.28, 0.30, 0.33, v), true)
	draw_rect(Rect2(p.x - 28.0 * sc, p.y + 4.0 * sc, 56.0 * sc, 8.0 * sc), Color(0.36, 0.64, 0.70, v * 0.92), true)
	draw_line(p + Vector2(18.0 * sc, 8.0 * sc), p + Vector2(18.0 * sc, -26.0 * sc), Color(0.54, 0.58, 0.32, v), 6.0 * sc, true)
	draw_line(p + Vector2(18.0 * sc, -20.0 * sc), p + Vector2(-4.0 * sc, -14.0 * sc), Color(0.60, 0.64, 0.36, v), 5.0 * sc, true)
	# Pouring water stream + ripple ring
	draw_line(p + Vector2(-4.0 * sc, -14.0 * sc), p + Vector2(-6.0 * sc, 8.0 * sc), Color(0.76, 0.93, 0.98, v * 0.82), 2.8 * sc, true)
	var rip: float = fmod(_time * 0.9, 1.0)
	draw_arc(p + Vector2(-6.0 * sc, 8.0 * sc), (4.0 + rip * 18.0) * sc, 0.0, TAU, 20, Color(0.84, 0.96, 1.0, v * (1.0 - rip) * 0.65), 1.4, true)


func _draw_acoustic_waves(w: float, h: float) -> void:
	for o in RoomData.OBJECTS:
		var oid: String = String(o["id"])
		var v: float = float(_vis.get(oid, 0.0))
		var vol: float = RoomAudio.get_object_volume(oid)
		if v < 0.05 or vol < 0.03:
			continue
		var is_clutter: bool = (String(o["category"]) == "clutter")
		var p: Vector2 = o["pos"]
		var center := Vector2(p.x * w, p.y * h)
		var speed: float = 0.78 if is_clutter else 0.30
		var max_rad: float = (34.0 + vol * 44.0) if is_clutter else (42.0 + vol * 52.0)
		var ring_col: Color = Color(0.92, 0.44, 0.38) if is_clutter else Color(0.56, 0.80, 0.72)
		for k in range(2):
			var phase: float = fmod(_time * speed + float(k) * 0.5 + float(hash(oid) % 100) * 0.01, 1.0)
			var r: float = lerpf(10.0, max_rad, phase)
			ring_col.a = sin(phase * PI) * v * vol * (0.34 if is_clutter else 0.28)
			draw_arc(center, r, 0.0, TAU, 32, ring_col, 1.6 if is_clutter else 1.4, true)


func _draw_hover_indicator(w: float, h: float, oid: String) -> void:
	var obj: Dictionary = RoomData.get_obj(oid)
	if obj.is_empty():
		return
	var r: Rect2 = _get_obj_rect(obj).grow(5.0)
	var is_clutter: bool = (String(obj["category"]) == "clutter")
	var border_c: Color = Color(0.98, 0.82, 0.52, 0.88) if is_clutter else Color(0.68, 0.90, 0.80, 0.88)
	draw_rect(r, border_c, false, 2.2)

	# Clean floating pill tag right above the hovered item
	var label_txt: String = "%s  ·  %s  (Click to clear)" % [String(obj["name"]), String(obj["sound_tag"])]
	var fnt: Font = ThemeDB.fallback_font
	var tw: float = fnt.get_string_size(label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 24.0
	var tx: float = clampf(_mouse_pos.x - tw * 0.5, 16.0, w - tw - 16.0)
	var ty: float = maxf(68.0, r.position.y - 34.0)
	var pill := Rect2(tx, ty, tw, 28.0)
	draw_rect(pill, Color(0.11, 0.12, 0.15, 0.90), true)
	draw_rect(pill, border_c, false, 1.2)
	draw_string(fnt, Vector2(tx + 12.0, ty + 19.0), label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.96, 0.94, 0.89))
