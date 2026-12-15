class_name BattlefieldView
extends Control
## Stylized top-down Company of Heroes battlefield renderer & tactile RTS input controller.
## Supports both playable mode (box-select, double-click class select, right-click move/cover-snap/
## garrison/attack, attack-move, MG deploy) and live AI-vs-AI demo_mode for the Main Menu!

signal selection_changed(selected_ids: Array[int], selected_building_id: int)
signal state_refreshed()

const TERRAIN_SHADER_PATH := "res://shaders/battlefield_terrain.gdshader"

var engine := BattleEngine.new()
var demo_mode: bool = false

var _terrain_rect: ColorRect
var _terrain_mat: ShaderMaterial
var _time_sec: float = 0.0
var _shake_trauma: float = 0.0
var _shake_offset: Vector2 = Vector2.ZERO

# Viewport-to-world transform (maintains clean 1260x560 aspect fit)
var _scale_f: float = 1.0
var _origin: Vector2 = Vector2.ZERO

# RTS Selection & Command state
var selected_unit_ids: Array[int] = []
var selected_building_id: int = -1
var attack_move_armed: bool = false

var _dragging_box: bool = false
var _drag_start_world: Vector2 = Vector2.ZERO
var _drag_cur_world: Vector2 = Vector2.ZERO
var _hover_world: Vector2 = Vector2.ZERO
var _last_click_time_ms: int = 0
var _last_click_unit_id: int = -1


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE if demo_mode else Control.MOUSE_FILTER_STOP
	_build_terrain_layer()
	engine.shake_requested.connect(_on_shake_requested)
	start_new_battle(0)


func _build_terrain_layer() -> void:
	_terrain_rect = ColorRect.new()
	_terrain_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_terrain_rect.color = Color("#24301E")
	_terrain_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_terrain_rect.show_behind_parent = true
	if ResourceLoader.exists(TERRAIN_SHADER_PATH):
		var sh: Shader = ResourceLoader.load(TERRAIN_SHADER_PATH) as Shader
		if sh != null:
			_terrain_mat = ShaderMaterial.new()
			_terrain_mat.shader = sh
			_terrain_rect.material = _terrain_mat
	add_child(_terrain_rect)


func start_new_battle(seed_val: int = 0) -> void:
	selected_unit_ids.clear()
	selected_building_id = -1
	attack_move_armed = false
	_dragging_box = false
	engine.setup_match(seed_val, demo_mode)
	_sync_biome_shader()
	selection_changed.emit(selected_unit_ids, selected_building_id)
	state_refreshed.emit()


func _sync_biome_shader() -> void:
	if _terrain_mat == null or engine.map_data.is_empty():
		return
	var biome: Dictionary = engine.map_data["biome"]
	_terrain_mat.set_shader_parameter("map_seed", float(int(engine.map_data["seed"]) % 997))
	_terrain_mat.set_shader_parameter("base_col_a", biome["base_a"])
	_terrain_mat.set_shader_parameter("base_col_b", biome["base_b"])
	_terrain_mat.set_shader_parameter("dirt_col", biome["dirt"])


func _on_shake_requested(trauma: float) -> void:
	if not demo_mode and GameState.screen_shake_enabled:
		_shake_trauma = minf(1.0, _shake_trauma + trauma)


func _process(delta: float) -> void:
	_time_sec += delta
	engine.step(delta)
	_prune_selection()

	if _shake_trauma > 0.001:
		_shake_trauma = maxf(0.0, _shake_trauma - delta * 2.6)
		var mag: float = _shake_trauma * _shake_trauma * 9.0
		_shake_offset = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
	else:
		_shake_offset = Vector2.ZERO

	if _terrain_mat != null:
		_terrain_mat.set_shader_parameter("time_sec", _time_sec)
		_terrain_mat.set_shader_parameter("battle_heat", engine.battle_heat)

	_update_transform()
	queue_redraw()
	state_refreshed.emit()


func _update_transform() -> void:
	var sx: float = size.x / MapGenerator.WORLD_W
	var sy: float = size.y / MapGenerator.WORLD_H
	_scale_f = minf(sx, sy)
	var draw_w: float = MapGenerator.WORLD_W * _scale_f
	var draw_h: float = MapGenerator.WORLD_H * _scale_f
	_origin = Vector2((size.x - draw_w) * 0.5, (size.y - draw_h) * 0.5) + _shake_offset


func _screen_to_world(screen_p: Vector2) -> Vector2:
	if _scale_f <= 0.001:
		return Vector2.ZERO
	return (screen_p - _origin) / _scale_f


func _world_to_screen(world_p: Vector2) -> Vector2:
	return _origin + world_p * _scale_f


# =========================================================
# TACTICAL SELECTION & MOUSE COMMAND INPUT
# =========================================================
func select_all_allied() -> void:
	selected_unit_ids.clear()
	selected_building_id = -1
	for u in engine.units:
		if int(u["team"]) == 0 and float(u["hp"]) > 0.0 and int(u["garrison_id"]) == -1:
			selected_unit_ids.append(int(u["id"]))
	_apply_selection_flags()
	if not selected_unit_ids.is_empty():
		SfxPlayer.play_select()


func select_by_class(unit_type: StringName) -> void:
	selected_unit_ids.clear()
	selected_building_id = -1
	for u in engine.units:
		if int(u["team"]) == 0 and float(u["hp"]) > 0.0 and int(u["garrison_id"]) == -1 and u["type"] == unit_type:
			selected_unit_ids.append(int(u["id"]))
	_apply_selection_flags()
	if not selected_unit_ids.is_empty():
		SfxPlayer.play_select()


func command_stop_deploy() -> void:
	if not selected_unit_ids.is_empty():
		engine.order_stop_and_deploy(selected_unit_ids, _hover_world, true)


func command_ungarrison_selected() -> void:
	if selected_building_id != -1:
		var freed: Array[int] = engine.ungarrison_building(selected_building_id, _hover_world, true)
		if not freed.is_empty():
			selected_building_id = -1
			selected_unit_ids = freed
			_apply_selection_flags()
			return
	# If no building selected, eject any player-occupied building hovered or nearest
	for b in engine.map_data.get("buildings", []):
		if int(b["team"]) == 0 and not (b["occupants"] as Array).is_empty():
			var freed2: Array[int] = engine.ungarrison_building(int(b["id"]), Vector2.ZERO, true)
			if not freed2.is_empty():
				selected_unit_ids = freed2
				_apply_selection_flags()
				return


