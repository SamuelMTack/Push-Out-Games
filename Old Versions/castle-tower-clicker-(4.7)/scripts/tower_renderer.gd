class_name TowerRenderer
extends Control
## Ultra-detailed 2.5D cylindrical Castle Tower & Endless Parallax Sky Renderer.
## Renders brick-by-brick carved stone masonry, curved lighting, arched candlelit windows,
## battlements, bartizan turrets, gargoyles, fluttering heraldic banners, flickering torches,
## living timber scaffolding, animated treadwheel cranes, visible workers (masons, hoists,
## golems, griffins, arcane sigils, celestial dragons, aether loom), multi-layer ground-to-cosmos
## parallax scenery, clickable Sky Treasures, Spyglass panning, and a live Main Menu demo mode.

signal spyglass_changed(is_panning: bool, viewed_altitude_m: float)

const ROW_H: float = 25.0
const TOWER_HALF_W: float = 148.0
const MAX_FLYING_BRICKS: int = 38
const MAX_PARTICLES: int = 240
const MAX_POPUPS: int = 36
const ODD_SLOT_EDGES: Array[float] = [0.0, 0.09, 0.24, 0.39, 0.54, 0.69, 0.85, 1.0]

var demo_mode: bool = false
var tower_center_x_ratio: float = 0.37

var _sky_rect: ColorRect
var _sky_mat: ShaderMaterial
var _glow_rect: ColorRect
var _glow_mat: ShaderMaterial
var _canvas: _TowerCanvas
var _brick_atlas: ImageTexture

var _time_sec: float = 0.0
var _cam_world_y: float = -75.0
var _spyglass_offset_y: float = 0.0
var _target_spyglass_y: float = 0.0
var _center_x_cur: float = 480.0

var _shake_mag: float = 0.0
var _shake_vec: Vector2 = Vector2.ZERO
var _lightning_flash: float = 0.0
var _lightning_timer: float = 5.0
var _veil_flash: float = 0.0

# Hold-to-build support
var _holding_build: bool = false
var _hold_click_pos: Vector2 = Vector2.ZERO
var _hold_timer: float = 0.0

# Demo mode local tower progression
var _demo_courses: int = 16
var _demo_slot: int = 2
var _demo_tick: float = 0.0

# Live FX pools
var _flying_bricks: Array[Dictionary] = []
var _recent_landings: Dictionary = {} # "row:slot" -> float age
var _particles: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _clouds: Array[Dictionary] = []
var _birds: Array[Dictionary] = []
var _shooting_stars: Array[Dictionary] = []
var _sky_treasures: Array[Dictionary] = []
var _treasure_spawn_timer: float = 16.0
var _hovered_treasure_idx: int = -1

# Crane animation state
var _crane_swing: float = 0.0
var _crane_rope_len: float = 42.0
var _next_slot_screen_pos: Vector2 = Vector2(480.0, 320.0)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	_brick_atlas = TowerArtBuilder.get_brick_atlas()

	# 1. Sky Shader Backdrop
	_sky_rect = ColorRect.new()
	_sky_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = load("res://shaders/castle_sky.gdshader")
	_sky_rect.material = _sky_mat
	add_child(_sky_rect)

	# 2. Custom High-Detail 2.5D Canvas Layer
	_canvas = _TowerCanvas.new()
	_canvas.owner_renderer = self
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)

	# 3. Atmospheric God-Rays & Fever Aura Overlay
	_glow_rect = ColorRect.new()
	_glow_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow_mat = ShaderMaterial.new()
	_glow_mat.shader = load("res://shaders/atmospheric_glow.gdshader")
	_glow_rect.material = _glow_mat
	add_child(_glow_rect)

	_seed_ambient_world()

	if not demo_mode:
		GameState.bricks_placed.connect(_on_bricks_placed)
		GameState.realm_loop_reached.connect(_on_realm_loop_reached)
		GameState.era_changed.connect(_on_era_changed)
		GameState.frenzy_activated.connect(_on_frenzy_activated)
		GameState.tower_crowned.connect(_on_tower_crowned)
		_cam_world_y = maxf(-75.0, float(GameState.completed_courses) * ROW_H - 20.0)
	else:
		_cam_world_y = float(_demo_courses) * ROW_H - 60.0
		tower_center_x_ratio = 0.72


func _exit_tree() -> void:
	if not demo_mode:
		SfxPlayer.set_altitude_ambience(false, 0.0)


func snap_camera_to_top() -> void:
	_target_spyglass_y = 0.0


func adjust_spyglass(delta_px: float) -> void:
	var top_y: float = float(_get_courses()) * ROW_H
	_target_spyglass_y = clampf(_target_spyglass_y + delta_px, -top_y - 60.0, 0.0)


func is_spyglass_panning() -> bool:
	return absf(_spyglass_offset_y) > 12.0


func get_viewed_altitude_m() -> float:
	var viewed_courses: float = maxf(0.0, (_cam_world_y + 18.0) / ROW_H)
	return viewed_courses * TowerEras.METERS_PER_COURSE


func trigger_keyboard_build() -> void:
	if demo_mode:
		return
	snap_camera_to_top()
	var click_pt: Vector2 = _next_slot_screen_pos + Vector2(randf_range(-16.0, 16.0), randf_range(-8.0, 8.0))
	GameState.perform_manual_click(click_pt, GameState.next_brick_is_keystone)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		_hold_click_pos = mm.position
		_update_hover_cursor(mm.position)
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed and not demo_mode:
			adjust_spyglass(110.0)
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed and not demo_mode:
			adjust_spyglass(-110.0)
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if demo_mode:
					_spawn_demo_brick(mb.position)
					return
				# Check clickable Sky Treasures first!
				var t_idx: int = _hit_test_treasure(mb.position)
				if t_idx >= 0:
					_collect_treasure(t_idx)
					accept_event()
					return
				# Otherwise lay bricks!
				_holding_build = true
				_hold_click_pos = mb.position
				_hold_timer = 0.0
				snap_camera_to_top()
				var dist_sweet: float = mb.position.distance_to(_next_slot_screen_pos)
				var sweet: bool = dist_sweet <= 58.0 and GameState.next_brick_is_keystone
				GameState.perform_manual_click(mb.position, sweet)
				accept_event()
			else:
				_holding_build = false


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_time_sec += dt

	# Smooth horizontal tower center alignment (adjusts when Workshop drawer toggles)
	var target_cx: float = size.x * tower_center_x_ratio
	if _center_x_cur <= 1.0:
		_center_x_cur = target_cx
	else:
		_center_x_cur = lerpf(_center_x_cur, target_cx, clampf(dt * 8.0, 0.0, 1.0))

	# Demo mode autonomous construction
	if demo_mode:
		_demo_tick += dt
		if _demo_tick >= 0.42:
			_demo_tick = 0.0
			_spawn_demo_brick(Vector2.ZERO)
	else:
		# Hold-to-build steady masonry cadence
		if _holding_build:
			_hold_timer += dt
			if _hold_timer >= 0.145:
				_hold_timer = 0.0
				var sweet: bool = _hold_click_pos.distance_to(_next_slot_screen_pos) <= 58.0 and GameState.next_brick_is_keystone
				GameState.perform_manual_click(_hold_click_pos, sweet)

	# Smooth camera & spyglass tracking
	_spyglass_offset_y = lerpf(_spyglass_offset_y, _target_spyglass_y, clampf(dt * 8.5, 0.0, 1.0))
	var top_world_y: float = float(_get_courses()) * ROW_H
	var desired_cam: float = maxf(-78.0, top_world_y - 16.0 + _spyglass_offset_y)
	_cam_world_y = lerpf(_cam_world_y, desired_cam, clampf(dt * 6.5, 0.0, 1.0))

	# Micro screen shake decay
	if _shake_mag > 0.05:
		_shake_mag = lerpf(_shake_mag, 0.0, clampf(dt * 14.0, 0.0, 1.0))
		_shake_vec = Vector2(randf_range(-_shake_mag, _shake_mag), randf_range(-_shake_mag, _shake_mag))
	else:
		_shake_mag = 0.0
		_shake_vec = Vector2.ZERO

	_veil_flash = maxf(0.0, _veil_flash - dt * 0.72)

	# Altitude metrics for shaders & atmosphere
	var alt_m: float = get_viewed_altitude_m() if is_spyglass_panning() else _get_altitude_m()
	var cyc_m: float = TowerEras.get_cycle_altitude(alt_m)
	var cyc_norm: float = cyc_m / TowerEras.LOOP_ALTITUDE_M
	var loop_num: int = TowerEras.get_loop_number(alt_m)

	if not demo_mode:
		SfxPlayer.set_altitude_ambience(true, alt_m)
		spyglass_changed.emit(is_spyglass_panning(), get_viewed_altitude_m())

	# Storm lightning flashes in Thunderhead Squall band (1000m - 1500m)
	if cyc_m >= 950.0 and cyc_m <= 1550.0:
		_lightning_timer -= dt
		if _lightning_timer <= 0.0:
			_lightning_timer = randf_range(3.5, 9.0)
			_lightning_flash = randf_range(0.55, 1.0)
	_lightning_flash = maxf(0.0, _lightning_flash - dt * 3.8)

	# Update sky & glow shaders
	var frenzy_norm: float = 1.0 if (not demo_mode and GameState.is_frenzy_active()) else 0.0
	if _sky_mat != null:
		_sky_mat.set_shader_parameter("time_sec", _time_sec)
		_sky_mat.set_shader_parameter("altitude_m", alt_m)
		_sky_mat.set_shader_parameter("loop_cycle", cyc_norm)
		_sky_mat.set_shader_parameter("realm_loop", float(loop_num))
		_sky_mat.set_shader_parameter("frenzy_amount", frenzy_norm)
		_sky_mat.set_shader_parameter("lightning_flash", _lightning_flash)

	if _glow_mat != null:
		var sun_str: float = clampf(1.0 - smoothstep(0.32, 0.56, cyc_norm) + smoothstep(0.90, 1.0, cyc_norm), 0.12, 1.0)
		var era_d: Dictionary = TowerEras.get_era_for_altitude(alt_m)
		_glow_mat.set_shader_parameter("time_sec", _time_sec)
		_glow_mat.set_shader_parameter("sun_strength", sun_str)
		_glow_mat.set_shader_parameter("frenzy_amount", frenzy_norm)
		_glow_mat.set_shader_parameter("veil_glow", _veil_flash)
		_glow_mat.set_shader_parameter("ray_tint", era_d["sun_tint"])

	# Animate crane smoothly toward next brick slot
	var slot_frac: float = (float(_get_slot()) + 0.5) / float(TowerEras.BRICKS_PER_COURSE) - 0.5
	_crane_swing = lerpf(_crane_swing, slot_frac, clampf(dt * 6.0, 0.0, 1.0))
	_crane_rope_len = 36.0 + 12.0 * sin(_time_sec * 2.8)

	# Update dynamic FX
	_update_flying_bricks(dt)
	_update_recent_landings(dt)
	_update_particles(dt)
	_update_popups(dt)
	_update_ambient_world(dt, cyc_m)
	if not demo_mode:
		_update_sky_treasures(dt, cyc_m)

	_canvas.queue_redraw()


# ==============================================================================
# SIGNAL HANDLERS & SPAWNERS
# ==============================================================================

func _on_bricks_placed(count: int, gold_earned: float, is_crit: bool, from_click: bool, click_pos: Vector2, course_done: bool, story_done: bool) -> void:
	var target_row: int = GameState.completed_courses
	var target_slot: int = GameState.bricks_in_current_course - 1
	if target_slot < 0:
		target_row = maxi(0, target_row - 1)
		target_slot = TowerEras.BRICKS_PER_COURSE - 1

	var era_idx: int = int(GameState.get_era_for_row(target_row)["index"])
	var dst_pos: Vector2 = _slot_to_screen(target_row, target_slot)

	# Launch animated flying bricks (capped visually so high BPS stays ultra-crisp)
	var visual_n: int = mini(count, 4 if from_click else 2)
	for i in range(visual_n):
		var s_row: int = target_row
		var s_slot: int = target_slot - i
		while s_slot < 0 and s_row > 0:
			s_row -= 1
			s_slot += TowerEras.BRICKS_PER_COURSE
		var d_pt: Vector2 = _slot_to_screen(s_row, maxi(0, s_slot))
		var from_left: bool = (s_slot % 2 == 0)
		var origin: Vector2
		if from_click and click_pos != Vector2.ZERO and i == 0:
			origin = click_pos + Vector2(randf_range(-24.0, 24.0), -28.0)
		else:
			origin = Vector2(_center_x_cur + (-240.0 if from_left else 240.0), d_pt.y - randf_range(70.0, 145.0))
		_spawn_flying_brick(origin, d_pt, s_row, maxi(0, s_slot), era_idx, is_crit or GameState.is_frenzy_active())

	# Screen shake & impact particles
	if GameState.screen_shake_enabled:
		if story_done:
			_shake_mag = maxf(_shake_mag, 7.5)
		elif is_crit:
			_shake_mag = maxf(_shake_mag, 4.6)
		elif from_click:
			_shake_mag = maxf(_shake_mag, 2.2)

	if from_click or is_crit or story_done or course_done:
		_spawn_mortar_burst(dst_pos, is_crit, story_done)

	# Floating gold & milestone popups
	if from_click or is_crit:
		var pop_pos: Vector2 = (click_pos if click_pos != Vector2.ZERO else dst_pos) + Vector2(randf_range(-18.0, 18.0), -18.0)
		var txt: String = "+%s G" % NumberFormatter.compact(gold_earned)
		var col: Color = Color("#FFE055") if not is_crit else Color("#FFF3A6")
		if is_crit:
			txt = "MASTERWORK! +%s G" % NumberFormatter.compact(gold_earned)
		_spawn_popup(pop_pos, txt, col, 20 if is_crit else 15)
	elif randf() < 0.22:
		_spawn_popup(dst_pos + Vector2(randf_range(-60.0, 60.0), -24.0), "+%s G" % NumberFormatter.compact(gold_earned), Color("#B8E8FF"), 12)

	if story_done:
		var st_num: int = GameState.get_completed_stories()
		_spawn_popup(Vector2(_center_x_cur, dst_pos.y - 52.0), "STORY %s COMPLETE!" % NumberFormatter.exact(float(st_num)), Color("#FFE066"), 21)
		_spawn_ring_burst(Vector2(_center_x_cur, dst_pos.y), Color("#FFD95A"), 170.0)


