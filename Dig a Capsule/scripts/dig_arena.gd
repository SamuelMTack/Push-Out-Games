class_name DigArena
extends Control
## Real-time 2D Flat-View Physics Digging Engine for Dig a Capsule.
## Handles the spring-damper physics shovel, destructible cross-section terrain rendering,
## falling loose sand, physical dirt clods, tumbling boulders, 6 levels of bouncing coins,
## 10 buried physical treasure capsules, seismic radar, Shockwave Slam, and Main Menu live demo.

signal depth_changed(current_depth_m: float, stratum_name: String, stratum_accent: Color)
signal shockwave_charge_changed(charge_ratio: float)
signal streak_changed(streak: int, mult: float)
signal capsule_freed(capsule_index: int)
signal capsule_opened(capsule_index: int, depth_m: float)
signal status_hint(message: String, accent: Color)
signal shaft_rebuilt()

const CAPSULE_STATE_BURIED := 0
const CAPSULE_STATE_FREE := 1
const CAPSULE_STATE_COLLECTED := 2

const GRAVITY_CLOD := 760.0
const GRAVITY_COIN := 700.0
const GRAVITY_BOULDER := 820.0
const GRAVITY_CAPSULE := 660.0

const SURFACE_TOP_Y := -155.0
const SHADER_PATH := "res://shaders/earth_sky_backdrop.gdshader"

@export var demo_mode: bool = false

var terrain := DigTerrain.new()
var shaft_seed: int = 1

# Camera & coordinate mapping
var _cam_y: float = -45.0
var _cam_target_y: float = -45.0
var _manual_scroll_hold: float = 0.0
var _world_scale: float = 1.0
var _world_origin_x: float = 0.0

# Physics Shovel state
var shovel_pos: Vector2 = Vector2(384.0, -34.0)
var shovel_vel: Vector2 = Vector2.ZERO
var shovel_angle: float = PI * 0.5
var shovel_ang_vel: float = 0.0
var _shovel_recoil: Vector2 = Vector2.ZERO
var _shovel_dig_kick: float = 0.0
var _dig_cooldown: float = 0.0
var _shovel_trail: Array[Vector2] = []

# Input state
var _mouse_screen: Vector2 = Vector2(400.0, 260.0)
var _mouse_inside: bool = false
var _left_held: bool = false
var _kb_move: Vector2 = Vector2.ZERO

# World physics entities
var _clods: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _floats: Array[Dictionary] = []
var _boulders: Array[Dictionary] = []
var _coins: Array[Dictionary] = []
var _capsules: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _clouds: Array[Dictionary] = []
var _flowers: Array[Dictionary] = []

# Gameplay meters & timers
var _time_sec: float = 0.0
var shockwave_charge: float = 0.35
var _radar_pulse_timer: float = 0.0
var _coin_streak: int = 0
var _streak_timer: float = 0.0
var _shake_amp: float = 0.0
var _shake_offset: Vector2 = Vector2.ZERO
var _clink_hint_cooldown: float = 0.0
var _sand_sfx_cooldown: float = 0.0
var _last_reported_depth: float = -1.0
var _last_reported_stratum: String = ""
var _paused_for_modal: bool = false

# Demo AI state (for Main Menu animated cutaway)
var _demo_target: Vector2 = Vector2(384.0, 90.0)
var _demo_retarget_t: float = 0.0
var _demo_reset_t: float = 0.0

var _backdrop_rect: ColorRect
var _backdrop_mat: ShaderMaterial
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP if not demo_mode else Control.MOUSE_FILTER_IGNORE
	_build_backdrop()
	_init_surface_scenery()
	start_fresh_shaft(Time.get_ticks_msec() & 0x7FFFFFFF)


func _build_backdrop() -> void:
	_backdrop_rect = ColorRect.new()
	_backdrop_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop_rect.color = Color("#1B1411")
	if ResourceLoader.exists(SHADER_PATH):
		var sh: Resource = ResourceLoader.load(SHADER_PATH)
		if sh is Shader:
			_backdrop_mat = ShaderMaterial.new()
			_backdrop_mat.shader = sh as Shader
			_backdrop_rect.material = _backdrop_mat
	add_child(_backdrop_rect)
	# Keep DigArena's custom _draw() painted ON TOP of the shader backdrop ColorRect.
	_backdrop_rect.show_behind_parent = true


func _init_surface_scenery() -> void:
	_clouds.clear()
	for i in range(6):
		_clouds.append({
			"x": float(i) * 145.0 + randf_range(-20.0, 25.0),
			"y": randf_range(-132.0, -70.0),
			"scale": randf_range(0.75, 1.35),
			"speed": randf_range(8.0, 18.0),
		})
	_flowers.clear()
	var f_colors: Array[Color] = [
		Color("#FFE066"),
		Color("#FF85A1"),
		Color("#FFFFFF"),
		Color("#8BE0FF"),
		Color("#FFA95E"),
	]
	for i in range(26):
		var fx: float = 24.0 + float(i) * 28.5 + randf_range(-8.0, 8.0)
		if absf(fx - 384.0) < 76.0:
			continue
		_flowers.append({
			"x": fx,
			"h": randf_range(7.0, 14.0),
			"col": f_colors[i % f_colors.size()],
			"phase": randf_range(0.0, TAU),
		})


func set_modal_paused(paused: bool) -> void:
	_paused_for_modal = paused
	if paused:
		_left_held = false


func start_fresh_shaft(seed_val: int = -1) -> void:
	shaft_seed = seed_val if seed_val >= 0 else int(Time.get_ticks_msec() & 0x7FFFFFFF)
	_rng.seed = shaft_seed
	terrain.generate_world(shaft_seed)

	_clods.clear()
	_sparks.clear()
	_floats.clear()
	_rings.clear()
	_shovel_trail.clear()

	shovel_pos = Vector2(DigTerrain.WORLD_W * 0.5, -24.0)
	shovel_vel = Vector2.ZERO
	shovel_angle = PI * 0.5
	shovel_ang_vel = 0.0
	_shovel_recoil = Vector2.ZERO
	_shovel_dig_kick = 0.0
	_cam_y = -138.0
	_cam_target_y = -138.0
	_manual_scroll_hold = 0.0
	_coin_streak = 0
	_streak_timer = 0.0
	shockwave_charge = 0.35 if not demo_mode else 0.0
	_radar_pulse_timer = 4.0 if not demo_mode else 0.0
	_demo_target = Vector2(DigTerrain.WORLD_W * 0.5, 64.0)
	_demo_retarget_t = 0.0
	_demo_reset_t = 0.0

	_populate_capsules()
	_populate_boulders()
	_populate_coins()

	shockwave_charge_changed.emit(shockwave_charge)
	streak_changed.emit(0, 1.0)
	shaft_rebuilt.emit()
	queue_redraw()


func _populate_capsules() -> void:
	_capsules.clear()
	var count: int = GameState.get_gallery_count()
	for i in range(count):
		var data: GalleryImageData = GameState.get_gallery_data(i)
		var depth_m: float = data.burial_depth_m
		var wy: float = DigTerrain.depth_m_to_world_y(depth_m)
		var wx: float
		if i == 0:
			# First capsule sits close to center-right or center-left so players find it quickly!
			wx = DigTerrain.WORLD_W * 0.5 + (_rng.randf_range(42.0, 118.0) * (1.0 if (_rng.randi() & 1) == 0 else -1.0))
		else:
			# Alternate gently left/right across the shaft with organic variety
			var side: float = -1.0 if (i % 2 == 1) else 1.0
			wx = clampf(
				DigTerrain.WORLD_W * 0.5 + side * _rng.randf_range(75.0, 265.0) + _rng.randf_range(-40.0, 40.0),
				92.0,
				DigTerrain.WORLD_W - 92.0
			)
		_capsules.append({
			"index": i,
			"pos": Vector2(wx, wy),
			"vel": Vector2.ZERO,
			"rot": _rng.randf_range(-0.35, 0.35),
			"ang_vel": 0.0,
			"radius": 21.0,
			"state": CAPSULE_STATE_BURIED,
			"uncover_ratio": 0.0,
			"scoop_hold": 0.0,
			"accent": data.accent_color,
			"title": data.image_title,
			"depth_m": depth_m,
			"pulse_phase": _rng.randf_range(0.0, TAU),
		})


func _populate_boulders() -> void:
	_boulders.clear()
	var target_count: int = 28
	var attempts: int = 0
	while _boulders.size() < target_count and attempts < 240:
		attempts += 1
		var depth_m: float = _rng.randf_range(14.0, 170.0)
		var wy: float = DigTerrain.depth_m_to_world_y(depth_m)
		var wx: float = _rng.randf_range(72.0, DigTerrain.WORLD_W - 72.0)
		var pos := Vector2(wx, wy)
		var rad: float = _rng.randf_range(17.0, 26.0)

		# Avoid blocking capsules or starter crater
		if pos.distance_to(Vector2(DigTerrain.WORLD_W * 0.5, 20.0)) < 110.0:
			continue
		var too_close: bool = false
		for cap in _capsules:
			if pos.distance_to(cap["pos"]) < rad + 52.0:
				too_close = true
				break
		if too_close:
			continue
		for b in _boulders:
			if pos.distance_to(b["pos"]) < rad + float(b["radius"]) + 28.0:
				too_close = true
				break
		if too_close:
			continue

		var s_info: Dictionary = DigTerrain.get_stratum_for_depth(depth_m)
		var hard: int = int(s_info["hardness"])
		var max_hp: float = float(s_info["hp"]) * 6.5
		var base_col: Color = (s_info["dark"] as Color).lerp(Color("#696C7A"), 0.42)
		var poly := PackedVector2Array()
		var verts: int = 9
		for v in range(verts):
			var ang: float = TAU * float(v) / float(verts)
			var r_v: float = rad * _rng.randf_range(0.84, 1.08)
			poly.append(Vector2(cos(ang) * r_v, sin(ang) * r_v))

		_boulders.append({
			"pos": pos,
			"vel": Vector2.ZERO,
			"rot": _rng.randf_range(0.0, TAU),
			"ang_vel": 0.0,
			"radius": rad,
			"hp": max_hp,
			"max_hp": max_hp,
			"hardness": hard,
			"asleep": true,
			"color": base_col,
			"poly": poly,
			"depth_m": depth_m,
			"hit_flash": 0.0,
		})


