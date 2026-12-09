class_name ToiletArena
extends Control
## Core interactive first-person bathroom gameplay arena!
## Renders tiled bathroom backdrop, floor puddles, animated bowl water shader,
## 3D-shaded Toilet with live Opacity Skin shader, guy's standing stance,
## parabolic golden stream, random directional pull physics, splash particles,
## aim reticle with live pull-direction arrow, and continuous proximity scoring.

signal round_started
signal round_finished(summary: Dictionary)
signal hud_updated(snapshot: Dictionary)
signal pull_event_triggered(label: String, dir_vec: Vector2)

enum Phase { READY, STREAMING, FLUSHING, SUMMARY }
enum HitZone { BULLSEYE, WATER, INNER_WALL, RIM, FLOOR_MISS }

var phase: int = Phase.READY
var paused_gameplay: bool = false

# Layout geometry computed dynamically from Control size
var toilet_rect: Rect2 = Rect2(420.0, 90.0, 440.0, 520.0)
var water_rect: Rect2 = Rect2(530.0, 345.0, 220.0, 180.0)
var bullseye_screen: Vector2 = Vector2(640.0, 430.0)
var stream_origin: Vector2 = Vector2(640.0, 710.0)
var arena_scale: float = 1.0

# Scene layers
var _water_layer: ColorRect
var _water_mat: ShaderMaterial
var _toilet_layer: TextureRect
var _toilet_mat: ShaderMaterial
var _overlay: _ArenaOverlay

# Mouse & Stream Physics
var _raw_mouse_pos: Vector2 = Vector2(640.0, 430.0)
var _aim_pos: Vector2 = Vector2(640.0, 430.0)
var _stream_pos: Vector2 = Vector2(640.0, 430.0)
var _stream_vel: Vector2 = Vector2.ZERO
var _last_pull_force: Vector2 = Vector2.ZERO
var _pressure_boost: bool = false
var _focus_active: bool = false
var _focus_energy: float = 1.0

# Random Directional Pull Engine
var _time_sec: float = 0.0
var _wander_angle: float = 0.0
var _wander_target_angle: float = 1.2
var _wander_strength: float = 0.65
var _wander_target_strength: float = 0.85
var _wander_timer: float = 1.2

var _surge_timer: float = 3.2
var _surge_active_time: float = 0.0
var _surge_duration: float = 0.0
var _surge_kind: int = 0
var _surge_dir: Vector2 = Vector2.ZERO
var _surge_strength: float = 0.0
var _surge_label: String = ""

# Round State & Scoring
var _bladder_pct: float = 1.0
var _bladder_duration: float = 26.0
var _round_score: int = 0
var _point_accum: float = 0.0
var _current_pts_per_sec: float = 0.0
var _current_closeness: float = 0.0
var _current_zone: int = HitZone.BULLSEYE
var _combo_mult: float = 1.0
var _peak_combo: float = 1.0
var _total_stream_sec: float = 0.0
var _weighted_acc_sum: float = 0.0
var _bullseye_sec: float = 0.0
var _miss_sec: float = 0.0
var _floor_splashes: int = 0
var _water_yellow: float = 0.0
var _bullseye_glow: float = 0.0
var _ping_accum: float = 0.0
var _popup_accum: float = 0.0
var _popup_points_buf: int = 0
var _screen_shake: float = 0.0
var _flush_timer: float = 0.0
var _flush_progress: float = 0.0
var _lever_angle: float = 0.0
var _wet_hit_uv: Vector2 = Vector2(-1.0, -1.0)
var _wet_hit_strength: float = 0.0

# Ripples (4 slots), Particles, Foam, Rim Drops, Floor Puddles, Popups
var _ripples: Array[Vector4] = [
	Vector4(0.5, 0.5, 10.0, 0.0),
	Vector4(0.5, 0.5, 10.0, 0.0),
	Vector4(0.5, 0.5, 10.0, 0.0),
	Vector4(0.5, 0.5, 10.0, 0.0),
]
var _ripple_idx: int = 0
var _ripple_cd: float = 0.0

var _droplets: Array[Dictionary] = []
var _foam_bubbles: Array[Dictionary] = []
var _floor_puddles: Array[Dictionary] = []
var _rim_drops: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _puddle_cd: float = 0.0
var _foam_cd: float = 0.0
var _hud_emit_cd: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP

	_water_mat = ShaderMaterial.new()
	_water_mat.shader = GameState.get_toilet_water_shader()
	_water_layer = ColorRect.new()
	_water_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_water_layer.material = _water_mat
	add_child(_water_layer)

	_toilet_mat = ShaderMaterial.new()
	_toilet_mat.shader = GameState.get_toilet_skin_shader()
	_toilet_layer = TextureRect.new()
	_toilet_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toilet_layer.texture = GameState.base_porcelain_tex
	_toilet_layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_toilet_layer.stretch_mode = TextureRect.STRETCH_SCALE
	_toilet_layer.material = _toilet_mat
	add_child(_toilet_layer)

	_overlay = _ArenaOverlay.new()
	_overlay.arena = self
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)

	GameState.skin_changed.connect(refresh_toilet_skin)
	GameState.settings_changed.connect(_on_settings_changed)
	resized.connect(_update_layout)

	refresh_toilet_skin()
	_update_layout()
	call_deferred("_update_layout")
	reset_to_ready()


func refresh_toilet_skin() -> void:
	GameState.apply_skin_to_material(_toilet_mat)
	queue_redraw()
	if _overlay != null:
		_overlay.queue_redraw()


func _on_settings_changed() -> void:
	if _water_mat != null:
		_water_mat.set_shader_parameter("show_target_rings", 1.0 if GameState.show_target_rings else 0.0)
	queue_redraw()
	if _overlay != null:
		_overlay.queue_redraw()


func _update_layout() -> void:
	var sz: Vector2 = size
	if sz.x < 10.0 or sz.y < 10.0:
		return

	# Keep generous room for top HUD (~74px) and guy's shoes at bottom (~48px)
	var avail_h: float = maxf(260.0, sz.y - 122.0)
	var avail_w: float = maxf(260.0, sz.x - 100.0)
	var aspect: float = float(ToiletArtBuilder.TEX_W) / float(ToiletArtBuilder.TEX_H)
	var th: float = minf(avail_h * 0.94, avail_w / aspect)
	var tw: float = th * aspect

	var tx: float = (sz.x - tw) * 0.5
	var ty: float = 68.0 + (avail_h - th) * 0.44
	toilet_rect = Rect2(tx, ty, tw, th)
	arena_scale = th / float(ToiletArtBuilder.TEX_H)

	# Water shader quad covers slightly larger than the water ellipse so ceramic edges clip it seamlessly
	var w_pad: float = 1.12
	var ww: float = ToiletArtBuilder.WATER_RADII_UV.x * 2.0 * w_pad * tw
	var wh: float = ToiletArtBuilder.WATER_RADII_UV.y * 2.0 * w_pad * th
	var wcx: float = tx + ToiletArtBuilder.WATER_CENTER_UV.x * tw
	var wcy: float = ty + ToiletArtBuilder.WATER_CENTER_UV.y * th
	water_rect = Rect2(wcx - ww * 0.5, wcy - wh * 0.5, ww, wh)

	bullseye_screen = Vector2(
		tx + ToiletArtBuilder.BULLSEYE_UV.x * tw,
		ty + ToiletArtBuilder.BULLSEYE_UV.y * th
	)
	stream_origin = Vector2(sz.x * 0.5, sz.y + 10.0)

	if _water_layer != null:
		_water_layer.position = water_rect.position
		_water_layer.size = water_rect.size
	if _toilet_layer != null:
		_toilet_layer.position = toilet_rect.position
		_toilet_layer.size = toilet_rect.size

	if phase == Phase.READY:
		_aim_pos = bullseye_screen
		_stream_pos = bullseye_screen

	queue_redraw()
	if _overlay != null:
		_overlay.queue_redraw()