func _on_realm_loop_reached(new_loop: int, crowns_awarded: int) -> void:
	_veil_flash = 1.0
	if GameState.screen_shake_enabled:
		_shake_mag = 12.0
	var top_pt: Vector2 = Vector2(_center_x_cur, size.y * 0.36)
	_spawn_ring_burst(top_pt, Color("#FFF0A6"), 360.0)
	_spawn_popup(top_pt, "SKY VEIL PIERCED! REALM %s  (+%d ♛)" % [NumberFormatter.to_roman(new_loop), crowns_awarded], Color("#FFF4B8"), 24)


func _on_era_changed(_idx: int, era_data: Dictionary) -> void:
	var top_pt: Vector2 = Vector2(_center_x_cur, size.y * 0.42)
	_spawn_popup(top_pt, "NEW ERA: %s" % String(era_data["name"]).to_upper(), era_data["accent"], 20)


func _on_frenzy_activated(_dur: float) -> void:
	if GameState.screen_shake_enabled:
		_shake_mag = 9.0
	var top_pt: Vector2 = Vector2(_center_x_cur, size.y * 0.40)
	_spawn_ring_burst(top_pt, Color("#FFB833"), 280.0)
	_spawn_popup(top_pt, "ROYAL FEVER IGNITED!", Color("#FFE56B"), 24)


func _on_tower_crowned(_record: Dictionary, _crowns: int) -> void:
	_veil_flash = 0.85
	_target_spyglass_y = 0.0
	_spyglass_offset_y = 0.0
	_cam_world_y = -75.0
	_flying_bricks.clear()
	_recent_landings.clear()


func _spawn_demo_brick(click_origin: Vector2) -> void:
	var r: int = _demo_courses
	var s: int = _demo_slot
	var dst: Vector2 = _slot_to_screen(r, s)
	var org: Vector2 = click_origin if click_origin != Vector2.ZERO else Vector2(_center_x_cur + (-220.0 if s % 2 == 0 else 220.0), dst.y - 110.0)
	var era_idx: int = TowerEras.get_era_index_for_altitude(float(r) * TowerEras.METERS_PER_COURSE)
	_spawn_flying_brick(org, dst, r, s, era_idx, click_origin != Vector2.ZERO)
	_demo_slot += 1
	if _demo_slot >= TowerEras.BRICKS_PER_COURSE:
		_demo_slot = 0
		_demo_courses += 1
		# Seamlessly wrap demo back after climbing through multiple gorgeous eras
		if _demo_courses > 240:
			_demo_courses = 12


func _spawn_flying_brick(origin: Vector2, dst: Vector2, row: int, slot: int, era_idx: int, golden: bool) -> void:
	if _flying_bricks.size() >= MAX_FLYING_BRICKS:
		_flying_bricks.pop_front()
	var mid: Vector2 = (origin + dst) * 0.5 + Vector2(randf_range(-28.0, 28.0), -randf_range(55.0, 105.0))
	_flying_bricks.append({
		"p0": origin,
		"p1": mid,
		"p2": dst,
		"row": row,
		"slot": slot,
		"era": era_idx,
		"variant": _brick_variant(row, slot),
		"t": 0.0,
		"dur": randf_range(0.19, 0.27),
		"rot0": randf_range(-0.65, 0.65),
		"golden": golden,
	})


func _spawn_mortar_burst(pos: Vector2, is_crit: bool, big: bool) -> void:
	var mult: int = 2 if GameState.high_detail_particles else 1
	var count: int = (12 if big else (9 if is_crit else 5)) * mult
	for _i in range(count):
		if _particles.size() >= MAX_PARTICLES:
			break
		var ang: float = randf_range(-PI, 0.25)
		var spd: float = randf_range(45.0, 175.0 if is_crit else 115.0)
		var is_spark: bool = is_crit or big or randf() < 0.35
		_particles.append({
			"kind": "spark" if is_spark else "dust",
			"pos": pos + Vector2(randf_range(-14.0, 14.0), randf_range(-4.0, 6.0)),
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd - randf_range(20.0, 65.0)),
			"life": 0.0,
			"max_life": randf_range(0.32, 0.72),
			"size": randf_range(2.2, 4.4) if is_spark else randf_range(5.0, 11.0),
			"col": Color("#FFE470") if is_crit else (Color("#FFC85C") if is_spark else Color("#D8D2C5")),
		})


func _spawn_ring_burst(pos: Vector2, col: Color, max_r: float) -> void:
	_particles.append({
		"kind": "ring",
		"pos": pos,
		"vel": Vector2.ZERO,
		"life": 0.0,
		"max_life": 0.65,
		"size": max_r,
		"col": col,
	})


func _spawn_popup(pos: Vector2, text: String, col: Color, font_sz: int) -> void:
	if _popups.size() >= MAX_POPUPS:
		_popups.pop_front()
	_popups.append({
		"pos": pos,
		"vel": Vector2(randf_range(-12.0, 12.0), -58.0),
		"text": text,
		"col": col,
		"font_size": font_sz,
		"life": 0.0,
		"max_life": 1.15,
	})


# ==============================================================================
# AMBIENT WORLD & CLICKABLE SKY TREASURES
# ==============================================================================

func _seed_ambient_world() -> void:
	_clouds.clear()
	for i in range(18):
		_clouds.append({
			"x": randf_range(-120.0, 1400.0),
			"y_norm": randf_range(0.08, 0.88),
			"scale": randf_range(0.55, 1.55),
			"speed": randf_range(10.0, 32.0) * (1.0 if i % 2 == 0 else -0.7),
			"front": (i % 5 == 0),
			"seed": i * 17 + 3,
		})
	_birds.clear()
	for i in range(7):
		_birds.append({
			"x": randf_range(0.0, 1280.0),
			"y_norm": randf_range(0.14, 0.62),
			"speed": randf_range(38.0, 68.0),
			"phase": randf_range(0.0, TAU),
		})


func _update_ambient_world(dt: float, cyc_m: float) -> void:
	var w: float = maxf(size.x, 1280.0)
	for c in _clouds:
		c["x"] = float(c["x"]) + float(c["speed"]) * dt
		if float(c["x"]) > w + 240.0:
			c["x"] = -220.0
		elif float(c["x"]) < -240.0:
			c["x"] = w + 220.0

	for b in _birds:
		b["x"] = float(b["x"]) + float(b["speed"]) * dt
		if float(b["x"]) > w + 80.0:
			b["x"] = -80.0
			b["y_norm"] = randf_range(0.14, 0.64)

	# Shooting stars above 1,800m
	if cyc_m > 1800.0 and cyc_m < 5600.0 and randf() < dt * 0.45 and _shooting_stars.size() < 4:
		_shooting_stars.append({
			"pos": Vector2(randf_range(120.0, w - 80.0), randf_range(20.0, size.y * 0.45)),
			"vel": Vector2(randf_range(-420.0, -240.0), randf_range(130.0, 240.0)),
			"life": 0.0,
			"max_life": randf_range(0.45, 0.85),
		})

	for i in range(_shooting_stars.size() - 1, -1, -1):
		var ss: Dictionary = _shooting_stars[i]
		ss["life"] = float(ss["life"]) + dt
		ss["pos"] = Vector2(ss["pos"]) + Vector2(ss["vel"]) * dt
		if float(ss["life"]) >= float(ss["max_life"]):
			_shooting_stars.remove_at(i)


func _update_sky_treasures(dt: float, cyc_m: float) -> void:
	var freq_mult: float = 1.0 + float(GameState.get_decree_level("decree_keystone")) * 0.14
	_treasure_spawn_timer -= dt * freq_mult
	if _treasure_spawn_timer <= 0.0 and _sky_treasures.size() < 2:
		_treasure_spawn_timer = randf_range(22.0, 38.0)
		var from_left: bool = randf() < 0.5
		var kind: String = "balloon"
		if cyc_m > 2200.0:
			kind = "comet"
		elif cyc_m > 320.0 and randf() < 0.55:
			kind = "airship"
		var start_x: float = -60.0 if from_left else size.x + 60.0
		var vx: float = randf_range(44.0, 68.0) * (1.0 if from_left else -1.0)
		if kind == "comet":
			vx *= 1.65
		_sky_treasures.append({
			"kind": kind,
			"pos": Vector2(start_x, randf_range(size.y * 0.14, size.y * 0.42)),
			"vx": vx,
			"bob_phase": randf_range(0.0, TAU),
			"radius": 34.0,
		})

	for i in range(_sky_treasures.size() - 1, -1, -1):
		var tr: Dictionary = _sky_treasures[i]
		var p: Vector2 = tr["pos"]
		p.x += float(tr["vx"]) * dt
		p.y += sin(_time_sec * 2.2 + float(tr["bob_phase"])) * 14.0 * dt
		tr["pos"] = p
		if p.x < -120.0 or p.x > size.x + 120.0:
			_sky_treasures.remove_at(i)


func _hit_test_treasure(mpos: Vector2) -> int:
	for i in range(_sky_treasures.size()):
		var tr: Dictionary = _sky_treasures[i]
		if mpos.distance_to(Vector2(tr["pos"])) <= float(tr["radius"]) + 10.0:
			return i
	return -1


func _update_hover_cursor(mpos: Vector2) -> void:
	if demo_mode:
		mouse_default_cursor_shape = Control.CURSOR_ARROW
		return
	_hovered_treasure_idx = _hit_test_treasure(mpos)
	if _hovered_treasure_idx >= 0 or mpos.distance_to(_next_slot_screen_pos) <= 58.0:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	else:
		mouse_default_cursor_shape = Control.CURSOR_ARROW


func _collect_treasure(idx: int) -> void:
	if idx < 0 or idx >= _sky_treasures.size():
		return
	var tr: Dictionary = _sky_treasures[idx]
	var pos: Vector2 = tr["pos"]
	var kind: String = String(tr["kind"])
	_sky_treasures.remove_at(idx)
	_hovered_treasure_idx = -1
	var res: Dictionary = GameState.claim_sky_treasure(kind)
	_spawn_ring_burst(pos, Color("#FFE266"), 140.0)
	_spawn_mortar_burst(pos, true, true)
	_spawn_popup(pos - Vector2(0.0, 20.0), String(res["label"]), Color("#FFF08A"), 17)


func _update_flying_bricks(dt: float) -> void:
	for i in range(_flying_bricks.size() - 1, -1, -1):
		var fb: Dictionary = _flying_bricks[i]
		fb["t"] = float(fb["t"]) + dt / float(fb["dur"])
		if float(fb["t"]) >= 1.0:
			var key: String = "%d:%d" % [int(fb["row"]), int(fb["slot"])]
			_recent_landings[key] = 0.0
			_flying_bricks.remove_at(i)


func _update_recent_landings(dt: float) -> void:
	var to_erase: Array[String] = []
	for k in _recent_landings.keys():
		var age: float = float(_recent_landings[k]) + dt
		if age >= 0.34:
			to_erase.append(String(k))
		else:
			_recent_landings[k] = age
	for k in to_erase:
		_recent_landings.erase(k)


func _update_particles(dt: float) -> void:
	for i in range(_particles.size() - 1, -1, -1):
		var p: Dictionary = _particles[i]
		p["life"] = float(p["life"]) + dt
		if float(p["life"]) >= float(p["max_life"]):
			_particles.remove_at(i)
			continue
		var kind: String = String(p["kind"])
		if kind == "spark":
			var v: Vector2 = p["vel"]
			v.y += 380.0 * dt
			p["vel"] = v
			p["pos"] = Vector2(p["pos"]) + v * dt
		elif kind == "dust":
			var v2: Vector2 = p["vel"]
			v2 *= (1.0 - dt * 2.8)
			v2.y -= 18.0 * dt
			p["vel"] = v2
			p["pos"] = Vector2(p["pos"]) + v2 * dt


func _update_popups(dt: float) -> void:
	for i in range(_popups.size() - 1, -1, -1):
		var pop: Dictionary = _popups[i]
		pop["life"] = float(pop["life"]) + dt
		pop["pos"] = Vector2(pop["pos"]) + Vector2(pop["vel"]) * dt
		var v: Vector2 = pop["vel"]
		v.y *= (1.0 - dt * 1.4)
		pop["vel"] = v
		if float(pop["life"]) >= float(pop["max_life"]):
			_popups.remove_at(i)