func _populate_coins() -> void:
	_coins.clear()
	# 1) Welcoming starter Copper Coins right beneath the surface crater!
	var starter_offsets: Array[Vector2] = [
		Vector2(-38.0, 34.0),
		Vector2(28.0, 44.0),
		Vector2(-12.0, 74.0),
		Vector2(56.0, 86.0),
		Vector2(-62.0, 108.0),
	]
	for off in starter_offsets:
		_add_coin(Vector2(DigTerrain.WORLD_W * 0.5, 0.0) + off, 0, true)

	# 2) Rich Coin Veins / Pockets (cascading treasure clusters!)
	for _v in range(22):
		var depth_m: float = _rng.randf_range(8.0, 174.0)
		var center := Vector2(
			_rng.randf_range(64.0, DigTerrain.WORLD_W - 64.0),
			DigTerrain.depth_m_to_world_y(depth_m)
		)
		var cluster_n: int = _rng.randi_range(5, 8)
		var base_tier: int = _pick_coin_tier_for_depth(depth_m)
		for _k in range(cluster_n):
			var ang: float = _rng.randf_range(0.0, TAU)
			var dist: float = _rng.randf_range(6.0, 34.0)
			var cpos := Vector2(
				clampf(center.x + cos(ang) * dist, 28.0, DigTerrain.WORLD_W - 28.0),
				clampf(center.y + sin(ang) * dist * 0.72, 22.0, DigTerrain.WORLD_H - 36.0)
			)
			var tier: int = base_tier
			if _rng.randf() < 0.22 and tier + 1 < GameState.COIN_TIERS.size():
				tier += 1
			_add_coin(cpos, tier, true)

	# 3) Scattered coins across all 6 geological strata
	for _i in range(175):
		var depth_m: float = _rng.randf_range(5.0, 176.0)
		var pos := Vector2(
			_rng.randf_range(30.0, DigTerrain.WORLD_W - 30.0),
			DigTerrain.depth_m_to_world_y(depth_m)
		)
		var tier: int = _pick_coin_tier_for_depth(depth_m)
		_add_coin(pos, tier, true)


func _pick_coin_tier_for_depth(depth_m: float) -> int:
	var best: int = 0
	for i in range(GameState.COIN_TIERS.size()):
		if depth_m >= float(GameState.COIN_TIERS[i]["min_depth"]):
			best = i
	var roll: float = _rng.randf()
	var luck: float = GameState.get_rare_coin_luck() if not demo_mode else 0.1
	# Chance of an exciting higher-tier coin slightly early!
	if best + 1 < GameState.COIN_TIERS.size() and roll < (0.12 + luck * 0.45):
		return best + 1
	if best > 0 and roll > 0.72:
		return best - 1
	return best


func _add_coin(pos: Vector2, tier: int, embedded: bool, init_vel: Vector2 = Vector2.ZERO) -> void:
	var t: int = clampi(tier, 0, GameState.COIN_TIERS.size() - 1)
	var tdef: Dictionary = GameState.COIN_TIERS[t]
	_coins.append({
		"pos": pos,
		"vel": init_vel,
		"tier": t,
		"radius": float(tdef["radius"]),
		"embedded": embedded,
		"spin": _rng.randf_range(0.0, TAU),
		"spin_vel": _rng.randf_range(5.5, 11.5) * (1.0 if (_rng.randi() & 1) == 0 else -1.0),
		"free_time": 0.0,
		"glint_phase": _rng.randf_range(0.0, TAU),
		"collected": false,
	})


# ===========================================================================
# Public Camera & Gameplay Controls (called by dig_game.gd)
# ===========================================================================

func jump_camera_to_depth(depth_m: float) -> void:
	var wy: float = DigTerrain.depth_m_to_world_y(depth_m)
	_cam_target_y = _clamp_camera_y(wy - _get_visible_world_height() * 0.45)
	_manual_scroll_hold = 2.8


func jump_to_surface() -> void:
	_cam_target_y = SURFACE_TOP_Y
	_manual_scroll_hold = 2.5


func trigger_radar_pulse() -> void:
	_radar_pulse_timer = 5.5
	SfxPlayer.play_radar_ping()
	_spawn_ring(shovel_pos, GameState.get_radar_range_px(), UiThemeFactory.ACCENT_VIOLET, 0.65)


func can_trigger_shockwave() -> bool:
	return shockwave_charge >= 0.999


func trigger_shockwave() -> bool:
	if demo_mode or _paused_for_modal or shockwave_charge < 0.999:
		return false
	shockwave_charge = 0.0
	shockwave_charge_changed.emit(shockwave_charge)
	_radar_pulse_timer = 6.5

	var blast_r: float = GameState.get_scoop_radius_px() * 2.25 + 16.0
	var blast_power: float = GameState.get_dig_power() * 4.8
	var pen: int = GameState.get_shovel_penetration() + 1
	var res: Dictionary = terrain.carve_circle(shovel_pos, blast_r, blast_power, pen, false)
	var cells_dug: int = int(res["cells_dug"])
	if cells_dug > 0:
		GameState.record_cells_dug(cells_dug)
		_spawn_dig_clods(shovel_pos, Vector2.UP, res["color"], mini(22, 10 + cells_dug / 12), 260.0)
	var vein_dug: int = int(res["vein_dug"])
	if vein_dug > 0:
		_spawn_vein_bonus_coins(shovel_pos, maxi(1, vein_dug / 5))

	# Blast nearby boulders, pop coins & shake capsules!
	for b in _boulders:
		var d: Vector2 = (b["pos"] as Vector2) - shovel_pos
		var dist: float = d.length()
		if dist < blast_r + float(b["radius"]) + 42.0:
			b["asleep"] = false
			b["vel"] = (b["vel"] as Vector2) + d.normalized() * 260.0 + Vector2(0.0, -140.0)
			b["hp"] = float(b["hp"]) - blast_power * 2.6
			b["hit_flash"] = 0.22
	_check_shattered_boulders()

	for c in _coins:
		var d: Vector2 = (c["pos"] as Vector2) - shovel_pos
		if d.length() < blast_r + 58.0:
			if bool(c["embedded"]):
				c["embedded"] = false
				c["free_time"] = 0.0
			c["vel"] = (c["vel"] as Vector2) + (d.normalized() * 190.0 + Vector2(0.0, -195.0))

	_add_shake(11.0)
	SfxPlayer.play_shockwave()
	_spawn_ring(shovel_pos, blast_r * 1.45, UiThemeFactory.ACCENT_GOLD, 0.45)
	_spawn_ring(shovel_pos, GameState.get_radar_range_px() * 1.35, UiThemeFactory.ACCENT_VIOLET, 0.85)
	status_hint.emit("SHOCKWAVE SLAM! Seismic sonar active!", UiThemeFactory.ACCENT_GOLD)
	return true


func get_capsule_markers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cap in _capsules:
		var idx: int = int(cap["index"])
		out.append({
			"index": idx,
			"depth_m": float(cap["depth_m"]),
			"state": int(cap["state"]),
			"unlocked": GameState.is_capsule_unlocked(idx),
			"accent": cap["accent"],
			"title": cap["title"],
		})
	return out


func get_current_depth_m() -> float:
	return DigTerrain.world_y_to_depth_m(maxf(0.0, shovel_pos.y))


func get_camera_depth_range() -> Vector2:
	var top_m: float = DigTerrain.world_y_to_depth_m(maxf(0.0, _cam_y))
	var bot_m: float = DigTerrain.world_y_to_depth_m(_cam_y + _get_visible_world_height())
	return Vector2(top_m, bot_m)


# ===========================================================================
# Input Handling
# ===========================================================================

func _gui_input(event: InputEvent) -> void:
	if demo_mode or _paused_for_modal:
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		_mouse_screen = mm.position
		_mouse_inside = true
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		_mouse_screen = mb.position
		_mouse_inside = true
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var wpos: Vector2 = _screen_to_world(mb.position)
				if _try_click_free_capsule(wpos):
					accept_event()
					return
				_left_held = true
				_manual_scroll_hold = 0.0
			else:
				_left_held = false
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_cam_target_y = _clamp_camera_y(_cam_target_y - 96.0)
			_manual_scroll_hold = 3.2
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_cam_target_y = _clamp_camera_y(_cam_target_y + 96.0)
			_manual_scroll_hold = 3.2


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_mouse_inside = false
		_left_held = false
	elif what == NOTIFICATION_RESIZED:
		_update_viewport_mapping()


func _try_click_free_capsule(wpos: Vector2) -> bool:
	for cap in _capsules:
		if int(cap["state"]) == CAPSULE_STATE_FREE:
			if wpos.distance_to(cap["pos"]) <= float(cap["radius"]) + 28.0:
				_collect_capsule_entity(cap)
				return true
	return false


# ===========================================================================
# Main Real-Time Physics Simulation Loop
# ===========================================================================

func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.04)
	_time_sec += dt
	_update_viewport_mapping()

	# Drift surface clouds even when modal open
	for cl in _clouds:
		var cx: float = float(cl["x"]) + float(cl["speed"]) * dt
		if cx > DigTerrain.WORLD_W + 90.0:
			cx = -90.0
		cl["x"] = cx

	if _paused_for_modal:
		_update_shader_uniforms()
		queue_redraw()
		return

	if _clink_hint_cooldown > 0.0:
		_clink_hint_cooldown -= dt
	if _sand_sfx_cooldown > 0.0:
		_sand_sfx_cooldown -= dt
	if _radar_pulse_timer > 0.0:
		_radar_pulse_timer = maxf(0.0, _radar_pulse_timer - dt)

	if _streak_timer > 0.0:
		_streak_timer -= dt
		if _streak_timer <= 0.0:
			_coin_streak = 0
			streak_changed.emit(0, 1.0)

	# Keyboard shovel steering support (WASD / Arrow Keys)
	_kb_move = Vector2.ZERO
	if not demo_mode:
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			_kb_move.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			_kb_move.x += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			_kb_move.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			_kb_move.y += 1.0
		if _kb_move.length_squared() > 0.01:
			_kb_move = _kb_move.normalized()
			_manual_scroll_hold = 0.0

	if demo_mode:
		_step_demo_ai(dt)

	_update_shovel_physics(dt)

	# Cellular falling sand physics!
	var sand_moved: int = terrain.step_sand(200)
	if sand_moved > 5 and _sand_sfx_cooldown <= 0.0 and not demo_mode:
		SfxPlayer.play_sand_fall()
		_sand_sfx_cooldown = 0.24

	_update_boulders(dt)
	_update_coins(dt)
	_update_capsules(dt)
	_update_clods(dt)
	_update_sparks_and_floats(dt)
	_update_camera(dt)

	# Flush dirty terrain texture chunks at most once per frame
	terrain.flush_dirty_chunks()
	_update_shader_uniforms()
	queue_redraw()


func _step_demo_ai(dt: float) -> void:
	_demo_reset_t += dt
	if _demo_reset_t > 24.0 or shovel_pos.y > 760.0:
		start_fresh_shaft()
		return
	_demo_retarget_t -= dt
	if _demo_retarget_t <= 0.0 or shovel_pos.distance_to(_demo_target) < 28.0:
		_demo_retarget_t = 1.6
		var target_x: float = clampf(shovel_pos.x + _rng.randf_range(-135.0, 135.0), 140.0, DigTerrain.WORLD_W - 140.0)
		var target_y: float = clampf(shovel_pos.y + _rng.randf_range(55.0, 130.0), 28.0, 780.0)
		_demo_target = Vector2(target_x, target_y)


