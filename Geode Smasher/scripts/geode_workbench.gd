class_name GeodeWorkbench
extends Control
## Interactive Crystal-Cracking Geode Workbench for Geode Smasher.
## Where you click directly determines:
##   1. Exact rock crust plates chipped off & flying debris trajectories
##   2. Branching crystal fracture fissures spiderwebbing from your impact point
##   3. Localized peeking crystal pockets exposed right where you chipped
##   4. Anatomical strike zone (Core, Crown, West/East Flanks, Base, Rim, or Resonance Vein)
##      which strongly shapes BOTH the revealed gem shape(s) and shiny mineral odds!
##   5. Split fracture line along which the geode breaks open & interactive mouse-tilt gem inspection.

signal hover_zone_changed(zone_id: String, is_vein: bool)
signal geode_struck(hp: float, max_hp: float, zone_id: String, is_vein: bool, combo: int)
signal geode_shattered(gems: Array[Dictionary], discovery_info: Dictionary, geode_id: String)
signal geode_spawned(geode_id: String, max_hp: float)
signal aura_color_changed(col: Color, strength: float)

enum Phase {
	INTACT,
	REVEALED,
}

var phase: int = Phase.INTACT
var current_geode_id: String = "river_cobble"
var current_hp: float = 6.0
var max_hp: float = 6.0
var combo: int = 0
var _combo_timer: float = 0.0

var _time: float = 0.0
var _hitstop: float = 0.0
var _shake_mag: float = 0.0
var _shake_offset: Vector2 = Vector2.ZERO
var _geode_wobble: float = 0.0
var _geode_wobble_vel: float = 0.0
var _geode_squash: float = 0.0
var _spawn_anim: float = 0.0
var _reveal_age: float = 0.0

# Geometry in normalized coordinates (-1..1) relative to _geode_center & _geode_radius
var _geode_center: Vector2 = Vector2(360, 320)
var _geode_radius: float = 158.0
var _outer_poly: PackedVector2Array = PackedVector2Array()
var _inner_poly: PackedVector2Array = PackedVector2Array()
var _strata_bands: Array[Dictionary] = []
var _crust_plates: Array[Dictionary] = []
var _veins: Array[Dictionary] = []
var _cracks: Array[Dictionary] = []
var _peeking_pockets: Array[Dictionary] = []
var _preview_tint: Color = Color("#A866FF")

# Click History for Current Geode (drives gem shapes & satellite pockets!)
var _zone_counts: Dictionary = {}
var _strike_points: Array[Dictionary] = []  # {norm: Vector2, zone: String, is_vein: bool}
var _vein_hits_this_geode: int = 0

# Split Halves & Revealed Gems
var _split_halves: Array[Dictionary] = []
var _revealed_gems: Array[Dictionary] = []  # {gem: Dict, pos: Vector2, target_pos: Vector2, vel: Vector2, scale: float, rot: float, is_main: bool}
var _hovered_gem_idx: int = -1

# Particle & VFX Pools
var _debris: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _floaters: Array[Dictionary] = []
var _ambient_motes: Array[Dictionary] = []

# Mouse & Hammer Animation
var _mouse_pos: Vector2 = Vector2.ZERO
var _mouse_inside: bool = false
var _mouse_over_geode: bool = false
var _hover_zone: String = ""
var _hover_vein_idx: int = -1
var _hammer_swing: float = 0.0  # 1.0 -> 0.0 after click
var _hammer_strike_pos: Vector2 = Vector2.ZERO
var _light_dir: Vector2 = Vector2(-0.48, -0.82)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	mouse_entered.connect(func() -> void: _mouse_inside = true)
	mouse_exited.connect(func() -> void:
		_mouse_inside = false
		_mouse_over_geode = false
		_hover_zone = ""
		_hover_vein_idx = -1
		hover_zone_changed.emit("", false)
	)
	for _i in range(28):
		_ambient_motes.append({
			"nx": randf(),
			"ny": randf(),
			"r": randf_range(1.4, 3.6),
			"spd": randf_range(0.012, 0.036),
			"phase": randf() * TAU,
			"col": UiTheme.ACCENT_AMETHYST if randf() < 0.5 else UiTheme.ACCENT_CYAN,
		})
	resized.connect(_recompute_layout)
	call_deferred("_initial_spawn")


func _initial_spawn() -> void:
	_recompute_layout()
	spawn_next_geode()


func _recompute_layout() -> void:
	if size.x <= 10.0 or size.y <= 10.0:
		return
	var old_center := _geode_center
	_geode_center = Vector2(size.x * 0.5, size.y * 0.51)
	_geode_radius = clampf(minf(size.x * 0.34, size.y * 0.35), 112.0, 220.0)
	var delta_c := _geode_center - old_center
	if phase == Phase.REVEALED and delta_c.length_squared() > 0.25:
		for rg in _revealed_gems:
			rg["pos"] = (rg["pos"] as Vector2) + delta_c
			rg["target_pos"] = (rg["target_pos"] as Vector2) + delta_c


func spawn_next_geode() -> void:
	spawn_geode(GameState.pick_next_geode_id())