func reset_to_ready() -> void:
	phase = Phase.READY
	SfxPlayer.stop_stream_audio()
	_bladder_pct = 1.0
	_bladder_duration = GameState.get_bladder_duration_sec()
	_round_score = 0
	_point_accum = 0.0
	_current_pts_per_sec = 0.0
	_current_closeness = 0.0
	_current_zone = HitZone.BULLSEYE
	_combo_mult = 1.0
	_peak_combo = 1.0
	_total_stream_sec = 0.0
	_weighted_acc_sum = 0.0
	_bullseye_sec = 0.0
	_miss_sec = 0.0
	_floor_splashes = 0
	_water_yellow = 0.0
	_bullseye_glow = 0.0
	_focus_energy = 1.0
	_focus_active = false
	_pressure_boost = false
	_flush_timer = 0.0
	_flush_progress = 0.0
	_lever_angle = 0.0
	_wet_hit_strength = 0.0
	_surge_active_time = 0.0
	_surge_duration = 0.0
	_surge_label = ""
	_surge_timer = 2.6
	_stream_vel = Vector2.ZERO
	_last_pull_force = Vector2.ZERO
	_droplets.clear()
	_foam_bubbles.clear()
	_floor_puddles.clear()
	_rim_drops.clear()
	_popups.clear()
	for i in range(_ripples.size()):
		_ripples[i] = Vector4(0.5, 0.5, 10.0, 0.0)
	_aim_pos = bullseye_screen
	_stream_pos = bullseye_screen
	_raw_mouse_pos = bullseye_screen
	_sync_water_shader()
	_emit_hud_snapshot()
	queue_redraw()
	if _overlay != null:
		_overlay.queue_redraw()


func start_round() -> void:
	if phase == Phase.FLUSHING:
		return
	reset_to_ready()
	phase = Phase.STREAMING
	_wander_angle = randf() * TAU
	_wander_target_angle = _wander_angle + randf_range(-1.4, 1.4)
	_wander_timer = randf_range(0.8, 1.5)
	_surge_timer = randf_range(2.6, 4.0)
	_raw_mouse_pos = get_local_mouse_position()
	_aim_pos = _compute_aim_from_mouse(_raw_mouse_pos)
	_stream_pos = bullseye_screen + Vector2(randf_range(-18.0, 18.0), randf_range(-14.0, 14.0))
	round_started.emit()
	_emit_hud_snapshot()


func trigger_manual_flush() -> void:
	if phase == Phase.FLUSHING:
		return
	if phase == Phase.STREAMING and GameState.endless_mode:
		_begin_flush(false)
	elif phase == Phase.STREAMING:
		_begin_flush(true)
	elif phase == Phase.READY:
		_begin_flush(false)


func set_gameplay_paused(is_paused: bool) -> void:
	paused_gameplay = is_paused
	if paused_gameplay:
		SfxPlayer.stop_stream_audio()


func _gui_input(event: InputEvent) -> void:
	if paused_gameplay:
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		_raw_mouse_pos = mm.position
		_aim_pos = _compute_aim_from_mouse(_raw_mouse_pos)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_raw_mouse_pos = mb.position
				_aim_pos = _compute_aim_from_mouse(_raw_mouse_pos)
				if phase == Phase.READY:
					start_round()
					return
				_pressure_boost = true
			else:
				_pressure_boost = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_focus_active = mb.pressed


func _unhandled_input(event: InputEvent) -> void:
	if paused_gameplay:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.keycode == KEY_SPACE:
			if k.pressed and not k.echo and phase == Phase.READY:
				start_round()
				get_viewport().set_input_as_handled()
				return
			_focus_active = k.pressed


func _compute_aim_from_mouse(local_pos: Vector2) -> Vector2:
	var sens: float = clampf(GameState.mouse_sensitivity, 0.5, 2.0)
	var delta_v: Vector2 = (local_pos - bullseye_screen) * sens
	var target: Vector2 = bullseye_screen + delta_v
	var pad: float = 24.0
	return Vector2(
		clampf(target.x, pad, maxf(pad + 1.0, size.x - pad)),
		clampf(target.y, 70.0, maxf(72.0, size.y - pad))
	)


func _process(delta: float) -> void:
	if _toilet_layer != null and _toilet_layer.size.x < 10.0 and size.x >= 10.0:
		_update_layout()
	var dt: float = minf(delta, 0.05)
	_time_sec += dt
	_screen_shake = maxf(0.0, _screen_shake - dt * 18.0)
	_wet_hit_strength = maxf(0.0, _wet_hit_strength - dt * 1.4)

	# Age water ripples
	for i in range(_ripples.size()):
		var rp: Vector4 = _ripples[i]
		if rp.z < 5.0:
			rp.z += dt
			_ripples[i] = rp

	if not paused_gameplay:
		# Always keep mouse aim fresh even if mouse moves while hovering children
		var local_m: Vector2 = get_local_mouse_position()
		if Rect2(Vector2.ZERO, size).has_point(local_m):
			_raw_mouse_pos = local_m
			_aim_pos = _compute_aim_from_mouse(_raw_mouse_pos)

		if phase == Phase.STREAMING:
			_step_streaming(dt)
		elif phase == Phase.FLUSHING:
			_step_flushing(dt)
		else:
			_bullseye_glow = lerpf(_bullseye_glow, 0.25 + 0.15 * sin(_time_sec * 3.0), dt * 4.0)
			SfxPlayer.stop_stream_audio()

		_step_particles(dt)
		_step_popups(dt)

	_sync_water_shader()
	if _toilet_mat != null:
		_toilet_mat.set_shader_parameter("time_sec", _time_sec)
		_toilet_mat.set_shader_parameter("wet_hit_uv", _wet_hit_uv)
		_toilet_mat.set_shader_parameter("wet_hit_strength", _wet_hit_strength)

	# Apply subtle camera shake to toilet + water when spraying floor
	var shake_off := Vector2.ZERO
	if _screen_shake > 0.05:
		shake_off = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _screen_shake
	if _water_layer != null:
		_water_layer.position = water_rect.position + shake_off
	if _toilet_layer != null:
		_toilet_layer.position = toilet_rect.position + shake_off

	queue_redraw()
	if _overlay != null:
		_overlay.queue_redraw()

	_hud_emit_cd -= dt
	if _hud_emit_cd <= 0.0:
		_hud_emit_cd = 0.065
		_emit_hud_snapshot()