func _update_shovel_physics(dt: float) -> void:
	if _dig_cooldown > 0.0:
		_dig_cooldown -= dt

	var wants_dig: bool = false
	var target_world: Vector2 = shovel_pos
	if demo_mode:
		wants_dig = true
		target_world = _demo_target
	elif _kb_move.length_squared() > 0.01:
		wants_dig = true
		target_world = shovel_pos + _kb_move * 120.0
	elif _mouse_inside:
		target_world = _screen_to_world(_mouse_screen)
		wants_dig = _left_held or GameState.auto_dig_on_hover

	target_world.x = clampf(target_world.x, 18.0, DigTerrain.WORLD_W - 18.0)
	target_world.y = clampf(target_world.y, -95.0, DigTerrain.WORLD_H - 22.0)

	# Spring-damper physics shovel!
	var stiffness: float = 260.0 if demo_mode else GameState.get_shovel_spring_stiffness()
	var to_target: Vector2 = target_world - shovel_pos
	var dist_to_target: float = to_target.length()
	var desired_dir: Vector2 = to_target / dist_to_target if dist_to_target > 1.0 else Vector2(cos(shovel_angle), sin(shovel_angle))

	# Cap max spring force so the shovel feels weighted and responsive
	var spring_pull: Vector2 = to_target.limit_length(220.0) * stiffness
	shovel_vel += spring_pull * dt
	shovel_vel *= exp(-12.5 * dt)
	var max_spd: float = 780.0
	if shovel_vel.length() > max_spd:
		shovel_vel = shovel_vel.normalized() * max_spd

	# Smooth angular physics orienting the blade into the swing/dig vector
	var target_ang: float = shovel_angle
	if dist_to_target > 6.0:
		target_ang = desired_dir.angle()
	elif shovel_vel.length() > 35.0:
		target_ang = shovel_vel.angle()
	var ang_diff: float = wrapf(target_ang - shovel_angle, -PI, PI)
	shovel_ang_vel += ang_diff * 95.0 * dt
	shovel_ang_vel *= exp(-11.0 * dt)
	shovel_angle = wrapf(shovel_angle + shovel_ang_vel * dt, -PI, PI)

	# Decay visual dig recoil & kick
	_shovel_recoil = _shovel_recoil.lerp(Vector2.ZERO, 1.0 - exp(-18.0 * dt))
	_shovel_dig_kick = lerpf(_shovel_dig_kick, 0.0, 1.0 - exp(-16.0 * dt))

	# Anti-burial safety if falling sand buried shovel center
	if terrain.is_solid_world(shovel_pos):
		var mat_here: int = terrain.get_mat_world(shovel_pos)
		if mat_here == DigTerrain.MAT_SAND or wants_dig:
			terrain.carve_circle(shovel_pos, 14.0, 4.0, maxi(1, GameState.get_shovel_penetration()), mat_here == DigTerrain.MAT_SAND)
		else:
			shovel_pos += terrain.estimate_normal_world(shovel_pos) * 6.0

	# Collision trace against solid earth walls!
	var step_pos: Vector2 = shovel_pos + shovel_vel * dt
	var trace: Dictionary = terrain.trace_shovel_stop(shovel_pos, step_pos, 5.0)
	var hit_wall: bool = bool(trace["hit"])
	var next_pos: Vector2 = trace["pos"] as Vector2
	var hit_point: Vector2 = trace["hit_pos"] as Vector2

	# Also check slightly ahead of blade tip so holding click near a wall digs cleanly
	var blade_dir := Vector2(cos(shovel_angle), sin(shovel_angle))
	var scoop_r: float = 24.0 if demo_mode else GameState.get_scoop_radius_px()
	var probe_point: Vector2 = next_pos + desired_dir * minf(dist_to_target, scoop_r * 0.65)
	var wall_ahead: bool = hit_wall or terrain.is_solid_world(probe_point) or terrain.is_solid_world(next_pos + blade_dir * 12.0)

	if hit_wall:
		var wall_n: Vector2 = terrain.estimate_normal_world(hit_point)
		var into_wall: float = shovel_vel.dot(wall_n)
		if into_wall < 0.0:
			shovel_vel -= wall_n * into_wall * 1.18
	shovel_pos = next_pos
	shovel_pos.x = clampf(shovel_pos.x, 14.0, DigTerrain.WORLD_W - 14.0)
	shovel_pos.y = clampf(shovel_pos.y, -110.0, DigTerrain.WORLD_H - 20.0)

	# Perform shovel scoop bite when pressing into dirt!
	if wants_dig and wall_ahead and _dig_cooldown <= 0.0:
		var bite_center: Vector2 = hit_point if hit_wall else (probe_point if terrain.is_solid_world(probe_point) else next_pos + blade_dir * 12.0)
		var dig_pow: float = 4.2 if demo_mode else GameState.get_dig_power()
		var pen: int = 2 if demo_mode else GameState.get_shovel_penetration()
		var res: Dictionary = terrain.carve_circle(bite_center, scoop_r, dig_pow, pen, false)
		var dug: int = int(res["cells_dug"])
		var dmgd: int = int(res["cells_damaged"])

		if dug > 0 or dmgd > 0:
			_dig_cooldown = 0.095 if demo_mode else GameState.get_dig_interval_sec()
			var push_dir: Vector2 = (bite_center - shovel_pos).normalized()
			if push_dir.length_squared() < 0.01:
				push_dir = blade_dir
			_shovel_recoil = -push_dir * (5.5 if dug > 0 else 8.5)
			_shovel_dig_kick = 0.28 * (1.0 if (int(_time_sec * 15.0) & 1) == 0 else -1.0)

			if dug > 0:
				if not demo_mode:
					GameState.record_cells_dug(dug)
					_add_shockwave_charge(float(dug) * 0.0022)
				var clod_count: int = clampi(2 + dug / 10, 2, 7)
				_spawn_dig_clods(bite_center, -push_dir, res["color"], clod_count, 165.0)
				var vein_dug: int = int(res["vein_dug"])
				if vein_dug > 0:
					_spawn_vein_bonus_coins(bite_center, maxi(1, vein_dug / 5))
					_spawn_sparks(bite_center, UiThemeFactory.ACCENT_GOLD, 6)
				if not demo_mode:
					if bool(res["any_rock"]):
						SfxPlayer.play_dig_rock()
					else:
						SfxPlayer.play_dig_dirt()
					_add_shake(1.6 if bool(res["any_rock"]) else 0.85)
			else:
				# Tough stratum chip sparks!
				_spawn_sparks(bite_center, Color("#FFE2A6"), 5)
				if not demo_mode:
					if bool(res["hard_clink"]):
						SfxPlayer.play_dig_clink()
						_emit_hardness_hint(int(res["req_hardness"]))
					else:
						SfxPlayer.play_dig_rock()
					_add_shake(1.4)

	# Shovel vs Boulders physical impact & chipping
	for b in _boulders:
		var bpos: Vector2 = b["pos"]
		var brad: float = float(b["radius"])
		var diff: Vector2 = bpos - shovel_pos
		var d: float = diff.length()
		var min_d: float = brad + 16.0
		if d < min_d and d > 0.01:
			var n: Vector2 = diff / d
			# Shovel pushes & spins boulders physically!
			var push_spd: float = maxf(65.0, shovel_vel.length() * 0.62)
			b["vel"] = (b["vel"] as Vector2) + n * push_spd * 0.45
			b["ang_vel"] = float(b["ang_vel"]) + n.x * 2.4
			if not bool(b["asleep"]):
				shovel_pos -= n * (min_d - d) * 0.45
			if wants_dig and _dig_cooldown <= 0.0:
				_dig_cooldown = 0.095 if demo_mode else GameState.get_dig_interval_sec()
				var b_hard: int = int(b["hardness"])
				var pen: int = 2 if demo_mode else GameState.get_shovel_penetration()
				var eff: float = 1.0 if pen >= b_hard else 0.28
				var dmg: float = (4.5 if demo_mode else GameState.get_dig_power()) * 1.45 * eff
				b["hp"] = float(b["hp"]) - dmg
				b["hit_flash"] = 0.16
				_shovel_recoil = -n * 8.0
				_spawn_sparks(shovel_pos + n * 12.0, Color("#FFE7B8"), 7)
				if not demo_mode:
					if eff < 0.5:
						SfxPlayer.play_dig_clink()
						_emit_hardness_hint(b_hard)
					else:
						SfxPlayer.play_dig_rock()
					_add_shake(2.2)
	_check_shattered_boulders()

	# Record swing ribbon trail
	if shovel_vel.length() > 80.0:
		_shovel_trail.append(shovel_pos + blade_dir * 14.0)
		if _shovel_trail.size() > 7:
			_shovel_trail.remove_at(0)
	elif not _shovel_trail.is_empty():
		_shovel_trail.remove_at(0)

	# Report depth & stratum changes to HUD
	var cur_m: float = get_current_depth_m()
	if not demo_mode:
		GameState.record_depth(cur_m)
	var s_info: Dictionary = DigTerrain.get_stratum_for_depth(cur_m)
	var s_name: String = str(s_info["name"])
	if absf(cur_m - _last_reported_depth) >= 0.25 or s_name != _last_reported_stratum:
		_last_reported_depth = cur_m
		_last_reported_stratum = s_name
		depth_changed.emit(cur_m, s_name, s_info["accent"] as Color)


func _emit_hardness_hint(req_hardness: int) -> void:
	if _clink_hint_cooldown > 0.0:
		return
	_clink_hint_cooldown = 2.8
	var need_name: String = "a stronger Shovel"
	for t in GameState.SHOVEL_TIERS:
		if int(t["penetration"]) >= req_hardness:
			need_name = str(t["name"])
			break
	status_hint.emit("Dense rock! Upgrade to %s to dig faster!" % need_name, UiThemeFactory.ACCENT_COPPER)


func _check_shattered_boulders() -> void:
	for i in range(_boulders.size() - 1, -1, -1):
		var b: Dictionary = _boulders[i]
		if float(b["hp"]) <= 0.0:
			var bpos: Vector2 = b["pos"]
			var depth_m: float = DigTerrain.world_y_to_depth_m(bpos.y)
			_spawn_dig_clods(bpos, Vector2.UP, b["color"] as Color, 12, 220.0)
			_spawn_sparks(bpos, UiThemeFactory.ACCENT_GOLD, 10)
			# Shattered boulders shower bonus coins!
			var drop_n: int = _rng.randi_range(2, 4)
			for _k in range(drop_n):
				var tier: int = _pick_coin_tier_for_depth(depth_m)
				var vel := Vector2(_rng.randf_range(-140.0, 140.0), _rng.randf_range(-230.0, -110.0))
				_add_coin(bpos + Vector2(_rng.randf_range(-8.0, 8.0), _rng.randf_range(-8.0, 8.0)), tier, false, vel)
			if not demo_mode:
				GameState.record_boulder_shattered()
				SfxPlayer.play_boulder_break()
				_add_shake(5.5)
				_spawn_float_text(bpos + Vector2(0.0, -14.0), "BOULDER SHATTERED!", UiThemeFactory.ACCENT_GOLD, 13)
			_boulders.remove_at(i)