func spawn_geode(geode_id: String) -> void:
	current_geode_id = geode_id
	var g := GemData.get_geode(geode_id)
	max_hp = float(g["hp"])
	current_hp = max_hp
	phase = Phase.INTACT
	_spawn_anim = 0.0
	_reveal_age = 0.0
	_geode_wobble = 0.0
	_geode_wobble_vel = 0.0
	_geode_squash = 0.22

	_zone_counts.clear()
	_strike_points.clear()
	_vein_hits_this_geode = 0
	_cracks.clear()
	_peeking_pockets.clear()
	_split_halves.clear()
	_revealed_gems.clear()
	_hovered_gem_idx = -1

	# Pick a subtle preview crystal glow tint (biased by geode tier + random)
	var sample_m: Dictionary = GemData.MINERALS[randi() % GemData.MINERALS.size()]
	_preview_tint = (sample_m["glow"] as Color).lerp(g["band_col"] as Color, 0.35)

	# 1. Build randomized natural rock silhouette (24 vertices)
	var verts := 24
	var p1: float = randf() * TAU
	var p2: float = randf() * TAU
	var p3: float = randf() * TAU
	var oval_x: float = randf_range(0.95, 1.08)
	var oval_y: float = randf_range(0.88, 1.00)
	_outer_poly = PackedVector2Array()
	_inner_poly = PackedVector2Array()
	for i in range(verts):
		var a: float = float(i) * (TAU / float(verts))
		var bump: float = 1.0 + 0.075 * sin(a * 3.0 + p1) + 0.048 * cos(a * 5.0 + p2) + 0.032 * sin(a * 8.0 + p3)
		var v := Vector2(cos(a) * oval_x * bump, sin(a) * oval_y * bump)
		_outer_poly.append(v)
		_inner_poly.append(v * randf_range(0.70, 0.77))

	# 2. Build natural mineral strata bands across the stone shell
	_strata_bands.clear()
	var band_ang: float = randf_range(-0.55, 0.55)
	for b in range(4):
		var y_off: float = lerpf(-0.62, 0.62, float(b) / 3.0) + randf_range(-0.08, 0.08)
		_strata_bands.append({
			"y": y_off,
			"ang": band_ang,
			"thick": randf_range(0.055, 0.11),
			"alpha": randf_range(0.14, 0.28),
		})

	# 3. Generate ~40 destructible rocky crust plates covering the geode face!
	_crust_plates.clear()
	var rings := [
		{"r": 0.0, "count": 1, "rad": 0.28},
		{"r": 0.34, "count": 7, "rad": 0.24},
		{"r": 0.63, "count": 13, "rad": 0.23},
		{"r": 0.85, "count": 18, "rad": 0.20},
	]
	for ring in rings:
		var r_val: float = float(ring["r"])
		var cnt: int = int(ring["count"])
		var prad: float = float(ring["rad"])
		var base_a: float = randf() * TAU
		for k in range(cnt):
			var a: float = base_a + float(k) * (TAU / float(cnt)) + randf_range(-0.14, 0.14)
			var pos := Vector2(cos(a) * r_val * oval_x, sin(a) * r_val * oval_y)
			if r_val < 0.01:
				pos = Vector2(randf_range(-0.06, 0.06), randf_range(-0.06, 0.06))
			var poly := PackedVector2Array()
			var sides: int = randi_range(5, 7)
			for s in range(sides):
				var sa: float = float(s) * (TAU / float(sides)) + randf_range(-0.22, 0.22)
				var sr: float = prad * randf_range(0.76, 1.18)
				poly.append(pos + Vector2(cos(sa), sin(sa)) * sr)
			_crust_plates.append({
				"center": pos,
				"poly": poly,
				"shade": randf_range(-0.14, 0.14),
				"hp": randf_range(0.85, 1.35) * (max_hp * 0.22),
				"intact": true,
			})

	# 4. Spawn 2–4 hidden Glimmer Veins / Resonance Hotspots!
	_veins.clear()
	var v_count: int = int(g["vein_count"])
	var start_va: float = randf() * TAU
	for vi in range(v_count):
		var va: float = start_va + float(vi) * (TAU / float(v_count)) + randf_range(-0.35, 0.35)
		var vr: float = randf_range(0.22, 0.72)
		var vpos := Vector2(cos(va) * vr * oval_x, sin(va) * vr * oval_y)
		var seam_dir := Vector2(cos(va + randf_range(-0.7, 0.7)), sin(va + randf_range(-0.7, 0.7)))
		var vein_col: Color = [
			Color("#FF75EA"), Color("#5EEBFF"), Color("#FFD85E"), Color("#5BF09B"), Color("#C980FF")
		][randi() % 5]
		_veins.append({
			"norm": vpos,
			"dir": seam_dir,
			"len": randf_range(0.14, 0.24),
			"col": vein_col,
			"phase": randf() * TAU,
			"hit": false,
			"pulse_flash": 0.0,
		})

	aura_color_changed.emit(_preview_tint, 0.20)
	geode_spawned.emit(geode_id, max_hp)
	queue_redraw()


func trigger_seismic_slam() -> void:
	if phase == Phase.REVEALED:
		spawn_next_geode()
		return
	if not GameState.consume_surge_charge():
		SfxPlayer.play_error()
		return

	SfxPlayer.play_seismic_slam()
	var impact_norm := Vector2.ZERO
	if _mouse_over_geode and _geode_radius > 10.0:
		impact_norm = (_mouse_pos - _geode_center) / _geode_radius
		if impact_norm.length() > 0.92:
			impact_norm = impact_norm.normalized() * 0.92

	var impact_px: Vector2 = _geode_center + impact_norm * _geode_radius
	var zone: String = GemData.classify_click_zone(impact_norm)
	_hammer_strike_pos = impact_px
	_hammer_swing = 1.0

	# Trigger all intact veins simultaneously!
	for v in _veins:
		if not bool(v["hit"]):
			v["hit"] = true
			v["pulse_flash"] = 1.0
			_vein_hits_this_geode += 1
			var vp: Vector2 = _geode_center + (v["norm"] as Vector2) * _geode_radius
			_spawn_ring(vp, v["col"], _geode_radius * 0.75, 0.45, 5.0)
			_spawn_crystal_sparks(vp, v["col"], 14)

	combo += 2
	_combo_timer = 4.2
	_shake_mag = maxf(_shake_mag, 18.0)
	_geode_squash = 0.28
	_spawn_ring(impact_px, Color("#5EEBFF"), _geode_radius * 1.65, 0.55, 7.0)
	_spawn_ring(impact_px, Color("#FFD85E"), _geode_radius * 1.25, 0.42, 4.5)
	_spawn_floater(impact_px + Vector2(0, -28), "SEISMIC SURGE!", Color("#5EEBFF"), 24)

	# Heavy multi-crack & plate destruction
	for _c in range(3):
		var jitter := Vector2(randf_range(-0.35, 0.35), randf_range(-0.35, 0.35))
		_add_fracture_lines((impact_norm + jitter).limit_length(0.85), Color("#5EEBFF"), 1.35)
	var surge_dmg: float = GameState.get_strike_damage() * (3.2 + float(GameState.get_upgrade_level("seismic_surge")) * 0.55)
	_chip_plates_near(impact_norm, 0.72, surge_dmg * 1.4, true)
	_record_strike(impact_norm, "vein", true)

	current_hp = maxf(0.0, current_hp - surge_dmg)
	geode_struck.emit(current_hp, max_hp, zone, true, combo)
	if current_hp <= 0.001:
		_shatter_geode(impact_norm, "vein", true)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		_mouse_pos = mm.position
		_update_hover_state()
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_mouse_pos = mb.position
			_update_hover_state()
			if phase == Phase.INTACT:
				_handle_geode_click(mb.position)
			elif phase == Phase.REVEALED:
				if _reveal_age >= 0.40:
					SfxPlayer.play_coin_collect()
					spawn_next_geode()


func _update_hover_state() -> void:
	var prev_zone := _hover_zone
	var prev_vein := _hover_vein_idx >= 0

	if phase == Phase.INTACT and _mouse_inside and _geode_radius > 10.0:
		var norm: Vector2 = (_mouse_pos - _geode_center) / _geode_radius
		_mouse_over_geode = _is_point_in_geode(norm)
		if _mouse_over_geode:
			_hover_vein_idx = _find_vein_at(norm)
			if _hover_vein_idx >= 0:
				_hover_zone = "vein"
			else:
				_hover_zone = GemData.classify_click_zone(norm)
		else:
			_hover_zone = ""
			_hover_vein_idx = -1
	else:
		_mouse_over_geode = false
		_hover_zone = ""
		_hover_vein_idx = -1

	if phase == Phase.REVEALED and _mouse_inside:
		_hovered_gem_idx = -1
		for i in range(_revealed_gems.size()):
			var rg: Dictionary = _revealed_gems[i]
			var gp: Vector2 = rg["pos"]
			var gr: float = float(rg["radius"]) * float(rg["scale"])
			if _mouse_pos.distance_to(gp) <= gr * 1.15:
				_hovered_gem_idx = i
				break

	if _hover_zone != prev_zone or (_hover_vein_idx >= 0) != prev_vein:
		hover_zone_changed.emit(_hover_zone, _hover_vein_idx >= 0)