# ==============================================================================
# PROJECTION HELPERS
# ==============================================================================

func _get_courses() -> int:
	return _demo_courses if demo_mode else GameState.completed_courses


func _get_slot() -> int:
	return _demo_slot if demo_mode else GameState.bricks_in_current_course


func _get_altitude_m() -> float:
	if demo_mode:
		return (float(_demo_courses) + float(_demo_slot) / float(TowerEras.BRICKS_PER_COURSE)) * TowerEras.METERS_PER_COURSE
	return GameState.get_altitude_m()


func _get_era_for_row(row_idx: int) -> Dictionary:
	if demo_mode:
		return TowerEras.get_era_for_altitude(float(maxi(0, row_idx)) * TowerEras.METERS_PER_COURSE)
	return GameState.get_era_for_row(row_idx)


func _world_y_to_screen_y(wy: float) -> float:
	var anchor_y: float = size.y * 0.54
	return anchor_y - (wy - _cam_world_y) + _shake_vec.y


func _row_half_width(row_idx: int) -> float:
	var story_idx: int = row_idx / TowerEras.COURSES_PER_STORY
	var course_in_story: int = row_idx % TowerEras.COURSES_PER_STORY
	# Every 5th story has an overhanging corbelled battlement balcony at its top course!
	if story_idx > 0 and story_idx % 5 == 4:
		if course_in_story == 4:
			return TOWER_HALF_W + 20.0
		if course_in_story == 3:
			return TOWER_HALF_W + 9.0
	# Subtle cornice flare at bottom of every story
	if course_in_story == 0 and row_idx > 0:
		return TOWER_HALF_W + 5.0
	# Slight monumental flare near ground foundation
	if row_idx < 3:
		return TOWER_HALF_W + float(3 - row_idx) * 5.0
	return TOWER_HALF_W


func _slot_frac_bounds(row_idx: int, slot_idx: int) -> Vector2:
	# Authentic alternating medieval running-bond mortar joints with zero shift upon completion!
	var s: int = clampi(slot_idx, 0, TowerEras.BRICKS_PER_COURSE - 1)
	if row_idx % 2 == 0:
		var inv_b: float = 1.0 / float(TowerEras.BRICKS_PER_COURSE)
		return Vector2(float(s) * inv_b, float(s + 1) * inv_b)
	return Vector2(ODD_SLOT_EDGES[s], ODD_SLOT_EDGES[s + 1])


func _slot_to_screen(row_idx: int, slot_idx: int) -> Vector2:
	var hw: float = _row_half_width(row_idx)
	var fb: Vector2 = _slot_frac_bounds(row_idx, slot_idx)
	var a0: float = -PI * 0.465 + fb.x * (PI * 0.93)
	var a1: float = -PI * 0.465 + fb.y * (PI * 0.93)
	var cx: float = _center_x_cur + _shake_vec.x + (sin(a0) + sin(a1)) * 0.5 * hw
	var sy: float = _world_y_to_screen_y(float(row_idx) * ROW_H + ROW_H * 0.5)
	return Vector2(cx, sy)


func _brick_variant(row_idx: int, slot_idx: int) -> int:
	return posmod(row_idx * 17 + slot_idx * 31 + (row_idx / 5) * 7, TowerArtBuilder.VARIANTS)


# ==============================================================================
# MASTER RENDER PASS (CALLED BY INNER _TowerCanvas)
# ==============================================================================

func draw_scene(c: CanvasItem) -> void:
	var sz: Vector2 = size
	if sz.x < 10.0 or sz.y < 10.0:
		return

	var cx: float = _center_x_cur + _shake_vec.x
	var alt_m: float = get_viewed_altitude_m() if is_spyglass_panning() else _get_altitude_m()
	var cyc_m: float = TowerEras.get_cycle_altitude(alt_m)
	var loop_num: int = TowerEras.get_loop_number(alt_m)

	# 1. Celestial bodies, shooting stars, floating realm islands & distant mountain parallax
	_draw_sky_landmarks(c, sz, cx, alt_m, cyc_m, loop_num)

	# 2. Back-depth drifting clouds & soaring birds
	_draw_clouds(c, sz, cyc_m, false)
	_draw_birds_and_airships(c, sz, cyc_m)

	# 3. Ground Castle Courtyard, Moat & Gatehouse Foundation (when visible)
	var ground_sy: float = _world_y_to_screen_y(0.0)
	if ground_sy < sz.y + 380.0:
		_draw_foundation_courtyard(c, sz, cx, ground_sy, loop_num)

	# 4. Visible range of tower courses
	var top_courses: int = _get_courses()
	var min_row: int = maxi(0, int(floor((_cam_world_y - sz.y * 0.65) / ROW_H)) - 2)
	var max_row: int = mini(top_courses, int(ceil((_cam_world_y + sz.y * 0.72) / ROW_H)) + 2)

	# 5. Back halves of orbiting celestial halo rings & dragons behind shaft
	_draw_celestial_halos(c, cx, min_row, max_row, false)

	# 6. Brick-by-brick cylindrical 2.5D masonry shaft
	_draw_tower_masonry(c, cx, min_row, max_row, top_courses)

	# 7. Integrated architectural details: windows, torches, battlements, turrets, gargoyles, banners
	_draw_story_architecture(c, cx, min_row, max_row, top_courses)

	# 8. Front halves of orbiting celestial halos & 6,000m Realm Veil Ring
	_draw_celestial_halos(c, cx, min_row, max_row, true)
	_draw_realm_veil_rings(c, cx, min_row, max_row)

	# 9. Living construction site at top of tower: scaffolding, crane & unlocked animated builders!
	var top_sy: float = _world_y_to_screen_y(float(top_courses) * ROW_H)
	if top_sy > -240.0 and top_sy < sz.y + 240.0:
		_draw_construction_site(c, cx, top_sy, top_courses)

	# 10. Flying bricks arcing into slots
	_draw_flying_bricks(c)

	# 11. Front wispy foreground clouds for lush parallax depth
	_draw_clouds(c, sz, cyc_m, true)

	# 12. Clickable Sky Treasures
	if not demo_mode:
		_draw_sky_treasures(c)

	# 13. Mortar dust, sparks, shockwave rings & floating popups
	_draw_particles(c)
	_draw_popups(c)


# ==============================================================================
# LAYER 1 & 2: PARALLAX LANDMARKS, MOUNTAINS, COSMOS & CLOUDS
# ==============================================================================

func _draw_sky_landmarks(c: CanvasItem, sz: Vector2, cx: float, alt_m: float, cyc_m: float, loop_num: int) -> void:
	# Shooting stars
	for ss in _shooting_stars:
		var p: Vector2 = ss["pos"]
		var v: Vector2 = ss["vel"]
		var alpha: float = sin((float(ss["life"]) / float(ss["max_life"])) * PI)
		var tail: Vector2 = p - v.normalized() * 78.0
		c.draw_line(p, tail, Color(1.0, 0.96, 0.82, alpha * 0.85), 2.2, true)
		c.draw_circle(p, 2.8, Color(1.0, 1.0, 1.0, alpha))

	# Ringed Planet & Crescent Moon in Orbital / Nebula / Veil skies (3,200m - 5,800m)
	if cyc_m > 2800.0 and cyc_m < 5850.0:
		var space_a: float = clampf((cyc_m - 2800.0) / 700.0, 0.0, 1.0) * clampf((5850.0 - cyc_m) / 500.0, 0.0, 1.0)
		var planet_pos := Vector2(sz.x * 0.16, sz.y * 0.28 + sin(_time_sec * 0.18) * 8.0)
		var pr: float = 54.0
		# Back ring arc
		c.draw_arc(planet_pos, pr * 1.75, PI * 1.05, PI * 1.95, 32, Color(0.85, 0.72, 1.0, space_a * 0.35), 7.0, true)
		# Planet sphere + shadow crescent
		c.draw_circle(planet_pos, pr, Color(0.32, 0.24, 0.56, space_a * 0.88))
		c.draw_circle(planet_pos + Vector2(-12.0, -10.0), pr * 0.78, Color(0.58, 0.45, 0.86, space_a * 0.55))
		c.draw_circle(planet_pos + Vector2(18.0, 12.0), pr * 0.88, Color(0.06, 0.04, 0.14, space_a * 0.72))
		# Front ring arc
		c.draw_arc(planet_pos, pr * 1.75, 0.05, PI * 0.95, 32, Color(1.0, 0.86, 0.65, space_a * 0.52), 5.5, true)

		# Curved luminous planetary horizon far below in orbit
		var curve_center := Vector2(cx, sz.y + 620.0 + (cyc_m - 3200.0) * 0.08)
		c.draw_arc(curve_center, 780.0, -PI * 0.76, -PI * 0.24, 48, Color(0.38, 0.74, 1.0, space_a * 0.28), 26.0, true)
		c.draw_arc(curve_center, 768.0, -PI * 0.76, -PI * 0.24, 48, Color(0.75, 0.92, 1.0, space_a * 0.45), 5.0, true)

	# Floating Emerald Sky-Islands with Waterfalls for Realm Loop II, III, IV... (0m - 700m of new loop!)
	if loop_num >= 2 and cyc_m < 750.0:
		var isle_a: float = clampf(1.0 - cyc_m / 750.0, 0.0, 1.0)
		var isle_offsets: Array[Vector3] = [
			Vector3(sz.x * 0.14, sz.y * 0.64 + cyc_m * 0.45, 1.0),
			Vector3(sz.x * 0.62, sz.y * 0.56 + cyc_m * 0.35, 0.82),
			Vector3(sz.x * 0.82, sz.y * 0.72 + cyc_m * 0.52, 0.92),
		]
		for io in isle_offsets:
			var ip := Vector2(io.x, io.y + sin(_time_sec * 0.9 + io.x * 0.02) * 8.0)
			var sc: float = io.z
			# Waterfall ribbon streaming beneath island
			c.draw_rect(Rect2(ip.x - 5.0 * sc, ip.y + 4.0 * sc, 10.0 * sc, 130.0 * sc), Color(0.68, 0.93, 1.0, 0.45 * isle_a))
			# Tapered floating rock underside
			var rock := PackedVector2Array([
				ip + Vector2(-74.0, 0.0) * sc,
				ip + Vector2(74.0, 0.0) * sc,
				ip + Vector2(36.0, 44.0) * sc,
				ip + Vector2(2.0, 62.0) * sc,
				ip + Vector2(-42.0, 38.0) * sc,
			])
			c.draw_colored_polygon(rock, Color(0.38, 0.34, 0.42, 0.92 * isle_a))
			# Lush emerald grass cap
			var cap := PackedVector2Array([
				ip + Vector2(-78.0, 0.0) * sc,
				ip + Vector2(-45.0, -16.0) * sc,
				ip + Vector2(12.0, -20.0) * sc,
				ip + Vector2(58.0, -12.0) * sc,
				ip + Vector2(78.0, 0.0) * sc,
				ip + Vector2(64.0, 8.0) * sc,
				ip + Vector2(-64.0, 8.0) * sc,
			])
			c.draw_colored_polygon(cap, Color(0.28, 0.66, 0.40, 0.95 * isle_a))

	# Distant Parallax Mountain Ranges & Rolling Hills (fade smoothly below 550m in Realm I)
	if alt_m < 580.0:
		var m_alpha: float = clampf(1.0 - alt_m / 580.0, 0.0, 1.0)
		var far_base_y: float = sz.y * 0.80 + maxf(0.0, _cam_world_y + 75.0) * 0.16
		if far_base_y < sz.y + 220.0:
			var far_pts := PackedVector2Array()
			far_pts.append(Vector2(-20.0, sz.y + 120.0))
			var steps: int = 18
			for i in range(steps + 1):
				var fx: float = (float(i) / float(steps)) * (sz.x + 40.0) - 20.0
				var h_peak: float = sin(float(i) * 0.85 + 0.6) * 65.0 + cos(float(i) * 1.9) * 38.0
				far_pts.append(Vector2(fx, far_base_y - 95.0 - h_peak))
			far_pts.append(Vector2(sz.x + 20.0, sz.y + 120.0))
			c.draw_colored_polygon(far_pts, Color(0.27, 0.39, 0.56, 0.72 * m_alpha))

		var mid_base_y: float = sz.y * 0.86 + maxf(0.0, _cam_world_y + 75.0) * 0.34
		if mid_base_y < sz.y + 240.0:
			var mid_pts := PackedVector2Array()
			mid_pts.append(Vector2(-20.0, sz.y + 140.0))
			var m_steps: int = 16
			for i in range(m_steps + 1):
				var mx: float = (float(i) / float(m_steps)) * (sz.x + 40.0) - 20.0
				var mh: float = sin(float(i) * 0.9 + 2.2) * 34.0 + cos(float(i) * 1.6) * 20.0
				mid_pts.append(Vector2(mx, mid_base_y - 45.0 - mh))
			mid_pts.append(Vector2(sz.x + 20.0, sz.y + 140.0))
			c.draw_colored_polygon(mid_pts, Color(0.20, 0.44, 0.35, 0.88 * m_alpha))