# ===========================================================================
# Boulders, Coins, Capsules & Dirt Clods 2D Physics
# ===========================================================================

func _update_boulders(dt: float) -> void:
	for b in _boulders:
		if float(b["hit_flash"]) > 0.0:
			b["hit_flash"] = maxf(0.0, float(b["hit_flash"]) - dt)
		var pos: Vector2 = b["pos"]
		var rad: float = float(b["radius"])
		var support: float = terrain.compute_bottom_support(pos, rad)
		if bool(b["asleep"]):
			if support < 0.28 or (b["vel"] as Vector2).length_squared() > 900.0:
				b["asleep"] = false
			else:
				continue

		var vel: Vector2 = b["vel"]
		vel.y += GRAVITY_BOULDER * dt
		vel *= exp(-0.45 * dt)
		var next_p: Vector2 = pos + vel * dt

		# World side bounds
		if next_p.x < rad + 4.0:
			next_p.x = rad + 4.0
			vel.x = absf(vel.x) * 0.42
		elif next_p.x > DigTerrain.WORLD_W - rad - 4.0:
			next_p.x = DigTerrain.WORLD_W - rad - 4.0
			vel.x = -absf(vel.x) * 0.42

		# Circle vs Terrain resolution (8 perimeter probes)
		var collided: bool = false
		var push_vec := Vector2.ZERO
		var hit_n := Vector2.ZERO
		for s in range(8):
			var ang: float = TAU * float(s) / 8.0
			var dir := Vector2(cos(ang), sin(ang))
			var probe: Vector2 = next_p + dir * rad
			if terrain.is_solid_world(probe):
				collided = true
				push_vec -= dir * 2.6
				hit_n -= dir

		if collided:
			if hit_n.length_squared() > 0.001:
				hit_n = hit_n.normalized()
			else:
				hit_n = Vector2.UP
			next_p += push_vec
			var impact: float = -vel.dot(hit_n)
			if impact > 95.0:
				if not demo_mode:
					SfxPlayer.play_boulder_thud(clampf(impact / 380.0, 0.25, 1.0))
					_add_shake(clampf(impact * 0.011, 1.0, 4.8))
				_spawn_dig_clods(next_p - hit_n * rad, hit_n, b["color"] as Color, 4, 110.0)
			if impact > 0.0:
				vel += hit_n * impact * 1.28
				# Tangential rolling friction & spin
				var tang := Vector2(-hit_n.y, hit_n.x)
				var tang_v: float = vel.dot(tang)
				vel -= tang * tang_v * 0.14
				b["ang_vel"] = tang_v / maxf(10.0, rad)

		b["pos"] = next_p
		b["vel"] = vel
		b["rot"] = float(b["rot"]) + float(b["ang_vel"]) * dt
		b["ang_vel"] = float(b["ang_vel"]) * exp(-2.2 * dt)

		if support >= 0.40 and vel.length() < 18.0:
			b["vel"] = Vector2.ZERO
			b["ang_vel"] = 0.0
			b["asleep"] = true


func _update_coins(dt: float) -> void:
	var mag_r: float = 95.0 if demo_mode else GameState.get_magnet_radius_px()
	var scoop_r: float = 24.0 if demo_mode else GameState.get_scoop_radius_px()

	for i in range(_coins.size() - 1, -1, -1):
		var c: Dictionary = _coins[i]
		var pos: Vector2 = c["pos"]
		var rad: float = float(c["radius"])

		if bool(c["embedded"]):
			# Check if shovel dug away dirt around this coin (only check reasonably near shovel or camera!)
			if absf(pos.y - shovel_pos.y) < 340.0 or absf(pos.y - _cam_y - 260.0) < 420.0:
				if terrain.compute_circle_burial_ratio(pos, rad) < 0.46:
					c["embedded"] = false
					c["free_time"] = 0.0
					c["vel"] = Vector2(_rng.randf_range(-105.0, 105.0), _rng.randf_range(-215.0, -115.0))
					if not demo_mode:
						SfxPlayer.play_coin_pop()
					_spawn_sparks(pos, GameState.COIN_TIERS[int(c["tier"])]["shine"] as Color, 4)
			continue

		var free_t: float = float(c["free_time"]) + dt
		c["free_time"] = free_t
		var vel: Vector2 = c["vel"]
		vel.y += GRAVITY_COIN * dt
		vel *= exp(-0.55 * dt)

		# Magnetic pull toward shovel after initial juicy pop!
		var to_shovel: Vector2 = shovel_pos - pos
		var dist_sh: float = to_shovel.length()
		if free_t >= 0.16 and dist_sh < mag_r and dist_sh > 1.0:
			var pull_t: float = 1.0 - (dist_sh / mag_r)
			vel += (to_shovel / dist_sh) * (460.0 + pull_t * 980.0) * dt
			vel *= exp(-2.2 * dt)
		elif dist_sh < scoop_r * 0.75 + rad and free_t < 0.16:
			# Shovel blade can physically flick freshly popped coins!
			vel += shovel_vel * 0.25

		var next_p: Vector2 = pos + vel * dt
		if next_p.x < rad + 4.0:
			next_p.x = rad + 4.0
			vel.x = absf(vel.x) * 0.58
		elif next_p.x > DigTerrain.WORLD_W - rad - 4.0:
			next_p.x = DigTerrain.WORLD_W - rad - 4.0
			vel.x = -absf(vel.x) * 0.58

		# Terrain collision & lively coin bounces!
		var bottom_p: Vector2 = next_p + Vector2(0.0, rad)
		if terrain.is_solid_world(bottom_p) or terrain.is_solid_world(next_p):
			var n: Vector2 = terrain.estimate_normal_world(bottom_p if terrain.is_solid_world(bottom_p) else next_p)
			next_p += n * 3.0
			var vn: float = vel.dot(n)
			if vn < 0.0:
				if -vn > 95.0 and not demo_mode:
					SfxPlayer.play_coin_bounce(int(c["tier"]))
				vel -= n * vn * 1.54
				vel.x *= 0.86
				c["spin_vel"] = clampf(vel.x * 0.14, -14.0, 14.0)

		c["pos"] = next_p
		c["vel"] = vel
		c["spin"] = float(c["spin"]) + float(c["spin_vel"]) * dt

		# Collect on blade reach!
		if free_t >= 0.13 and next_p.distance_to(shovel_pos) <= rad + 22.0:
			_collect_coin(c)
			_coins.remove_at(i)


func _collect_coin(c: Dictionary) -> void:
	var tier: int = int(c["tier"])
	var tdef: Dictionary = GameState.COIN_TIERS[tier]
	var pos: Vector2 = c["pos"]

	if demo_mode:
		_spawn_sparks(pos, tdef["color"] as Color, 6)
		return

	_coin_streak = mini(20, _coin_streak + 1)
	_streak_timer = 2.4
	var streak_mult: float = 1.0 + float(maxi(0, _coin_streak - 1)) * 0.08
	var val: float = float(tdef["value"]) * GameState.get_coin_value_multiplier() * streak_mult
	var pts: float = maxf(1.0, round(val))

	GameState.record_coin_collected(tier, pts)
	_add_shockwave_charge(0.016 + float(tier) * 0.008)
	SfxPlayer.play_coin_collect(tier, _coin_streak)
	streak_changed.emit(_coin_streak, streak_mult)

	_spawn_sparks(pos, tdef["color"] as Color, 5 + tier)
	if GameState.show_floating_numbers:
		var label_txt: String = "+%s" % NumberFormatter.compact(pts)
		if _coin_streak >= 4:
			label_txt += " x%.1f" % streak_mult
		_spawn_float_text(pos + Vector2(0.0, -10.0), label_txt, tdef["color"] as Color, 13 + mini(5, tier))


func _spawn_vein_bonus_coins(pos: Vector2, count: int) -> void:
	var depth_m: float = DigTerrain.world_y_to_depth_m(pos.y)
	for _i in range(count):
		var tier: int = _pick_coin_tier_for_depth(depth_m)
		var vel := Vector2(_rng.randf_range(-130.0, 130.0), _rng.randf_range(-215.0, -105.0))
		_add_coin(pos + Vector2(_rng.randf_range(-8.0, 8.0), _rng.randf_range(-6.0, 6.0)), tier, false, vel)


func _update_capsules(dt: float) -> void:
	for cap in _capsules:
		var state: int = int(cap["state"])
		if state == CAPSULE_STATE_COLLECTED:
			continue

		var pos: Vector2 = cap["pos"]
		var rad: float = float(cap["radius"])

		if state == CAPSULE_STATE_BURIED:
			if absf(pos.y - shovel_pos.y) < 360.0 or absf(pos.y - _cam_y - 260.0) < 420.0:
				var burial: float = terrain.compute_circle_burial_ratio(pos, rad + 3.0)
				var uncovered: float = clampf(1.0 - burial, 0.0, 1.0)
				cap["uncover_ratio"] = uncovered
				if uncovered >= 0.60:
					cap["state"] = CAPSULE_STATE_FREE
					cap["vel"] = Vector2(_rng.randf_range(-85.0, 85.0), -210.0)
					cap["ang_vel"] = _rng.randf_range(-4.5, 4.5)
					_spawn_sparks(pos, cap["accent"] as Color, 18)
					_spawn_ring(pos, 72.0, cap["accent"] as Color, 0.55)
					if not demo_mode:
						SfxPlayer.play_capsule_free()
						_add_shake(4.5)
						_spawn_float_text(pos + Vector2(0.0, -28.0), "CAPSULE UNEARTHED!", UiThemeFactory.ACCENT_GOLD, 16)
						capsule_freed.emit(int(cap["index"]))
			continue

		# STATE_FREE: Full 2D bounce & tumble physics in your dug chamber!
		var vel: Vector2 = cap["vel"]
		vel.y += GRAVITY_CAPSULE * dt
		vel *= exp(-0.48 * dt)

		var next_p: Vector2 = pos + vel * dt
		if next_p.x < rad + 6.0:
			next_p.x = rad + 6.0
			vel.x = absf(vel.x) * 0.52
		elif next_p.x > DigTerrain.WORLD_W - rad - 6.0:
			next_p.x = DigTerrain.WORLD_W - rad - 6.0
			vel.x = -absf(vel.x) * 0.52

		var hit_any: bool = false
		var push_v := Vector2.ZERO
		var hit_n := Vector2.ZERO
		for s in range(8):
			var ang: float = TAU * float(s) / 8.0
			var dvec := Vector2(cos(ang), sin(ang))
			if terrain.is_solid_world(next_p + dvec * rad):
				hit_any = true
				push_v -= dvec * 2.4
				hit_n -= dvec

		if hit_any:
			hit_n = hit_n.normalized() if hit_n.length_squared() > 0.001 else Vector2.UP
			next_p += push_v
			var vn: float = vel.dot(hit_n)
			if vn < 0.0:
				vel -= hit_n * vn * 1.46
				var tang := Vector2(-hit_n.y, hit_n.x)
				var tv: float = vel.dot(tang)
				vel -= tang * tv * 0.16
				cap["ang_vel"] = tv / maxf(10.0, rad)

		cap["pos"] = next_p
		cap["vel"] = vel
		cap["rot"] = float(cap["rot"]) + float(cap["ang_vel"]) * dt
		cap["ang_vel"] = float(cap["ang_vel"]) * exp(-2.4 * dt)

		# Scoop/touch with shovel to hoist & crack open!
		if not demo_mode:
			if next_p.distance_to(shovel_pos) <= rad + 26.0:
				var hold: float = float(cap["scoop_hold"]) + dt
				cap["scoop_hold"] = hold
				# Gentle visual bounce when touched by shovel
				cap["vel"] = (cap["vel"] as Vector2) + Vector2(0.0, -320.0 * dt)
				if hold >= 0.22:
					_collect_capsule_entity(cap)
			else:
				cap["scoop_hold"] = maxf(0.0, float(cap["scoop_hold"]) - dt * 1.5)