func _is_point_in_geode(norm: Vector2) -> bool:
	if _outer_poly.size() < 3:
		return norm.length() <= 1.0
	return Geometry2D.is_point_in_polygon(norm, _outer_poly)


func _find_vein_at(norm: Vector2) -> int:
	var rad: float = GameState.get_vein_radius_norm()
	var best_idx: int = -1
	var best_d: float = rad
	for i in range(_veins.size()):
		var v: Dictionary = _veins[i]
		if bool(v["hit"]):
			continue
		var d: float = norm.distance_to(v["norm"] as Vector2)
		if d < best_d:
			best_d = d
			best_idx = i
	return best_idx


func _handle_geode_click(click_pos: Vector2) -> void:
	if _geode_radius <= 10.0:
		return
	var norm: Vector2 = (click_pos - _geode_center) / _geode_radius
	if not _is_point_in_geode(norm):
		# Allow slight forgiving rim tap if clicking very close to outer edge
		if norm.length() <= 1.14:
			norm = norm.normalized() * 0.90
			click_pos = _geode_center + norm * _geode_radius
		else:
			return

	var vein_idx: int = _find_vein_at(norm)
	var is_vein: bool = vein_idx >= 0
	var base_zone: String = GemData.classify_click_zone(norm)
	var effective_zone: String = "vein" if is_vein else base_zone

	var dmg: float = GameState.get_strike_damage()
	var dist_norm: float = clampf(norm.length(), 0.0, 1.0)
	var impact_col: Color = GemData.get_zone(effective_zone)["color"]

	if is_vein:
		var v: Dictionary = _veins[vein_idx]
		v["hit"] = true
		v["pulse_flash"] = 1.0
		_vein_hits_this_geode += 1
		dmg *= (1.95 + float(GameState.get_upgrade_level("vein_resonance")) * 0.08)
		impact_col = v["col"]
		combo += 2
		_combo_timer = 4.0
		SfxPlayer.play_vein_crit(combo)
		SfxPlayer.play_rock_strike(dist_norm, combo)
		_spawn_ring(click_pos, impact_col, _geode_radius * 0.72, 0.36, 4.5)
		_spawn_crystal_sparks(click_pos, impact_col, 16)
		_spawn_floater(click_pos + Vector2(0, -18), "VEIN CRIT! ★", impact_col, 20)
		_shake_mag = maxf(_shake_mag, 11.5)
	else:
		combo += 1
		_combo_timer = 3.2
		SfxPlayer.play_rock_strike(dist_norm, combo)
		_spawn_ring(click_pos, impact_col, _geode_radius * 0.36, 0.24, 2.6)
		_spawn_crystal_sparks(click_pos, _preview_tint.lerp(impact_col, 0.45), 7)
		var zone_short: String = String(GemData.get_zone(base_zone)["short"])
		_spawn_floater(click_pos + Vector2(randf_range(-10, 10), -14), "%s -%d" % [zone_short, maxi(1, int(round(dmg)))], impact_col, 15)
		_shake_mag = maxf(_shake_mag, 6.2)

	# Swing hammer, wobble geode away from click point, charge Seismic Surge
	_hammer_strike_pos = click_pos
	_hammer_swing = 1.0
	_geode_wobble_vel += clampf(norm.x * 1.4, -1.2, 1.2) * (1.8 if is_vein else 1.1)
	_geode_squash = 0.16 if is_vein else 0.10
	GameState.add_surge_charge(GameState.get_surge_gain_per_hit(is_vein))

	# Carve branching cracks from exact click position + shatter nearby crust plates!
	_add_fracture_lines(norm, impact_col if is_vein else _preview_tint, 1.15 if is_vein else 0.85)
	var chip_rad: float = 0.46 if is_vein else 0.31
	var chipped: int = _chip_plates_near(norm, chip_rad, dmg, is_vein)
	if chipped > 0 or randf() < 0.45:
		_spawn_peeking_pocket(norm, effective_zone, impact_col)

	_record_strike(norm, effective_zone, is_vein)

	current_hp = maxf(0.0, current_hp - dmg)
	geode_struck.emit(current_hp, max_hp, effective_zone, is_vein, combo)

	if current_hp <= 0.001:
		_shatter_geode(norm, effective_zone, false)

	_update_hover_state()
	queue_redraw()


func _record_strike(norm: Vector2, zone_id: String, is_vein: bool) -> void:
	_zone_counts[zone_id] = int(_zone_counts.get(zone_id, 0)) + (2 if is_vein else 1)
	_strike_points.append({"norm": norm, "zone": zone_id, "is_vein": is_vein})


func _get_dominant_zone(fallback: String) -> String:
	var best_z: String = fallback
	var best_c: int = -1
	for z in _zone_counts.keys():
		var c: int = int(_zone_counts[z])
		if c > best_c:
			best_c = c
			best_z = String(z)
	return best_z


func _add_fracture_lines(origin_norm: Vector2, col: Color, strength: float) -> void:
	var branches: int = randi_range(3, 5)
	var base_ang: float = randf() * TAU
	for b in range(branches):
		var a: float = base_ang + float(b) * (TAU / float(branches)) + randf_range(-0.35, 0.35)
		var pts := PackedVector2Array([origin_norm])
		var cur := origin_norm
		var segs: int = randi_range(3, 5)
		for _s in range(segs):
			a += randf_range(-0.42, 0.42)
			var step: float = randf_range(0.09, 0.19) * strength
			cur = (cur + Vector2(cos(a), sin(a)) * step).limit_length(0.95)
			pts.append(cur)
		_cracks.append({
			"pts": pts,
			"col": col,
			"width": randf_range(1.6, 2.8) * strength,
			"glow": 1.0,
		})


func _chip_plates_near(origin_norm: Vector2, radius_norm: float, dmg: float, is_vein: bool) -> int:
	var g := GemData.get_geode(current_geode_id)
	var base_shell: Color = g["shell_col"]
	var chipped_count: int = 0
	for p in _crust_plates:
		if not bool(p["intact"]):
			continue
		var c: Vector2 = p["center"]
		var d: float = c.distance_to(origin_norm)
		if d <= radius_norm:
			var falloff: float = clampf(1.15 - d / maxf(0.05, radius_norm), 0.25, 1.0)
			p["hp"] = float(p["hp"]) - dmg * falloff * (1.45 if is_vein else 1.0)
			if float(p["hp"]) <= 0.0:
				p["intact"] = false
				chipped_count += 1
				var world_p: Vector2 = _geode_center + c * _geode_radius
				var out_dir: Vector2 = (c - origin_norm)
				if out_dir.length_squared() < 0.01:
					out_dir = Vector2(randf_range(-1.0, 1.0), -1.0)
				out_dir = out_dir.normalized()
				var col: Color = base_shell.lightened(float(p["shade"])) if float(p["shade"]) >= 0.0 else base_shell.darkened(-float(p["shade"]))
				_debris.append({
					"pos": world_p,
					"vel": out_dir * randf_range(160.0, 380.0) + Vector2(0.0, randf_range(-210.0, -70.0)),
					"rot": randf() * TAU,
					"rot_vel": randf_range(-10.0, 10.0),
					"size": randf_range(10.0, 22.0),
					"col": col,
					"life": 1.0,
					"sides": randi_range(4, 6),
				})
	return chipped_count