func _draw_clouds(c: CanvasItem, sz: Vector2, cyc_m: float, front_pass: bool) -> void:
	# Clouds appear richly from 40m to 2,200m and return in the Celestial Veil dawn wrap
	var vis: float = 1.0
	if cyc_m > 1900.0 and cyc_m < 5400.0:
		vis = clampf((2400.0 - cyc_m) / 500.0, 0.0, 1.0)
	if vis <= 0.01:
		return

	var storm_t: float = clampf(1.0 - absf(cyc_m - 1250.0) / 420.0, 0.0, 1.0)
	var sunset_t: float = clampf(1.0 - absf(cyc_m - 360.0) / 280.0, 0.0, 1.0)
	var top_col: Color = Color("#FFFFFF").lerp(Color("#FFD7A6"), sunset_t * 0.72).lerp(Color("#6E7B94"), storm_t * 0.75)
	var bot_col: Color = Color("#C2D2E8").lerp(Color("#C98286"), sunset_t * 0.65).lerp(Color("#323B4F"), storm_t * 0.82)
	if _lightning_flash > 0.05:
		top_col = top_col.lerp(Color("#EEF6FF"), _lightning_flash * 0.7)

	for cl in _clouds:
		if bool(cl["front"]) != front_pass:
			continue
		var sc: float = float(cl["scale"])
		var px: float = float(cl["x"])
		var py: float = fposmod(float(cl["y_norm"]) * sz.y + _cam_world_y * (0.28 if not front_pass else 0.46), sz.y + 180.0) - 90.0
		var alpha: float = (0.26 if front_pass else 0.78) * vis
		var tc := Color(top_col.r, top_col.g, top_col.b, alpha)
		var bc := Color(bot_col.r, bot_col.g, bot_col.b, alpha * 0.85)
		# Multi-puff painterly cloud cluster
		c.draw_circle(Vector2(px - 36.0 * sc, py + 7.0 * sc), 24.0 * sc, bc)
		c.draw_circle(Vector2(px + 38.0 * sc, py + 8.0 * sc), 23.0 * sc, bc)
		c.draw_circle(Vector2(px, py + 11.0 * sc), 28.0 * sc, bc)
		c.draw_circle(Vector2(px - 32.0 * sc, py + 1.0 * sc), 23.0 * sc, tc)
		c.draw_circle(Vector2(px + 32.0 * sc, py + 2.0 * sc), 22.0 * sc, tc)
		c.draw_circle(Vector2(px - 8.0 * sc, py - 10.0 * sc), 29.0 * sc, tc)
		c.draw_circle(Vector2(px + 14.0 * sc, py - 6.0 * sc), 25.0 * sc, tc)


func _draw_birds_and_airships(c: CanvasItem, sz: Vector2, cyc_m: float) -> void:
	# Soaring flocks of birds below 500m
	if cyc_m < 520.0:
		var ba: float = clampf(1.0 - cyc_m / 520.0, 0.0, 1.0)
		for b in _birds:
			var bx: float = float(b["x"])
			var by: float = float(b["y_norm"]) * sz.y
			var flap: float = sin(_time_sec * 8.5 + float(b["phase"])) * 5.0
			var col := Color(0.14, 0.18, 0.24, 0.72 * ba)
			c.draw_line(Vector2(bx - 8.0, by - flap), Vector2(bx, by), col, 1.8, true)
			c.draw_line(Vector2(bx, by), Vector2(bx + 8.0, by - flap), col, 1.8, true)


# ==============================================================================
# LAYER 3: GRAND CASTLE COURTYARD, MOAT & GATEHOUSE FOUNDATION (ROW 0)
# ==============================================================================

func _draw_foundation_courtyard(c: CanvasItem, sz: Vector2, cx: float, ground_sy: float, loop_num: int) -> void:
	# Lush meadow ground stretching edge to edge
	var meadow_col: Color = Color("#2D6B3C") if loop_num == 1 else Color("#297D64")
	var meadow_hi: Color = Color("#448E4D") if loop_num == 1 else Color("#40A682")
	c.draw_rect(Rect2(0.0, ground_sy + 26.0, sz.x, sz.y - ground_sy + 420.0), meadow_col)
	c.draw_rect(Rect2(0.0, ground_sy + 26.0, sz.x, 22.0), meadow_hi)

	# Sparkling Castle Moat River across the foreground
	var moat_y: float = ground_sy + 86.0
	c.draw_rect(Rect2(0.0, moat_y, sz.x, 54.0), Color("#1E5D84"))
	c.draw_rect(Rect2(0.0, moat_y, sz.x, 8.0), Color("#154566"))
	for i in range(14):
		var rx: float = fposmod(float(i) * 110.0 + _time_sec * 24.0, sz.x + 80.0) - 40.0
		var ry: float = moat_y + 16.0 + float(i % 3) * 12.0
		c.draw_line(Vector2(rx, ry), Vector2(rx + 28.0, ry), Color(0.68, 0.92, 1.0, 0.42), 2.0, true)

	# Stylized evergreen pines flanking the castle grounds
	var tree_xs: Array[float] = [cx - 320.0, cx - 275.0, cx - 242.0, cx + 238.0, cx + 278.0, cx + 328.0]
	for idx in range(tree_xs.size()):
		var tx: float = tree_xs[idx]
		var th: float = 52.0 + float((idx * 13) % 24)
		var ty: float = ground_sy + 32.0
		c.draw_rect(Rect2(tx - 4.0, ty - 14.0, 8.0, 18.0), Color("#4A3222"))
		for tier in range(3):
			var w_t: float = (26.0 - float(tier) * 6.0)
			var y_t: float = ty - 12.0 - float(tier) * (th * 0.28)
			var tri := PackedVector2Array([
				Vector2(tx - w_t, y_t),
				Vector2(tx + w_t, y_t),
				Vector2(tx, y_t - th * 0.42),
			])
			c.draw_colored_polygon(tri, Color("#1D4E34").lightened(float(tier) * 0.08))

	# Outer Curtain Wall Wings flanking the central tower base
	var wall_y: float = ground_sy - 26.0
	c.draw_rect(Rect2(cx - 246.0, wall_y, 492.0, 62.0), Color("#5E5A52"))
	c.draw_rect(Rect2(cx - 246.0, wall_y, 492.0, 8.0), Color("#7D786E"))
	# Crenellations on curtain walls
	for mx in range(-240, 241, 24):
		if abs(mx) > 152:
			c.draw_rect(Rect2(cx + float(mx) - 8.0, wall_y - 12.0, 16.0, 14.0), Color("#787368"))
			c.draw_rect(Rect2(cx + float(mx) - 8.0, wall_y - 12.0, 16.0, 3.0), Color("#A6A092"))

	# Massive Battered Stone Fortress Plinth supporting the Tower Shaft
	var plinth := PackedVector2Array([
		Vector2(cx - TOWER_HALF_W - 14.0, ground_sy - 4.0),
		Vector2(cx + TOWER_HALF_W + 14.0, ground_sy - 4.0),
		Vector2(cx + TOWER_HALF_W + 44.0, ground_sy + 54.0),
		Vector2(cx - TOWER_HALF_W - 44.0, ground_sy + 54.0),
	])
	c.draw_colored_polygon(plinth, Color("#6D685E"))
	# Cylindrical sun/shadow shading on plinth
	var plinth_hi := PackedVector2Array([
		Vector2(cx - TOWER_HALF_W - 14.0, ground_sy - 4.0),
		Vector2(cx - 28.0, ground_sy - 4.0),
		Vector2(cx - 32.0, ground_sy + 54.0),
		Vector2(cx - TOWER_HALF_W - 44.0, ground_sy + 54.0),
	])
	c.draw_colored_polygon(plinth_hi, Color(1.0, 0.96, 0.85, 0.14))
	var plinth_sh := PackedVector2Array([
		Vector2(cx + 42.0, ground_sy - 4.0),
		Vector2(cx + TOWER_HALF_W + 14.0, ground_sy - 4.0),
		Vector2(cx + TOWER_HALF_W + 44.0, ground_sy + 54.0),
		Vector2(cx + 50.0, ground_sy + 54.0),
	])
	c.draw_colored_polygon(plinth_sh, Color(0.08, 0.10, 0.16, 0.34))
	c.draw_rect(Rect2(cx - TOWER_HALF_W - 18.0, ground_sy - 8.0, (TOWER_HALF_W + 18.0) * 2.0, 9.0), Color("#948E80"))

	# Grand Arched Gatehouse Portcullis & Warm Lantern Glow
	var gate_w: float = 54.0
	var gate_h: float = 52.0
	var gate_top_y: float = ground_sy + 4.0
	# Stone archway surround
	c.draw_circle(Vector2(cx, gate_top_y + 22.0), gate_w * 0.58, Color("#8A8478"))
	c.draw_rect(Rect2(cx - gate_w * 0.58, gate_top_y + 22.0, gate_w * 1.16, gate_h - 18.0), Color("#8A8478"))
	# Warm glowing dark interior
	c.draw_circle(Vector2(cx, gate_top_y + 24.0), gate_w * 0.44, Color("#241912"))
	c.draw_rect(Rect2(cx - gate_w * 0.44, gate_top_y + 24.0, gate_w * 0.88, gate_h - 20.0), Color("#241912"))
	var flicker: float = 0.85 + 0.15 * sin(_time_sec * 11.0)
	c.draw_circle(Vector2(cx, gate_top_y + 34.0), 18.0, Color(1.0, 0.68, 0.22, 0.40 * flicker))
	# Iron portcullis lattice bars
	for gx in range(-18, 19, 9):
		c.draw_line(Vector2(cx + float(gx), gate_top_y + 6.0), Vector2(cx + float(gx), gate_top_y + gate_h + 2.0), Color("#3D3F47"), 2.0)
	for gy in range(18, 52, 11):
		c.draw_line(Vector2(cx - gate_w * 0.42, gate_top_y + float(gy)), Vector2(cx + gate_w * 0.42, gate_top_y + float(gy)), Color("#3D3F47"), 2.0)

	# Flanking Gatehouse Lantern Braziers & Outer Royal Banners
	_draw_wall_torch(c, Vector2(cx - 46.0, gate_top_y + 24.0), Color("#FFA238"), 11)
	_draw_wall_torch(c, Vector2(cx + 46.0, gate_top_y + 24.0), Color("#FFA238"), 17)
	var f_herald: Dictionary = TowerEras.get_heraldry(GameState.active_heraldry_id)
	for side in [-1.0, 1.0]:
		var pole_x: float = cx + float(side) * 212.0
		c.draw_line(Vector2(pole_x, wall_y - 12.0), Vector2(pole_x, wall_y - 58.0), Color("#B88B48"), 2.6)
		var fw: float = sin(_time_sec * 4.5 + float(side)) * 4.5
		var pennant := PackedVector2Array([
			Vector2(pole_x, wall_y - 56.0),
			Vector2(pole_x + 28.0, wall_y - 49.0 + fw),
			Vector2(pole_x, wall_y - 40.0),
		])
		c.draw_colored_polygon(pennant, f_herald["primary"])
		c.draw_polyline(pennant, f_herald["trim"], 1.4, true)

	# Arched Stone Drawbridge spanning the Moat
	var br_top: float = ground_sy + 54.0
	var bridge_poly := PackedVector2Array([
		Vector2(cx - 32.0, br_top),
		Vector2(cx + 32.0, br_top),
		Vector2(cx + 48.0, moat_y + 62.0),
		Vector2(cx - 48.0, moat_y + 62.0),
	])
	c.draw_colored_polygon(bridge_poly, Color("#968872"))
	c.draw_line(Vector2(cx - 32.0, br_top), Vector2(cx - 48.0, moat_y + 62.0), Color("#594F41"), 4.0)
	c.draw_line(Vector2(cx + 32.0, br_top), Vector2(cx + 48.0, moat_y + 62.0), Color("#594F41"), 4.0)
	# Timber planks along bridge
	for pi in range(6):
		var t_p: float = float(pi) / 5.0
		var py: float = lerpf(br_top + 6.0, moat_y + 52.0, t_p)
		var pw: float = lerpf(30.0, 44.0, t_p)
		c.draw_line(Vector2(cx - pw, py), Vector2(cx + pw, py), Color(0.28, 0.22, 0.16, 0.42), 2.0)


# ==============================================================================
# LAYER 6: BRICK-BY-BRICK 2.5D CYLINDRICAL MASONRY SHAFT
# ==============================================================================