func _collect_capsule_entity(cap: Dictionary) -> void:
	if int(cap["state"]) == CAPSULE_STATE_COLLECTED:
		return
	cap["state"] = CAPSULE_STATE_COLLECTED
	var idx: int = int(cap["index"])
	var pos: Vector2 = cap["pos"]
	var depth_m: float = DigTerrain.world_y_to_depth_m(pos.y)
	_spawn_sparks(pos, cap["accent"] as Color, 24)
	_spawn_ring(pos, 96.0, UiThemeFactory.ACCENT_GOLD, 0.55)
	_add_shockwave_charge(0.35)
	capsule_opened.emit(idx, depth_m)


func _update_clods(dt: float) -> void:
	for i in range(_clods.size() - 1, -1, -1):
		var cl: Dictionary = _clods[i]
		var life: float = float(cl["life"]) - dt
		if life <= 0.0:
			_clods.remove_at(i)
			continue
		cl["life"] = life
		var pos: Vector2 = cl["pos"]
		var vel: Vector2 = cl["vel"]
		vel.y += GRAVITY_CLOD * dt
		vel *= exp(-0.65 * dt)
		var next_p: Vector2 = pos + vel * dt
		var rad: float = float(cl["radius"])

		if next_p.x < rad or next_p.x > DigTerrain.WORLD_W - rad:
			next_p.x = clampf(next_p.x, rad, DigTerrain.WORLD_W - rad)
			vel.x = -vel.x * 0.42

		if terrain.is_solid_world(next_p + Vector2(0.0, rad)):
			var n: Vector2 = terrain.estimate_normal_world(next_p + Vector2(0.0, rad))
			next_p += n * 2.5
			var vn: float = vel.dot(n)
			if vn < 0.0:
				vel -= n * vn * 1.35
				vel.x *= 0.72
				cl["ang_vel"] = vel.x * 0.12

		cl["pos"] = next_p
		cl["vel"] = vel
		cl["rot"] = float(cl["rot"]) + float(cl["ang_vel"]) * dt


func _update_sparks_and_floats(dt: float) -> void:
	for i in range(_sparks.size() - 1, -1, -1):
		var sp: Dictionary = _sparks[i]
		var life: float = float(sp["life"]) - dt
		if life <= 0.0:
			_sparks.remove_at(i)
			continue
		sp["life"] = life
		var vel: Vector2 = sp["vel"]
		vel.y += 280.0 * dt
		vel *= exp(-3.5 * dt)
		sp["pos"] = (sp["pos"] as Vector2) + vel * dt
		sp["vel"] = vel

	for i in range(_floats.size() - 1, -1, -1):
		var fl: Dictionary = _floats[i]
		var life: float = float(fl["life"]) - dt
		if life <= 0.0:
			_floats.remove_at(i)
			continue
		fl["life"] = life
		fl["pos"] = (fl["pos"] as Vector2) + Vector2(0.0, -38.0 * dt)

	for i in range(_rings.size() - 1, -1, -1):
		var rg: Dictionary = _rings[i]
		var t: float = float(rg["t"]) + dt
		if t >= float(rg["dur"]):
			_rings.remove_at(i)
			continue
		rg["t"] = t


func _update_camera(dt: float) -> void:
	var vis_h: float = _get_visible_world_height()
	if _manual_scroll_hold > 0.0:
		_manual_scroll_hold -= dt
	else:
		var anchor_ratio: float = 0.44 if shovel_pos.y > 40.0 else 0.28
		_cam_target_y = _clamp_camera_y(shovel_pos.y - vis_h * anchor_ratio)
	_cam_y = lerpf(_cam_y, _cam_target_y, 1.0 - exp(-7.5 * dt))

	if _shake_amp > 0.05:
		_shake_offset = Vector2(randf_range(-_shake_amp, _shake_amp), randf_range(-_shake_amp, _shake_amp))
		_shake_amp *= exp(-14.0 * dt)
	else:
		_shake_amp = 0.0
		_shake_offset = Vector2.ZERO


func _add_shockwave_charge(delta_charge: float) -> void:
	if shockwave_charge >= 1.0:
		return
	var prev: float = shockwave_charge
	shockwave_charge = minf(1.0, shockwave_charge + delta_charge * GameState.get_shockwave_charge_mult())
	if absf(shockwave_charge - prev) >= 0.005 or shockwave_charge >= 1.0:
		shockwave_charge_changed.emit(shockwave_charge)


func _add_shake(amp: float) -> void:
	if demo_mode or not GameState.screen_shake_enabled:
		return
	_shake_amp = minf(13.0, maxf(_shake_amp, amp))


func _spawn_dig_clods(pos: Vector2, fling_dir: Vector2, col: Color, count: int, speed: float) -> void:
	if not demo_mode and not GameState.particles_enabled:
		return
	for _i in range(count):
		if _clods.size() >= 150:
			_clods.remove_at(0)
		var spread: float = _rng.randf_range(-0.95, 0.95)
		var dir: Vector2 = fling_dir.rotated(spread)
		var v: Vector2 = dir * _rng.randf_range(speed * 0.45, speed * 1.15) + Vector2(0.0, _rng.randf_range(-130.0, -45.0))
		var shade: Color = col.lightened(_rng.randf_range(-0.14, 0.16))
		_clods.append({
			"pos": pos + Vector2(_rng.randf_range(-6.0, 6.0), _rng.randf_range(-6.0, 6.0)),
			"vel": v,
			"radius": _rng.randf_range(3.2, 6.4),
			"rot": _rng.randf_range(0.0, TAU),
			"ang_vel": _rng.randf_range(-11.0, 11.0),
			"color": shade,
			"life": _rng.randf_range(1.6, 2.8),
			"max_life": 2.8,
		})


func _spawn_sparks(pos: Vector2, col: Color, count: int) -> void:
	if not demo_mode and not GameState.particles_enabled:
		return
	for _i in range(count):
		if _sparks.size() >= 110:
			_sparks.remove_at(0)
		var ang: float = _rng.randf_range(0.0, TAU)
		var spd: float = _rng.randf_range(65.0, 220.0)
		_sparks.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd + Vector2(0.0, -45.0),
			"color": col.lightened(_rng.randf_range(0.0, 0.25)),
			"radius": _rng.randf_range(2.0, 4.2),
			"life": _rng.randf_range(0.25, 0.55),
			"max_life": 0.55,
		})


func _spawn_float_text(pos: Vector2, text: String, col: Color, font_size: int = 14) -> void:
	_floats.append({
		"pos": pos,
		"text": text,
		"color": col,
		"size": font_size,
		"life": 1.05,
		"max_life": 1.05,
	})


func _spawn_ring(pos: Vector2, max_r: float, col: Color, dur: float) -> void:
	_rings.append({
		"pos": pos,
		"max_r": max_r,
		"color": col,
		"t": 0.0,
		"dur": dur,
	})


# ===========================================================================
# Viewport / World Coordinate Transforms
# ===========================================================================

func _update_viewport_mapping() -> void:
	var vw: float = maxf(100.0, size.x)
	var wall_pad: float = 28.0
	var avail_w: float = maxf(100.0, vw - wall_pad * 2.0)
	_world_scale = clampf(avail_w / DigTerrain.WORLD_W, 0.45, 1.85)
	_world_origin_x = (vw - DigTerrain.WORLD_W * _world_scale) * 0.5


func _get_visible_world_height() -> float:
	return maxf(120.0, size.y / maxf(0.1, _world_scale))


func _clamp_camera_y(y_val: float) -> float:
	var vis_h: float = _get_visible_world_height()
	var max_cam: float = maxf(SURFACE_TOP_Y, DigTerrain.WORLD_H - vis_h + 36.0)
	return clampf(y_val, SURFACE_TOP_Y, max_cam)


func _screen_to_world(sp: Vector2) -> Vector2:
	var wx: float = (sp.x - _world_origin_x - _shake_offset.x) / maxf(0.01, _world_scale)
	var wy: float = (sp.y - _shake_offset.y) / maxf(0.01, _world_scale) + _cam_y
	return Vector2(wx, wy)


func _world_to_screen(wp: Vector2) -> Vector2:
	var sx: float = _world_origin_x + wp.x * _world_scale + _shake_offset.x
	var sy: float = (wp.y - _cam_y) * _world_scale + _shake_offset.y
	return Vector2(sx, sy)


func _update_shader_uniforms() -> void:
	if _backdrop_mat == null:
		return
	var vis_h: float = _get_visible_world_height()
	var center_depth: float = DigTerrain.world_y_to_depth_m(_cam_y + vis_h * 0.5)
	_backdrop_mat.set_shader_parameter("time_sec", _time_sec)
	_backdrop_mat.set_shader_parameter("depth_norm", clampf(center_depth / DigTerrain.MAX_DEPTH_M, 0.0, 1.0))
	var sh_scr: Vector2 = _world_to_screen(shovel_pos)
	var uv := Vector2(
		clampf(sh_scr.x / maxf(1.0, size.x), 0.0, 1.0),
		clampf(sh_scr.y / maxf(1.0, size.y), 0.0, 1.0)
	)
	_backdrop_mat.set_shader_parameter("lantern_uv", uv)
	var lamp_str: float = 0.25 + clampf(center_depth / 90.0, 0.0, 0.55)
	_backdrop_mat.set_shader_parameter("lantern_strength", lamp_str)


# ===========================================================================
# Custom 2D Flat-View Rendering
# ===========================================================================