func _spawn_peeking_pocket(norm: Vector2, zone_id: String, tint: Color) -> void:
	if _peeking_pockets.size() >= 6:
		return
	for existing in _peeking_pockets:
		if (existing["norm"] as Vector2).distance_to(norm) < 0.22:
			return
	# Pick a shape matching this click zone so you literally see that cut peeking through the stone!
	var matching_shapes: Array[String] = []
	for s in GemData.SHAPES:
		if (s["zones"] as Array).has(zone_id):
			matching_shapes.append(String(s["id"]))
	var sid: String = matching_shapes[randi() % matching_shapes.size()] if not matching_shapes.is_empty() else "diamond"
	_peeking_pockets.append({
		"norm": norm.limit_length(0.72),
		"shape_id": sid,
		"col": tint,
		"rot": randf_range(-0.5, 0.5),
		"scale": randf_range(0.16, 0.23),
	})


func _shatter_geode(final_norm: Vector2, final_zone: String, is_surge: bool) -> void:
	phase = Phase.REVEALED
	_reveal_age = 0.0
	_hitstop = 0.055
	_shake_mag = 22.0 if is_surge else 16.0

	var dominant_zone := _get_dominant_zone(final_zone)
	var luck_lv := GameState.get_upgrade_level("lucky_fracture")
	var app_lv := GameState.get_upgrade_level("appraisal")

	# 1. Roll Centerpiece Gem using final click zone + dominant zone + veins + randomness!
	var main_gem := GemData.roll_gem(
		current_geode_id,
		final_zone,
		dominant_zone,
		_vein_hits_this_geode,
		combo,
		luck_lv,
		app_lv,
		false,
		is_surge
	)
	var all_gems: Array[Dictionary] = [main_gem]

	# 2. Roll 0–3 Satellite Pocket Gems from OTHER zones where the player clicked!
	var sat_count: int = GameState.get_satellite_count(_zone_counts.size(), is_surge)
	var sat_origins: Array[Dictionary] = []
	for sp in _strike_points:
		var spn: Vector2 = sp["norm"]
		if spn.distance_to(final_norm) > 0.24:
			sat_origins.append(sp)

	for _s_idx in range(sat_count):
		var s_zone: String = final_zone
		if not sat_origins.is_empty():
			var pick: Dictionary = sat_origins[randi() % sat_origins.size()]
			s_zone = String(pick["zone"])
		else:
			var fallback_zones := ["crown", "flank_l", "flank_r", "base", "rim", "core"]
			s_zone = fallback_zones[randi() % fallback_zones.size()]
		var sat_gem := GemData.roll_gem(
			current_geode_id,
			s_zone,
			dominant_zone,
			_vein_hits_this_geode,
			combo,
			luck_lv,
			app_lv,
			true,
			is_surge
		)
		all_gems.append(sat_gem)

	# 3. Record into GameState (updates Vault, Codex, Coins, Saves)
	var info := GameState.record_geode_discovery(all_gems, _vein_hits_this_geode, combo)

	# 4. Play Rarity-Scaled Shatter Boom + Crystalline Reveal Harp!
	var main_rarity: String = String(main_gem["rarity"])
	SfxPlayer.play_geode_crack_open(main_rarity)
	if not (info["new_minerals"] as Array).is_empty() or not (info["new_shapes"] as Array).is_empty():
		SfxPlayer.play_new_discovery()

	# 5. Split the outer rock into 2 flying geode halves along the click strike vector!
	var g := GemData.get_geode(current_geode_id)
	var split_ang: float = atan2(final_norm.y, final_norm.x) if final_norm.length() > 0.08 else randf_range(-0.4, 0.4)
	var split_perp := Vector2(-sin(split_ang), cos(split_ang))
	var half_a := PackedVector2Array()
	var half_b := PackedVector2Array()
	for v in _outer_poly:
		if (v - final_norm * 0.25).dot(split_perp) >= 0.0:
			half_a.append(v)
		else:
			half_b.append(v)
	if half_a.size() >= 3:
		_split_halves.append({
			"poly": half_a,
			"pos": _geode_center,
			"vel": split_perp * 265.0 + Vector2(0.0, -90.0),
			"rot": 0.0,
			"rot_vel": 2.4,
			"col": g["shell_col"],
			"rim": g["shell_rim"],
			"cavity": g["cavity_col"],
			"alpha": 1.0,
		})
	if half_b.size() >= 3:
		_split_halves.append({
			"poly": half_b,
			"pos": _geode_center,
			"vel": -split_perp * 265.0 + Vector2(0.0, -90.0),
			"rot": 0.0,
			"rot_vel": -2.4,
			"col": g["shell_col"],
			"rim": g["shell_rim"],
			"cavity": g["cavity_col"],
			"alpha": 1.0,
		})

	# Blast any remaining crust plates outward
	_chip_plates_near(final_norm, 2.0, 9999.0, true)

	# 6. Spawn Juicy Revealed Shiny Gems popping onto the workbench cushion!
	var main_mineral := GemData.get_mineral(String(main_gem["mineral_id"]))
	var main_glow: Color = main_mineral["glow"]
	var main_r: float = clampf(_geode_radius * 0.62, 72.0, 122.0)

	_revealed_gems.append({
		"gem": main_gem,
		"pos": _geode_center + final_norm * (_geode_radius * 0.12),
		"target_pos": _geode_center + Vector2(0.0, -10.0),
		"radius": main_r,
		"scale": 0.15,
		"scale_vel": 4.2,
		"rot": randf_range(-0.18, 0.18),
		"is_main": true,
		"bob_phase": randf() * TAU,
	})

	var sat_offsets := [
		Vector2(-_geode_radius * 0.98, 22.0),
		Vector2(_geode_radius * 0.98, 22.0),
		Vector2(0.0, _geode_radius * 0.88),
	]
	for i in range(1, all_gems.size()):
		var off: Vector2 = sat_offsets[(i - 1) % sat_offsets.size()]
		_revealed_gems.append({
			"gem": all_gems[i],
			"pos": _geode_center,
			"target_pos": _geode_center + off,
			"radius": main_r * 0.56,
			"scale": 0.10,
			"scale_vel": 3.8,
			"rot": randf_range(-0.25, 0.25),
			"is_main": false,
			"bob_phase": randf() * TAU,
		})

	# Dramatic shockwaves & crystal fountain!
	_spawn_ring(_geode_center, Color.WHITE, _geode_radius * 1.9, 0.55, 8.0)
	_spawn_ring(_geode_center, main_glow, _geode_radius * 1.45, 0.72, 5.5)
	_spawn_crystal_sparks(_geode_center, main_glow, 42)
	_spawn_crystal_sparks(_geode_center, Color.WHITE, 18)

	var payout_str := "+%s COINS" % GemData.format_number(float(info["total_payout"]))
	_spawn_floater(_geode_center + Vector2(0.0, -main_r - 22.0), payout_str, UiTheme.ACCENT_GOLD, 24)
	if not (info["new_minerals"] as Array).is_empty() or not (info["new_shapes"] as Array).is_empty():
		_spawn_floater(_geode_center + Vector2(0.0, -main_r - 52.0), "★ NEW CODEX DISCOVERY! ★", UiTheme.ACCENT_CYAN, 20)

	var rarity_rank: int = int(GemData.get_rarity(main_rarity)["rank"])
	aura_color_changed.emit(main_glow, 0.34 + float(rarity_rank) * 0.08)
	geode_shattered.emit(all_gems, info, current_geode_id)