func _draw_tower_masonry(c: CanvasItem, cx: float, min_row: int, max_row: int, top_courses: int) -> void:
	var b_count: int = TowerEras.BRICKS_PER_COURSE
	var cur_slot_limit: int = _get_slot()

	# Crisp soft shadow halo behind entire visible shaft
	if max_row >= min_row:
		var y_bot: float = _world_y_to_screen_y(float(min_row) * ROW_H)
		var y_top: float = _world_y_to_screen_y(float(max_row + 1) * ROW_H)
		c.draw_rect(Rect2(cx - TOWER_HALF_W - 6.0, y_top, (TOWER_HALF_W + 6.0) * 2.0, y_bot - y_top), Color(0.02, 0.04, 0.08, 0.24))

	for r in range(min_row, max_row + 1):
		var is_active_top: bool = (r == top_courses)
		var era: Dictionary = _get_era_for_row(r)
		var era_idx: int = int(era["index"])
		var hw: float = _row_half_width(r)
		var sy_top: float = _world_y_to_screen_y(float(r + 1) * ROW_H)
		var mortar_c: Color = era["mortar"]
		var sun_c: Color = era["sun_tint"]
		var shadow_c: Color = era["shadow_tint"]

		# Dark recessed mortar backing behind completed rows so seams never bleed sky
		if not is_active_top:
			c.draw_rect(Rect2(cx - hw, sy_top, hw * 2.0, ROW_H + 1.0), mortar_c)
		elif cur_slot_limit > 0:
			var end_fb: Vector2 = _slot_frac_bounds(r, cur_slot_limit - 1)
			var a_end: float = -PI * 0.465 + end_fb.y * (PI * 0.93)
			var x_start: float = cx + sin(-PI * 0.465) * hw
			var x_end: float = cx + sin(a_end) * hw
			c.draw_rect(Rect2(x_start, sy_top + 2.0, maxf(2.0, x_end - x_start), ROW_H - 1.0), mortar_c)

		# Consistent 7-brick alternating running-bond layout (no shift when completing a course!)
		var slots_to_draw: int = cur_slot_limit if is_active_top else b_count

		for s in range(slots_to_draw):
			var fb: Vector2 = _slot_frac_bounds(r, s)
			var f0: float = fb.x
			var f1: float = fb.y
			if f1 - f0 < 0.02:
				continue

			# Cylindrical projection around front face (-83° to +83°)
			var a0: float = -PI * 0.465 + f0 * (PI * 0.93)
			var a1: float = -PI * 0.465 + f1 * (PI * 0.93)
			var x0: float = cx + sin(a0) * hw
			var x1: float = cx + sin(a1) * hw
			var bw: float = maxf(2.0, x1 - x0)

			# Cylindrical 2.5D lighting: bright sun on left, soft shadow wrap on right, subtle rim bounce
			var mid_a: float = (a0 + a1) * 0.5
			var normal_x: float = sin(mid_a)
			var normal_z: float = cos(mid_a)
			var sun_dot: float = clampf((-0.58 * normal_x + 0.82 * normal_z), 0.0, 1.0)
			var shade: float = lerpf(0.46, 1.12, pow(sun_dot, 0.85))
			var tint: Color = shadow_c.lerp(Color.WHITE, clampf((shade - 0.35) / 0.65, 0.0, 1.0))
			if sun_dot > 0.72:
				tint = tint.lerp(sun_c, (sun_dot - 0.72) * 0.55)
			# Cool sky bounce rim along far right edge of cylinder
			if normal_x > 0.78:
				tint = tint.lerp(Color("#9EC4FF"), (normal_x - 0.78) * 0.85)

			var dst_rect := Rect2(x0, sy_top, bw, ROW_H)

			# Juicy squash-and-stretch settle for freshly slammed bricks!
			var key: String = "%d:%d" % [r, s]
			if _recent_landings.has(key):
				var age: float = float(_recent_landings[key])
				var p_anim: float = clampf(age / 0.34, 0.0, 1.0)
				var bounce: float = sin(p_anim * PI * 2.0) * (1.0 - p_anim) * 0.16
				dst_rect.position.y += bounce * ROW_H * 0.6
				dst_rect.size.y *= (1.0 - bounce * 0.5)
				var flash: float = (1.0 - p_anim) * 0.48
				tint = tint.lerp(Color("#FFF2B2"), flash)

			var region: Rect2 = TowerArtBuilder.get_brick_region(era_idx, _brick_variant(r, s))
			# Clip source UV horizontally for half-end quoins on staggered odd rows
			var frac_w: float = (f1 - f0) * float(b_count)
			if frac_w < 0.96:
				region.size.x *= clampf(frac_w, 0.25, 1.0)

			c.draw_texture_rect_region(_brick_atlas, dst_rect, region, tint)

		# Overhang drop shadow cast immediately underneath battlement balconies & cornices
		if not is_active_top and r < top_courses:
			var above_hw: float = _row_half_width(r + 1)
			if above_hw > hw + 1.0:
				var sh_h: float = minf(11.0, (above_hw - hw) * 0.65 + 4.0)
				c.draw_rect(Rect2(cx - hw, sy_top, hw * 2.0, sh_h), Color(0.03, 0.04, 0.09, 0.46))

		# Active construction row: draw glowing Blueprint Ghost Outline in next empty brick slot!
		if is_active_top and cur_slot_limit < b_count:
			var nfb: Vector2 = _slot_frac_bounds(r, cur_slot_limit)
			var na0: float = -PI * 0.465 + nfb.x * (PI * 0.93)
			var na1: float = -PI * 0.465 + nfb.y * (PI * 0.93)
			var nx0: float = cx + sin(na0) * hw
			var nx1: float = cx + sin(na1) * hw
			var ghost_rect := Rect2(nx0 + 1.0, sy_top + 1.0, maxf(6.0, nx1 - nx0 - 2.0), ROW_H - 2.0)
			_next_slot_screen_pos = ghost_rect.get_center()

			var is_ks: bool = (not demo_mode) and GameState.next_brick_is_keystone
			var pulse: float = 0.55 + 0.45 * sin(_time_sec * (7.5 if is_ks else 4.2))
			var g_fill: Color = Color(1.0, 0.84, 0.26, 0.30 * pulse) if is_ks else Color(0.95, 0.96, 1.0, 0.16 * pulse)
			var g_border: Color = Color(1.0, 0.92, 0.42, 0.95) if is_ks else Color(0.88, 0.94, 1.0, 0.72 * pulse)
			c.draw_rect(ghost_rect, g_fill, true)
			c.draw_rect(ghost_rect, g_border, false, 2.2 if is_ks else 1.5)
			if is_ks:
				# Sparkle star on Golden Keystone slot!
				var kc: Vector2 = ghost_rect.get_center()
				var sr: float = 6.0 + 3.0 * pulse
				c.draw_line(kc - Vector2(sr, 0.0), kc + Vector2(sr, 0.0), Color("#FFF7C2"), 2.0, true)
				c.draw_line(kc - Vector2(0.0, sr), kc + Vector2(0.0, sr), Color("#FFF7C2"), 2.0, true)


# ==============================================================================
# LAYER 7: WINDOWS, TORCHES, BATTLEMENT BALCONIES, TURRETS, GARGOYLES & BANNERS
# ==============================================================================

func _draw_story_architecture(c: CanvasItem, cx: float, min_row: int, max_row: int, top_courses: int) -> void:
	var min_story: int = maxi(0, min_row / TowerEras.COURSES_PER_STORY)
	var max_story: int = mini((top_courses / TowerEras.COURSES_PER_STORY) - 1, max_row / TowerEras.COURSES_PER_STORY)
	if max_story < min_story:
		return

	var heraldry: Dictionary = TowerEras.get_heraldry(GameState.active_heraldry_id)
	var win_style: Dictionary = TowerEras.get_window_style(GameState.active_window_style_id)

	for st in range(min_story, max_story + 1):
		var base_row: int = st * TowerEras.COURSES_PER_STORY
		var era: Dictionary = _get_era_for_row(base_row + 2)
		var sy_bot: float = _world_y_to_screen_y(float(base_row) * ROW_H)
		var sy_top: float = _world_y_to_screen_y(float(base_row + TowerEras.COURSES_PER_STORY) * ROW_H)
		var sy_mid: float = (sy_bot + sy_top) * 0.5
		var trim_c: Color = era["trim_col"]
		var roof_c: Color = era["roof_col"]
		var torch_c: Color = era["torch_color"]
		var win_c: Color = era["window_tint"] if bool(win_style["adaptive"]) else win_style["color"]
		var win_core: Color = Color("#FFF9DB") if bool(win_style["adaptive"]) else win_style["core"]

		# 1. Decorative Carved Story Cornice Molding along base of story
		if st > 0:
			var ch_w: float = _row_half_width(base_row)
			c.draw_rect(Rect2(cx - ch_w - 3.0, sy_bot - 4.0, (ch_w + 3.0) * 2.0, 5.0), trim_c.lightened(0.12))
			c.draw_rect(Rect2(cx - ch_w - 3.0, sy_bot + 1.0, (ch_w + 3.0) * 2.0, 3.0), Color(0.05, 0.06, 0.12, 0.42))

		# 2. Climbing Moss/Ivy Vines on Mossy Fieldstone stories
		if bool(era["has_moss"]):
			_draw_climbing_ivy(c, cx, sy_top, sy_bot, st)

		# 3. Arched Gothic Lancet Windows / Rose Windows (with warm candle glow!)
		var layout: int = st % 3
		if layout == 0:
			# Single grand centered Gothic Rose & Arch Window
			_draw_rose_window(c, Vector2(cx, sy_mid - 2.0), 21.0, trim_c, win_c, win_core, st)
		elif layout == 1:
			# Twin paired Gothic Lancet Windows
			_draw_lancet_window(c, Vector2(cx - 56.0, sy_mid + 2.0), 24.0, 44.0, trim_c, win_c, win_core, st)
			_draw_lancet_window(c, Vector2(cx + 56.0, sy_mid + 2.0), 24.0, 44.0, trim_c, win_c, win_core, st + 3)
		else:
			# Tall central arched royal window flanked by narrow arrow slits
			_draw_lancet_window(c, Vector2(cx, sy_mid + 2.0), 30.0, 52.0, trim_c, win_c, win_core, st + 1)
			c.draw_rect(Rect2(cx - 94.0, sy_mid - 16.0, 6.0, 30.0), Color("#1A1C24"))
			c.draw_rect(Rect2(cx + 88.0, sy_mid - 16.0, 6.0, 30.0), Color("#1A1C24"))

		# 4. Wall-Mounted Iron Torches / Arcane Braziers on alternating stories
		if st % 2 == 1:
			_draw_wall_torch(c, Vector2(cx - 104.0, sy_mid + 4.0), torch_c, st)
			_draw_wall_torch(c, Vector2(cx + 104.0, sy_mid + 4.0), torch_c, st + 5)

		# 5. Hanging Icicles under ledges in Glacial Alabaster era
		if bool(era["has_icicles"]):
			for ix in range(-136, 137, 22):
				var ilen: float = 10.0 + float(posmod(st * 19 + ix * 7, 16))
				var tri := PackedVector2Array([
					Vector2(cx + float(ix) - 4.0, sy_bot + 2.0),
					Vector2(cx + float(ix) + 4.0, sy_bot + 2.0),
					Vector2(cx + float(ix), sy_bot + 2.0 + ilen),
				])
				c.draw_colored_polygon(tri, Color(0.84, 0.97, 1.0, 0.85))

		# 6. Fluttering Heraldic Banners on every 3rd story!
		if st > 0 and st % 3 == 2:
			_draw_heraldic_banner(c, Vector2(cx - 88.0, sy_top + 12.0), heraldry, st, 1.0)
			_draw_heraldic_banner(c, Vector2(cx + 88.0, sy_top + 12.0), heraldry, st + 1, -1.0)

		# 7. Grand Overhanging Battlement Balcony, Machicolations & Gargoyles (every 5th story!)
		if st > 0 and st % 5 == 4:
			_draw_battlement_balcony(c, cx, sy_top, era, trim_c, roof_c, st)
			# Twin Mini Bartizan Side Turrets with Conical Tiled Roofs on every 10th story!
			if st % 10 == 9:
				_draw_bartizan_turret(c, Vector2(cx - TOWER_HALF_W - 22.0, sy_top + 18.0), era, roof_c, trim_c, heraldry, -1.0)
				_draw_bartizan_turret(c, Vector2(cx + TOWER_HALF_W + 22.0, sy_top + 18.0), era, roof_c, trim_c, heraldry, 1.0)


func _draw_lancet_window(c: CanvasItem, center: Vector2, w: float, h: float, trim_c: Color, glow_c: Color, core_c: Color, seed_i: int) -> void:
	var flicker: float = 0.88 + 0.12 * sin(_time_sec * 6.5 + float(seed_i) * 1.7)
	var hw: float = w * 0.5
	var hh: float = h * 0.5

	# Soft exterior candlelight halo spilling onto masonry
	c.draw_circle(center, w * 1.25, Color(glow_c.r, glow_c.g, glow_c.b, 0.16 * flicker))

	# Outer beveled carved stone arch surround
	c.draw_circle(Vector2(center.x, center.y - hh + hw), hw + 4.0, trim_c.darkened(0.28))
	c.draw_rect(Rect2(center.x - hw - 4.0, center.y - hh + hw, w + 8.0, h - hw + 3.0), trim_c.darkened(0.28))

	# Luminous glass pane
	var g_col: Color = glow_c.lerp(core_c, 0.25 * flicker)
	c.draw_circle(Vector2(center.x, center.y - hh + hw), hw, g_col)
	c.draw_rect(Rect2(center.x - hw, center.y - hh + hw, w, h - hw), g_col)

	# Bright warm interior candle core
	c.draw_circle(Vector2(center.x, center.y + 4.0), hw * 0.72, Color(core_c.r, core_c.g, core_c.b, 0.65 * flicker))

	# Iron gothic mullions & tracery bars
	var iron := Color("#232530")
	c.draw_line(Vector2(center.x, center.y - hh), Vector2(center.x, center.y + hh), iron, 2.2)
	c.draw_line(Vector2(center.x - hw, center.y + 2.0), Vector2(center.x + hw, center.y + 2.0), iron, 2.2)
	c.draw_arc(Vector2(center.x, center.y - hh + hw), hw, PI, TAU, 14, trim_c.lightened(0.18), 2.2, true)

	# Protruding carved stone sill + cast shadow
	c.draw_rect(Rect2(center.x - hw - 6.0, center.y + hh, w + 12.0, 5.0), trim_c.lightened(0.12))
	c.draw_rect(Rect2(center.x - hw - 6.0, center.y + hh + 5.0, w + 12.0, 3.0), Color(0.04, 0.05, 0.10, 0.45))