func _prune_selection() -> void:
	var changed: bool = false
	var kept: Array[int] = []
	for uid in selected_unit_ids:
		var u: Dictionary = engine.find_unit_by_id(uid)
		if not u.is_empty() and float(u["hp"]) > 0.0 and int(u["garrison_id"]) == -1:
			kept.append(uid)
		else:
			changed = true
	if changed:
		selected_unit_ids = kept
	if selected_building_id != -1:
		var b: Dictionary = engine.find_building_by_id(selected_building_id)
		if b.is_empty() or bool(b["destroyed"]) or int(b["team"]) != 0:
			selected_building_id = -1
			changed = true
	if changed:
		_apply_selection_flags()


func _apply_selection_flags() -> void:
	for u in engine.units:
		u["selected"] = selected_unit_ids.has(int(u["id"]))
	selection_changed.emit(selected_unit_ids, selected_building_id)


func _gui_input(event: InputEvent) -> void:
	if demo_mode or engine.is_over:
		return

	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		_hover_world = _screen_to_world(mm.position)
		if _dragging_box:
			_drag_cur_world = _hover_world
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		var wpos: Vector2 = _screen_to_world(mb.position)
		_hover_world = wpos

		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if attack_move_armed and not selected_unit_ids.is_empty():
					attack_move_armed = false
					_issue_context_order(wpos, true)
					accept_event()
					return
				_dragging_box = true
				_drag_start_world = wpos
				_drag_cur_world = wpos
				accept_event()
			else:
				if _dragging_box:
					_dragging_box = false
					_finish_left_selection(wpos, mb.shift_pressed)
					accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			attack_move_armed = false
			_issue_context_order(wpos, false)
			accept_event()


func _finish_left_selection(end_world: Vector2, additive: bool) -> void:
	var dist: float = _drag_start_world.distance_to(end_world)
	if dist > 10.0:
		# Box Marquee Select!
		var rect := Rect2(_drag_start_world, end_world - _drag_start_world).abs()
		if not additive:
			selected_unit_ids.clear()
		selected_building_id = -1
		for u in engine.units:
			if int(u["team"]) == 0 and float(u["hp"]) > 0.0 and int(u["garrison_id"]) == -1:
				if rect.has_point(u["pos"] as Vector2) and not selected_unit_ids.has(int(u["id"])):
					selected_unit_ids.append(int(u["id"]))
		_apply_selection_flags()
		if not selected_unit_ids.is_empty():
			SfxPlayer.play_select()
		return

	# Point Click Select (Friendly Unit or Friendly Occupied Building)
	var clicked_u: Dictionary = engine.pick_unit_at(end_world, 0)
	if not clicked_u.is_empty():
		var uid: int = int(clicked_u["id"])
		var now: int = Time.get_ticks_msec()
		var is_double: bool = (uid == _last_click_unit_id and (now - _last_click_time_ms) < 340)
		_last_click_time_ms = now
		_last_click_unit_id = uid
		selected_building_id = -1

		if is_double:
			# Double-click selects all friendly units of this exact class!
			select_by_class(clicked_u["type"])
			return
		if additive:
			if selected_unit_ids.has(uid):
				selected_unit_ids.erase(uid)
			else:
				selected_unit_ids.append(uid)
		else:
			selected_unit_ids.clear()
			selected_unit_ids.append(uid)
		_apply_selection_flags()
		SfxPlayer.play_select()
		return

	# Check clicking an Allied-occupied Building!
	var clicked_b: Dictionary = engine.pick_building_at(end_world)
	if not clicked_b.is_empty() and int(clicked_b["team"]) == 0:
		selected_unit_ids.clear()
		selected_building_id = int(clicked_b["id"])
		_apply_selection_flags()
		SfxPlayer.play_select()
		return

	if not additive:
		selected_unit_ids.clear()
		selected_building_id = -1
		_apply_selection_flags()


func _issue_context_order(world_pos: Vector2, force_attack_move: bool) -> void:
	# If a friendly occupied building is selected, Right-Click EJECTS troops directly to that spot!
	if selected_building_id != -1:
		var freed: Array[int] = engine.ungarrison_building(selected_building_id, world_pos, true)
		if not freed.is_empty():
			selected_building_id = -1
			selected_unit_ids = freed
			_apply_selection_flags()
		return

	if selected_unit_ids.is_empty():
		return

	# 1) Right-Click Enemy Unit -> Focus Attack!
	var enemy_u: Dictionary = engine.pick_unit_at(world_pos, 1)
	if not enemy_u.is_empty():
		engine.order_attack_unit(selected_unit_ids, int(enemy_u["id"]), true)
		return

	# 2) Right-Click Building -> Occupy if neutral/allied, Assault/Breach if enemy-occupied!
	var b: Dictionary = engine.pick_building_at(world_pos)
	if not b.is_empty():
		var bt: int = int(b["team"])
		if bt == 1:
			engine.order_attack_building(selected_unit_ids, int(b["id"]), true)
		else:
			engine.order_enter_building(selected_unit_ids, int(b["id"]), true)
		return

	# 3) Right-Click Enemy HQ Bunker -> Assault HQ!
	var xhq: Dictionary = engine.map_data["axis_hq"]
	if world_pos.distance_to(xhq["pos"] as Vector2) <= float(xhq["radius"]) + 12.0:
		engine.order_attack_hq(selected_unit_ids, 1, true)
		return

	# 4) Right-Click Open Ground or Cover Obstacle -> Tactical Move / Cover Snap / Attack-Move!
	engine.order_move_group(selected_unit_ids, world_pos, force_attack_move, true)