func _step_streaming(dt: float) -> void:
	_total_stream_sec += dt

	# Keep hold states synced directly with Input so releasing over HUD/window edges never sticks
	_pressure_boost = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	_focus_active = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_key_pressed(KEY_SPACE)

	# 1. Focus Hold energy (RMB / Space calms pulls temporarily)
	var using_focus: bool = _focus_active and _focus_energy > 0.03
	if using_focus:
		_focus_energy = maxf(0.0, _focus_energy - dt * 0.44)
	else:
		_focus_energy = minf(1.0, _focus_energy + dt * GameState.get_focus_recharge_rate())

	# 2. Drain bladder (unless Endless Freeplay)
	var pressure_mult: float = 1.25 if _pressure_boost else 1.0
	if not GameState.endless_mode:
		var drain_rate: float = (1.0 / maxf(10.0, _bladder_duration)) * (1.16 if _pressure_boost else 1.0)
		_bladder_pct = maxf(0.0, _bladder_pct - drain_rate * dt)
		if _bladder_pct <= 0.0:
			_begin_flush(true)
			return

	# 3. Compute Multi-Layered Random Directional Pull Force!
	var diff_scale: float = 0.64 if GameState.difficulty == 0 else (1.0 if GameState.difficulty == 1 else 1.40)
	var steady_scale: float = GameState.get_pull_dampen_factor()
	var focus_scale: float = (1.0 - GameState.get_focus_power()) if using_focus else 1.0
	var boost_chaos: float = 1.26 if _pressure_boost else 1.0
	# End-of-stream sputter adds fun erratic wobble during final 18% of bladder
	var sputter_boost: float = 1.0
	if not GameState.endless_mode and _bladder_pct < 0.18:
		sputter_boost = 1.0 + (0.18 - _bladder_pct) * 2.4

	var total_pull_mult: float = diff_scale * steady_scale * focus_scale * boost_chaos * sputter_boost * arena_scale

	# Layer A: Smoothly wandering random directional drift (picks brand-new compass angles)
	_wander_timer -= dt
	if _wander_timer <= 0.0:
		_wander_timer = randf_range(0.75, 1.85)
		_wander_target_angle = randf() * TAU
		_wander_target_strength = randf_range(0.65, 1.35)
	_wander_angle = lerp_angle(_wander_angle, _wander_target_angle, clampf(dt * 2.6, 0.0, 1.0))
	_wander_strength = lerpf(_wander_strength, _wander_target_strength, clampf(dt * 2.2, 0.0, 1.0))
	var f_wander: Vector2 = Vector2.from_angle(_wander_angle) * (680.0 * _wander_strength)

	# Layer B: Sudden Random Directional Pull Surge Events!
	var f_surge := Vector2.ZERO
	if _surge_active_time > 0.0:
		_surge_active_time = maxf(0.0, _surge_active_time - dt)
		var norm_t: float = 1.0 - (_surge_active_time / maxf(0.01, _surge_duration))
		var env: float = sin(clampf(norm_t, 0.0, 1.0) * PI)
		if _surge_kind == 0:
			# Strong steady directional pull (Left, Right, Up, Down, or Diagonal)
			f_surge = _surge_dir * (_surge_strength * env)
		elif _surge_kind == 1:
			# Shiver jolt: rapid horizontal/diagonal shaking!
			var perp := Vector2(-_surge_dir.y, _surge_dir.x)
			f_surge = (_surge_dir * 0.45 + perp * sin(_time_sec * 23.0)) * (_surge_strength * 0.92 * env)
		else:
			# Orbiting swirl pull!
			var orbit_ang: float = _time_sec * 4.4
			f_surge = Vector2.from_angle(orbit_ang) * (_surge_strength * 0.95 * env)
		if _surge_active_time <= 0.0:
			_surge_label = ""
	else:
		_surge_timer -= dt
		if _surge_timer <= 0.0:
			_trigger_random_pull_surge()

	# Layer C: Organic pressurized liquid turbulence jitter
	var f_jitter := Vector2(
		sin(_time_sec * 9.3) * 165.0 + cos(_time_sec * 17.1) * 95.0,
		cos(_time_sec * 11.7) * 150.0 + sin(_time_sec * 19.4) * 85.0
	)

	var raw_pull: Vector2 = (f_wander + f_surge + f_jitter) * total_pull_mult
	_last_pull_force = raw_pull

	# 4. Responsive Spring-Damper Physics: Mouse Aim vs Random Pulls!
	var k_spring: float = 20.5
	var k_damp: float = 7.4
	var accel: Vector2 = (_aim_pos - _stream_pos) * k_spring + raw_pull - _stream_vel * k_damp
	_stream_vel += accel * dt
	_stream_pos += _stream_vel * dt

	# Keep impact inside arena viewport bounds
	var margin: float = 18.0
	_stream_pos.x = clampf(_stream_pos.x, margin, maxf(margin + 1.0, size.x - margin))
	_stream_pos.y = clampf(_stream_pos.y, 70.0, maxf(72.0, size.y - margin))

	# 5. Evaluate Proximity to Toilet Bullseye Center & Zone!
	var eval: Dictionary = _evaluate_hit_position(_stream_pos)
	_current_zone = int(eval["zone"])
	_current_closeness = float(eval["closeness"])
	var uv: Vector2 = eval["uv"] as Vector2

	# 6. Continuous Proximity Scoring + Streak Combo!
	var base_rate: float = 0.0
	match _current_zone:
		HitZone.BULLSEYE:
			# Dead center: massive reward scaling smoothly from 115 -> 170 pts/sec!
			var bull_t: float = clampf((_current_closeness - 0.88) / 0.12, 0.0, 1.0)
			base_rate = lerpf(118.0, 175.0, bull_t)
			_combo_mult = minf(5.0, _combo_mult + dt * 0.58)
			_bullseye_sec += dt
			_bullseye_glow = lerpf(_bullseye_glow, 1.0, dt * 8.0)
			_ping_accum += dt
			if _ping_accum >= 0.72:
				_ping_accum = 0.0
				SfxPlayer.play_bullseye_ping(_combo_mult)
		HitZone.WATER:
			var wat_t: float = clampf((_current_closeness - 0.58) / 0.30, 0.0, 1.0)
			base_rate = lerpf(54.0, 114.0, wat_t)
			_combo_mult = minf(5.0, _combo_mult + dt * 0.24)
			_bullseye_glow = lerpf(_bullseye_glow, 0.45, dt * 6.0)
		HitZone.INNER_WALL:
			var wall_t: float = clampf((_current_closeness - 0.26) / 0.30, 0.0, 1.0)
			base_rate = lerpf(22.0, 50.0, wall_t)
			_combo_mult = maxf(1.0, _combo_mult - dt * 0.12)
			_bullseye_glow = lerpf(_bullseye_glow, 0.12, dt * 6.0)
		HitZone.RIM:
			var rim_t: float = clampf((_current_closeness - 0.05) / 0.21, 0.0, 1.0)
			base_rate = lerpf(5.0, 18.0, rim_t)
			_combo_mult = maxf(1.0, _combo_mult - dt * 0.65)
			_bullseye_glow = lerpf(_bullseye_glow, 0.0, dt * 8.0)
		_:
			base_rate = 0.0
			_combo_mult = maxf(1.0, _combo_mult - dt * 2.4)
			_miss_sec += dt
			_bullseye_glow = lerpf(_bullseye_glow, 0.0, dt * 10.0)
			_screen_shake = maxf(_screen_shake, 2.2)

	if _combo_mult > _peak_combo:
		_peak_combo = _combo_mult

	_weighted_acc_sum += _current_closeness * dt

	var diff_pts_mult: float = 0.85 if GameState.difficulty == 0 else (1.0 if GameState.difficulty == 1 else 1.35)
	_current_pts_per_sec = base_rate * _combo_mult * pressure_mult * diff_pts_mult * GameState.get_points_multiplier()

	_point_accum += _current_pts_per_sec * dt
	var whole_pts: int = int(floor(_point_accum))
	if whole_pts > 0:
		_point_accum -= float(whole_pts)
		_round_score += whole_pts
		_popup_points_buf += whole_pts
		GameState.add_points(whole_pts)

	# Floating +PTS popups bundled cleanly every ~0.34s so screen stays readable & juicy
	_popup_accum += dt
	if _popup_accum >= 0.34 and _popup_points_buf > 0:
		var pop_col: Color = UiThemeFactory.ACCENT_GOLD if _current_zone == HitZone.BULLSEYE else (
			UiThemeFactory.ACCENT_MINT if _current_zone == HitZone.WATER else UiThemeFactory.TEXT_SECONDARY
		)
		var tag: String = "+%d" % _popup_points_buf
		if _current_zone == HitZone.BULLSEYE and _combo_mult >= 2.0:
			tag = "+%d  BULLSEYE!" % _popup_points_buf
		_spawn_popup(_stream_pos + Vector2(randf_range(-16.0, 16.0), -18.0), tag, pop_col, 15 if _current_zone == HitZone.BULLSEYE else 12)
		_popup_points_buf = 0
		_popup_accum = 0.0

	# 7. Surface-Specific Visual & Audio FX!
	var audio_zone: int = 0
	if _current_zone == HitZone.BULLSEYE:
		audio_zone = 0
	elif _current_zone == HitZone.WATER:
		audio_zone = 1
	elif _current_zone == HitZone.INNER_WALL:
		audio_zone = 2
	elif _current_zone == HitZone.RIM:
		audio_zone = 3
	else:
		audio_zone = 4
	SfxPlayer.set_stream_audio(true, audio_zone, _current_closeness, pressure_mult)

	if _current_zone == HitZone.BULLSEYE or _current_zone == HitZone.WATER:
		_water_yellow = minf(1.0, _water_yellow + dt * 0.065)
		_ripple_cd -= dt
		if _ripple_cd <= 0.0:
			_ripple_cd = 0.16 if _pressure_boost else 0.22
			var w_uv: Vector2 = (_stream_pos - water_rect.position) / Vector2(maxf(1.0, water_rect.size.x), maxf(1.0, water_rect.size.y))
			_ripples[_ripple_idx] = Vector4(clampf(w_uv.x, 0.08, 0.92), clampf(w_uv.y, 0.08, 0.92), 0.0, 1.0 if _current_zone == HitZone.BULLSEYE else 0.78)
			_ripple_idx = (_ripple_idx + 1) % _ripples.size()

		_foam_cd -= dt
		if _foam_cd <= 0.0 and _foam_bubbles.size() < 48:
			_foam_cd = 0.11
			var ang: float = randf() * TAU
			var dist: float = randf_range(4.0, 26.0) * arena_scale
			_foam_bubbles.append({
				"pos": _stream_pos + Vector2.from_angle(ang) * dist,
				"vel": Vector2.from_angle(ang) * randf_range(6.0, 24.0),
				"r": randf_range(2.2, 6.2) * arena_scale,
				"life": randf_range(2.4, 5.2),
				"max_life": 5.2,
			})
		_spawn_splash_droplets(_stream_pos, 2 if _pressure_boost else 1, Color("#FFF4B8"), 85.0)
	elif _current_zone == HitZone.INNER_WALL or _current_zone == HitZone.RIM:
		_wet_hit_uv = uv
		_wet_hit_strength = 1.0
		_spawn_splash_droplets(_stream_pos, 3, Color("#FFD84D"), 145.0)
		_puddle_cd -= dt
		if _puddle_cd <= 0.0 and _rim_drops.size() < 42:
			_puddle_cd = 0.16
			_rim_drops.append({
				"pos": _stream_pos + Vector2(randf_range(-6.0, 6.0), randf_range(-6.0, 6.0)),
				"r": randf_range(2.5, 6.0) * arena_scale,
				"alpha": 0.72,
			})
	else:
		# Floor / Tank miss -> splatters puddles!
		_spawn_splash_droplets(_stream_pos, 4, Color("#FFD036"), 195.0)
		_puddle_cd -= dt
		if _puddle_cd <= 0.0:
			_puddle_cd = 0.14
			_floor_splashes += 1
			SfxPlayer.play_miss_splat()
			if _floor_puddles.size() < 64:
				_floor_puddles.append({
					"pos": _stream_pos + Vector2(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0)),
					"rx": randf_range(8.0, 22.0) * arena_scale,
					"ry": randf_range(6.0, 16.0) * arena_scale,
					"alpha": 0.65,
				})