func _spawn_ring(pos: Vector2, col: Color, max_r: float, dur: float, width: float) -> void:
	_rings.append({
		"pos": pos,
		"col": col,
		"max_r": max_r,
		"age": 0.0,
		"dur": dur,
		"width": width,
	})


func _spawn_crystal_sparks(pos: Vector2, col: Color, count: int) -> void:
	for _i in range(count):
		var a: float = randf() * TAU
		var spd: float = randf_range(90.0, 420.0)
		_sparks.append({
			"pos": pos + Vector2(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0)),
			"vel": Vector2(cos(a), sin(a)) * spd + Vector2(0.0, randf_range(-140.0, -20.0)),
			"col": col.lerp(Color.WHITE, randf_range(0.0, 0.55)),
			"size": randf_range(3.0, 8.5),
			"life": 1.0,
			"decay": randf_range(1.1, 2.2),
			"star": randf() < 0.42,
		})


func _spawn_floater(pos: Vector2, txt: String, col: Color, font_size: int) -> void:
	_floaters.append({
		"pos": pos,
		"txt": txt,
		"col": col,
		"size": font_size,
		"life": 1.0,
		"vel_y": -64.0,
	})


func _process(delta: float) -> void:
	_time += delta
	if _hitstop > 0.0:
		_hitstop = maxf(0.0, _hitstop - delta)
		queue_redraw()
		return

	_spawn_anim = minf(1.0, _spawn_anim + delta * 4.2)
	if phase == Phase.REVEALED:
		_reveal_age += delta

	# Combo decay
	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			combo = 0

	# Screen shake decay
	if _shake_mag > 0.05:
		_shake_mag = maxf(0.0, _shake_mag - delta * 46.0)
		if GameState.screen_shake_enabled:
			_shake_offset = Vector2(randf_range(-_shake_mag, _shake_mag), randf_range(-_shake_mag, _shake_mag))
		else:
			_shake_offset = Vector2.ZERO
	else:
		_shake_offset = Vector2.ZERO

	# Geode spring wobble & impact squash
	_geode_wobble_vel += (-_geode_wobble * 120.0 - _geode_wobble_vel * 12.0) * delta
	_geode_wobble += _geode_wobble_vel * delta
	_geode_squash = lerpf(_geode_squash, 0.0, minf(1.0, delta * 14.0))
	_hammer_swing = maxf(0.0, _hammer_swing - delta * 6.5)

	# Interactive mouse-tilt facet light direction!
	if _mouse_inside and size.x > 10.0 and size.y > 10.0:
		var rel: Vector2 = (_mouse_pos - _geode_center) / maxf(40.0, _geode_radius * 1.4)
		var target := Vector2(clampf(rel.x, -1.0, 1.0), clampf(rel.y, -1.0, 1.0))
		if target.length() < 0.16:
			target = Vector2(-0.42, -0.78)
		_light_dir = _light_dir.lerp(target.normalized(), minf(1.0, delta * 10.0))
	else:
		var idle_dir := Vector2(cos(_time * 0.7) * 0.65, sin(_time * 0.5) * 0.45 - 0.58).normalized()
		_light_dir = _light_dir.lerp(idle_dir, minf(1.0, delta * 3.0))

	# Update vein pulse flashes
	for v in _veins:
		if float(v["pulse_flash"]) > 0.0:
			v["pulse_flash"] = maxf(0.0, float(v["pulse_flash"]) - delta * 3.0)

	# Update split geode halves
	for i in range(_split_halves.size() - 1, -1, -1):
		var h: Dictionary = _split_halves[i]
		var vel: Vector2 = h["vel"]
		vel.y += 560.0 * delta
		h["vel"] = vel
		h["pos"] = (h["pos"] as Vector2) + vel * delta
		h["rot"] = float(h["rot"]) + float(h["rot_vel"]) * delta
		h["alpha"] = float(h["alpha"]) - delta * 1.25
		if float(h["alpha"]) <= 0.01:
			_split_halves.remove_at(i)

	# Update revealed shiny gems (spring pop-in!)
	for rg in _revealed_gems:
		rg["pos"] = (rg["pos"] as Vector2).lerp(rg["target_pos"] as Vector2, minf(1.0, delta * 9.5))
		var sc: float = float(rg["scale"])
		var sv: float = float(rg["scale_vel"])
		sv += ((1.0 - sc) * 145.0 - sv * 11.5) * delta
		sc += sv * delta
		rg["scale"] = clampf(sc, 0.05, 1.38)
		rg["scale_vel"] = sv

	# Update rock debris chunks
	for i in range(_debris.size() - 1, -1, -1):
		var d: Dictionary = _debris[i]
		var dv: Vector2 = d["vel"]
		dv.y += 780.0 * delta
		d["vel"] = dv
		d["pos"] = (d["pos"] as Vector2) + dv * delta
		d["rot"] = float(d["rot"]) + float(d["rot_vel"]) * delta
		d["life"] = float(d["life"]) - delta * 1.05
		if float(d["life"]) <= 0.0:
			_debris.remove_at(i)

	# Update sparkling crystal dust
	for i in range(_sparks.size() - 1, -1, -1):
		var sp: Dictionary = _sparks[i]
		var sv: Vector2 = sp["vel"]
		sv.y += 320.0 * delta
		sv *= pow(0.32, delta)
		sp["vel"] = sv
		sp["pos"] = (sp["pos"] as Vector2) + sv * delta
		sp["life"] = float(sp["life"]) - delta * float(sp["decay"])
		if float(sp["life"]) <= 0.0:
			_sparks.remove_at(i)

	# Update shockwave rings
	for i in range(_rings.size() - 1, -1, -1):
		var r: Dictionary = _rings[i]
		r["age"] = float(r["age"]) + delta
		if float(r["age"]) >= float(r["dur"]):
			_rings.remove_at(i)

	# Update floating combat/appraisal callouts
	for i in range(_floaters.size() - 1, -1, -1):
		var fl: Dictionary = _floaters[i]
		fl["pos"] = (fl["pos"] as Vector2) + Vector2(0.0, float(fl["vel_y"]) * delta)
		fl["vel_y"] = lerpf(float(fl["vel_y"]), -14.0, minf(1.0, delta * 4.0))
		fl["life"] = float(fl["life"]) - delta * 0.95
		if float(fl["life"]) <= 0.0:
			_floaters.remove_at(i)

	# Update drifting cavern dust motes
	for m in _ambient_motes:
		m["ny"] = float(m["ny"]) - float(m["spd"]) * delta
		if float(m["ny"]) < -0.05:
			m["ny"] = 1.05
			m["nx"] = randf()

	queue_redraw()