# =========================================================
# STYLIZED COMPANY OF HEROES 2D RENDERER
# =========================================================
func _draw() -> void:
	if engine.map_data.is_empty():
		return

	draw_set_transform(_origin, 0.0, Vector2(_scale_f, _scale_f))

	_draw_roads()
	_draw_craters()
	_draw_sectors()
	_draw_hq_bunker(engine.map_data["allied_hq"], true)
	_draw_hq_bunker(engine.map_data["axis_hq"], false)
	_draw_obstacles()
	_draw_buildings()
	_draw_cover_and_hover_hints()
	_draw_mg_cones()
	_draw_units()
	_draw_projectiles()
	_draw_explosions_and_particles()
	_draw_order_markers_and_callouts()
	_draw_selection_box()

	# Crisp tactical map boundary frame
	draw_rect(Rect2(Vector2.ZERO, Vector2(MapGenerator.WORLD_W, MapGenerator.WORLD_H)), UiThemeFactory.BORDER_SUBTLE, false, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_roads() -> void:
	var biome: Dictionary = engine.map_data["biome"]
	var road_col: Color = biome["road"] as Color
	var edge_col: Color = road_col.darkened(0.32)
	for road in engine.map_data["roads"]:
		var pts: PackedVector2Array = road
		if pts.size() >= 2:
			draw_polyline(pts, Color(edge_col.r, edge_col.g, edge_col.b, 0.55), 34.0, true)
			draw_polyline(pts, Color(road_col.r, road_col.g, road_col.b, 0.65), 26.0, true)
			draw_polyline(pts, Color(road_col.r * 1.15, road_col.g * 1.15, road_col.b * 1.15, 0.28), 6.0, true)


func _draw_craters() -> void:
	for c in engine.map_data["craters"]:
		var pos: Vector2 = c["pos"] as Vector2
		var r: float = float(c["radius"])
		var a: float = float(c["alpha"])
		draw_circle(pos, r, Color(0.08, 0.07, 0.06, a * 0.55))
		draw_circle(pos, r * 0.62, Color(0.04, 0.035, 0.03, a * 0.85))
		draw_arc(pos, r, 0.0, TAU, 18, Color(0.26, 0.22, 0.17, a * 0.45), 2.0)


func _draw_sectors() -> void:
	var font: Font = ThemeDB.fallback_font
	for sec in engine.map_data["sectors"]:
		var pos: Vector2 = sec["pos"] as Vector2
		var rad: float = float(sec["radius"])
		var owner: int = int(sec["owner"])
		var prog: float = float(sec["progress"])

		var ring_col: Color = UiThemeFactory.TEXT_SECONDARY
		if owner == 0:
			ring_col = UiThemeFactory.ALLIED_BLUE
		elif owner == 1:
			ring_col = UiThemeFactory.AXIS_RED

		# Sector control zone disk & outline
		draw_circle(pos, rad, Color(ring_col.r, ring_col.g, ring_col.b, 0.08))
		draw_arc(pos, rad, 0.0, TAU, 36, Color(ring_col.r, ring_col.g, ring_col.b, 0.50), 2.0)

		# Live radial capture progress arc
		if absf(prog) > 2.0:
			var p_col: Color = UiThemeFactory.ALLIED_BLUE if prog > 0.0 else UiThemeFactory.AXIS_RED
			var sweep: float = (absf(prog) / 100.0) * TAU
			draw_arc(pos, rad - 4.0, -PI * 0.5, -PI * 0.5 + sweep, 28, p_col, 3.5)

		# Flagpole pedestal + fluttering pennant flag
		draw_circle(pos, 7.0, Color("#2A3035"))
		draw_circle(pos, 5.0, Color("#49525A"))
		draw_line(pos, pos + Vector2(0.0, -28.0), Color("#DFE5EB"), 2.4)
		var wave: float = sin(_time_sec * 6.0 + pos.x * 0.02) * 2.5
		var flag_pts := PackedVector2Array([
			pos + Vector2(1.0, -28.0),
			pos + Vector2(19.0, -24.0 + wave),
			pos + Vector2(1.0, -17.0),
		])
		draw_colored_polygon(flag_pts, ring_col)

		# Sector tag label
		var lbl: String = str(sec["label"])
		draw_string(font, pos + Vector2(-42.0, rad + 12.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, 84.0, 9, Color(ring_col.r, ring_col.g, ring_col.b, 0.85))


func _draw_hq_bunker(hq: Dictionary, is_allied: bool) -> void:
	var pos: Vector2 = hq["pos"] as Vector2
	var r: float = float(hq["radius"])
	var col: Color = UiThemeFactory.ALLIED_BLUE if is_allied else UiThemeFactory.AXIS_RED
	var flash: float = float(hq["flash"])

	# Cast shadow
	draw_circle(pos + Vector2(5.0, 6.0), r + 4.0, Color(0.0, 0.0, 0.0, 0.42))

	# Outer sandbag perimeter
	for i in range(10):
		var a: float = (float(i) / 10.0) * TAU
		var sp: Vector2 = pos + Vector2(cos(a), sin(a)) * (r + 2.0)
		draw_circle(sp, 6.5, Color("#8A7A5C"))
		draw_circle(sp, 4.8, Color("#B5A37F"))

	# Concrete octagon command bunker
	var base_c: Color = Color("#5A626A").lerp(Color("#FFFFFF"), flash * 2.5)
	draw_circle(pos, r - 3.0, base_c)
	draw_arc(pos, r - 3.0, 0.0, TAU, 16, Color("#24292E"), 3.0)
	draw_circle(pos, r * 0.56, col.darkened(0.22))
	draw_arc(pos, r * 0.56, 0.0, TAU, 16, col.lightened(0.25), 2.5)

	var font: Font = ThemeDB.fallback_font
	draw_string(font, pos + Vector2(-22.0, 4.0), "HQ", HORIZONTAL_ALIGNMENT_CENTER, 44.0, 14, Color("#FFFFFF"))

	# HQ Health Bar
	var hp_frac: float = clampf(float(hq["hp"]) / maxf(1.0, float(hq["max_hp"])), 0.0, 1.0)
	var bar_w: float = 64.0
	var bar_pos: Vector2 = pos + Vector2(-bar_w * 0.5, -r - 16.0)
	draw_rect(Rect2(bar_pos, Vector2(bar_w, 7.0)), Color("#0A0D10"), true)
	draw_rect(Rect2(bar_pos + Vector2(1.0, 1.0), Vector2((bar_w - 2.0) * hp_frac, 5.0)), col, true)
	draw_rect(Rect2(bar_pos, Vector2(bar_w, 7.0)), Color("#CFD8E0"), false, 1.0)


func _draw_obstacles() -> void:
	var biome: Dictionary = engine.map_data["biome"]
	var rock_base: Color = biome["rock_base"] as Color
	var rock_hi: Color = biome["rock_hi"] as Color

	for obs in engine.map_data["obstacles"]:
		var kind: StringName = obs["kind"]
		var pos: Vector2 = obs["pos"] as Vector2

		if kind == &"mountain":
			var poly: PackedVector2Array = obs["poly"]
			var inner: PackedVector2Array = obs["inner_poly"]
			# Drop shadow
			var shadow_pts := PackedVector2Array()
			var base_pts := PackedVector2Array()
			var hi_pts := PackedVector2Array()
			for v in poly:
				shadow_pts.append(pos + v + Vector2(7.0, 8.0))
				base_pts.append(pos + v)
			for v2 in inner:
				hi_pts.append(pos + v2)
			draw_colored_polygon(shadow_pts, Color(0.0, 0.0, 0.0, 0.38))
			draw_colored_polygon(base_pts, rock_base)
			draw_polyline(base_pts + PackedVector2Array([base_pts[0]]), rock_base.darkened(0.45), 2.5, true)
			draw_colored_polygon(hi_pts, rock_hi)
			draw_polyline(hi_pts + PackedVector2Array([hi_pts[0]]), rock_hi.lightened(0.22), 1.6, true)

		elif kind == &"tank_wreck":
			var ang: float = float(obs["angle"])
			var t_ang: float = float(obs["turret_angle"])
			_draw_burnt_tank(pos, ang, t_ang, float(obs["smoke_phase"]))

		elif kind == &"tank_trap":
			var ang2: float = float(obs["angle"])
			if bool(obs["is_sandbag"]):
				_draw_sandbag_arc(pos, ang2)
			else:
				_draw_czech_hedgehog(pos, ang2)


func _draw_burnt_tank(pos: Vector2, ang: float, turret_ang: float, smoke_phase: float) -> void:
	var c: float = cos(ang)
	var s: float = sin(ang)
	var xform := func(lx: float, ly: float) -> Vector2:
		return pos + Vector2(lx * c - ly * s, lx * s + ly * c)

	# Shadow
	var sh := PackedVector2Array([
		xform.call(-24.0, -14.0) + Vector2(5.0, 6.0),
		xform.call(24.0, -14.0) + Vector2(5.0, 6.0),
		xform.call(24.0, 14.0) + Vector2(5.0, 6.0),
		xform.call(-24.0, 14.0) + Vector2(5.0, 6.0),
	])
	draw_colored_polygon(sh, Color(0.0, 0.0, 0.0, 0.42))

	# Broken steel treads
	for ty in [-13.5, 13.5]:
		var tr := PackedVector2Array([
			xform.call(-23.0, ty - 3.0), xform.call(23.0, ty - 3.0),
			xform.call(23.0, ty + 3.0), xform.call(-23.0, ty + 3.0),
		])
		draw_colored_polygon(tr, Color("#1D1E20"))

	# Charred burnt hull
	var hull := PackedVector2Array([
		xform.call(-21.0, -11.0), xform.call(21.0, -11.0),
		xform.call(23.0, 0.0), xform.call(21.0, 11.0),
		xform.call(-21.0, 11.0),
	])
	draw_colored_polygon(hull, Color("#3B3733"))
	draw_polyline(hull + PackedVector2Array([hull[0]]), Color("#161514"), 2.2, true)
	# Rust & scorch stripe
	draw_circle(xform.call(-9.0, 0.0), 6.0, Color("#1F1B19"))
	draw_circle(xform.call(6.0, -2.0), 5.0, Color(0.36, 0.23, 0.16, 0.70))

	# Crooked wrecked turret + broken cannon barrel
	var tc: float = cos(turret_ang)
	var ts: float = sin(turret_ang)
	var barrel_end: Vector2 = pos + Vector2(tc, ts) * 26.0
	draw_line(pos, barrel_end, Color("#1B1C1E"), 5.5)
	draw_line(pos, barrel_end, Color("#4D4944"), 3.0)
	draw_circle(pos, 10.5, Color("#2E2B28"))
	draw_arc(pos, 10.5, 0.0, TAU, 14, Color("#141312"), 2.0)

	# Glowing smoldering ember & slowly drifting dark smoke puffs
	var glow: float = 0.5 + 0.5 * sin(_time_sec * 4.5 + smoke_phase)
	draw_circle(pos + Vector2(2.0, -1.0), 3.2, Color(0.95, 0.35, 0.08, 0.55 + glow * 0.35))
	for k in range(3):
		var cyc: float = fposmod(_time_sec * 0.42 + smoke_phase + float(k) * 0.33, 1.0)
		var puff_p: Vector2 = pos + Vector2(cyc * 16.0 + sin(cyc * 5.0) * 3.0, -cyc * 28.0)
		var puff_r: float = lerpf(4.0, 11.5, cyc)
		draw_circle(puff_p, puff_r, Color(0.14, 0.14, 0.15, (1.0 - cyc) * 0.42))


func _draw_czech_hedgehog(pos: Vector2, ang: float) -> void:
	# Shadow
	draw_circle(pos + Vector2(3.0, 4.0), 14.0, Color(0.0, 0.0, 0.0, 0.30))
	# Three crossed steel anti-tank girders
	for i in range(3):
		var a: float = ang + float(i) * (PI / 3.0)
		var d := Vector2(cos(a), sin(a)) * 15.0
		draw_line(pos - d, pos + d, Color("#1E2328"), 6.0)
		draw_line(pos - d, pos + d, Color("#6D7882"), 3.2)
		draw_circle(pos + d, 2.2, Color("#9BA7B2"))
		draw_circle(pos - d, 2.2, Color("#9BA7B2"))
	draw_circle(pos, 4.2, Color("#424B54"))


func _draw_sandbag_arc(pos: Vector2, ang: float) -> void:
	for i in range(-2, 3):
		var a: float = ang + float(i) * 0.36
		var bp: Vector2 = pos + Vector2(cos(a), sin(a)) * 11.0
		draw_circle(bp + Vector2(2.0, 3.0), 6.2, Color(0.0, 0.0, 0.0, 0.28))
		draw_circle(bp, 6.2, Color("#6E6046"))
		draw_circle(bp, 4.8, Color("#BFA97E"))
		draw_arc(bp, 5.2, 0.0, TAU, 10, Color("#4D4331"), 1.2)


func _draw_buildings() -> void:
	var biome: Dictionary = engine.map_data["biome"]
	var roof_col: Color = biome["roof"] as Color
	var wall_col: Color = biome["wall"] as Color
	var font: Font = ThemeDB.fallback_font

	for b in engine.map_data["buildings"]:
		var rect: Rect2 = b["rect"] as Rect2
		var pos: Vector2 = b["pos"] as Vector2
		var bsz: Vector2 = b["size"] as Vector2

		if bool(b["destroyed"]):
			# Collapsed masonry rubble pile!
			draw_rect(rect.grow(3.0), Color(0.18, 0.16, 0.14, 0.72), true)
			draw_rect(rect, Color("#3A3530"), true)
			draw_rect(rect, Color("#1D1A17"), false, 2.0)
			draw_line(rect.position + Vector2(8.0, 10.0), rect.end - Vector2(10.0, 12.0), Color("#5E554B"), 3.5)
			draw_line(rect.position + Vector2(bsz.x - 10.0, 8.0), rect.position + Vector2(12.0, bsz.y - 8.0), Color("#25211D"), 3.0)
			continue

		var team: int = int(b["team"])
		var occ: Array = b["occupants"]
		var cap: int = int(b["capacity"])
		var flash: float = float(b["flash"])
		var is_selected: bool = (int(b["id"]) == selected_building_id)
		var is_hovered: bool = (not demo_mode and rect.grow(6.0).has_point(_hover_world))

		# Cast shadow
		draw_rect(Rect2(rect.position + Vector2(6.0, 7.0), bsz), Color(0.0, 0.0, 0.0, 0.42), true)

		# Outer walls
		var w_c: Color = wall_col.lerp(Color("#FFFFFF"), flash * 2.5)
		draw_rect(rect, w_c, true)
		var border_col: Color = Color("#1B1F24")
		var border_w: float = 2.6
		if team == 0:
			border_col = UiThemeFactory.ALLIED_BLUE
			border_w = 3.5
		elif team == 1:
			border_col = UiThemeFactory.AXIS_RED
			border_w = 3.5
		if is_selected:
			border_col = UiThemeFactory.COVER_GREEN
			border_w = 4.2
		draw_rect(rect, border_col, false, border_w)

		# Window embrasure slits along walls
		for wx in [-0.26, 0.0, 0.26]:
			draw_rect(Rect2(pos + Vector2(wx * bsz.x - 4.0, -bsz.y * 0.5 - 1.5), Vector2(8.0, 3.5)), Color("#14191F"), true)
			draw_rect(Rect2(pos + Vector2(wx * bsz.x - 4.0, bsz.y * 0.5 - 2.0), Vector2(8.0, 3.5)), Color("#14191F"), true)
		draw_rect(Rect2(pos + Vector2(-bsz.x * 0.5 - 1.5, -4.0), Vector2(3.5, 8.0)), Color("#14191F"), true)
		draw_rect(Rect2(pos + Vector2(bsz.x * 0.5 - 2.0, -4.0), Vector2(3.5, 8.0)), Color("#14191F"), true)

		if not occ.is_empty():
			# CUTAWAY OCCUPIED INTERIOR! Show warm timber floor & garrisoned soldiers inside!
			var inner: Rect2 = rect.grow(-6.0)
			draw_rect(inner, Color("#241F1A"), true)
			var team_tint: Color = UiThemeFactory.ALLIED_BLUE if team == 0 else UiThemeFactory.AXIS_RED
			draw_rect(inner, Color(team_tint.r, team_tint.g, team_tint.b, 0.22), true)
			# Draw garrisoned miniature helmets inside cutaway!
			for o_idx in range(occ.size()):
				var u: Dictionary = engine.find_unit_by_id(int(occ[o_idx]))
				if u.is_empty():
					continue
				var ox: float = (float(o_idx) - float(occ.size() - 1) * 0.5) * 14.0
				var sp: Vector2 = pos + Vector2(ox, 0.0)
				draw_circle(sp, 6.2, team_tint)
				draw_circle(sp, 3.6, Color("#E5ECF2"))
				if float(u["muzzle_flash"]) > 0.0:
					var fdir := Vector2(cos(float(u["facing"])), sin(float(u["facing"])))
					var mp: Vector2 = pos + Vector2(fdir.x * bsz.x * 0.48, fdir.y * bsz.y * 0.48)
					draw_circle(mp, 7.5, Color("#FFE278"))
					draw_circle(mp, 4.0, Color("#FFFFFF"))
		else:
			# Stylized Unoccupied Roof (Pillbox concrete dome or Gabled Farmhouse tiles)
			var inner_r: Rect2 = rect.grow(-4.0)
			if str(b["kind"]) == "pillbox":
				draw_rect(inner_r, Color("#606870"), true)
				draw_circle(pos, minf(bsz.x, bsz.y) * 0.30, Color("#495057"))
				draw_arc(pos, minf(bsz.x, bsz.y) * 0.30, 0.0, TAU, 16, Color("#262B30"), 2.0)
			else:
				draw_rect(inner_r, roof_col, true)
				# Roof ridge beam + sunlit upper half
				var top_half := Rect2(inner_r.position, Vector2(inner_r.size.x, inner_r.size.y * 0.5))
				draw_rect(top_half, roof_col.lightened(0.14), true)
				draw_line(Vector2(inner_r.position.x, pos.y), Vector2(inner_r.end.x, pos.y), roof_col.darkened(0.35), 2.5)

		# Occupancy Slot Pips + Structural Health Bar above building
		var pip_y: float = rect.position.y - 10.0
		var pip_span: float = float(cap - 1) * 10.0
		for p_i in range(cap):
			var px: float = pos.x - pip_span * 0.5 + float(p_i) * 10.0
			var filled: bool = p_i < occ.size()
			var pcol: Color = (UiThemeFactory.ALLIED_BLUE if team == 0 else UiThemeFactory.AXIS_RED) if filled else Color("#3A444F")
			draw_circle(Vector2(px, pip_y), 3.6, Color("#0C1014"))
			draw_circle(Vector2(px, pip_y), 2.6, pcol)

		if float(b["hp"]) < float(b["max_hp"]) - 1.0 or not occ.is_empty():
			var hp_f: float = clampf(float(b["hp"]) / maxf(1.0, float(b["max_hp"])), 0.0, 1.0)
			var bw: float = bsz.x * 0.85
			var bp := Vector2(pos.x - bw * 0.5, rect.position.y - 20.0)
			draw_rect(Rect2(bp, Vector2(bw, 5.0)), Color("#0B0E12"), true)
			var hcol: Color = UiThemeFactory.COVER_GREEN if hp_f > 0.5 else (UiThemeFactory.COVER_YELLOW if hp_f > 0.25 else UiThemeFactory.AXIS_RED)
			draw_rect(Rect2(bp + Vector2(1.0, 1.0), Vector2((bw - 2.0) * hp_f, 3.0)), hcol, true)

		# Hover Callout when friendly squad selected!
		if is_hovered and not selected_unit_ids.is_empty():
			var hint_txt: String = "BREACH!" if team == 1 else "OCCUPY (%d/%d)" % [occ.size(), cap]
			var h_col: Color = UiThemeFactory.BLAST_ORANGE if team == 1 else UiThemeFactory.COVER_GREEN
			draw_rect(rect.grow(3.0), h_col, false, 2.5)
			draw_string(font, Vector2(pos.x - 45.0, rect.end.y + 13.0), hint_txt, HORIZONTAL_ALIGNMENT_CENTER, 90.0, 10, h_col)


func _draw_cover_and_hover_hints() -> void:
	if demo_mode or selected_unit_ids.is_empty() or not GameState.show_cover_hints:
		return

	# Cover Snap Preview Dots near Tank Traps & Burnt-Out Tanks!
	var cover_obs: Dictionary = engine.find_nearest_cover_obstacle(_hover_world, 48.0)
	if not cover_obs.is_empty():
		var slots: Array[Vector2] = engine.compute_formation_positions(_hover_world, selected_unit_ids.size())
		var is_heavy: bool = (cover_obs["kind"] == &"tank_wreck")
		var c_col: Color = UiThemeFactory.COVER_GREEN if is_heavy else UiThemeFactory.COVER_YELLOW
		for sp in slots:
			draw_circle(sp, 7.0, Color(c_col.r, c_col.g, c_col.b, 0.28))
			draw_arc(sp, 7.0, 0.0, TAU, 16, c_col, 2.0)
		var font: Font = ThemeDB.fallback_font
		draw_string(font, _hover_world + Vector2(-42.0, -16.0), "HEAVY COVER" if is_heavy else "LIGHT COVER", HORIZONTAL_ALIGNMENT_CENTER, 84.0, 9, c_col)

	# Attack-Move crosshair preview
	if attack_move_armed:
		draw_arc(_hover_world, 14.0, 0.0, TAU, 20, UiThemeFactory.BLAST_ORANGE, 2.0)
		draw_line(_hover_world + Vector2(-18.0, 0.0), _hover_world + Vector2(18.0, 0.0), UiThemeFactory.BLAST_ORANGE, 1.5)
		draw_line(_hover_world + Vector2(0.0, -18.0), _hover_world + Vector2(0.0, 18.0), UiThemeFactory.BLAST_ORANGE, 1.5)


func _draw_mg_cones() -> void:
	if not GameState.show_mg_arcs and not demo_mode:
		return
	for u in engine.units:
		if float(u["hp"]) <= 0.0 or not bool(u["needs_setup"]) or int(u["garrison_id"]) != -1:
			continue
		var st: int = int(u["setup_state"])
		if st == 0:
			continue
		var pos: Vector2 = u["pos"] as Vector2
		var ang: float = float(u["facing"])
		var half_c: float = float(u["cone_half_rad"])
		var rng_r: float = float(u["range"])
		var team: int = int(u["team"])
		var base_c: Color = UiThemeFactory.ALLIED_BLUE if team == 0 else UiThemeFactory.AXIS_RED
		var alpha: float = 0.14 if st == 2 else 0.06
		if bool(u["selected"]):
			alpha += 0.07

		# Build sector cone fan polygon
		var fan := PackedVector2Array([pos])
		var steps: int = 16
		for s_i in range(steps + 1):
			var a: float = ang - half_c + (float(s_i) / float(steps)) * (half_c * 2.0)
			fan.append(pos + Vector2(cos(a), sin(a)) * rng_r)
		draw_colored_polygon(fan, Color(base_c.r, base_c.g, base_c.b, alpha))
		draw_line(pos, fan[1], Color(base_c.r, base_c.g, base_c.b, alpha * 3.0), 1.4)
		draw_line(pos, fan[fan.size() - 1], Color(base_c.r, base_c.g, base_c.b, alpha * 3.0), 1.4)
		draw_arc(pos, rng_r, ang - half_c, ang + half_c, 20, Color(base_c.r, base_c.g, base_c.b, alpha * 2.4), 1.2)


func _draw_units() -> void:
	var font: Font = ThemeDB.fallback_font
	for u in engine.units:
		if float(u["hp"]) <= 0.0 or int(u["garrison_id"]) != -1:
			continue
		var pos: Vector2 = u["pos"] as Vector2
		var r: float = float(u["radius"])
		var ang: float = float(u["facing"])
		var team: int = int(u["team"])
		var utype: StringName = u["type"]
		var is_sel: bool = bool(u["selected"])
		var col: Color = UiThemeFactory.ALLIED_BLUE if team == 0 else UiThemeFactory.AXIS_RED
		var hit_f: float = float(u["hit_flash"])

		# Medic healing pulse ring
		if float(u["heal_pulse"]) > 0.0:
			draw_arc(pos, float(u["heal_radius"]), 0.0, TAU, 30, Color(0.26, 0.94, 0.70, 0.26), 1.6)

		# Ground drop shadow
		draw_circle(pos + Vector2(2.5, 3.5), r, Color(0.0, 0.0, 0.0, 0.38))

		# Tactical selection ring
		if is_sel:
			draw_circle(pos, r + 4.5, Color(0.24, 0.89, 0.54, 0.22))
			draw_arc(pos, r + 4.5, 0.0, TAU, 22, UiThemeFactory.COVER_GREEN, 2.2)

		var fwd := Vector2(cos(ang), sin(ang))
		var side := Vector2(-fwd.y, fwd.x)
		var sway: float = sin(float(u["walk_phase"])) * (2.2 if (u["vel"] as Vector2).length() > 8.0 else 0.0)

		# Machine Gunner Tripod Legs when deploying/deployed!
		if utype == UnitCatalog.TYPE_MG and int(u["setup_state"]) >= 1:
			draw_line(pos + fwd * 8.0, pos + fwd * 14.0 + side * 7.0, Color("#24292E"), 2.4)
			draw_line(pos + fwd * 8.0, pos + fwd * 14.0 - side * 7.0, Color("#24292E"), 2.4)

		# Soldier Shoulders / Tunic
		var tunic: Color = col.lerp(Color("#FFFFFF"), hit_f * 4.0)
		draw_circle(pos + side * (r * 0.52) + fwd * sway * 0.4, r * 0.55, tunic.darkened(0.22))
		draw_circle(pos - side * (r * 0.52) - fwd * sway * 0.4, r * 0.55, tunic.darkened(0.22))
		draw_circle(pos, r * 0.78, tunic)

		# Distinct Class Weapon Silhouette!
		if utype == UnitCatalog.TYPE_RIFLEMAN:
			draw_line(pos + side * 3.0 - fwd * 2.0, pos + side * 3.0 + fwd * 16.0, Color("#5E3E24"), 3.2)
			draw_line(pos + side * 3.0 + fwd * 7.0, pos + side * 3.0 + fwd * 19.0, Color("#22262B"), 2.0)
		elif utype == UnitCatalog.TYPE_MG:
			# Heavy HMG + yellow ammo box!
			draw_rect(Rect2(pos - side * 8.0 - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Color("#C99E34"), true)
			draw_line(pos + side * 2.0 - fwd * 3.0, pos + side * 2.0 + fwd * 21.0, Color("#181C20"), 4.2)
			draw_line(pos + side * 2.0 + fwd * 6.0, pos + side * 2.0 + fwd * 19.0, Color("#57626D"), 2.0)
		elif utype == UnitCatalog.TYPE_GRENADIER:
			# Explosive pack + glowing orange frag launcher!
			draw_circle(pos - fwd * 5.0, 4.5, Color("#3E3B34"))
			draw_line(pos + side * 4.0, pos + side * 4.0 + fwd * 14.0, Color("#3C4248"), 4.4)
			draw_circle(pos + side * 4.0 + fwd * 14.0, 3.2, UiThemeFactory.BLAST_ORANGE)
		elif utype == UnitCatalog.TYPE_SNIPER:
			# Extra-long scoped marksman rifle!
			draw_line(pos + side * 2.5 - fwd * 3.0, pos + side * 2.5 + fwd * 23.0, Color("#1D2228"), 2.6)
			draw_circle(pos + side * 2.5 + fwd * 11.0, 2.2, Color("#C28BFF"))
		elif utype == UnitCatalog.TYPE_MEDIC:
			draw_line(pos + side * 3.5, pos + side * 3.5 + fwd * 12.0, Color("#24292E"), 2.8)

		# Soldier Steel Helmet
		var helm_col: Color = Color("#F2F6FA") if utype == UnitCatalog.TYPE_MEDIC else col.lightened(0.28)
		draw_circle(pos, r * 0.56, Color("#14191F"))
		draw_circle(pos, r * 0.48, helm_col)
		if utype == UnitCatalog.TYPE_MEDIC:
			draw_line(pos + Vector2(-3.0, 0.0), pos + Vector2(3.0, 0.0), Color("#E63946"), 2.0)
			draw_line(pos + Vector2(0.0, -3.0), pos + Vector2(0.0, 3.0), Color("#E63946"), 2.0)

		# Muzzle Flash Starburst!
		if float(u["muzzle_flash"]) > 0.0:
			var mp: Vector2 = pos + side * 3.0 + fwd * 19.0
			draw_circle(mp, 6.2, Color(1.0, 0.89, 0.47, 0.85))
			draw_circle(mp, 3.2, Color("#FFFFFF"))

		# MG Setup Progress Arc while deploying!
		if utype == UnitCatalog.TYPE_MG and int(u["setup_state"]) == 1:
			var frac: float = clampf(float(u["setup_progress"]) / maxf(0.05, float(u["setup_time"])), 0.0, 1.0)
			draw_arc(pos, r + 6.0, -PI * 0.5, -PI * 0.5 + frac * TAU, 20, UiThemeFactory.BRASS_GOLD, 2.8)

		# Cover Shield Indicator Pip (Green = Heavy, Yellow = Light)
		var cov: int = int(u["cover_level"])
		if cov >= 1:
			var sc: Color = UiThemeFactory.COVER_GREEN if cov >= 2 else UiThemeFactory.COVER_YELLOW
			var sp_c: Vector2 = pos + Vector2(r + 4.0, -r - 3.0)
			draw_circle(sp_c, 4.2, Color("#0C1014"))
			draw_circle(sp_c, 3.0, sc)

		# Suppression Warning Badge
		var sup: float = float(u["suppression"])
		if sup >= 40.0:
			var s_col: Color = UiThemeFactory.AXIS_RED if sup >= 80.0 else UiThemeFactory.SUPPRESS_AMBER
			var s_txt: String = "PIN" if sup >= 80.0 else "!!"
			draw_string(font, pos + Vector2(-12.0, -r - 12.0), s_txt, HORIZONTAL_ALIGNMENT_CENTER, 24.0, 9, s_col)

		# Health Bar (shown when damaged or selected)
		var hp_f: float = clampf(float(u["hp"]) / maxf(1.0, float(u["max_hp"])), 0.0, 1.0)
		if hp_f < 0.99 or is_sel:
			var bw: float = 22.0
			var bp: Vector2 = pos + Vector2(-bw * 0.5, -r - 9.0)
			draw_rect(Rect2(bp, Vector2(bw, 4.0)), Color("#0B0E12"), true)
			draw_rect(Rect2(bp + Vector2(0.5, 0.5), Vector2((bw - 1.0) * hp_f, 3.0)), col if team == 0 else UiThemeFactory.AXIS_RED, true)


func _draw_projectiles() -> void:
	for p in engine.projectiles:
		if bool(p["is_grenade"]):
			var pos: Vector2 = p["pos"] as Vector2
			var dest: Vector2 = p["dest"] as Vector2
			var t: float = float(p["t"])
			var dur: float = maxf(0.01, float(p["duration"]))
			var frac: float = clampf(t / dur, 0.0, 1.0)
			var arc_h: float = sin(frac * PI) * 44.0
			var air_pos: Vector2 = pos + Vector2(0.0, -arc_h)
			var blast_r: float = float(p["blast_radius"])

			# Pulsing AOE landing danger circle!
			var warn_a: float = 0.22 + frac * 0.42
			var wcol: Color = UiThemeFactory.BLAST_ORANGE if int(p["team"]) == 0 else UiThemeFactory.AXIS_RED
			draw_circle(dest, blast_r * (0.25 + frac * 0.75), Color(wcol.r, wcol.g, wcol.b, 0.09))
			draw_arc(dest, blast_r, 0.0, TAU, 26, Color(wcol.r, wcol.g, wcol.b, warn_a), 1.6)

			# Ground shadow + arcing grenade projectile + fiery fuse spark!
			draw_circle(pos, 3.2, Color(0.0, 0.0, 0.0, 0.35))
			draw_circle(air_pos, 4.6, Color("#243022"))
			draw_arc(air_pos, 4.6, 0.0, TAU, 10, Color("#FFE278"), 1.5)
			draw_circle(air_pos + Vector2(2.0, -3.5), 2.4, Color("#FF7938"))
		else:
			var pos2: Vector2 = p["pos"] as Vector2
			var vel: Vector2 = p["vel"] as Vector2
			var tail: Vector2 = pos2 - vel.normalized() * 14.0
			var stype: StringName = p["shooter_type"]
			var tcol: Color = Color("#FFE787")
			var tw: float = 2.0
			if stype == UnitCatalog.TYPE_SNIPER:
				tcol = Color("#E5C7FF")
				tail = pos2 - vel.normalized() * 28.0
				tw = 2.6
			elif stype == UnitCatalog.TYPE_MG:
				tcol = Color("#FFBF47") if int(p["team"]) == 0 else Color("#FF6E5C")
				tw = 2.2
			draw_line(tail, pos2, Color(tcol.r, tcol.g, tcol.b, 0.35), tw * 2.4)
			draw_line(tail, pos2, tcol, tw)


func _draw_explosions_and_particles() -> void:
	for e in engine.explosions:
		var pos: Vector2 = e["pos"] as Vector2
		var max_r: float = float(e["radius"])
		var frac: float = 1.0 - clampf(float(e["life"]) / maxf(0.01, float(e["max_life"])), 0.0, 1.0)
		var r: float = lerpf(max_r * 0.22, max_r, pow(frac, 0.55))
		var alpha: float = pow(1.0 - frac, 1.2)
		draw_circle(pos, r * 0.72, Color(1.0, 0.55, 0.16, alpha * 0.65))
		draw_circle(pos, r * 0.38, Color(1.0, 0.94, 0.68, alpha * 0.85))
		draw_arc(pos, r, 0.0, TAU, 28, Color(1.0, 0.48, 0.18, alpha * 0.90), 3.6 * (1.0 - frac * 0.5))

	for pt in engine.particles:
		var ppos: Vector2 = pt["pos"] as Vector2
		var col: Color = pt["color"] as Color
		var a: float = clampf(float(pt["life"]) / maxf(0.01, float(pt["max_life"])), 0.0, 1.0)
		draw_circle(ppos, float(pt["size"]) * a, Color(col.r, col.g, col.b, a))


func _draw_order_markers_and_callouts() -> void:
	var font: Font = ThemeDB.fallback_font
	for o in engine.order_markers:
		var pos: Vector2 = o["pos"] as Vector2
		var col: Color = o["color"] as Color
		var frac: float = 1.0 - clampf(float(o["life"]) / maxf(0.01, float(o["max_life"])), 0.0, 1.0)
		var rad: float = lerpf(16.0, 4.0, frac)
		var a: float = 1.0 - frac
		draw_arc(pos, rad, 0.0, TAU, 20, Color(col.r, col.g, col.b, a), 2.2)
		draw_string(font, pos + Vector2(-28.0, -rad - 4.0), str(o["label"]), HORIZONTAL_ALIGNMENT_CENTER, 56.0, 9, Color(col.r, col.g, col.b, a))

	for c in engine.callouts:
		var pos2: Vector2 = c["pos"] as Vector2
		var col2: Color = c["color"] as Color
		var a2: float = clampf(float(c["life"]) / 0.45, 0.0, 1.0)
		draw_string(font, pos2 + Vector2(-46.0, 1.0), str(c["text"]), HORIZONTAL_ALIGNMENT_CENTER, 92.0, 11, Color(0.0, 0.0, 0.0, a2 * 0.75))
		draw_string(font, pos2 + Vector2(-46.0, 0.0), str(c["text"]), HORIZONTAL_ALIGNMENT_CENTER, 92.0, 11, Color(col2.r, col2.g, col2.b, a2))


func _draw_selection_box() -> void:
	if not _dragging_box:
		return
	var r := Rect2(_drag_start_world, _drag_cur_world - _drag_start_world).abs()
	draw_rect(r, Color(0.24, 0.89, 0.54, 0.14), true)
	draw_rect(r, UiThemeFactory.COVER_GREEN, false, 1.8)