func _trigger_random_pull_surge() -> void:
	var diff_cd: float = 1.35 if GameState.difficulty == 0 else (1.0 if GameState.difficulty == 1 else 0.72)
	_surge_timer = randf_range(2.4, 4.4) * diff_cd
	_surge_duration = randf_range(1.45, 2.55)
	_surge_active_time = _surge_duration

	var roll: int = randi() % 8
	match roll:
		0:
			_surge_kind = 0
			_surge_dir = Vector2(-1.0, randf_range(-0.25, 0.25)).normalized()
			_surge_strength = randf_range(1250.0, 1680.0)
			_surge_label = "SUDDEN LEFT PULL!"
		1:
			_surge_kind = 0
			_surge_dir = Vector2(1.0, randf_range(-0.25, 0.25)).normalized()
			_surge_strength = randf_range(1250.0, 1680.0)
			_surge_label = "SUDDEN RIGHT PULL!"
		2:
			_surge_kind = 0
			_surge_dir = Vector2(randf_range(-0.35, 0.35), -1.0).normalized()
			_surge_strength = randf_range(1220.0, 1650.0)
			_surge_label = "HIGH PRESSURE OVERSHOOT!"
		3:
			_surge_kind = 0
			_surge_dir = Vector2(randf_range(-0.35, 0.35), 1.0).normalized()
			_surge_strength = randf_range(1150.0, 1540.0)
			_surge_label = "ARC DROP PULLBACK!"
		4, 5:
			_surge_kind = 0
			var diag_ang: float = (PI * 0.25) + float(randi() % 4) * (PI * 0.5)
			_surge_dir = Vector2.from_angle(diag_ang)
			_surge_strength = randf_range(1300.0, 1750.0)
			_surge_label = "DIAGONAL CROSS-DRAFT!"
		6:
			_surge_kind = 1
			_surge_dir = Vector2.from_angle(randf() * TAU)
			_surge_strength = randf_range(1350.0, 1780.0)
			_surge_label = "PEE SHIVER JOLT!"
		_:
			_surge_kind = 2
			_surge_dir = Vector2.RIGHT
			_surge_strength = randf_range(1250.0, 1620.0)
			_surge_label = "VORTEX SWIRL DRIFT!"

	SfxPlayer.play_pull_gust()
	pull_event_triggered.emit(_surge_label, _surge_dir)


func _begin_flush(emit_summary_after: bool) -> void:
	phase = Phase.FLUSHING
	SfxPlayer.stop_stream_audio()
	SfxPlayer.play_flush()
	_flush_timer = 0.0
	_flush_progress = 0.0
	_surge_label = ""
	set_meta("emit_summary_after_flush", emit_summary_after)
	_emit_hud_snapshot()


func _step_flushing(dt: float) -> void:
	_flush_timer += dt
	var dur: float = 1.65
	_flush_progress = clampf(_flush_timer / dur, 0.0, 1.0)
	# Chrome lever presses down sharply then springs back
	if _flush_progress < 0.25:
		_lever_angle = lerpf(0.0, -0.58, _flush_progress / 0.25)
	else:
		_lever_angle = lerpf(-0.58, 0.0, clampf((_flush_progress - 0.25) / 0.35, 0.0, 1.0))

	# Pull foam bubbles into the drain swirl & mop puddles cleanly
	for b in _foam_bubbles:
		var bp: Vector2 = b["pos"] as Vector2
		var to_c: Vector2 = bullseye_screen - bp
		var tang := Vector2(-to_c.y, to_c.x).normalized()
		b["pos"] = bp + (to_c * 3.8 + tang * 140.0 * arena_scale) * dt
		b["r"] = maxf(0.5, float(b["r"]) * (1.0 - dt * 1.4))

	for p in _floor_puddles:
		p["alpha"] = maxf(0.0, float(p["alpha"]) - dt * 0.9)
	for rd in _rim_drops:
		rd["alpha"] = maxf(0.0, float(rd["alpha"]) - dt * 1.2)

	if _flush_progress >= 1.0:
		_flush_progress = 0.0
		_lever_angle = 0.0
		_water_yellow = 0.0
		_foam_bubbles.clear()
		_floor_puddles.clear()
		_rim_drops.clear()

		var emit_sum: bool = bool(get_meta("emit_summary_after_flush", true))
		if emit_sum:
			_finish_round_and_emit_summary()
		else:
			reset_to_ready()