func _draw_rose_window(c: CanvasItem, center: Vector2, rad: float, trim_c: Color, glow_c: Color, core_c: Color, seed_i: int) -> void:
	var flicker: float = 0.88 + 0.12 * sin(_time_sec * 5.8 + float(seed_i) * 2.3)
	c.draw_circle(center, rad * 1.85, Color(glow_c.r, glow_c.g, glow_c.b, 0.18 * flicker))
	c.draw_circle(center, rad + 5.0, trim_c.darkened(0.24))
	c.draw_circle(center, rad, glow_c.lerp(core_c, 0.30 * flicker))
	c.draw_circle(center, rad * 0.46, core_c)

	# Ornate 8-spoke stained glass wheel tracery
	var iron := Color("#242633")
	for i in range(8):
		var a: float = float(i) * (TAU / 8.0)
		c.draw_line(center, center + Vector2(cos(a), sin(a)) * rad, iron, 1.8, true)
	c.draw_arc(center, rad * 0.56, 0.0, TAU, 18, iron, 2.0, true)
	c.draw_arc(center, rad + 1.0, 0.0, TAU, 22, trim_c.lightened(0.22), 2.5, true)


func _draw_wall_torch(c: CanvasItem, pos: Vector2, flame_c: Color, seed_i: int) -> void:
	var fl: float = sin(_time_sec * 13.0 + float(seed_i) * 2.1)
	var fl2: float = cos(_time_sec * 18.5 + float(seed_i) * 1.3)
	# Warm radial light pool on surrounding bricks
	c.draw_circle(pos + Vector2(0.0, -10.0), 34.0 + fl * 3.0, Color(flame_c.r, flame_c.g, flame_c.b, 0.22))
	# Wrought-iron bracket & sconce cup
	c.draw_rect(Rect2(pos.x - 3.0, pos.y - 2.0, 6.0, 16.0), Color("#2A2D36"))
	c.draw_rect(Rect2(pos.x - 6.0, pos.y - 5.0, 12.0, 5.0), Color("#424652"))
	# Layered flickering flame tongue
	var tip := pos + Vector2(fl * 2.8, -22.0 + fl2 * 2.5)
	var outer := PackedVector2Array([
		pos + Vector2(-5.5, -5.0),
		pos + Vector2(5.5, -5.0),
		tip,
	])
	c.draw_colored_polygon(outer, flame_c)
	var inner := PackedVector2Array([
		pos + Vector2(-3.0, -6.0),
		pos + Vector2(3.0, -6.0),
		pos + Vector2(fl * 1.6, -16.0 + fl2 * 1.5),
	])
	c.draw_colored_polygon(inner, Color("#FFF7BA"))


func _draw_heraldic_banner(c: CanvasItem, anchor: Vector2, heraldry: Dictionary, seed_i: int, side_sign: float) -> void:
	var primary: Color = heraldry["primary"]
	var secondary: Color = heraldry["secondary"]
	var trim: Color = heraldry["trim"]
	var bw: float = 24.0
	var bh: float = 58.0

	# Iron crossbar & golden finials
	c.draw_line(anchor - Vector2(bw * 0.65, 0.0), anchor + Vector2(bw * 0.65, 0.0), Color("#3A3D4A"), 3.0)
	c.draw_circle(anchor - Vector2(bw * 0.65, 0.0), 3.0, trim)
	c.draw_circle(anchor + Vector2(bw * 0.65, 0.0), 3.0, trim)

	# Smooth multi-segment wind wave sway
	var wind_amp: float = 4.5 + 3.0 * sin(_time_sec * 1.4 + float(seed_i))
	var w1: float = sin(_time_sec * 3.8 + float(seed_i) * 1.3) * wind_amp * 0.45 * side_sign
	var w2: float = sin(_time_sec * 3.8 - 0.9 + float(seed_i) * 1.3) * wind_amp * side_sign

	var poly := PackedVector2Array([
		anchor + Vector2(-bw * 0.5, 2.0),
		anchor + Vector2(bw * 0.5, 2.0),
		anchor + Vector2(bw * 0.5 + w1, bh * 0.52),
		anchor + Vector2(bw * 0.5 + w2, bh),
		anchor + Vector2(w2, bh - 12.0), # swallowtail notch
		anchor + Vector2(-bw * 0.5 + w2, bh),
		anchor + Vector2(-bw * 0.5 + w1, bh * 0.52),
	])
	c.draw_colored_polygon(poly, primary)
	var border_loop: PackedVector2Array = poly.duplicate()
	border_loop.append(poly[0])
	c.draw_polyline(border_loop, trim, 1.8, true)

	# Bespoke stylized golden heraldic crest emblem matching player's chosen Heraldry!
	var em_pos: Vector2 = anchor + Vector2(w1 * 0.65, bh * 0.40)
	var emblem: String = String(heraldry.get("emblem", "lion"))
	match emblem:
		"crown":
			var cr := PackedVector2Array([
				em_pos + Vector2(-7.0, 4.0),
				em_pos + Vector2(-8.0, -4.0),
				em_pos + Vector2(-3.0, 0.0),
				em_pos + Vector2(0.0, -7.0),
				em_pos + Vector2(3.0, 0.0),
				em_pos + Vector2(8.0, -4.0),
				em_pos + Vector2(7.0, 4.0),
			])
			c.draw_colored_polygon(cr, secondary)
		"phoenix":
			var ph := PackedVector2Array([
				em_pos + Vector2(0.0, -8.0),
				em_pos + Vector2(9.0, -2.0),
				em_pos + Vector2(3.0, 2.0),
				em_pos + Vector2(0.0, 9.0),
				em_pos + Vector2(-3.0, 2.0),
				em_pos + Vector2(-9.0, -2.0),
			])
			c.draw_colored_polygon(ph, secondary)
		"dragon":
			var dr := PackedVector2Array([
				em_pos + Vector2(-8.0, -5.0),
				em_pos + Vector2(0.0, -2.0),
				em_pos + Vector2(8.0, -5.0),
				em_pos + Vector2(5.0, 4.0),
				em_pos + Vector2(0.0, 8.0),
				em_pos + Vector2(-5.0, 4.0),
			])
			c.draw_colored_polygon(dr, secondary)
		"stag":
			c.draw_circle(em_pos + Vector2(0.0, 2.0), 4.5, secondary)
			c.draw_line(em_pos + Vector2(-2.0, -2.0), em_pos + Vector2(-7.0, -9.0), trim, 2.0)
			c.draw_line(em_pos + Vector2(2.0, -2.0), em_pos + Vector2(7.0, -9.0), trim, 2.0)
			c.draw_line(em_pos + Vector2(-5.0, -6.0), em_pos + Vector2(-2.0, -8.0), trim, 1.5)
			c.draw_line(em_pos + Vector2(5.0, -6.0), em_pos + Vector2(2.0, -8.0), trim, 1.5)
		"griffin":
			var gr := PackedVector2Array([
				em_pos + Vector2(-8.0, -3.0),
				em_pos + Vector2(0.0, -8.0),
				em_pos + Vector2(8.0, -3.0),
				em_pos + Vector2(0.0, 7.0),
			])
			c.draw_colored_polygon(gr, secondary)
			c.draw_circle(em_pos, 2.5, primary)
		_:
			# Crimson Lion royal shield & mane
			c.draw_circle(em_pos, 6.4, secondary)
			c.draw_circle(em_pos, 3.2, primary.lightened(0.20))
			c.draw_circle(em_pos + Vector2(0.0, -5.5), 2.2, trim)


func _draw_battlement_balcony(c: CanvasItem, cx: float, sy_top: float, era: Dictionary, trim_c: Color, _roof_c: Color, st: int) -> void:
	var hw: float = TOWER_HALF_W + 22.0
	var stone_lo: Color = era["stone_lo"]
	var stone_hi: Color = era["stone_hi"]

	# Carved stepped stone corbels supporting overhanging walkway
	var corbel_y: float = sy_top + ROW_H
	for kx in range(-int(hw) + 10, int(hw) - 8, 26):
		var c_x: float = cx + float(kx)
		var corbel := PackedVector2Array([
			Vector2(c_x - 6.0, corbel_y),
			Vector2(c_x + 6.0, corbel_y),
			Vector2(c_x + 3.0, corbel_y + 13.0),
			Vector2(c_x - 3.0, corbel_y + 13.0),
		])
		c.draw_colored_polygon(corbel, stone_lo)

	# Crenellated merlons crowning the balcony rim
	for mx in range(-int(hw) + 6, int(hw) - 10, 26):
		var r_m := Rect2(cx + float(mx), sy_top - 11.0, 16.0, 12.0)
		c.draw_rect(r_m, trim_c)
		c.draw_rect(Rect2(r_m.position, Vector2(r_m.size.x, 3.0)), stone_hi)

	# Carved Stone Gargoyles jutting from balcony flanks in gothic/dark/astral eras!
	if bool(era["has_gargoyles"]) or st % 15 == 14:
		for side in [-1.0, 1.0]:
			var gp := Vector2(cx + side * (hw + 2.0), sy_top + 6.0)
			var garg := PackedVector2Array([
				gp,
				gp + Vector2(side * 22.0, -5.0),
				gp + Vector2(side * 26.0, 2.0),
				gp + Vector2(side * 12.0, 9.0),
				gp + Vector2(0.0, 10.0),
			])
			c.draw_colored_polygon(garg, stone_lo.darkened(0.15))
			# Wing fin & glowing eye
			var wing := PackedVector2Array([
				gp + Vector2(side * 4.0, -2.0),
				gp + Vector2(side * 16.0, -14.0),
				gp + Vector2(side * 15.0, -2.0),
			])
			c.draw_colored_polygon(wing, stone_lo)
			c.draw_circle(gp + Vector2(side * 20.0, -2.0), 1.8, era["torch_color"])


func _draw_bartizan_turret(c: CanvasItem, pos: Vector2, era: Dictionary, roof_c: Color, trim_c: Color, heraldry: Dictionary, side: float) -> void:
	var tw: float = 22.0
	var th: float = 42.0
	# Tapered stone support cone under turret
	var cone := PackedVector2Array([
		pos + Vector2(-tw, th * 0.5),
		pos + Vector2(tw, th * 0.5),
		pos + Vector2(-side * 8.0, th * 0.5 + 28.0),
	])
	c.draw_colored_polygon(cone, era["stone_lo"])
	# Cylindrical turret drum
	c.draw_rect(Rect2(pos.x - tw, pos.y - th * 0.5, tw * 2.0, th), era["stone_base"])
	c.draw_rect(Rect2(pos.x - tw, pos.y - th * 0.5, tw * 0.85, th), Color(1.0, 0.98, 0.90, 0.14))
	c.draw_rect(Rect2(pos.x + tw * 0.25, pos.y - th * 0.5, tw * 0.75, th), Color(0.04, 0.06, 0.12, 0.30))
	c.draw_rect(Rect2(pos.x - tw - 2.0, pos.y - th * 0.5 - 3.0, tw * 2.0 + 4.0, 5.0), trim_c)
	# Glowing miniature slit window
	c.draw_rect(Rect2(pos.x - 3.0, pos.y - 8.0, 6.0, 16.0), era["window_tint"])
	# Steep conical tiled spire roof!
	var roof_tip := pos + Vector2(0.0, -th * 0.5 - 48.0)
	var roof := PackedVector2Array([
		pos + Vector2(-tw - 5.0, -th * 0.5 - 2.0),
		pos + Vector2(tw + 5.0, -th * 0.5 - 2.0),
		roof_tip,
	])
	c.draw_colored_polygon(roof, roof_c)
	var roof_hi := PackedVector2Array([
		pos + Vector2(-tw - 5.0, -th * 0.5 - 2.0),
		pos + Vector2(-2.0, -th * 0.5 - 2.0),
		roof_tip,
	])
	c.draw_colored_polygon(roof_hi, roof_c.lightened(0.24))
	# Spire finial & fluttering miniature pennant
	c.draw_line(roof_tip, roof_tip + Vector2(0.0, -16.0), trim_c, 2.0)
	var wave: float = sin(_time_sec * 5.2 + pos.x * 0.05) * 4.0
	var flag := PackedVector2Array([
		roof_tip + Vector2(0.0, -15.0),
		roof_tip + Vector2(18.0, -11.0 + wave),
		roof_tip + Vector2(0.0, -6.0),
	])
	c.draw_colored_polygon(flag, heraldry["primary"])


func _draw_climbing_ivy(c: CanvasItem, cx: float, sy_top: float, sy_bot: float, st: int) -> void:
	var side: float = -1.0 if (st % 2 == 0) else 1.0
	var start_x: float = cx + side * (TOWER_HALF_W - 22.0)
	var pts := PackedVector2Array()
	for i in range(6):
		var f: float = float(i) / 5.0
		var vx: float = start_x - side * sin(f * PI * 1.4 + float(st)) * 22.0
		var vy: float = lerpf(sy_top + 6.0, sy_bot - 4.0, f)
		pts.append(Vector2(vx, vy))
		c.draw_circle(Vector2(vx - 5.0, vy + 2.0), 4.2, Color("#3E7C38"))
		c.draw_circle(Vector2(vx + 5.0, vy - 2.0), 3.6, Color("#5AA348"))
	c.draw_polyline(pts, Color("#2A5727"), 2.2, true)