func _draw() -> void:
	_update_viewport_mapping()
	var vis_h: float = _get_visible_world_height()
	var cam_top: float = _cam_y - 40.0
	var cam_bot: float = _cam_y + vis_h + 60.0

	# Draw in world space via Transform2D so everything scales seamlessly!
	var world_xf := Transform2D()
	world_xf.x = Vector2(_world_scale, 0.0)
	world_xf.y = Vector2(0.0, _world_scale)
	world_xf.origin = Vector2(_world_origin_x, -_cam_y * _world_scale) + _shake_offset
	draw_set_transform_matrix(world_xf)

	# 1) Recessed excavated cavern strata bands behind transparent dug cells
	_draw_recessed_cave_wall(cam_top, cam_bot)

	# 2) Sunlit Surface Sky, Hills, Hoist Pulley, Grass & Flowers (when visible)
	if cam_top < 35.0:
		_draw_surface_world()

	# 3) Destructible Terrain Chunks (visible slices only)
	var chunk_h_px: float = float(DigTerrain.CHUNK_ROWS) * DigTerrain.CELL_SIZE
	for c in range(DigTerrain.CHUNK_COUNT):
		var cy0: float = float(c) * chunk_h_px
		var cy1: float = cy0 + chunk_h_px
		if cy1 < cam_top or cy0 > cam_bot:
			continue
		var rect := Rect2(0.0, cy0, DigTerrain.WORLD_W, chunk_h_px)
		draw_texture_rect(terrain.chunk_textures[c], rect, false)

	# 4) Warm lantern glow cast inside dug tunnels around shovel
	if shovel_pos.y > 10.0:
		var lamp_r: float = 128.0 + float(GameState.shovel_tier) * 10.0
		draw_circle(shovel_pos, lamp_r, Color(1.0, 0.87, 0.56, 0.055))
		draw_circle(shovel_pos, lamp_r * 0.52, Color(1.0, 0.91, 0.68, 0.075))

	# 5) Embedded & Free Coins (6 visual tiers!)
	_draw_coins(cam_top, cam_bot)

	# 6) Buried & Freed Treasure Capsules + Radar Sonar
	_draw_capsules(cam_top, cam_bot)

	# 7) Physics Boulders (with crack lines!)
	_draw_boulders(cam_top, cam_bot)

	# 8) Physical Dirt Clods & Sparks
	_draw_clods_and_sparks(cam_top, cam_bot)

	# 9) Expanding Shockwave / Radar Rings
	for rg in _rings:
		var prog: float = clampf(float(rg["t"]) / maxf(0.01, float(rg["dur"])), 0.0, 1.0)
		var r: float = lerpf(12.0, float(rg["max_r"]), 1.0 - pow(1.0 - prog, 2.4))
		var col: Color = rg["color"]
		col.a = (1.0 - prog) * 0.72
		draw_arc(rg["pos"] as Vector2, r, 0.0, TAU, 48, col, 3.5 * (1.0 - prog * 0.5), true)

	# 10) Physics Shovel + Motion Trail + Diegetic Scoop/Magnet Rings
	_draw_shovel()

	# 11) Timber & Riveted Cross-Section Retaining Walls along shaft left/right edges
	_draw_retaining_walls(cam_top, cam_bot)

	# 12) Floating Point & Discovery Text Popups
	var font: Font = ThemeDB.fallback_font
	for fl in _floats:
		var prog: float = clampf(float(fl["life"]) / float(fl["max_life"]), 0.0, 1.0)
		var col: Color = fl["color"]
		col.a = minf(1.0, prog * 1.6)
		var sh_col := Color(0.06, 0.04, 0.03, col.a * 0.85)
		var fpos: Vector2 = fl["pos"]
		var txt: String = str(fl["text"])
		var fsz: int = int(fl["size"])
		var tw: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		var draw_p := Vector2(fpos.x - tw * 0.5, fpos.y)
		draw_string(font, draw_p + Vector2(1.5, 1.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, sh_col)
		draw_string(font, draw_p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)

	# Reset transform for screen-space radar arrow HUD hints if needed
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if not demo_mode:
		_draw_offscreen_capsule_radar_hint()


func _draw_recessed_cave_wall(cam_top: float, cam_bot: float) -> void:
	for i in range(DigTerrain.STRATA.size()):
		var s: Dictionary = DigTerrain.STRATA[i]
		var y0: float = maxf(0.0, float(s["min_m"]) * DigTerrain.PX_PER_METER)
		var y1: float = float(s["max_m"]) * DigTerrain.PX_PER_METER
		if y1 < cam_top or y0 > cam_bot:
			continue
		var bg: Color = s["cave_bg"]
		bg.a = 0.72
		draw_rect(Rect2(0.0, y0, DigTerrain.WORLD_W, y1 - y0), bg)
		# Subtle horizontal depth ruler guide lines every 10m in the excavated cutaway
		var start_m: int = int(ceil(float(s["min_m"]) / 10.0)) * 10
		var end_m: int = int(floor(float(s["max_m"]) / 10.0)) * 10
		var m: int = start_m
		while m <= end_m:
			if m > 0:
				var gy: float = float(m) * DigTerrain.PX_PER_METER
				draw_line(Vector2(10.0, gy), Vector2(DigTerrain.WORLD_W - 10.0, gy), Color(1.0, 0.94, 0.84, 0.055), 1.0)
			m += 10


func _draw_surface_world() -> void:
	# Warm sunlit meadow sky gradient bands
	var sky_rect := Rect2(0.0, -240.0, DigTerrain.WORLD_W, 244.0)
	draw_rect(sky_rect, Color("#6BBCEB"))
	draw_rect(Rect2(0.0, -145.0, DigTerrain.WORLD_W, 149.0), Color("#9CD7F7"))
	draw_rect(Rect2(0.0, -68.0, DigTerrain.WORLD_W, 72.0), Color("#DDF2E9"))
	draw_rect(Rect2(0.0, -24.0, DigTerrain.WORLD_W, 28.0), Color("#FFF3D1"))

	# Warm golden sun in upper right
	var sun_pos := Vector2(DigTerrain.WORLD_W - 110.0, -108.0)
	draw_circle(sun_pos, 52.0, Color(1.0, 0.94, 0.68, 0.22))
	draw_circle(sun_pos, 32.0, Color(1.0, 0.94, 0.68, 0.42))
	draw_circle(sun_pos, 20.0, Color("#FFF3A8"))

	# Drifting puffy clouds
	for cl in _clouds:
		var cp := Vector2(float(cl["x"]), float(cl["y"]))
		var sc: float = float(cl["scale"])
		var cc := Color(1.0, 0.99, 0.96, 0.86)
		draw_circle(cp, 17.0 * sc, cc)
		draw_circle(cp + Vector2(-18.0 * sc, 4.0 * sc), 13.0 * sc, cc)
		draw_circle(cp + Vector2(18.0 * sc, 5.0 * sc), 12.5 * sc, cc)
		draw_rect(Rect2(cp.x - 18.0 * sc, cp.y + 2.0 * sc, 36.0 * sc, 14.0 * sc), cc)

	# Rolling sunlit background meadow hills
	var hill_pts := PackedVector2Array()
	hill_pts.append(Vector2(0.0, 4.0))
	for i in range(25):
		var hx: float = float(i) * (DigTerrain.WORLD_W / 24.0)
		var hy: float = -18.0 - sin(float(i) * 0.42 + 0.5) * 14.0 - cos(float(i) * 0.22) * 8.0
		hill_pts.append(Vector2(hx, hy))
	hill_pts.append(Vector2(DigTerrain.WORLD_W, 4.0))
	draw_colored_polygon(hill_pts, Color("#6BC46D"))

	# Foreground lush hill strip
	var hill2 := PackedVector2Array()
	hill2.append(Vector2(0.0, 4.0))
	for i in range(25):
		var hx: float = float(i) * (DigTerrain.WORLD_W / 24.0)
		var hy: float = -6.0 - sin(float(i) * 0.58 + 2.1) * 7.0
		hill2.append(Vector2(hx, hy))
	hill2.append(Vector2(DigTerrain.WORLD_W, 4.0))
	draw_colored_polygon(hill2, Color("#52B35B"))

	# Wooden Excavation Hoist Pulley Frame beside the starter dig hole
	var hoist_x: float = 266.0
	draw_rect(Rect2(hoist_x - 5.0, -76.0, 10.0, 78.0), Color("#6E4427"))
	draw_rect(Rect2(hoist_x - 3.0, -76.0, 4.0, 78.0), Color("#8F5B35"))
	draw_line(Vector2(hoist_x, -70.0), Vector2(hoist_x + 74.0, -70.0), Color("#6E4427"), 8.0)
	draw_line(Vector2(hoist_x, -71.0), Vector2(hoist_x + 74.0, -71.0), Color("#946038"), 3.0)
	draw_line(Vector2(hoist_x + 4.0, -40.0), Vector2(hoist_x + 34.0, -68.0), Color("#6E4427"), 5.5)
	# Pulley wheel + gentle swaying rope & brass lantern
	var wheel_p := Vector2(hoist_x + 68.0, -66.0)
	draw_circle(wheel_p, 8.5, Color("#C7923E"))
	draw_circle(wheel_p, 4.0, Color("#5A3B1E"))
	var sway: float = sin(_time_sec * 1.9) * 5.0
	var lamp_p := wheel_p + Vector2(sway, 34.0)
	draw_line(wheel_p + Vector2(0.0, 7.0), lamp_p, Color("#D8BC8B"), 2.0)
	draw_circle(lamp_p + Vector2(0.0, 5.0), 14.0, Color(1.0, 0.88, 0.48, 0.25))
	draw_rect(Rect2(lamp_p.x - 5.0, lamp_p.y, 10.0, 11.0), Color("#FFE278"))
	draw_rect(Rect2(lamp_p.x - 6.0, lamp_p.y - 2.0, 12.0, 3.0), Color("#7A512A"))
	draw_rect(Rect2(lamp_p.x - 6.0, lamp_p.y + 10.0, 12.0, 3.0), Color("#7A512A"))

	# Right-side Wooden Capsule Display Crate & Signpost
	var sign_x: float = 512.0
	draw_rect(Rect2(sign_x - 3.0, -42.0, 6.0, 44.0), Color("#6B4226"))
	draw_rect(Rect2(sign_x - 42.0, -56.0, 84.0, 24.0), Color("#875430"))
	draw_rect(Rect2(sign_x - 42.0, -56.0, 84.0, 24.0), Color("#4A2D18"), false, 2.0)
	var font: Font = ThemeDB.fallback_font
	var badge_txt: String = "DIG HERE!"
	draw_string(font, Vector2(sign_x - 32.0, -40.0), badge_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#FFF4D4"))

	# Swaying wildflowers along the meadow grass
	for fl in _flowers:
		var fx: float = float(fl["x"])
		var fh: float = float(fl["h"])
		var sw: float = sin(_time_sec * 2.4 + float(fl["phase"])) * 2.2
		var top_p := Vector2(fx + sw, -fh)
		draw_line(Vector2(fx, 1.0), top_p, Color("#3F9948"), 2.0)
		draw_circle(top_p, 3.4, fl["col"] as Color)
		draw_circle(top_p, 1.4, Color("#FFF5B8"))


func _draw_retaining_walls(cam_top: float, cam_bot: float) -> void:
	var wall_w: float = 16.0
	var y0: float = maxf(-160.0, cam_top)
	var y1: float = minf(DigTerrain.WORLD_H + 40.0, cam_bot)
	var h: float = maxf(10.0, y1 - y0)

	# Left & right timber-iron cutaway borders
	draw_rect(Rect2(-wall_w, y0, wall_w, h), Color("#38261B"))
	draw_rect(Rect2(-4.0, y0, 4.0, h), Color("#6B4B33"))
	draw_rect(Rect2(DigTerrain.WORLD_W, y0, wall_w, h), Color("#38261B"))
	draw_rect(Rect2(DigTerrain.WORLD_W, y0, 4.0, h), Color("#6B4B33"))

	# Periodic brass rivets & crossbeams
	var start_r: int = int(floor(y0 / 48.0)) * 48
	var ry: float = float(start_r)
	while ry < y1:
		draw_circle(Vector2(-8.0, ry), 2.8, Color("#B88948"))
		draw_circle(Vector2(DigTerrain.WORLD_W + 8.0, ry), 2.8, Color("#B88948"))
		ry += 48.0


func _draw_coins(cam_top: float, cam_bot: float) -> void:
	for c in _coins:
		var pos: Vector2 = c["pos"]
		if pos.y < cam_top - 24.0 or pos.y > cam_bot + 24.0:
			continue
		var tier: int = int(c["tier"])
		var tdef: Dictionary = GameState.COIN_TIERS[tier]
		var rad: float = float(c["radius"])
		var col: Color = tdef["color"]
		var rim: Color = tdef["rim"]
		var shine: Color = tdef["shine"]
		var embedded: bool = bool(c["embedded"])

		if embedded:
			# Subtly embedded coin glinting inside the earth so players can spot treasure seams!
			var pulse: float = 0.5 + 0.5 * sin(_time_sec * 3.6 + float(c["glint_phase"]))
			var dist_sh: float = pos.distance_to(shovel_pos)
			var vis_boost: float = 1.0 if dist_sh < 210.0 else 0.72
			var c_dim: Color = col
			c_dim.a = 0.62 * vis_boost + pulse * 0.24
			draw_circle(pos, rad * 0.92, rim * Color(1.0, 1.0, 1.0, c_dim.a))
			draw_circle(pos, rad * 0.72, c_dim)
			if pulse > 0.72:
				var gl: float = (pulse - 0.72) / 0.28
				var sc := Color(shine.r, shine.g, shine.b, gl * 0.88)
				var sp_r: float = rad * (0.55 + gl * 0.55)
				draw_line(pos + Vector2(-sp_r, 0.0), pos + Vector2(sp_r, 0.0), sc, 1.8)
				draw_line(pos + Vector2(0.0, -sp_r), pos + Vector2(0.0, sp_r), sc, 1.8)
		else:
			# Freed bouncing spinning 3D-illusion coin!
			var spin_w: float = maxf(0.24, absf(cos(float(c["spin"]))))
			# Soft glow halo for higher-level coins
			if tier >= 2:
				var halo_c := Color(col.r, col.g, col.b, 0.20 + float(tier) * 0.04)
				draw_circle(pos, rad * 1.55, halo_c)
			_draw_ellipse(pos + Vector2(0.0, 2.0), rad * spin_w, rad, Color(0.0, 0.0, 0.0, 0.30))
			_draw_ellipse(pos, rad * spin_w, rad, rim)
			_draw_ellipse(pos, rad * 0.78 * spin_w, rad * 0.78, col)
			# Inner embossed emblem & specular glint
			if spin_w > 0.42:
				_draw_ellipse(pos + Vector2(-rad * 0.18 * spin_w, -rad * 0.22), rad * 0.28 * spin_w, rad * 0.28, shine)
				if tier >= 3:
					# Gem diamond facet center for Lv.4-6 coins!
					var dr: float = rad * 0.36
					var dp := PackedVector2Array([
						pos + Vector2(0.0, -dr),
						pos + Vector2(dr * spin_w, 0.0),
						pos + Vector2(0.0, dr),
						pos + Vector2(-dr * spin_w, 0.0),
					])
					draw_colored_polygon(dp, shine)


func _draw_capsules(cam_top: float, cam_bot: float) -> void:
	var radar_r: float = 210.0 if demo_mode else GameState.get_radar_range_px()
	if _radar_pulse_timer > 0.0:
		radar_r *= 2.4
	var font: Font = ThemeDB.fallback_font

	for cap in _capsules:
		var state: int = int(cap["state"])
		if state == CAPSULE_STATE_COLLECTED:
			continue
		var pos: Vector2 = cap["pos"]
		if pos.y < cam_top - 80.0 or pos.y > cam_bot + 80.0:
			continue

		var rad: float = float(cap["radius"])
		var accent: Color = cap["accent"]
		var rot: float = float(cap["rot"])
		var idx: int = int(cap["index"])
		var pulse: float = 0.5 + 0.5 * sin(_time_sec * 3.8 + float(cap["pulse_phase"]))
		var dist_sh: float = pos.distance_to(shovel_pos)
		var uncovered: float = float(cap["uncover_ratio"])

		# Sonar aura when buried nearby or radar active
		if state == CAPSULE_STATE_BURIED and (dist_sh < radar_r or uncovered > 0.06):
			var prox: float = clampf(1.0 - dist_sh / maxf(1.0, radar_r), 0.20, 1.0)
			var sonar_r: float = rad + 6.0 + fmod(_time_sec * 38.0 + float(idx) * 11.0, 42.0)
			var sonar_a: float = (1.0 - (sonar_r - rad - 6.0) / 42.0) * 0.55 * prox
			draw_arc(pos, sonar_r, 0.0, TAU, 36, Color(accent.r, accent.g, accent.b, sonar_a), 2.4, true)
			draw_circle(pos, rad + 5.0 + pulse * 4.0, Color(accent.r, accent.g, accent.b, 0.14 * prox))

		# Freed golden celebration halo!
		if state == CAPSULE_STATE_FREE:
			draw_circle(pos, rad + 12.0 + pulse * 7.0, Color(1.0, 0.85, 0.36, 0.22 + pulse * 0.14))
			draw_arc(pos, rad + 9.0 + pulse * 4.0, 0.0, TAU, 36, UiThemeFactory.ACCENT_GOLD, 2.5, true)

		# Draw glossy two-tone Gacha Treasure Capsule!
		var alpha_mod: float = 1.0 if state == CAPSULE_STATE_FREE else clampf(0.45 + uncovered * 0.55, 0.45, 1.0)
		_draw_capsule_shell(pos, rad, rot, accent, idx + 1, alpha_mod)

		# Diegetic circular excavation progress ring while digging around a buried capsule
		if state == CAPSULE_STATE_BURIED and uncovered > 0.04:
			var prog: float = clampf(uncovered / 0.60, 0.0, 1.0)
			draw_arc(pos, rad + 6.0, -PI * 0.5, -PI * 0.5 + TAU, 32, Color(0.08, 0.06, 0.05, 0.65), 4.0, true)
			draw_arc(pos, rad + 6.0, -PI * 0.5, -PI * 0.5 + TAU * prog, 32, UiThemeFactory.ACCENT_GOLD, 4.0, true)

		# Inviting bouncing label when freed!
		if state == CAPSULE_STATE_FREE:
			var bob_y: float = -rad - 18.0 + sin(_time_sec * 5.2) * 4.5
			var pill_rect := Rect2(pos.x - 58.0, pos.y + bob_y - 14.0, 116.0, 20.0)
			draw_rect(pill_rect, Color(0.10, 0.08, 0.06, 0.88))
			draw_rect(pill_rect, UiThemeFactory.ACCENT_GOLD, false, 1.5)
			draw_string(font, Vector2(pos.x - 49.0, pos.y + bob_y), "OPEN CAPSULE!", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiThemeFactory.ACCENT_GOLD)


func _draw_capsule_shell(pos: Vector2, rad: float, rot: float, accent: Color, number_label: int, alpha_mod: float) -> void:
	# Shadow
	draw_circle(pos + Vector2(2.0, 3.0), rad, Color(0.0, 0.0, 0.0, 0.30 * alpha_mod))

	# Bottom pearlescent ivory hemisphere
	var bot_pts := PackedVector2Array()
	for i in range(17):
		var a: float = rot + lerpf(0.0, PI, float(i) / 16.0)
		bot_pts.append(pos + Vector2(cos(a), sin(a)) * rad)
	draw_colored_polygon(bot_pts, Color(0.96, 0.93, 0.86, alpha_mod))

	# Top colorful glossy dome hemisphere
	var top_pts := PackedVector2Array()
	for i in range(17):
		var a: float = rot + lerpf(PI, TAU, float(i) / 16.0)
		top_pts.append(pos + Vector2(cos(a), sin(a)) * rad)
	draw_colored_polygon(top_pts, Color(accent.r, accent.g, accent.b, alpha_mod))

	# Metallic equatorial seam band & center clasp button
	var eq_dir := Vector2(cos(rot), sin(rot))
	draw_line(pos - eq_dir * (rad - 1.0), pos + eq_dir * (rad - 1.0), Color(0.18, 0.14, 0.11, alpha_mod), 4.6)
	draw_line(pos - eq_dir * (rad - 1.0), pos + eq_dir * (rad - 1.0), Color(1.0, 0.86, 0.44, alpha_mod), 2.0)

	# Outer rim outline
	draw_arc(pos, rad, 0.0, TAU, 32, Color(0.15, 0.11, 0.09, 0.90 * alpha_mod), 2.2, true)

	# Glossy specular crescent on upper dome
	var up_dir := Vector2(cos(rot - PI * 0.5), sin(rot - PI * 0.5))
	var spec_pos: Vector2 = pos + up_dir * (rad * 0.46) - eq_dir * (rad * 0.25)
	draw_circle(spec_pos, rad * 0.22, Color(1.0, 1.0, 1.0, 0.52 * alpha_mod))

	# Center brass clasp & capsule number badge
	draw_circle(pos, 7.2, Color(0.16, 0.12, 0.10, alpha_mod))
	draw_circle(pos, 5.2, Color(1.0, 0.84, 0.38, alpha_mod))
	var font: Font = ThemeDB.fallback_font
	var num_s: String = "%d" % number_label
	draw_string(font, pos + Vector2(-4.0 if number_label < 10 else -7.0, 4.0), num_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.12, 0.08, 0.05, alpha_mod))


func _draw_boulders(cam_top: float, cam_bot: float) -> void:
	for b in _boulders:
		var pos: Vector2 = b["pos"]
		var rad: float = float(b["radius"])
		if pos.y < cam_top - rad - 10.0 or pos.y > cam_bot + rad + 10.0:
			continue
		var rot: float = float(b["rot"])
		var base_poly: PackedVector2Array = b["poly"]
		var pts := PackedVector2Array()
		var hi_pts := PackedVector2Array()
		for p in base_poly:
			var rp: Vector2 = p.rotated(rot)
			pts.append(pos + rp)
			hi_pts.append(pos + rp * 0.65 + Vector2(-rad * 0.14, -rad * 0.16))

		var col: Color = b["color"]
		if float(b["hit_flash"]) > 0.0:
			col = col.lightened(0.35)
		draw_colored_polygon(pts, col)
		draw_colored_polygon(hi_pts, col.lightened(0.18))
		var b_outline := pts.duplicate()
		b_outline.append(pts[0])
		draw_polyline(b_outline, col.darkened(0.45), 2.2, true)

		# Visible fracture cracks as boulder takes damage!
		var ratio: float = clampf(float(b["hp"]) / maxf(1.0, float(b["max_hp"])), 0.0, 1.0)
		if ratio < 0.92:
			var crack_c := Color(0.08, 0.06, 0.05, 0.85)
			var d1 := Vector2(cos(rot + 0.4), sin(rot + 0.4))
			var d2 := Vector2(cos(rot + 2.3), sin(rot + 2.3))
			var d3 := Vector2(cos(rot + 4.2), sin(rot + 4.2))
			draw_line(pos, pos + d1 * rad * (1.0 - ratio) * 1.05, crack_c, 2.2)
			if ratio < 0.68:
				draw_line(pos, pos + d2 * rad * (0.9 - ratio) * 1.15, crack_c, 2.0)
			if ratio < 0.42:
				draw_line(pos, pos + d3 * rad * 0.85, crack_c, 2.0)


func _draw_clods_and_sparks(cam_top: float, cam_bot: float) -> void:
	for cl in _clods:
		var pos: Vector2 = cl["pos"]
		if pos.y < cam_top - 16.0 or pos.y > cam_bot + 16.0:
			continue
		var r: float = float(cl["radius"])
		var rot: float = float(cl["rot"])
		var alpha: float = clampf(float(cl["life"]) * 1.4, 0.0, 1.0)
		var col: Color = cl["color"]
		col.a = alpha
		var p0 := pos + Vector2(r, 0.0).rotated(rot)
		var p1 := pos + Vector2(0.0, r * 0.82).rotated(rot)
		var p2 := pos + Vector2(-r * 0.9, r * 0.25).rotated(rot)
		var p3 := pos + Vector2(-r * 0.3, -r * 0.92).rotated(rot)
		draw_colored_polygon(PackedVector2Array([p0, p1, p2, p3]), col)

	for sp in _sparks:
		var pos: Vector2 = sp["pos"]
		if pos.y < cam_top - 12.0 or pos.y > cam_bot + 12.0:
			continue
		var col: Color = sp["color"]
		col.a = clampf(float(sp["life"]) / float(sp["max_life"]), 0.0, 1.0)
		draw_circle(pos, float(sp["radius"]) * (0.4 + col.a * 0.6), col)


func _draw_shovel() -> void:
	var tier_idx: int = 2 if demo_mode else GameState.shovel_tier
	var tdef: Dictionary = GameState.get_shovel_tier_data(tier_idx)
	var handle_col: Color = tdef["handle_color"]
	var blade_col: Color = tdef["blade_color"]
	var accent_col: Color = tdef["accent_color"]

	# Swing motion ribbon trail
	if _shovel_trail.size() >= 2:
		for i in range(_shovel_trail.size() - 1):
			var frac: float = float(i + 1) / float(_shovel_trail.size())
			var tc := Color(accent_col.r, accent_col.g, accent_col.b, frac * 0.34)
			draw_line(_shovel_trail[i], _shovel_trail[i + 1], tc, 2.0 + frac * 4.5, true)

	# Subtle diegetic scoop-width guide ring when digging
	var scoop_r: float = 24.0 if demo_mode else GameState.get_scoop_radius_px()
	if not demo_mode and (_left_held or GameState.auto_dig_on_hover or _kb_move.length_squared() > 0.01):
		draw_arc(shovel_pos + Vector2(cos(shovel_angle), sin(shovel_angle)) * 10.0, scoop_r, 0.0, TAU, 36, Color(accent_col.r, accent_col.g, accent_col.b, 0.26), 1.6, true)

	# Subtle magnet aura indicator when upgraded
	if not demo_mode and GameState.get_upgrade_level(&"magnet_reach") > 0:
		var mag_r: float = GameState.get_magnet_radius_px()
		draw_arc(shovel_pos, mag_r, 0.0, TAU, 48, Color(0.30, 0.92, 0.68, 0.075), 1.2, true)

	# Shovel body vectors (blade points along `fwd`, handle extends along `-fwd`)
	var ang: float = shovel_angle + _shovel_dig_kick
	var fwd := Vector2(cos(ang), sin(ang))
	var right := Vector2(-fwd.y, fwd.x)
	var center: Vector2 = shovel_pos + _shovel_recoil
	var size_sc: float = 1.0 + float(tier_idx) * 0.045

	# Solar / Plasma aura for high shovel tiers!
	if tier_idx >= 5:
		var glow_pulse: float = 0.65 + 0.35 * sin(_time_sec * 6.5)
		draw_circle(center + fwd * 8.0, 22.0 * size_sc, Color(accent_col.r, accent_col.g, accent_col.b, 0.16 * glow_pulse))

	# Wooden/Alloy Shaft Handle extending behind blade
	var grip_base: Vector2 = center - fwd * (42.0 * size_sc)
	var ferrule_pos: Vector2 = center - fwd * (8.0 * size_sc)
	draw_line(grip_base, ferrule_pos, handle_col.darkened(0.35), 8.2 * size_sc)
	draw_line(grip_base, ferrule_pos, handle_col, 5.6 * size_sc)
	draw_line(grip_base + right * 1.2, ferrule_pos + right * 1.2, handle_col.lightened(0.24), 1.6 * size_sc)

	# D-Grip handle at tail
	var d_end: Vector2 = grip_base - fwd * (11.0 * size_sc)
	draw_line(grip_base - right * (7.5 * size_sc), grip_base + right * (7.5 * size_sc), handle_col.darkened(0.25), 4.0 * size_sc)
	draw_line(grip_base - right * (7.5 * size_sc), d_end - right * (6.5 * size_sc), handle_col, 3.4 * size_sc)
	draw_line(grip_base + right * (7.5 * size_sc), d_end + right * (6.5 * size_sc), handle_col, 3.4 * size_sc)
	draw_line(d_end - right * (7.5 * size_sc), d_end + right * (7.5 * size_sc), accent_col.lerp(handle_col, 0.45), 4.8 * size_sc)

	# Metal Collar Ferrule
	var f_pts := PackedVector2Array([
		ferrule_pos - fwd * 3.0 - right * 4.8 * size_sc,
		ferrule_pos + fwd * 5.0 - right * 5.6 * size_sc,
		ferrule_pos + fwd * 5.0 + right * 5.6 * size_sc,
		ferrule_pos - fwd * 3.0 + right * 4.8 * size_sc,
	])
	draw_colored_polygon(f_pts, accent_col.darkened(0.25))

	# Contoured Pointed Shovel Blade
	var bw: float = (13.0 + float(tier_idx) * 0.85) * size_sc
	var bl: float = (23.0 + float(tier_idx) * 0.95) * size_sc
	var blade_pts := PackedVector2Array([
		center - fwd * 4.0 - right * bw,
		center + fwd * (bl * 0.46) - right * (bw * 0.92),
		center + fwd * bl,
		center + fwd * (bl * 0.46) + right * (bw * 0.92),
		center - fwd * 4.0 + right * bw,
	])
	# Drop shadow for crisp readability against any dirt stratum
	var sh_pts := PackedVector2Array()
	for p in blade_pts:
		sh_pts.append(p + Vector2(2.0, 3.0))
	draw_colored_polygon(sh_pts, Color(0.0, 0.0, 0.0, 0.34))

	draw_colored_polygon(blade_pts, blade_col)
	# Metallic left-half bevel & specular edge
	var bevel_pts := PackedVector2Array([
		center - fwd * 3.0,
		center + fwd * (bl * 0.94),
		center + fwd * (bl * 0.46) + right * (bw * 0.84),
		center - fwd * 3.0 + right * (bw * 0.92),
	])
	draw_colored_polygon(bevel_pts, blade_col.lightened(0.18))
	var blade_outline := blade_pts.duplicate()
	blade_outline.append(blade_pts[0])
	draw_polyline(blade_outline, blade_col.darkened(0.45), 2.0, true)

	# Glowing cutting tip edge highlight
	draw_line(center + fwd * (bl * 0.48) - right * (bw * 0.88), center + fwd * bl, accent_col, 2.4, true)
	draw_line(center + fwd * (bl * 0.48) + right * (bw * 0.88), center + fwd * bl, accent_col, 2.4, true)

	# Tier-specific centerpiece emblem (gem / rivet / core)
	if tier_idx >= 5:
		var gem_c: Vector2 = center + fwd * (bl * 0.30)
		var gr: float = 4.8 * size_sc
		draw_colored_polygon(PackedVector2Array([
			gem_c + fwd * gr,
			gem_c + right * (gr * 0.72),
			gem_c - fwd * gr,
			gem_c - right * (gr * 0.72),
		]), accent_col)
	else:
		draw_circle(center + fwd * 3.5, 2.4, accent_col)


func _draw_offscreen_capsule_radar_hint() -> void:
	# Find closest uncollected capsule — show sleek directional beacon if within radar range or during sonar pulse!
	var radar_r: float = GameState.get_radar_range_px()
	if _radar_pulse_timer > 0.0:
		radar_r *= 3.4
	var best_cap: Dictionary = {}
	var best_dist: float = 999999.0
	for cap in _capsules:
		if int(cap["state"]) == CAPSULE_STATE_COLLECTED:
			continue
		var d: float = (cap["pos"] as Vector2).distance_to(shovel_pos)
		if d < best_dist and (d <= radar_r or int(cap["state"]) == CAPSULE_STATE_FREE):
			best_dist = d
			best_cap = cap
	if best_cap.is_empty():
		return

	var cap_scr: Vector2 = _world_to_screen(best_cap["pos"] as Vector2)
	var margin_rect := Rect2(26.0, 26.0, size.x - 52.0, size.y - 52.0)
	if margin_rect.has_point(cap_scr):
		return

	var clamped := Vector2(
		clampf(cap_scr.x, 42.0, size.x - 42.0),
		clampf(cap_scr.y, 46.0, size.y - 42.0)
	)
	var dir: Vector2 = (cap_scr - clamped).normalized()
	var accent: Color = best_cap["accent"]
	var pulse: float = 0.65 + 0.35 * sin(_time_sec * 6.0)
	var dist_m: float = best_dist / DigTerrain.PX_PER_METER

	draw_circle(clamped, 18.0, Color(0.09, 0.07, 0.06, 0.86))
	draw_arc(clamped, 18.0, 0.0, TAU, 28, Color(accent.r, accent.g, accent.b, pulse), 2.4, true)
	# Directional pointer triangle
	var tip: Vector2 = clamped + dir * 24.0
	var side := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([
		tip,
		clamped + dir * 13.0 + side * 6.5,
		clamped + dir * 13.0 - side * 6.5,
	]), accent)
	var font: Font = ThemeDB.fallback_font
	var txt: String = "%dm" % int(round(dist_m))
	draw_string(font, clamped + Vector2(-12.0, 4.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiThemeFactory.TEXT_PRIMARY)


func _draw_ellipse(center: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var segs: int = 16
	for i in range(segs):
		var a: float = TAU * float(i) / float(segs)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)