func _finish_round_and_emit_summary() -> void:
	phase = Phase.SUMMARY
	var avg_acc: float = 0.0
	if _total_stream_sec > 0.01:
		avg_acc = clampf((_weighted_acc_sum / _total_stream_sec) * 100.0, 0.0, 100.0)
	var clean_floor: bool = _floor_splashes == 0 and _total_stream_sec >= 5.0
	var clean_bonus: int = int(round(350.0 * GameState.get_points_multiplier())) if clean_floor else 0
	if clean_bonus > 0:
		_round_score += clean_bonus
		GameState.add_points(clean_bonus)

	var grade: String = "D"
	if avg_acc >= 88.0 and clean_floor:
		grade = "S+"
	elif avg_acc >= 82.0:
		grade = "S"
	elif avg_acc >= 70.0:
		grade = "A"
	elif avg_acc >= 56.0:
		grade = "B"
	elif avg_acc >= 40.0:
		grade = "C"

	GameState.record_round_result(_round_score, avg_acc, _peak_combo, clean_floor)
	SfxPlayer.play_round_complete(grade == "S+" or grade == "S" or grade == "A")

	var summary: Dictionary = {
		"round_score": _round_score,
		"clean_bonus": clean_bonus,
		"clean_floor": clean_floor,
		"accuracy_pct": avg_acc,
		"bullseye_sec": _bullseye_sec,
		"peak_combo": _peak_combo,
		"floor_splashes": _floor_splashes,
		"grade": grade,
	}
	round_finished.emit(summary)
	_emit_hud_snapshot()


func _evaluate_hit_position(screen_pos: Vector2) -> Dictionary:
	var uv := Vector2(
		(screen_pos.x - toilet_rect.position.x) / maxf(1.0, toilet_rect.size.x),
		(screen_pos.y - toilet_rect.position.y) / maxf(1.0, toilet_rect.size.y)
	)
	var water_d: float = _ellipse_dist(uv, ToiletArtBuilder.WATER_CENTER_UV, ToiletArtBuilder.WATER_RADII_UV)
	var inner_d: float = _ellipse_dist(uv, ToiletArtBuilder.INNER_BOWL_CENTER_UV, ToiletArtBuilder.INNER_BOWL_RADII_UV)
	var outer_d: float = _ellipse_dist(uv, ToiletArtBuilder.OUTER_RIM_CENTER_UV, ToiletArtBuilder.OUTER_RIM_RADII_UV)

	if water_d <= 0.28:
		var bull_close: float = lerpf(1.0, 0.88, clampf(water_d / 0.28, 0.0, 1.0))
		return {"zone": HitZone.BULLSEYE, "closeness": bull_close, "uv": uv}
	if water_d <= 1.0:
		var wat_close: float = lerpf(0.88, 0.58, clampf((water_d - 0.28) / 0.72, 0.0, 1.0))
		return {"zone": HitZone.WATER, "closeness": wat_close, "uv": uv}
	if inner_d <= 1.0:
		var t_wall: float = clampf((inner_d - 0.72) / 0.28, 0.0, 1.0)
		var wall_close: float = lerpf(0.56, 0.26, t_wall)
		return {"zone": HitZone.INNER_WALL, "closeness": wall_close, "uv": uv}
	if outer_d <= 1.0:
		var t_rim: float = clampf((outer_d - 0.76) / 0.24, 0.0, 1.0)
		var rim_close: float = lerpf(0.24, 0.05, t_rim)
		return {"zone": HitZone.RIM, "closeness": rim_close, "uv": uv}
	return {"zone": HitZone.FLOOR_MISS, "closeness": 0.0, "uv": uv}


func _ellipse_dist(uv: Vector2, c: Vector2, r: Vector2) -> float:
	var dx: float = (uv.x - c.x) / r.x
	var dy: float = (uv.y - c.y) / r.y
	return sqrt(dx * dx + dy * dy)


func _spawn_splash_droplets(pos: Vector2, count: int, col: Color, speed: float) -> void:
	if _droplets.size() > 140:
		return
	for _i in range(count):
		var ang: float = randf() * TAU
		var spd: float = randf_range(speed * 0.45, speed * 1.15) * arena_scale
		_droplets.append({
			"pos": pos,
			"vel": Vector2.from_angle(ang) * spd + Vector2(0.0, -randf_range(25.0, 75.0)),
			"r": randf_range(1.6, 3.8) * arena_scale,
			"col": col,
			"life": randf_range(0.18, 0.42),
			"max_life": 0.42,
		})


func _spawn_popup(pos: Vector2, txt: String, col: Color, fsize: int = 14) -> void:
	if _popups.size() > 28:
		_popups.remove_at(0)
	_popups.append({
		"pos": pos,
		"text": txt,
		"col": col,
		"size": fsize,
		"life": 0.88,
		"max_life": 0.88,
	})


func _step_particles(dt: float) -> void:
	for i in range(_droplets.size() - 1, -1, -1):
		var d: Dictionary = _droplets[i]
		d["life"] = float(d["life"]) - dt
		if float(d["life"]) <= 0.0:
			_droplets.remove_at(i)
			continue
		var v: Vector2 = d["vel"] as Vector2
		v.y += 380.0 * dt
		d["vel"] = v
		d["pos"] = (d["pos"] as Vector2) + v * dt

	for i in range(_foam_bubbles.size() - 1, -1, -1):
		var b: Dictionary = _foam_bubbles[i]
		b["life"] = float(b["life"]) - dt
		if float(b["life"]) <= 0.0:
			_foam_bubbles.remove_at(i)
			continue
		var bv: Vector2 = (b["vel"] as Vector2) * (1.0 - dt * 2.2)
		b["vel"] = bv
		var bp: Vector2 = (b["pos"] as Vector2) + bv * dt
		# Keep foam gently inside water oval
		var uv_w := Vector2(
			(bp.x - toilet_rect.position.x) / maxf(1.0, toilet_rect.size.x),
			(bp.y - toilet_rect.position.y) / maxf(1.0, toilet_rect.size.y)
		)
		if _ellipse_dist(uv_w, ToiletArtBuilder.WATER_CENTER_UV, ToiletArtBuilder.WATER_RADII_UV) > 0.92:
			bp = bp.lerp(bullseye_screen, dt * 4.0)
		b["pos"] = bp


func _step_popups(dt: float) -> void:
	for i in range(_popups.size() - 1, -1, -1):
		var p: Dictionary = _popups[i]
		p["life"] = float(p["life"]) - dt
		if float(p["life"]) <= 0.0:
			_popups.remove_at(i)
			continue
		p["pos"] = (p["pos"] as Vector2) + Vector2(0.0, -48.0 * dt)