# ==============================================================================
# LAYER 8: CELESTIAL HALOS & 6,000m REALM LOOP GATEWAY VEIL RINGS
# ==============================================================================

func _draw_celestial_halos(c: CanvasItem, cx: float, min_row: int, max_row: int, front_half: bool) -> void:
	var min_st: int = maxi(0, min_row / TowerEras.COURSES_PER_STORY)
	var max_st: int = max_row / TowerEras.COURSES_PER_STORY
	for st in range(min_st, max_st + 1):
		if st % 6 != 3:
			continue
		var row_mid: int = st * TowerEras.COURSES_PER_STORY + 2
		var era: Dictionary = _get_era_for_row(row_mid)
		if not bool(era["has_halo_rings"]):
			continue
		var sy: float = _world_y_to_screen_y(float(row_mid) * ROW_H)
		var ring_c: Color = era["accent"]
		var rx: float = TOWER_HALF_W + 46.0
		var ry: float = 24.0
		var pts := PackedVector2Array()
		var a_start: float = 0.0 if front_half else PI
		var a_end: float = PI if front_half else TAU
		var segs: int = 24
		for i in range(segs + 1):
			var a: float = lerpf(a_start, a_end, float(i) / float(segs))
			pts.append(Vector2(cx + cos(a) * rx, sy + sin(a) * ry))
		c.draw_polyline(pts, Color(ring_c.r, ring_c.g, ring_c.b, 0.72 if front_half else 0.34), 3.2, true)
		# Orbiting glowing star gem along ring
		var gem_a: float = fposmod(_time_sec * 1.1 + float(st) * 0.9, TAU)
		var is_front_gem: bool = gem_a < PI
		if is_front_gem == front_half:
			var gp := Vector2(cx + cos(gem_a) * rx, sy + sin(gem_a) * ry)
			c.draw_circle(gp, 7.5, Color(ring_c.r, ring_c.g, ring_c.b, 0.35))
			c.draw_circle(gp, 3.8, Color("#FFFFFF"))