func _draw() -> void:
	if size.x <= 4.0 or size.y <= 4.0:
		return

	var base_c: Vector2 = _geode_center + _shake_offset

	# 1. Ambient drifting grotto sparkles
	for m in _ambient_motes:
		var px: float = float(m["nx"]) * size.x + sin(_time * 1.2 + float(m["phase"])) * 16.0
		var py: float = float(m["ny"]) * size.y
		var mc: Color = m["col"]
		var al: float = 0.16 + 0.34 * (0.5 + 0.5 * sin(_time * 2.4 + float(m["phase"])))
		draw_circle(Vector2(px, py), float(m["r"]), Color(mc.r, mc.g, mc.b, al))

	# 2. Lapidary Velvet Inspection Cushion / Anvil Ring under the geode
	_draw_anvil_pedestal(base_c)

	# 3. Draw Intact Geode OR Split Halves + Revealed Shiny Gems
	if phase == Phase.INTACT:
		_draw_intact_geode(base_c)
	else:
		_draw_split_halves()
		_draw_revealed_gems(base_c)

	# 4. Expanding Shockwave Rings
	for r in _rings:
		var t: float = clampf(float(r["age"]) / maxf(0.01, float(r["dur"])), 0.0, 1.0)
		var rad: float = lerpf(8.0, float(r["max_r"]), 1.0 - pow(1.0 - t, 2.5))
		var rc: Color = r["col"]
		var al: float = (1.0 - t) * 0.85
		draw_arc(r["pos"] as Vector2, rad, 0.0, TAU, 48, Color(rc.r, rc.g, rc.b, al), float(r["width"]) * (1.0 - t * 0.55), true)

	# 5. Flying Rock Debris Chunks
	for d in _debris:
		var dp: Vector2 = d["pos"]
		var ds: float = float(d["size"])
		var drot: float = float(d["rot"])
		var sides: int = int(d["sides"])
		var dc: Color = d["col"]
		var al: float = clampf(float(d["life"]) * 1.6, 0.0, 1.0)
		var pts := PackedVector2Array()
		for k in range(sides):
			var a: float = drot + float(k) * (TAU / float(sides))
			var sr: float = ds * (0.78 if k % 2 == 0 else 1.0)
			pts.append(dp + Vector2(cos(a), sin(a)) * sr)
		draw_colored_polygon(pts, Color(dc.r, dc.g, dc.b, al))
		var closed := PackedVector2Array(pts)
		closed.append(pts[0])
		draw_polyline(closed, Color(1.0, 1.0, 1.0, 0.25 * al), 1.2, true)

	# 6. Crystal Sparks & Star Glints
	for sp in _sparks:
		var sp_p: Vector2 = sp["pos"]
		var sp_c: Color = sp["col"]
		var sp_a: float = clampf(float(sp["life"]), 0.0, 1.0)
		var sz: float = float(sp["size"]) * (0.5 + 0.5 * sp_a)
		if bool(sp["star"]):
			GemRenderer.draw_star_glint(self, sp_p, sz * 1.45, Color(sp_c.r, sp_c.g, sp_c.b, sp_a))
		else:
			draw_circle(sp_p, sz * 0.55, Color(sp_c.r, sp_c.g, sp_c.b, sp_a))

	# 7. Swinging Lapidary Hammer + Precision Reticle
	if phase == Phase.INTACT and (_mouse_over_geode or _hammer_swing > 0.02):
		_draw_reticle_and_hammer(base_c)

	# 8. Floating Appraisal & Crit Labels
	var font := ThemeDB.fallback_font
	for fl in _floaters:
		var fp: Vector2 = fl["pos"]
		var txt: String = String(fl["txt"])
		var fc: Color = fl["col"]
		var fs: int = int(fl["size"])
		var al: float = clampf(float(fl["life"]) * 1.5, 0.0, 1.0)
		var tw: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var draw_p := Vector2(fp.x - tw * 0.5, fp.y)
		draw_string(font, draw_p + Vector2(2, 2), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.0, 0.0, 0.0, 0.80 * al))
		draw_string(font, draw_p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(fc.r, fc.g, fc.b, al))