func _sync_water_shader() -> void:
	if _water_mat == null:
		return
	_water_mat.set_shader_parameter("time_sec", _time_sec)
	_water_mat.set_shader_parameter("yellow_tint", _water_yellow)
	_water_mat.set_shader_parameter("flush_progress", _flush_progress)
	_water_mat.set_shader_parameter("bullseye_glow", _bullseye_glow)
	_water_mat.set_shader_parameter("show_target_rings", 1.0 if GameState.show_target_rings else 0.0)
	_water_mat.set_shader_parameter("ripple_0", _ripples[0])
	_water_mat.set_shader_parameter("ripple_1", _ripples[1])
	_water_mat.set_shader_parameter("ripple_2", _ripples[2])
	_water_mat.set_shader_parameter("ripple_3", _ripples[3])


func _emit_hud_snapshot() -> void:
	var acc_pct: float = 0.0
	if _total_stream_sec > 0.05:
		acc_pct = clampf((_weighted_acc_sum / _total_stream_sec) * 100.0, 0.0, 100.0)
	hud_updated.emit({
		"phase": phase,
		"round_score": _round_score,
		"pts_per_sec": _current_pts_per_sec,
		"closeness": _current_closeness,
		"zone": _current_zone,
		"combo_mult": _combo_mult,
		"bladder_pct": _bladder_pct,
		"focus_energy": _focus_energy,
		"accuracy_pct": acc_pct,
		"surge_label": _surge_label,
		"pressure_boost": _pressure_boost,
		"focus_active": _focus_active and _focus_energy > 0.03,
	})


func _draw() -> void:
	## Draws the stylized bathroom floor tiles, wall baseboard, bath mat, TP holder,
	## toilet ambient drop shadow, and floor miss puddles UNDER the toilet & water!
	var sz: Vector2 = size
	if sz.x <= 2.0 or sz.y <= 2.0:
		return

	# 1. Bathroom Wall Top Band + Baseboard behind toilet tank
	var wall_y: float = toilet_rect.position.y + toilet_rect.size.y * 0.14
	draw_rect(Rect2(0.0, 0.0, sz.x, wall_y), Color("#17283A"))
	# Subtle subway wall tile grid
	var w_tile_w: float = 68.0 * arena_scale
	var w_tile_h: float = 34.0 * arena_scale
	var wy: float = 0.0
	var wrow: int = 0
	while wy < wall_y:
		var x_off: float = (w_tile_w * 0.5) if ((wrow & 1) == 1) else 0.0
		var wx: float = -x_off
		while wx < sz.x:
			draw_rect(Rect2(wx + 1.0, wy + 1.0, w_tile_w - 2.0, w_tile_h - 2.0), Color(0.14, 0.24, 0.34, 0.55))
			wx += w_tile_w
		wy += w_tile_h
		wrow += 1
	# Baseboard molding strip
	draw_rect(Rect2(0.0, wall_y - 10.0, sz.x, 12.0), Color("#2B435C"))
	draw_rect(Rect2(0.0, wall_y + 2.0, sz.x, 5.0), Color(0.03, 0.06, 0.11, 0.55))

	# 2. Checkered Ceramic Bathroom Floor Tiles
	draw_rect(Rect2(0.0, wall_y + 2.0, sz.x, sz.y - wall_y), Color("#1D3044"))
	var tile_sz: float = maxf(46.0, 74.0 * arena_scale)
	var start_x: float = fmod(sz.x * 0.5, tile_sz) - tile_sz
	var fy: float = wall_y + 2.0
	var r_idx: int = 0
	while fy < sz.y + tile_sz:
		var fx: float = start_x
		var c_idx: int = 0
		while fx < sz.x + tile_sz:
			var alt: bool = ((r_idx + c_idx) & 1) == 0
			var base_tile: Color = Color("#243A52") if alt else Color("#1B2D40")
			# Warm overhead bathroom spotlight brightening near toilet center
			var tile_c := Vector2(fx + tile_sz * 0.5, fy + tile_sz * 0.5)
			var spot_d: float = tile_c.distance_to(bullseye_screen) / maxf(260.0, sz.x * 0.55)
			var light_boost: float = clampf(1.0 - spot_d * 0.58, 0.42, 1.08)
			var tc := Color(
				clampf(base_tile.r * light_boost, 0.0, 1.0),
				clampf(base_tile.g * light_boost, 0.0, 1.0),
				clampf(base_tile.b * light_boost, 0.0, 1.0),
				1.0
			)
			draw_rect(Rect2(fx + 1.5, fy + 1.5, tile_sz - 3.0, tile_sz - 3.0), tc)
			# Subtle tile edge highlight
			draw_line(Vector2(fx + 2.0, fy + 2.0), Vector2(fx + tile_sz - 2.0, fy + 2.0), Color(1.0, 1.0, 1.0, 0.05), 1.0)
			fx += tile_sz
			c_idx += 1
		fy += tile_sz
		r_idx += 1

	# 3. Cozy U-Shaped Bath Mat hugging the front floor around the toilet
	var mat_c := Vector2(toilet_rect.get_center().x, toilet_rect.position.y + toilet_rect.size.y * 0.88)
	_draw_filled_ellipse(mat_c + Vector2(0.0, 6.0), toilet_rect.size.x * 0.62, toilet_rect.size.y * 0.25, Color(0.03, 0.07, 0.12, 0.42))
	_draw_filled_ellipse(mat_c, toilet_rect.size.x * 0.60, toilet_rect.size.y * 0.24, Color("#2A5268"))
	_draw_filled_ellipse(mat_c, toilet_rect.size.x * 0.55, toilet_rect.size.y * 0.20, Color("#33627B"))

	# 4. Cute Decorative Toilet Paper Roll mounted on the right side wall
	var tp_x: float = minf(sz.x - 95.0, toilet_rect.end.x + 110.0 * arena_scale)
	var tp_y: float = toilet_rect.position.y + toilet_rect.size.y * 0.28
	if tp_x > toilet_rect.end.x + 30.0:
		draw_rect(Rect2(tp_x - 36.0, tp_y - 8.0, 72.0, 16.0), Color("#7F95AD"))
		draw_rect(Rect2(tp_x - 28.0, tp_y - 24.0, 56.0, 48.0), Color("#EEF4F9"))
		draw_rect(Rect2(tp_x - 28.0, tp_y + 18.0, 56.0, 16.0), Color("#DCE7F0"))
		draw_line(Vector2(tp_x - 28.0, tp_y + 18.0), Vector2(tp_x + 28.0, tp_y + 18.0), Color("#BCCCDD"), 1.5)

	# 5. Soft Ambient Contact Shadow underneath the Toilet
	var sh_c := Vector2(toilet_rect.get_center().x, toilet_rect.position.y + toilet_rect.size.y * 0.67)
	_draw_filled_ellipse(sh_c + Vector2(0.0, 14.0 * arena_scale), toilet_rect.size.x * 0.44, toilet_rect.size.y * 0.33, Color(0.02, 0.05, 0.09, 0.48))
	draw_rect(
		Rect2(
			toilet_rect.position.x + toilet_rect.size.x * 0.14,
			toilet_rect.position.y + toilet_rect.size.y * 0.08,
			toilet_rect.size.x * 0.72,
			toilet_rect.size.y * 0.27
		),
		Color(0.02, 0.05, 0.09, 0.36)
	)

	# 6. Floor Miss Puddles (translucent golden splashes on the bathroom floor!)
	for p in _floor_puddles:
		var a: float = float(p["alpha"])
		if a <= 0.02:
			continue
		var pos: Vector2 = p["pos"] as Vector2
		var rx: float = float(p["rx"])
		var ry: float = float(p["ry"])
		_draw_filled_ellipse(pos, rx, ry, Color(0.95, 0.78, 0.16, a * 0.56))
		_draw_filled_ellipse(pos - Vector2(rx * 0.25, ry * 0.25), rx * 0.32, ry * 0.24, Color(1.0, 0.97, 0.75, a * 0.42))