func _draw_realm_veil_rings(c: CanvasItem, cx: float, min_row: int, max_row: int) -> void:
	var rows_per_loop: int = int(round(TowerEras.LOOP_ALTITUDE_M / TowerEras.METERS_PER_COURSE))
	var first_loop_idx: int = maxi(1, min_row / rows_per_loop)
	var last_loop_idx: int = (max_row / rows_per_loop) + 1
	for li in range(first_loop_idx, last_loop_idx + 1):
		var veil_row: int = li * rows_per_loop
		if veil_row < min_row - 2 or veil_row > max_row + 2:
			continue
		var sy: float = _world_y_to_screen_y(float(veil_row) * ROW_H)
		var pulse: float = 0.78 + 0.22 * sin(_time_sec * 3.5)
		c.draw_line(Vector2(0.0, sy), Vector2(size.x, sy), Color(1.0, 0.90, 0.55, 0.24 * pulse), 16.0)
		c.draw_line(Vector2(0.0, sy), Vector2(size.x, sy), Color(1.0, 0.96, 0.78, 0.65 * pulse), 3.0)
		# Monumental celestial portal archway framing the tower!
		c.draw_arc(Vector2(cx, sy), TOWER_HALF_W + 68.0, 0.0, TAU, 48, Color(1.0, 0.88, 0.45, 0.78 * pulse), 5.0, true)
		c.draw_arc(Vector2(cx, sy), TOWER_HALF_W + 82.0, 0.0, TAU, 48, Color(0.55, 0.95, 1.0, 0.42 * pulse), 2.5, true)
		var lbl: String = "✦ REALM %s CELESTIAL VEIL ✦" % NumberFormatter.to_roman(li + 1)
		c.draw_string(ThemeDB.fallback_font, Vector2(cx - 125.0, sy - 14.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, 250.0, 13, Color("#FFF4B8"))


# ==============================================================================
# LAYER 9: LIVING CONSTRUCTION SITE (SCAFFOLDING, CRANE & ANIMATED WORKERS)
# ==============================================================================

func _draw_construction_site(c: CanvasItem, cx: float, top_sy: float, top_courses: int) -> void:
	var hw: float = _row_half_width(top_courses) + 16.0
	var wood_dark := Color("#5A3A22")
	var wood_mid := Color("#8C5D34")
	var wood_hi := Color("#B8824D")
	var rope_c := Color("#D8BE8C")

	# 1. Timber Scaffolding Poles, Diagonal Braces & Plank Walkways wrapping top 2 courses
	var sc_top: float = top_sy - ROW_H - 10.0
	var sc_bot: float = top_sy + ROW_H * 1.9
	for side in [-1.0, 1.0]:
		var sx_in: float = cx + side * (hw - 4.0)
		var sx_out: float = cx + side * (hw + 22.0)
		# Vertical timber masts
		c.draw_line(Vector2(sx_in, sc_top), Vector2(sx_in, sc_bot), wood_dark, 4.5)
		c.draw_line(Vector2(sx_out, sc_top + 6.0), Vector2(sx_out, sc_bot), wood_mid, 4.0)
		# Diagonal X-bracing
		c.draw_line(Vector2(sx_in, sc_top + 10.0), Vector2(sx_out, sc_bot - 6.0), wood_dark, 2.2)
		c.draw_line(Vector2(sx_out, sc_top + 10.0), Vector2(sx_in, sc_bot - 6.0), wood_dark, 2.2)
		# Horizontal plank platforms
		c.draw_rect(Rect2(minf(sx_in, sx_out) - 4.0, top_sy + 1.0, 34.0, 6.0), wood_hi)
		c.draw_rect(Rect2(minf(sx_in, sx_out) - 4.0, top_sy + ROW_H + 1.0, 34.0, 6.0), wood_mid)

	# Front safety handrail rope & walkway beam across top rim
	c.draw_rect(Rect2(cx - hw - 18.0, top_sy + 2.0, (hw + 18.0) * 2.0, 5.0), Color(wood_hi.r, wood_hi.g, wood_hi.b, 0.78))
	c.draw_line(Vector2(cx - hw - 14.0, top_sy - 16.0), Vector2(cx + hw + 14.0, top_sy - 16.0), Color(rope_c.r, rope_c.g, rope_c.b, 0.55), 1.8)

	# 2. Animated Medieval Treadwheel Crane atop the working rim!
	var crane_count: int = 1 if demo_mode else maxi(1, mini(2, 1 + (1 if GameState.get_builder_level("crane") >= 3 else 0)))
	for ci in range(crane_count):
		var side: float = -1.0 if ci == 0 else 1.0
		var base_pt := Vector2(cx + side * (hw - 26.0), top_sy - ROW_H + 2.0)
		var mast_top := base_pt + Vector2(0.0, -76.0)
		var swing_x: float = (-side) * (95.0 + _crane_swing * 68.0 * (-side))
		var jib_tip := mast_top + Vector2(swing_x, -26.0 + sin(_time_sec * 2.0 + float(ci)) * 5.0)

		# Heavy timber crane mast & strut
		c.draw_line(base_pt, mast_top, wood_dark, 7.0)
		c.draw_line(base_pt + Vector2(side * 2.0, 0.0), mast_top + Vector2(side * 2.0, 0.0), wood_hi, 2.0)
		c.draw_line(base_pt + Vector2(0.0, -24.0), jib_tip.lerp(mast_top, 0.42), wood_mid, 5.0)
		# Angled jib boom
		c.draw_line(mast_top + Vector2(0.0, 8.0), jib_tip, wood_mid, 5.5)
		c.draw_line(mast_top, jib_tip, rope_c, 2.0)

		# Rotating wooden Treadwheel drum at crane base
		var wheel_c := base_pt + Vector2(side * 12.0, -16.0)
		c.draw_arc(wheel_c, 15.0, 0.0, TAU, 16, wood_hi, 3.0, true)
		var w_ang: float = _time_sec * 2.4 * (-side)
		for sp in range(4):
			var sa: float = w_ang + float(sp) * (PI * 0.5)
			c.draw_line(wheel_c - Vector2(cos(sa), sin(sa)) * 14.0, wheel_c + Vector2(cos(sa), sin(sa)) * 14.0, wood_dark, 2.0)

		# Pulley, taut hoist rope & dangling carved stone block!
		c.draw_circle(jib_tip, 4.5, Color("#565D6D"))
		var sway: float = sin(_time_sec * 3.1 + float(ci) * 1.5) * 6.0
		var hook_pt := jib_tip + Vector2(sway, _crane_rope_len)
		c.draw_line(jib_tip, hook_pt, rope_c, 1.8)
		# Hanging carved stone brick from current era!
		var era_idx: int = int(_get_era_for_row(top_courses)["index"])
		var b_rect := Rect2(hook_pt.x - 18.0, hook_pt.y, 36.0, 17.0)
		c.draw_texture_rect_region(_brick_atlas, b_rect, TowerArtBuilder.get_brick_region(era_idx, ci), Color.WHITE)
		c.draw_line(hook_pt, hook_pt + Vector2(-14.0, 6.0), rope_c, 1.4)
		c.draw_line(hook_pt, hook_pt + Vector2(14.0, 6.0), rope_c, 1.4)

	# 3. Visible Animated Unlocked Auto-Builders!
	var mason_lv: int = 2 if demo_mode else GameState.get_builder_level("mason")
	var hoist_lv: int = 0 if demo_mode else GameState.get_builder_level("hoist")
	var golem_lv: int = 0 if demo_mode else GameState.get_builder_level("golem")
	var griffin_lv: int = 0 if demo_mode else GameState.get_builder_level("griffin")
	var arcane_lv: int = 0 if demo_mode else GameState.get_builder_level("arcane")
	var dragon_lv: int = 0 if demo_mode else GameState.get_builder_level("dragon")
	var loom_lv: int = 0 if demo_mode else GameState.get_builder_level("loom")

	# Apprentice Masons walking & hammering along the top scaffolding!
	var vis_masons: int = mini(5, mason_lv)
	for mi in range(vis_masons):
		var walk: float = sin(_time_sec * (1.1 + float(mi) * 0.23) + float(mi) * 2.1)
		var mx: float = cx + walk * (hw - 20.0)
		var my: float = top_sy - 2.0
		var bob: float = absf(sin(_time_sec * 8.0 + float(mi))) * 2.5
		# Cloak body, head & hardhat
		c.draw_rect(Rect2(mx - 4.5, my - 12.0 - bob, 9.0, 11.0), Color("#365985") if mi % 2 == 0 else Color("#8C3B32"))
		c.draw_circle(Vector2(mx, my - 15.0 - bob), 4.0, Color("#F2C9A2"))
		c.draw_arc(Vector2(mx, my - 16.0 - bob), 4.5, PI, TAU, 8, Color("#E8B948"), 2.4)
		# Swinging mason hammer!
		var ham_a: float = sin(_time_sec * 12.0 + float(mi) * 1.7) * 0.9 - 0.5
		var h_dir := Vector2(cos(ham_a), sin(ham_a)) * (1.0 if walk >= 0.0 else -1.0)
		var h_tip := Vector2(mx, my - 10.0 - bob) + h_dir * 10.0
		c.draw_line(Vector2(mx, my - 10.0 - bob), h_tip, wood_hi, 2.0)
		c.draw_circle(h_tip, 2.5, Color("#A8B4C4"))

	# Steam Mortar Hoists riding brass side rails with puffing white steam!
	if hoist_lv > 0:
		for hi in range(mini(2, 1 + hoist_lv / 5)):
			var side: float = 1.0 if hi == 0 else -1.0
			var rx: float = cx + side * (hw + 26.0)
			c.draw_line(Vector2(rx, top_sy - 30.0), Vector2(rx, top_sy + 140.0), Color("#9E773C"), 3.0)
			var lift_p: float = sin(_time_sec * 2.1 + float(hi) * PI) * 0.5 + 0.5
			var ly: float = lerpf(top_sy + 110.0, top_sy - 6.0, lift_p)
			c.draw_rect(Rect2(rx - 12.0, ly, 24.0, 14.0), Color("#D49B42"))
			c.draw_rect(Rect2(rx - 9.0, ly - 10.0, 18.0, 10.0), Color("#9CA3AE"))
			# Puffing steam cloud
			var st_p: float = fposmod(_time_sec * 1.8 + float(hi) * 0.5, 1.0)
			c.draw_circle(Vector2(rx + side * (10.0 + st_p * 16.0), ly - st_p * 26.0), 5.0 + st_p * 7.0, Color(0.92, 0.96, 1.0, (1.0 - st_p) * 0.55))

	# Stone Golems standing boldly on flank platforms with glowing runes!
	if golem_lv > 0:
		for gi in range(mini(2, 1 + golem_lv / 5)):
			var side: float = -1.0 if gi == 0 else 1.0
			var gp := Vector2(cx + side * (hw + 8.0), top_sy - 14.0)
			var lift: float = sin(_time_sec * 3.4 + float(gi)) * 4.0
			c.draw_rect(Rect2(gp.x - 11.0, gp.y - 22.0, 22.0, 22.0), Color("#635E5A"))
			c.draw_rect(Rect2(gp.x - 8.0, gp.y - 31.0, 16.0, 10.0), Color("#7A746E"))
			# Glowing runic eyes & chest sigil
			c.draw_circle(gp + Vector2(-3.0, -26.0), 1.8, Color("#5EFFDF"))
			c.draw_circle(gp + Vector2(3.0, -26.0), 1.8, Color("#5EFFDF"))
			c.draw_circle(gp + Vector2(0.0, -12.0), 3.5, Color("#FFB840"))
			# Overhead hoisted boulder
			c.draw_rect(Rect2(gp.x - 13.0, gp.y - 44.0 - lift, 26.0, 11.0), Color("#A69F92"))

	# Sky-Griffin Carriers swooping gracefully across the upper sky!
	if griffin_lv > 0:
		for fi in range(mini(3, 1 + griffin_lv / 4)):
			var phase: float = _time_sec * (0.95 + float(fi) * 0.18) + float(fi) * 2.2
			var gx: float = cx + sin(phase) * (hw + 125.0)
			var gy: float = top_sy - 108.0 - float(fi) * 28.0 + cos(phase * 2.0) * 18.0
			var dir_x: float = 1.0 if cos(phase) >= 0.0 else -1.0
			var wing_y: float = sin(_time_sec * 11.0 + float(fi)) * 13.0
			var body_c := Color("#D9A64C")
			c.draw_circle(Vector2(gx, gy), 7.5, body_c)
			c.draw_circle(Vector2(gx + dir_x * 9.0, gy - 3.0), 5.0, Color("#FFF3D6"))
			# Sweeping eagle wings
			var w1 := PackedVector2Array([Vector2(gx, gy - 2.0), Vector2(gx - dir_x * 20.0, gy - 14.0 - wing_y), Vector2(gx - dir_x * 6.0, gy + 3.0)])
			var w2 := PackedVector2Array([Vector2(gx, gy - 2.0), Vector2(gx + dir_x * 16.0, gy - 16.0 - wing_y), Vector2(gx + dir_x * 4.0, gy + 3.0)])
			c.draw_colored_polygon(w1, Color("#F2C96B"))
			c.draw_colored_polygon(w2, Color("#B58030"))
			# Carried stone block in talons
			c.draw_rect(Rect2(gx - 7.0, gy + 7.0, 14.0, 7.0), Color("#E3D9C4"))

	# Arcane Architects: orbiting luminescent cyan wizard rune circles!
	if arcane_lv > 0:
		for ai in range(mini(3, 1 + arcane_lv / 4)):
			var ang: float = _time_sec * 1.6 + float(ai) * (TAU / 3.0)
			var ap := Vector2(cx + cos(ang) * (hw + 52.0), top_sy - 56.0 + sin(ang) * 24.0)
			c.draw_circle(ap, 14.0, Color(0.28, 0.96, 0.88, 0.20))
			c.draw_arc(ap, 13.0, 0.0, TAU, 16, Color("#5EFFEA"), 2.0, true)
			# Rotating inscribed triangle
			var tri := PackedVector2Array()
			for k in range(3):
				var ta: float = _time_sec * 2.8 + float(k) * (TAU / 3.0)
				tri.append(ap + Vector2(cos(ta), sin(ta)) * 11.0)
			tri.append(tri[0])
			c.draw_polyline(tri, Color("#B8FFF6"), 1.5, true)
			# Arcane beam linking sigil to active brick slot
			c.draw_line(ap, _next_slot_screen_pos, Color(0.38, 1.0, 0.90, 0.24), 2.0, true)

	# Celestial Dragons circling majestically around the spire!
	if dragon_lv > 0:
		for di in range(mini(2, 1 + dragon_lv / 5)):
			var dp: float = _time_sec * 0.85 + float(di) * PI
			var d_pts := PackedVector2Array()
			for seg in range(9):
				var t_seg: float = dp - float(seg) * 0.16
				var sx: float = cx + cos(t_seg) * (hw + 145.0)
				var sy: float = top_sy - 145.0 - float(di) * 34.0 + sin(t_seg * 2.0) * 32.0
				d_pts.append(Vector2(sx, sy))
			for seg in range(d_pts.size() - 1, 0, -1):
				var r_seg: float = lerpf(8.5, 2.5, float(seg) / float(d_pts.size()))
				var sc: Color = Color("#D67DFF").lerp(Color("#FFE066"), 1.0 - float(seg) / float(d_pts.size()))
				c.draw_circle(d_pts[seg], r_seg, sc)
			# Dragon head, horns & glowing stardust wings
			var head: Vector2 = d_pts[0]
			var wing_f: float = sin(_time_sec * 9.0 + float(di)) * 18.0
			var dw := PackedVector2Array([head, head + Vector2(-28.0, -16.0 - wing_f), head + Vector2(-10.0, 8.0)])
			var dw2 := PackedVector2Array([head, head + Vector2(28.0, -16.0 - wing_f), head + Vector2(10.0, 8.0)])
			c.draw_colored_polygon(dw, Color(0.88, 0.56, 1.0, 0.72))
			c.draw_colored_polygon(dw2, Color(1.0, 0.84, 0.45, 0.72))
			c.draw_circle(head, 9.0, Color("#FFE680"))
			c.draw_circle(head, 16.0, Color(1.0, 0.86, 0.45, 0.25))

	# Aether Singularity Loom: grand celestial astrolabe rings crowning the working sky!
	if loom_lv > 0:
		var lc := Vector2(cx, top_sy - 160.0)
		var pulse: float = 0.8 + 0.2 * sin(_time_sec * 4.0)
		c.draw_circle(lc, 34.0 * pulse, Color(1.0, 0.55, 0.90, 0.22))
		c.draw_arc(lc, 46.0, _time_sec * 1.4, _time_sec * 1.4 + PI * 1.6, 32, Color("#FFE278"), 3.0, true)
		c.draw_arc(lc, 60.0, -_time_sec * 1.1, -_time_sec * 1.1 + PI * 1.4, 32, Color("#70F5FF"), 2.4, true)
		c.draw_arc(lc, 74.0, _time_sec * 0.7, _time_sec * 0.7 + PI * 1.5, 32, Color("#FF80E2"), 2.0, true)
		c.draw_circle(lc, 11.0, Color("#FFFFFF"))
		c.draw_line(lc, Vector2(cx, top_sy - 12.0), Color(1.0, 0.90, 0.65, 0.22), 6.0, true)


# ==============================================================================
# LAYER 10, 12 & 13: FLYING BRICKS, SKY TREASURES, PARTICLES & POPUPS
# ==============================================================================

func _draw_flying_bricks(c: CanvasItem) -> void:
	for fb in _flying_bricks:
		var t: float = clampf(float(fb["t"]), 0.0, 1.0)
		# Smooth ease-out quadratic Bezier arc
		var e: float = 1.0 - pow(1.0 - t, 2.2)
		var p0: Vector2 = fb["p0"]
		var p1: Vector2 = fb["p1"]
		var p2: Vector2 = fb["p2"]
		var pos: Vector2 = p0.lerp(p1, e).lerp(p1.lerp(p2, e), e)
		var scale_f: float = lerpf(0.76, 1.04, sin(e * PI * 0.75))
		var bw: float = 42.0 * scale_f
		var bh: float = ROW_H * scale_f
		var rect := Rect2(pos.x - bw * 0.5, pos.y - bh * 0.5, bw, bh)
		var mod: Color = Color("#FFF0A0") if bool(fb["golden"]) else Color.WHITE
		if bool(fb["golden"]):
			c.draw_circle(pos, 26.0, Color(1.0, 0.84, 0.28, 0.30 * (1.0 - t * 0.4)))
		c.draw_texture_rect_region(_brick_atlas, rect, TowerArtBuilder.get_brick_region(int(fb["era"]), int(fb["variant"])), mod)


func _draw_sky_treasures(c: CanvasItem) -> void:
	for i in range(_sky_treasures.size()):
		var tr: Dictionary = _sky_treasures[i]
		var p: Vector2 = tr["pos"]
		var kind: String = String(tr["kind"])
		var hovered: bool = (i == _hovered_treasure_idx)
		var pulse: float = 0.75 + 0.25 * sin(_time_sec * 6.5)

		# Golden beckoning halo
		c.draw_circle(p, (42.0 if hovered else 34.0) * pulse, Color(1.0, 0.86, 0.32, 0.34 if hovered else 0.20))
		if hovered:
			c.draw_arc(p, 38.0, 0.0, TAU, 28, Color("#FFF4B0"), 2.6, true)

		if kind == "balloon":
			# Ornate crimson & gold Royal Tax Hot-Air Balloon
			c.draw_circle(p + Vector2(0.0, -8.0), 21.0, Color("#C92A38"))
			c.draw_circle(p + Vector2(-4.0, -10.0), 14.0, Color("#F5BE3F"))
			c.draw_arc(p + Vector2(0.0, -8.0), 21.0, 0.0, TAU, 20, Color("#FFE285"), 2.2, true)
			c.draw_line(p + Vector2(-9.0, 10.0), p + Vector2(-6.0, 22.0), Color("#E0C690"), 1.6)
			c.draw_line(p + Vector2(9.0, 10.0), p + Vector2(6.0, 22.0), Color("#E0C690"), 1.6)
			c.draw_rect(Rect2(p.x - 9.0, p.y + 21.0, 18.0, 11.0), Color("#8B5B2E"))
			c.draw_rect(Rect2(p.x - 9.0, p.y + 21.0, 18.0, 3.0), Color("#FFD84D"))
		elif kind == "airship":
			# Gilded Medieval Merchant Airship
			var dir: float = 1.0 if float(tr["vx"]) >= 0.0 else -1.0
			var hull := PackedVector2Array([
				p + Vector2(-32.0 * dir, -6.0),
				p + Vector2(0.0, -20.0),
				p + Vector2(34.0 * dir, -6.0),
				p + Vector2(0.0, 8.0),
			])
			c.draw_colored_polygon(hull, Color("#3465A4"))
			c.draw_polyline(hull, Color("#FFD85C"), 2.2, true)
			c.draw_rect(Rect2(p.x - 14.0, p.y + 12.0, 28.0, 10.0), Color("#7D4E26"))
			c.draw_line(p + Vector2(-10.0, 4.0), p + Vector2(-10.0, 12.0), Color("#D8C090"), 1.5)
			c.draw_line(p + Vector2(10.0, 4.0), p + Vector2(10.0, 12.0), Color("#D8C090"), 1.5)
		else:
			# Starlight Golden Comet!
			var dir_c: Vector2 = Vector2(-1.0 if float(tr["vx"]) >= 0.0 else 1.0, 0.0)
			for k in range(1, 6):
				var tp: Vector2 = p + dir_c * float(k) * 14.0
				c.draw_circle(tp, 14.0 - float(k) * 2.1, Color(1.0, 0.85, 0.35, 0.45 - float(k) * 0.07))
			c.draw_circle(p, 14.0, Color("#FFE259"))
			c.draw_circle(p, 8.0, Color("#FFFFFF"))

		c.draw_string(ThemeDB.fallback_font, p + Vector2(-36.0, -34.0), "CLICK!", HORIZONTAL_ALIGNMENT_CENTER, 72.0, 11, Color("#FFF4B8"))


func _draw_particles(c: CanvasItem) -> void:
	for p in _particles:
		var frac: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var inv: float = 1.0 - frac
		var kind: String = String(p["kind"])
		var col: Color = p["col"]
		var pos: Vector2 = p["pos"]
		if kind == "ring":
			var r: float = float(p["size"]) * (0.15 + 0.85 * (1.0 - pow(inv, 2.0)))
			c.draw_arc(pos, r, 0.0, TAU, 36, Color(col.r, col.g, col.b, inv * 0.82), 4.0 * inv + 1.0, true)
		elif kind == "spark":
			c.draw_circle(pos, float(p["size"]) * inv, Color(col.r, col.g, col.b, inv))
		else:
			c.draw_circle(pos, float(p["size"]) * (0.65 + frac * 0.9), Color(col.r, col.g, col.b, inv * 0.55))


func _draw_popups(c: CanvasItem) -> void:
	var font: Font = ThemeDB.fallback_font
	for pop in _popups:
		var frac: float = clampf(float(pop["life"]) / float(pop["max_life"]), 0.0, 1.0)
		var alpha: float = clampf((1.0 - frac) * 1.45, 0.0, 1.0)
		var pos: Vector2 = pop["pos"]
		var txt: String = String(pop["text"])
		var fsz: int = int(pop["font_size"])
		var col: Color = pop["col"]
		c.draw_string(font, pos + Vector2(-150.0, 2.0), txt, HORIZONTAL_ALIGNMENT_CENTER, 300.0, fsz, Color(0.0, 0.0, 0.0, alpha * 0.72))
		c.draw_string(font, pos + Vector2(-150.0, 0.0), txt, HORIZONTAL_ALIGNMENT_CENTER, 300.0, fsz, Color(col.r, col.g, col.b, alpha))


class _TowerCanvas extends Control:
	var owner_renderer: TowerRenderer

	func _draw() -> void:
		if owner_renderer != null:
			owner_renderer.draw_scene(self)