func _draw_anvil_pedestal(c: Vector2) -> void:
	var pr: float = _geode_radius * 1.24
	# Ground shadow & obsidian tray
	draw_circle(c + Vector2(0.0, 14.0), pr * 1.04, Color(0.02, 0.015, 0.05, 0.55))
	draw_circle(c, pr, Color(0.10, 0.085, 0.18, 0.72))
	draw_arc(c, pr, 0.0, TAU, 72, Color(0.95, 0.78, 0.34, 0.38), 2.5, true)
	draw_arc(c, pr * 0.94, 0.0, TAU, 64, Color(0.45, 0.38, 0.72, 0.32), 1.4, true)

	# Subtle Zone Compass Ring Marks when Zone Hints are enabled
	if GameState.show_zone_hints and phase == Phase.INTACT:
		for ang_deg in [-135.0, -45.0, 45.0, 135.0]:
			var a: float = deg_to_rad(ang_deg)
			var p0: Vector2 = c + Vector2(cos(a), sin(a)) * (pr * 0.90)
			var p1: Vector2 = c + Vector2(cos(a), sin(a)) * (pr * 1.02)
			draw_line(p0, p1, Color(0.95, 0.80, 0.42, 0.34), 1.8, true)

		var font := ThemeDB.fallback_font
		var labels := [
			{"txt": "CROWN", "off": Vector2(0.0, -pr - 10.0), "id": "crown"},
			{"txt": "BASE", "off": Vector2(0.0, pr + 20.0), "id": "base"},
			{"txt": "WEST", "off": Vector2(-pr - 34.0, 5.0), "id": "flank_l"},
			{"txt": "EAST", "off": Vector2(pr + 34.0, 5.0), "id": "flank_r"},
		]
		for lb in labels:
			var zid: String = String(lb["id"])
			var active: bool = (_hover_zone == zid)
			var lc: Color = (GemData.get_zone(zid)["color"] as Color) if active else Color(0.62, 0.58, 0.78, 0.55)
			var t: String = String(lb["txt"])
			var tw: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			draw_string(font, c + (lb["off"] as Vector2) - Vector2(tw * 0.5, 0.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, lc)


func _draw_intact_geode(c: Vector2) -> void:
	var g := GemData.get_geode(current_geode_id)
	var ease_spawn: float = 1.0 - pow(1.0 - _spawn_anim, 3.0)
	var sx: float = ease_spawn * (1.0 + _geode_squash * 0.32)
	var sy: float = ease_spawn * (1.0 - _geode_squash * 0.24)
	var scale_v := Vector2(_geode_radius * sx, _geode_radius * sy)
	var rot: float = _geode_wobble * 0.09
	var dmg_frac: float = clampf(1.0 - current_hp / maxf(1.0, max_hp), 0.0, 1.0)

	# Transform outer & inner polygons
	var outer_px := _norm_to_px_poly(_outer_poly, c, scale_v, rot)
	var inner_px := _norm_to_px_poly(_inner_poly, c, scale_v, rot)
	if outer_px.size() < 3:
		return

	# Drop shadow under geode stone
	var shadow_px := PackedVector2Array()
	for pt in outer_px:
		shadow_px.append(pt + Vector2(6.0, 14.0))
	draw_colored_polygon(shadow_px, Color(0.0, 0.0, 0.0, 0.45))

	# 1. Exposed Inner Crystal Cavity Base (revealed wherever outer crust plates are chipped off!)
	var cav_col: Color = g["cavity_col"]
	draw_colored_polygon(outer_px, g["shell_dark"])
	draw_colored_polygon(inner_px, cav_col)

	# Luminous inner crystalline druzy bed glowing brighter as you crack the geode!
	var inner_glow_a: float = 0.22 + dmg_frac * 0.55
	draw_circle(c, _geode_radius * 0.58 * ease_spawn, Color(_preview_tint.r, _preview_tint.g, _preview_tint.b, inner_glow_a * 0.38))
	draw_circle(c, _geode_radius * 0.34 * ease_spawn, Color(_preview_tint.r, _preview_tint.g, _preview_tint.b, inner_glow_a * 0.48))

	# 2. Localized Peeking Gem Pockets right where the player has been chipping!
	for pk in _peeking_pockets:
		var pk_p: Vector2 = _norm_to_px(pk["norm"] as Vector2, c, scale_v, rot)
		var pk_r: float = _geode_radius * float(pk["scale"]) * ease_spawn
		var mini_gem := {
			"mineral_id": _guess_preview_mineral(pk["col"] as Color),
			"shape_id": String(pk["shape_id"]),
			"luster_id": "polished",
			"seed": int(absf((pk["norm"] as Vector2).x * 1000.0)),
		}
		GemRenderer.draw_gem(self, pk_p, pk_r, mini_gem, _time, _light_dir, 0.92, true, float(pk["rot"]))

	# 3. Remaining Intact Rocky Crust Plates (chipped away around where you clicked!)
	var shell_col: Color = g["shell_col"]
	var rim_col: Color = g["shell_rim"]
	for plate in _crust_plates:
		if not bool(plate["intact"]):
			continue
		var p_poly := _norm_to_px_poly(plate["poly"] as PackedVector2Array, c, scale_v, rot)
		if p_poly.size() < 3:
			continue
		var shade: float = float(plate["shade"])
		var p_center: Vector2 = plate["center"]
		var light_bias: float = clampf(p_center.dot(_light_dir) * 0.24, -0.22, 0.24)
		var total_shade: float = shade + light_bias
		var col: Color = shell_col.lightened(total_shade) if total_shade >= 0.0 else shell_col.darkened(-total_shade)
		draw_colored_polygon(p_poly, col)
		var closed := PackedVector2Array(p_poly)
		closed.append(p_poly[0])
		draw_polyline(closed, Color(rim_col.r, rim_col.g, rim_col.b, 0.22), 1.2, true)

	# 4. Subtle Geological Banding & Outer Rim Outline
	var band_col: Color = g["band_col"]
	for b in _strata_bands:
		var y_n: float = float(b["y"])
		var a_n: float = float(b["ang"])
		var p_l := _norm_to_px(Vector2(-0.78, y_n).rotated(a_n), c, scale_v, rot)
		var p_r := _norm_to_px(Vector2(0.78, y_n).rotated(a_n), c, scale_v, rot)
		draw_line(p_l, p_r, Color(band_col.r, band_col.g, band_col.b, float(b["alpha"]) * (1.0 - dmg_frac * 0.55)), _geode_radius * float(b["thick"]), true)

	var outer_closed := PackedVector2Array(outer_px)
	outer_closed.append(outer_px[0])
	draw_polyline(outer_closed, Color(rim_col.r, rim_col.g, rim_col.b, 0.85), 3.0, true)

	# 5. Glowing Branching Fracture Fissures carved from your exact clicks!
	for cr in _cracks:
		var pts_px := _norm_to_px_poly(cr["pts"] as PackedVector2Array, c, scale_v, rot)
		var cc: Color = cr["col"]
		var w: float = float(cr["width"]) * (1.0 + dmg_frac * 0.45)
		draw_polyline(pts_px, Color(cc.r, cc.g, cc.b, 0.36 + dmg_frac * 0.42), w * 2.6, true)
		draw_polyline(pts_px, Color(1.0, 1.0, 1.0, 0.72 + dmg_frac * 0.28), w * 0.85, true)

	# 6. Hidden Subsurface Glimmer Veins / Resonance Hotspots
	var vein_vis: float = GameState.get_vein_visibility()
	for i in range(_veins.size()):
		var v: Dictionary = _veins[i]
		var vp: Vector2 = _norm_to_px(v["norm"] as Vector2, c, scale_v, rot)
		var vc: Color = v["col"]
		var is_hit: bool = bool(v["hit"])
		var pulse: float = 0.55 + 0.45 * sin(_time * 4.2 + float(v["phase"]))
		var hovered: bool = (i == _hover_vein_idx)

		if is_hit:
			# Resonated glowing crystal seam
			var p_flash: float = float(v["pulse_flash"])
			GemRenderer.draw_star_glint(self, vp, (12.0 + p_flash * 16.0) * ease_spawn, Color(vc.r, vc.g, vc.b, 0.82))
			continue

		var vis: float = clampf(vein_vis * (0.65 + 0.55 * pulse) + dmg_frac * 0.30 + (0.35 if hovered else 0.0), 0.15, 1.0)
		var dir_v: Vector2 = (v["dir"] as Vector2).rotated(rot)
		var half_len: float = float(v["len"]) * _geode_radius * 0.5
		draw_line(vp - dir_v * half_len, vp + dir_v * half_len, Color(vc.r, vc.g, vc.b, vis * 0.85), 3.0 if hovered else 2.2, true)
		draw_circle(vp, (14.0 if hovered else 9.0) * (0.85 + 0.25 * pulse), Color(vc.r, vc.g, vc.b, vis * 0.28))
		GemRenderer.draw_star_glint(self, vp, (13.0 if hovered else 8.5) * (0.8 + 0.3 * pulse), Color(vc.r, vc.g, vc.b, vis))
		if hovered:
			var vr_px: float = GameState.get_vein_radius_norm() * _geode_radius
			draw_arc(vp, vr_px, 0.0, TAU, 32, Color(vc.r, vc.g, vc.b, 0.85), 2.0, true)

	# 7. Subtle Zone Highlight Overlay when hovering with Zone Hints enabled
	if GameState.show_zone_hints and _mouse_over_geode and _hover_zone != "" and _hover_zone != "vein":
		var zc: Color = GemData.get_zone(_hover_zone)["color"]
		if _hover_zone == "core":
			draw_arc(c, _geode_radius * 0.34, 0.0, TAU, 40, Color(zc.r, zc.g, zc.b, 0.58), 2.0, true)
			draw_circle(c, _geode_radius * 0.34, Color(zc.r, zc.g, zc.b, 0.08))
		elif _hover_zone == "rim":
			draw_arc(c, _geode_radius * 0.76, 0.0, TAU, 48, Color(zc.r, zc.g, zc.b, 0.45), 1.8, true)


func _draw_split_halves() -> void:
	for h in _split_halves:
		var poly: PackedVector2Array = h["poly"]
		var pos: Vector2 = h["pos"]
		var rot: float = float(h["rot"])
		var al: float = clampf(float(h["alpha"]), 0.0, 1.0)
		var pts := _norm_to_px_poly(poly, pos, Vector2(_geode_radius, _geode_radius), rot)
		if pts.size() < 3:
			continue
		var col: Color = h["col"]
		var rim: Color = h["rim"]
		draw_colored_polygon(pts, Color(col.r, col.g, col.b, al))
		var closed := PackedVector2Array(pts)
		closed.append(pts[0])
		draw_polyline(closed, Color(rim.r, rim.g, rim.b, 0.85 * al), 2.6, true)


func _draw_revealed_gems(c: Vector2) -> void:
	# Radiant sunburst beams behind centerpiece gem!
	if not _revealed_gems.is_empty():
		var main_gem: Dictionary = _revealed_gems[0]["gem"]
		var m_info := GemData.get_mineral(String(main_gem["mineral_id"]))
		var r_info := GemData.get_rarity(String(main_gem["rarity"]))
		var glow: Color = m_info["glow"]
		var rays: int = 12 + int(r_info["rank"]) * 2
		for k in range(rays):
			var a: float = _time * 0.38 + float(k) * (TAU / float(rays))
			var spread: float = 0.085
			var ray_len: float = _geode_radius * (1.25 + float(r_info["rank"]) * 0.14)
			var tri := PackedVector2Array([
				c,
				c + Vector2(cos(a - spread), sin(a - spread)) * ray_len,
				c + Vector2(cos(a + spread), sin(a + spread)) * ray_len,
			])
			draw_colored_polygon(tri, Color(glow.r, glow.g, glow.b, 0.075))

	# Draw satellites first, centerpiece on top
	var font := ThemeDB.fallback_font
	for i in range(_revealed_gems.size() - 1, -1, -1):
		var rg: Dictionary = _revealed_gems[i]
		var gem: Dictionary = rg["gem"]
		var bob: float = sin(_time * 2.6 + float(rg["bob_phase"])) * (6.0 if bool(rg["is_main"]) else 4.0)
		var gp: Vector2 = (rg["pos"] as Vector2) + Vector2(0.0, bob)
		var gr: float = float(rg["radius"]) * float(rg["scale"]) * (1.07 if i == _hovered_gem_idx else 1.0)
		GemRenderer.draw_gem(self, gp, gr, gem, _time, _light_dir, 1.0, true, float(rg["rot"]))

		# Crisp floating shape + mineral label beneath satellite gems
		if not bool(rg["is_main"]):
			var m_name: String = String(GemData.get_mineral(String(gem["mineral_id"]))["name"])
			var s_name: String = String(GemData.get_shape(String(gem["shape_id"]))["name"])
			var tag := "%s (%s)" % [m_name, s_name]
			var rc: Color = GemData.get_rarity(String(gem["rarity"]))["color"]
			var tw: float = font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			var lp := Vector2(gp.x - tw * 0.5, gp.y + gr + 16.0)
			draw_string(font, lp + Vector2(1, 1), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.0, 0.0, 0.0, 0.85))
			draw_string(font, lp, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, rc)

	# Prompt hint to smash next geode
	if _reveal_age >= 0.40:
		var pulse_a: float = 0.65 + 0.35 * sin(_time * 4.5)
		var hint := "Move cursor to tilt light across facets  •  Click anywhere or press [SPACE] for Next Geode"
		var tw: float = font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var hp := Vector2(size.x * 0.5 - tw * 0.5, size.y - 16.0)
		draw_string(font, hp + Vector2(1, 1), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.0, 0.0, 0.0, 0.82 * pulse_a))
		draw_string(font, hp, hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.92, 0.90, 1.0, 0.90 * pulse_a))