func _draw_filled_ellipse(center: Vector2, rx: float, ry: float, col: Color, segs: int = 28) -> void:
	var pts := PackedVector2Array()
	pts.resize(segs)
	for i in range(segs):
		var a: float = TAU * float(i) / float(segs)
		pts[i] = Vector2(center.x + cos(a) * rx, center.y + sin(a) * ry)
	draw_colored_polygon(pts, col)


func draw_foreground_overlay(canvas: Control) -> void:
	## Called by _ArenaOverlay to draw everything ABOVE the toilet & water layers:
	## foam bubbles, rim drops, animated flush lever, standing guy shoes, parabolic stream,
	## impact splash particles, mouse reticle + random pull vector arrow, and floating popups!
	var font: Font = ThemeDB.fallback_font

	# 1. Water Foam Bubbles inside bowl
	for b in _foam_bubbles:
		var bp: Vector2 = b["pos"] as Vector2
		var r: float = float(b["r"])
		var a: float = clampf(float(b["life"]) / maxf(0.1, float(b["max_life"])), 0.0, 1.0)
		canvas.draw_circle(bp, r, Color(1.0, 0.99, 0.90, a * 0.62))
		canvas.draw_arc(bp, r, 0.0, TAU, 12, Color(1.0, 1.0, 1.0, a * 0.78), 1.1, true)

	# 2. Wet Golden Drops clinging on the porcelain rim
	for rd in _rim_drops:
		var a: float = float(rd["alpha"])
		if a <= 0.02:
			continue
		var rp: Vector2 = rd["pos"] as Vector2
		var rr: float = float(rd["r"])
		canvas.draw_circle(rp, rr, Color(0.98, 0.82, 0.18, a * 0.68))
		canvas.draw_circle(rp - Vector2(rr * 0.3, rr * 0.3), rr * 0.32, Color(1.0, 1.0, 0.85, a * 0.75))

	# 3. Animated Chrome Flush Lever Overlay during Flush!
	if absf(_lever_angle) > 0.01:
		var piv := Vector2(
			toilet_rect.position.x + toilet_rect.size.x * 0.205,
			toilet_rect.position.y + toilet_rect.size.y * 0.256
		)
		var bar_len: float = toilet_rect.size.x * 0.088
		var tip: Vector2 = piv + Vector2(-cos(_lever_angle), sin(_lever_angle)) * bar_len
		canvas.draw_line(piv, tip, Color("#D6E2EE"), 8.0 * arena_scale, true)
		canvas.draw_line(piv, tip, Color("#FFFFFF"), 3.0 * arena_scale, true)
		canvas.draw_circle(piv, 9.0 * arena_scale, Color("#B4C6D8"))

	# 4. Stylized Guy's Shoes / Standing Stance at the Bottom Edge (sways as you lean to aim!)
	var sway_x: float = clampf((_aim_pos.x - size.x * 0.5) * 0.14, -42.0, 42.0)
	var foot_y: float = size.y - 8.0
	var l_foot := Vector2(size.x * 0.5 - 92.0 * arena_scale + sway_x * 0.55, foot_y)
	var r_foot := Vector2(size.x * 0.5 + 92.0 * arena_scale + sway_x * 0.55, foot_y)
	_draw_sneaker(canvas, l_foot, -0.16, arena_scale)
	_draw_sneaker(canvas, r_foot, 0.16, arena_scale)

	# 5. Live 2.5D Parabolic Piss Stream!
	if phase == Phase.STREAMING:
		_draw_parabolic_stream(canvas, sway_x)

	# 6. Splash Droplets
	for d in _droplets:
		var a: float = clampf(float(d["life"]) / maxf(0.05, float(d["max_life"])), 0.0, 1.0)
		var dc: Color = d["col"] as Color
		dc.a = a * 0.92
		canvas.draw_circle(d["pos"] as Vector2, float(d["r"]), dc)

	# 7. Mouse Aim Reticle, Pull Tether & Live Random Pull Arrow!
	if phase == Phase.STREAMING or phase == Phase.READY:
		_draw_aim_and_pull_indicators(canvas)

	# 8. Ready Prompt Banner right over bowl before clicking Start
	if phase == Phase.READY and not paused_gameplay:
		var pulse: float = 0.78 + 0.22 * sin(_time_sec * 4.5)
		var prompt_pos := Vector2(bullseye_screen.x, toilet_rect.position.y + toilet_rect.size.y * 0.93)
		var p_txt: String = "CLICK OR PRESS SPACE TO START STREAM  •  STEER WITH MOUSE"
		var tw: float = font.get_string_size(p_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 14).x
		var pill := Rect2(prompt_pos.x - tw * 0.5 - 18.0, prompt_pos.y - 16.0, tw + 36.0, 32.0)
		canvas.draw_rect(pill, Color(0.04, 0.09, 0.15, 0.86 * pulse))
		canvas.draw_rect(pill, Color(1.0, 0.83, 0.23, 0.90 * pulse), false, 1.8)
		canvas.draw_string(font, Vector2(prompt_pos.x - tw * 0.5, prompt_pos.y + 5.0), p_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.94, 0.68, pulse))

	# 9. Floating Score Popups
	for p in _popups:
		var a: float = clampf(float(p["life"]) / maxf(0.05, float(p["max_life"])), 0.0, 1.0)
		var col: Color = p["col"] as Color
		col.a = a
		var pos: Vector2 = p["pos"] as Vector2
		var fs: int = int(p["size"])
		var txt: String = String(p["text"])
		var sw: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		canvas.draw_string(font, Vector2(pos.x - sw * 0.5 + 1.0, pos.y + 1.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.0, 0.0, 0.0, a * 0.72))
		canvas.draw_string(font, Vector2(pos.x - sw * 0.5, pos.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _draw_sneaker(canvas: Control, foot_pos: Vector2, rot: float, sc: float) -> void:
	var rx: float = 28.0 * sc
	var ry: float = 46.0 * sc
	var pts_body := PackedVector2Array()
	var pts_toe := PackedVector2Array()
	var cr: float = cos(rot)
	var sr: float = sin(rot)
	for i in range(18):
		var a: float = TAU * float(i) / 18.0
		var lx: float = cos(a) * rx
		var ly: float = sin(a) * ry
		pts_body.append(foot_pos + Vector2(lx * cr - ly * sr, lx * sr + ly * cr))
	for i in range(12):
		var a: float = PI + PI * float(i) / 11.0
		var lx: float = cos(a) * rx * 0.86
		var ly: float = sin(a) * ry * 0.42 - ry * 0.52
		pts_toe.append(foot_pos + Vector2(lx * cr - ly * sr, lx * sr + ly * cr))
	# Ground shadow
	canvas.draw_circle(foot_pos + Vector2(0.0, -6.0 * sc), rx * 1.15, Color(0.02, 0.04, 0.08, 0.42))
	# Sneaker body (navy canvas) + crisp white toe cap + laces
	canvas.draw_colored_polygon(pts_body, Color("#243E5C"))
	canvas.draw_colored_polygon(pts_toe, Color("#EBF3FA"))
	for li in range(3):
		var ly_o: float = (-16.0 + float(li) * 9.0) * sc
		var p1: Vector2 = foot_pos + Vector2(-10.0 * sc * cr - ly_o * sr, -10.0 * sc * sr + ly_o * cr)
		var p2: Vector2 = foot_pos + Vector2(10.0 * sc * cr - ly_o * sr, 10.0 * sc * sr + ly_o * cr)
		canvas.draw_line(p1, p2, Color("#DCEAF8"), 2.2 * sc, true)


func _draw_parabolic_stream(canvas: Control, sway_x: float) -> void:
	var p0 := Vector2(stream_origin.x + sway_x * 0.72, stream_origin.y + 8.0)
	var p2: Vector2 = _stream_pos
	# Control point bows upward & slightly in the direction of velocity for authentic 3D liquid arc!
	var dist: float = p0.distance_to(p2)
	var arc_lift: float = clampf(dist * 0.30, 50.0, 155.0) * (1.12 if _pressure_boost else 1.0)
	var p1: Vector2 = p0.lerp(p2, 0.50) + Vector2(_stream_vel.x * 0.032, -arc_lift)

	const SEGS := 24
	var pts := PackedVector2Array()
	var sh_pts := PackedVector2Array()
	pts.resize(SEGS + 1)
	sh_pts.resize(SEGS + 1)

	for i in range(SEGS + 1):
		var t: float = float(i) / float(SEGS)
		var inv: float = 1.0 - t
		# Slight organic fluid wave traveling fast down the stream
		var wave_amp: float = sin(t * PI) * (3.2 if _pressure_boost else 2.2) * arena_scale
		var wobble: float = sin(t * 14.0 - _time_sec * 36.0) * wave_amp
		var pt: Vector2 = inv * inv * p0 + 2.0 * inv * t * p1 + t * t * p2 + Vector2(wobble, 0.0)
		pts[i] = pt
		# Ground/porcelain cast shadow shifts slightly right & lower beneath arc
		var elev: float = sin(t * PI) * 28.0 * arena_scale
		sh_pts[i] = pt + Vector2(elev * 0.55, elev * 0.48)

	# 1. Soft arc shadow
	canvas.draw_polyline(sh_pts, Color(0.03, 0.06, 0.10, 0.24), 9.0 * arena_scale, true)

	# 2. Tapered segmented liquid ribbon (thick near player perspective -> focused jet at impact!)
	var pressure_w: float = 1.24 if _pressure_boost else 1.0
	var sputter_w: float = 1.0
	if not GameState.endless_mode and _bladder_pct < 0.18:
		sputter_w = lerpf(0.45, 1.0, _bladder_pct / 0.18) * (0.82 + 0.25 * sin(_time_sec * 34.0))

	for i in range(SEGS):
		var t0: float = float(i) / float(SEGS)
		var t1: float = float(i + 1) / float(SEGS)
		var w_base: float = lerpf(13.0, 5.2, t0) * arena_scale * pressure_w * sputter_w
		# Outer warm translucent amber sheath
		canvas.draw_line(pts[i], pts[i + 1], Color(0.98, 0.78, 0.12, 0.34), w_base * 1.55, true)
		# Main golden liquid stream body
		canvas.draw_line(pts[i], pts[i + 1], Color(1.0, 0.87, 0.26, 0.88), w_base, true)
		# Bright fast-moving specular highlight streak along top-left edge
		var spec_pulse: float = 0.45 + 0.55 * sin(t1 * 20.0 - _time_sec * 42.0)
		canvas.draw_line(pts[i] - Vector2(1.4, 0.8), pts[i + 1] - Vector2(1.4, 0.8), Color(1.0, 0.99, 0.84, 0.65 * spec_pulse), maxf(1.5, w_base * 0.34), true)

	# 3. Impact splash crown glow right at landing point
	var zone_col: Color = _get_zone_color(_current_zone)
	canvas.draw_circle(p2, (9.0 + 3.0 * sin(_time_sec * 30.0)) * arena_scale, Color(zone_col.r, zone_col.g, zone_col.b, 0.32))
	canvas.draw_circle(p2, 4.6 * arena_scale, Color(1.0, 0.97, 0.76, 0.92))


func _draw_aim_and_pull_indicators(canvas: Control) -> void:
	var zone_col: Color = _get_zone_color(_current_zone)

	# 1. Elastic tether from Mouse Aim to Actual Stream Impact
	if phase == Phase.STREAMING:
		var diff: Vector2 = _stream_pos - _aim_pos
		if diff.length() > 6.0:
			canvas.draw_line(_aim_pos, _stream_pos, Color(1.0, 1.0, 1.0, 0.28), 1.6, true)

	# 2. Mouse Aim Reticle (where your mouse is steering)
	var r_aim: float = 12.0 * arena_scale
	var aim_col: Color = UiThemeFactory.ACCENT_AQUA if not (_focus_active and _focus_energy > 0.03) else UiThemeFactory.ACCENT_MINT
	canvas.draw_arc(_aim_pos, r_aim, 0.0, TAU, 24, Color(aim_col.r, aim_col.g, aim_col.b, 0.78), 2.0, true)
	canvas.draw_line(_aim_pos + Vector2(-r_aim - 5.0, 0.0), _aim_pos + Vector2(-r_aim + 3.0, 0.0), aim_col, 2.0, true)
	canvas.draw_line(_aim_pos + Vector2(r_aim - 3.0, 0.0), _aim_pos + Vector2(r_aim + 5.0, 0.0), aim_col, 2.0, true)
	canvas.draw_line(_aim_pos + Vector2(0.0, -r_aim - 5.0), _aim_pos + Vector2(0.0, -r_aim + 3.0), aim_col, 2.0, true)
	canvas.draw_line(_aim_pos + Vector2(0.0, r_aim - 3.0), _aim_pos + Vector2(0.0, r_aim + 5.0), aim_col, 2.0, true)

	# 3. Impact Precision Ring & Random Pull Force Arrow!
	if phase == Phase.STREAMING:
		var r_hit: float = 15.0 * arena_scale
		canvas.draw_arc(_stream_pos, r_hit, 0.0, TAU, 24, zone_col, 2.4, true)

		if GameState.show_pull_arrow and _last_pull_force.length() > 140.0:
			var p_dir: Vector2 = _last_pull_force.normalized()
			var p_mag: float = clampf(_last_pull_force.length() / 1800.0, 0.25, 1.0)
			var arrow_len: float = (20.0 + p_mag * 32.0) * arena_scale
			var a_start: Vector2 = _stream_pos + p_dir * (r_hit + 4.0)
			var a_end: Vector2 = a_start + p_dir * arrow_len
			var a_col: Color = UiThemeFactory.ACCENT_CORAL if _surge_active_time > 0.0 else Color(1.0, 0.72, 0.28, 0.85)
			canvas.draw_line(a_start, a_end, a_col, 3.0, true)
			var perp := Vector2(-p_dir.y, p_dir.x)
			var head_p1: Vector2 = a_end - p_dir * 9.0 + perp * 6.0
			var head_p2: Vector2 = a_end - p_dir * 9.0 - perp * 6.0
			canvas.draw_colored_polygon(PackedVector2Array([a_end, head_p1, head_p2]), a_col)


func _get_zone_color(zone: int) -> Color:
	match zone:
		HitZone.BULLSEYE:
			return UiThemeFactory.ACCENT_GOLD
		HitZone.WATER:
			return UiThemeFactory.ACCENT_MINT
		HitZone.INNER_WALL:
			return UiThemeFactory.ACCENT_AQUA
		HitZone.RIM:
			return UiThemeFactory.ACCENT_AMBER
		_:
			return UiThemeFactory.ACCENT_CORAL


class _ArenaOverlay extends Control:
	var arena: ToiletArena

	func _draw() -> void:
		if arena != null:
			arena.draw_foreground_overlay(self)