func _draw_reticle_and_hammer(_c: Vector2) -> void:
	var target_p: Vector2 = _hammer_strike_pos if _hammer_swing > 0.25 else _mouse_pos
	var zone_col: Color = (GemData.get_zone(_hover_zone)["color"] as Color) if _hover_zone != "" else UiTheme.ACCENT_GOLD

	# Crisp tactile targeting reticle right at click/hover spot
	if _mouse_over_geode:
		var r_pulse: float = 11.0 + sin(_time * 8.0) * 2.0
		draw_arc(_mouse_pos, r_pulse, 0.0, TAU, 24, Color(zone_col.r, zone_col.g, zone_col.b, 0.82), 1.8, true)
		draw_circle(_mouse_pos, 2.5, Color.WHITE)

	# Animated Upgraded Lapidary Hammer
	var hammer := GameState.get_hammer_info()
	var h_col: Color = hammer["head"]
	var t_col: Color = hammer["trim"]
	var handle_col: Color = hammer["handle"]
	var glow_col: Color = hammer["glow"]

	# Elastic swing angle (cocks back, smashes onto target_p!)
	var swing_angle: float
	if _hammer_swing > 0.01:
		var impact_curve: float = sin(_hammer_swing * PI)
		swing_angle = lerpf(-0.45, -1.28, impact_curve)
	else:
		swing_angle = -0.52 + sin(_time * 4.5) * 0.05

	var pivot: Vector2 = target_p + Vector2(46.0, 38.0)
	var handle_dir: Vector2 = Vector2(-0.72, -0.68).rotated(swing_angle + 0.52)
	var head_center: Vector2 = pivot + handle_dir * 52.0
	var head_perp: Vector2 = Vector2(-handle_dir.y, handle_dir.x)

	# Handle shaft
	draw_line(pivot + handle_dir * 6.0, head_center, handle_col.darkened(0.25), 9.0, true)
	draw_line(pivot + handle_dir * 6.0, head_center, handle_col, 6.5, true)

	# Hammer head polygon (beveled forged mallet + chisel pick tail)
	var h_front: Vector2 = head_center - head_perp * 20.0
	var h_back: Vector2 = head_center + head_perp * 24.0
	var hd_pts := PackedVector2Array([
		h_front + handle_dir * 9.0,
		head_center + handle_dir * 11.0,
		h_back + handle_dir * 2.0,
		head_center - handle_dir * 10.0,
		h_front - handle_dir * 9.0,
	])
	if int(hammer["tier"]) >= 3:
		draw_circle(head_center, 22.0, Color(glow_col.r, glow_col.g, glow_col.b, 0.24))
	draw_colored_polygon(hd_pts, h_col)
	var hd_closed := PackedVector2Array(hd_pts)
	hd_closed.append(hd_pts[0])
	draw_polyline(hd_closed, t_col, 2.0, true)
	# Striking face highlight
	draw_line(h_front + handle_dir * 8.0, h_front - handle_dir * 8.0, Color.WHITE, 2.6, true)


func _norm_to_px(n: Vector2, center: Vector2, scale_v: Vector2, rot: float) -> Vector2:
	var r := n.rotated(rot)
	return center + Vector2(r.x * scale_v.x, r.y * scale_v.y)


func _norm_to_px_poly(poly: PackedVector2Array, center: Vector2, scale_v: Vector2, rot: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(poly.size())
	for i in range(poly.size()):
		var r := poly[i].rotated(rot)
		out[i] = center + Vector2(r.x * scale_v.x, r.y * scale_v.y)
	return out


func _guess_preview_mineral(col: Color) -> String:
	var best_id: String = "amethyst"
	var best_dist: float = 999.0
	for m in GemData.MINERALS:
		var mc: Color = m["primary"]
		var d: float = Vector3(col.r - mc.r, col.g - mc.g, col.b - mc.b).length()
		if d < best_dist:
			best_dist = d
			best_id = String(m["id"])
	return best_id
