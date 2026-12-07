class_name ScratchCanvas
extends Control
## Tactile photo scratch-off canvas with weighted coin-lag speed, multi-pass R8 metallic foil mask,
## 3D edge bevel shader, Coin Charge meter, Lucky Glints, Auto-Buffer Orbs, particles, and auto-peel sweep.

signal progress_changed(ratio: float)
signal points_earned(amount: float, screen_pos: Vector2, is_bonus: bool, tag: String)
signal charge_changed(current: float, maximum: float, overheated: bool)
signal streak_changed(multiplier: float)
signal milestone_reached(milestone_idx: int, bonus_points: float)
signal glint_popped(bonus_points: float, screen_pos: Vector2)
signal peel_started()
signal photo_completed(result: Dictionary)
signal coin_overheated()

const FOIL_SHADER_PATH := "res://shaders/scratch_foil.gdshader"
const MAX_PARTICLES := 190
const MILESTONE_THRESHOLDS: Array[float] = [0.25, 0.50, 0.75]

@export var teaser_mode: bool = false

var photo_index: int = 0
var photo_data: ScratchPhotoData
var photo_texture: Texture2D

var _photo_view: TextureRect
var _foil_rect: ColorRect
var _foil_mat: ShaderMaterial
var _overlay_draw: Control

# Exact fitted photo rectangle inside this Control
var _photo_rect: Rect2 = Rect2(0, 0, 100, 100)

# CPU-tracked R8 foil mask (255 = intact foil, 0 = fully revealed)
var _mask_w: int = 240
var _mask_h: int = 160
var _mask_bytes: PackedByteArray = PackedByteArray()
var _mask_image: Image
var _mask_texture: ImageTexture
var _mask_dirty: bool = false
var _initial_foil_sum: int = 1
var _remaining_foil_sum: int = 1
var _revealed_ratio: float = 0.0

# Pointer & weighted coin-chase state
var _is_hovering: bool = false
var _is_dragging: bool = false
var _pointer_local: Vector2 = Vector2.ZERO
var _coin_mask_pos: Vector2 = Vector2.ZERO
var _coin_vel_screen: Vector2 = Vector2.ZERO
var _coin_angle: float = 0.0
var _stationary_accum: float = 0.0

# Coin charge / scratch amount stamina
var _charge: float = 14.0
var _max_charge: float = 14.0
var _overheated: bool = false
var _sharpen_flash: float = 0.0

# Continuous scratch streak multiplier (1.0x -> 2.5x)
var _streak: float = 1.0
var _streak_hold_timer: float = 0.0
var _active_scratch_this_frame: bool = false

# Floating points batching so HUD stays snappy without label spam
var _pending_popup_pts: float = 0.0
var _popup_timer: float = 0.0
var _last_popup_pos: Vector2 = Vector2.ZERO

# Scrape SFX throttle
var _scrape_sfx_timer: float = 0.0
var _shimmer_time: float = 0.0

# Completion / peel sweep state
var _is_peeling: bool = false
var _is_finished: bool = false
var _peel_progress: float = 0.0
var _peel_particles_accum: float = 0.0

# Debounced mask save
var _save_mask_dirty: bool = false
var _save_mask_timer: float = 0.0

# Lucky Glint bonus hotspots: Array of Dictionary {uv: Vector2, popped: bool, phase: float}
var _glints: Array[Dictionary] = []

# Autonomous Auto-Buffer Orbs: Array of Dictionary {pos: Vector2, target: Vector2, phase: float, retarget: float}
var _orbs: Array[Dictionary] = []

# Lightweight pooled particle lists
var _particles: Array[Dictionary] = []

# Mild visual polish pulse on photo completion
var _complete_glow: float = 0.0
var _pending_points_frac: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = false

	_photo_view = TextureRect.new()
	_photo_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo_view.stretch_mode = TextureRect.STRETCH_SCALE
	_photo_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_photo_view)

	_foil_rect = ColorRect.new()
	_foil_rect.color = Color(1, 1, 1, 1)
	_foil_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader: Shader = load(FOIL_SHADER_PATH) as Shader
	if shader != null:
		_foil_mat = ShaderMaterial.new()
		_foil_mat.shader = shader
		_foil_rect.material = _foil_mat
	add_child(_foil_rect)

	_overlay_draw = _CanvasOverlay.new(self)
	_overlay_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay_draw)

	resized.connect(_layout_photo_rect)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func load_photo(index: int, force_fresh_foil: bool = false) -> void:
	photo_index = index
	photo_data = GameState.get_photo_data(index)
	photo_texture = GameState.get_photo_texture(index)
	_photo_view.texture = photo_texture

	_is_dragging = false
	_is_peeling = false
	_peel_progress = 0.0
	_complete_glow = 0.0
	_pending_popup_pts = 0.0
	_pending_points_frac = 0.0
	_streak = 1.0
	_streak_hold_timer = 0.0
	_particles.clear()
	_save_mask_dirty = false
	_save_mask_timer = 0.0

	# Determine aspect-matched R8 mask resolution
	var max_dim: int = 160 if teaser_mode else (GameState.pack.mask_max_dimension if GameState.pack != null else 240)
	var tex_size: Vector2 = photo_texture.get_size() if photo_texture != null else Vector2(1200, 800)
	var aspect: float = clampf(tex_size.x / maxf(1.0, tex_size.y), 0.35, 3.0)
	if aspect >= 1.0:
		_mask_w = max_dim
		_mask_h = maxi(48, int(roundf(float(max_dim) / aspect)))
	else:
		_mask_h = max_dim
		_mask_w = maxi(48, int(roundf(float(max_dim) * aspect)))

	_initial_foil_sum = _mask_w * _mask_h * 255
	var already_done: bool = (not teaser_mode) and (not force_fresh_foil) and GameState.photo_progress[index] >= 0.999

	var restored_img: Image = null
	if (not teaser_mode) and (not force_fresh_foil) and (not already_done):
		restored_img = GameState.load_mask_image(index, _mask_w, _mask_h)

	if already_done:
		_mask_bytes = PackedByteArray()
		_mask_bytes.resize(_mask_w * _mask_h)
		_mask_bytes.fill(0)
		_remaining_foil_sum = 0
		_revealed_ratio = 1.0
		_is_finished = true
	elif restored_img != null:
		_mask_bytes = restored_img.get_data()
		if _mask_bytes.size() != _mask_w * _mask_h:
			_mask_bytes.resize(_mask_w * _mask_h)
			_mask_bytes.fill(255)
		_recompute_foil_sum()
		_is_finished = _revealed_ratio >= 0.999
	else:
		_mask_bytes = PackedByteArray()
		_mask_bytes.resize(_mask_w * _mask_h)
		_mask_bytes.fill(255)
		_remaining_foil_sum = _initial_foil_sum
		_revealed_ratio = 0.0
		_is_finished = false

	_mask_image = Image.create_from_data(_mask_w, _mask_h, false, Image.FORMAT_R8, _mask_bytes)
	_mask_texture = ImageTexture.create_from_image(_mask_image)
	_mask_dirty = false

	_apply_foil_shader_params(aspect)
	_foil_rect.visible = not _is_finished

	_max_charge = 100.0 if teaser_mode else GameState.get_max_charge()
	_charge = _max_charge
	_overheated = false

	_coin_mask_pos = Vector2(float(_mask_w) * 0.5, float(_mask_h) * 0.5)
	_setup_lucky_glints()
	sync_auto_orbs()
	_layout_photo_rect()
	call_deferred("_layout_photo_rect")

	# Slight pre-peeled diagonal corner peek in teaser mode so user immediately sees it's scratchable!
	if teaser_mode:
		_stamp_circle(Vector2(float(_mask_w) * 0.22, float(_mask_h) * 0.30), 16.0, 255.0, false)
		_stamp_segment(
			Vector2(float(_mask_w) * 0.22, float(_mask_h) * 0.30),
			Vector2(float(_mask_w) * 0.42, float(_mask_h) * 0.22),
			14.0, 255.0, false
		)
		_upload_mask()

	progress_changed.emit(_revealed_ratio)
	charge_changed.emit(_charge, _max_charge, _overheated)
	streak_changed.emit(_streak)
	_overlay_draw.queue_redraw()


func refresh_upgrade_stats() -> void:
	if teaser_mode:
		return
	var prev_max: float = _max_charge
	_max_charge = GameState.get_max_charge()
	if _max_charge > prev_max:
		_charge = minf(_max_charge, _charge + (_max_charge - prev_max))
	sync_auto_orbs()
	charge_changed.emit(_charge, _max_charge, _overheated)
	_overlay_draw.queue_redraw()


func sync_auto_orbs() -> void:
	if teaser_mode:
		_orbs.clear()
		return
	var target_count: int = GameState.get_auto_orb_count()
	while _orbs.size() < target_count:
		var start_p := Vector2(
			randf_range(0.18, 0.82) * float(_mask_w),
			randf_range(0.18, 0.82) * float(_mask_h)
		)
		_orbs.append({
			"pos": start_p,
			"target": _pick_unscratched_point(),
			"phase": randf_range(0.0, TAU),
			"retarget": randf_range(1.6, 3.0),
		})
	while _orbs.size() > target_count:
		_orbs.pop_back()


func sharpen_pulse() -> void:
	if teaser_mode or _is_finished or _is_peeling:
		return
	var boost: float = _max_charge * 0.28
	_charge = minf(_max_charge, _charge + boost)
	if _overheated and _charge >= _max_charge * 0.22:
		_overheated = false
	_sharpen_flash = 1.0
	SfxPlayer.play_sharpen()
	var c_screen: Vector2 = _mask_to_local(_coin_mask_pos)
	_spawn_spark_burst(c_screen, 10, UiThemeFactory.ACCENT_GOLD)
	charge_changed.emit(_charge, _max_charge, _overheated)


func start_peel_completion() -> void:
	if teaser_mode or _is_peeling or _is_finished:
		return
	_is_peeling = true
	_is_dragging = false
	_peel_progress = 0.0
	_peel_particles_accum = 0.0

	# Pay out any remaining unscratched foil points so player never loses value on auto-peel
	if _remaining_foil_sum > 0:
		var rem_frac: float = float(_remaining_foil_sum) / float(_initial_foil_sum)
		var replay_mult: float = GameState.get_photo_replay_multiplier(photo_index)
		var rem_pts: float = rem_frac * photo_data.total_foil_points * GameState.get_value_multiplier() * _streak * replay_mult
		if rem_pts >= 1.0:
			GameState.add_points(roundf(rem_pts))
			points_earned.emit(roundf(rem_pts), _photo_rect.get_center(), true, "FOIL CLEAR")

	# Auto-pop any remaining hidden lucky glints as a generous finale!
	for g in _glints:
		if not bool(g["popped"]):
			g["popped"] = true
			_award_glint(g)

	SfxPlayer.play_peel_sweep()
	peel_started.emit()


func get_revealed_ratio() -> float:
	return _revealed_ratio


func is_finished() -> bool:
	return _is_finished


func is_peeling() -> bool:
	return _is_peeling


func get_photo_rect() -> Rect2:
	return _photo_rect


func get_remaining_glint_count() -> int:
	var left: int = 0
	for g in _glints:
		if not bool(g["popped"]):
			left += 1
	return left


func save_mask_now() -> void:
	if teaser_mode or _mask_image == null or _is_finished or _is_peeling:
		return
	_save_mask_dirty = false
	_save_mask_timer = 0.0
	_mask_image.set_data(_mask_w, _mask_h, false, Image.FORMAT_R8, _mask_bytes)
	GameState.save_mask_image(photo_index, _mask_image)
	GameState.update_photo_progress(photo_index, _revealed_ratio, 0.0)


func _apply_foil_shader_params(aspect: float) -> void:
	if _foil_mat == null or photo_data == null:
		return
	_foil_mat.set_shader_parameter("mask_tex", _mask_texture)
	_foil_mat.set_shader_parameter("mask_texel_size", Vector2(1.0 / float(_mask_w), 1.0 / float(_mask_h)))
	_foil_mat.set_shader_parameter("foil_color_a", photo_data.foil_color_a)
	_foil_mat.set_shader_parameter("foil_color_b", photo_data.foil_color_b)
	_foil_mat.set_shader_parameter("foil_accent", photo_data.foil_accent)
	_foil_mat.set_shader_parameter("pattern_type", photo_data.foil_pattern)
	var holo: float = clampf(0.06 + (photo_data.foil_hardness - 1.0) * 0.015, 0.06, 0.34)
	_foil_mat.set_shader_parameter("holo_strength", holo)
	_foil_mat.set_shader_parameter("peel_progress", 0.0)
	_foil_mat.set_shader_parameter("aspect_ratio", aspect)


func _setup_lucky_glints() -> void:
	_glints.clear()
	if teaser_mode or _is_finished or photo_data == null:
		return
	var rng := RandomNumberGenerator.new()
	var clear_count: int = GameState.photo_times_cleared[photo_index] if photo_index < GameState.photo_times_cleared.size() else 0
	rng.seed = (photo_index + 1) * 7919 + clear_count * 3571 + 1337
	var count: int = clampi(photo_data.lucky_glint_count, 1, 10)
	var placed: int = 0
	var attempts: int = 0
	while placed < count and attempts < 80:
		attempts += 1
		var cand := Vector2(rng.randf_range(0.11, 0.89), rng.randf_range(0.12, 0.88))
		var too_close: bool = false
		for existing in _glints:
			if cand.distance_to(existing["uv"] as Vector2) < 0.17:
				too_close = true
				break
		if too_close:
			continue
		var mx: int = clampi(int(cand.x * float(_mask_w)), 0, _mask_w - 1)
		var my: int = clampi(int(cand.y * float(_mask_h)), 0, _mask_h - 1)
		var already_revealed: bool = _mask_bytes[my * _mask_w + mx] < 110
		_glints.append({
			"uv": cand,
			"popped": already_revealed,
			"phase": rng.randf_range(0.0, TAU),
		})
		placed += 1


func _layout_photo_rect() -> void:
	var avail: Vector2 = size
	if avail.x <= 2.0 or avail.y <= 2.0:
		return
	var tex_size: Vector2 = photo_texture.get_size() if photo_texture != null else Vector2(1200, 800)
	var scale_fit: float = minf(avail.x / maxf(1.0, tex_size.x), avail.y / maxf(1.0, tex_size.y))
	var draw_size: Vector2 = tex_size * scale_fit
	var offset: Vector2 = (avail - draw_size) * 0.5
	_photo_rect = Rect2(offset, draw_size)
	_photo_view.position = _photo_rect.position
	_photo_view.size = _photo_rect.size
	_foil_rect.position = _photo_rect.position
	_foil_rect.size = _photo_rect.size
	_overlay_draw.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_pointer_local = mb.position
			if mb.pressed:
				if not _is_finished and not _is_peeling and _photo_rect.grow(14.0).has_point(mb.position):
					_is_dragging = true
					_coin_mask_pos = _local_to_mask(mb.position)
					_stationary_accum = 0.0
					if _overheated and not teaser_mode:
						sharpen_pulse()
					else:
						# Immediate tiny contact scratch feel on press!
						_apply_press_tap()
					accept_event()
			else:
				if _is_dragging:
					_is_dragging = false
					if _save_mask_dirty:
						_save_mask_timer = maxf(_save_mask_timer, 0.85)
					accept_event()
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_pointer_local = mm.position
		_is_hovering = _photo_rect.grow(18.0).has_point(mm.position)
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		_pointer_local = st.position
		if st.pressed and not _is_finished and not _is_peeling and _photo_rect.grow(18.0).has_point(st.position):
			_is_dragging = true
			_is_hovering = true
			_coin_mask_pos = _local_to_mask(st.position)
			_apply_press_tap()
			accept_event()
		elif not st.pressed:
			_is_dragging = false
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		_pointer_local = sd.position
		_is_hovering = true


func _on_mouse_entered() -> void:
	_is_hovering = true


func _on_mouse_exited() -> void:
	_is_hovering = false


func _apply_press_tap() -> void:
	if _is_finished or _is_peeling or (_overheated and not teaser_mode):
		return
	var radius: float = 13.0 if teaser_mode else GameState.get_brush_radius()
	var pressure: float = 1.6 if teaser_mode else GameState.get_foil_pressure()
	var hardness: float = 1.0 if teaser_mode else photo_data.foil_hardness
	var wear: float = clampf(255.0 * (pressure / maxf(0.1, hardness)) * 0.42, 12.0, 255.0)
	var removed: int = _stamp_circle(_coin_mask_pos, radius * 0.92, wear, true)
	if removed > 0:
		_handle_foil_removed(removed, _mask_to_local(_coin_mask_pos), true, 0.65)


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_shimmer_time += dt
	_active_scratch_this_frame = false

	if _sharpen_flash > 0.0:
		_sharpen_flash = maxf(0.0, _sharpen_flash - dt * 3.8)
	if _complete_glow > 0.0:
		_complete_glow = maxf(0.0, _complete_glow - dt * 1.15)
	if _scrape_sfx_timer > 0.0:
		_scrape_sfx_timer -= dt

	# Handle peel sweep finale animation
	if _is_peeling:
		_update_peel_animation(dt)
	elif not _is_finished:
		_update_player_scratch(dt)
		if not teaser_mode:
			_update_auto_orbs(dt)
			_update_charge_recharge(dt)
			_update_streak(dt)

	# Batch floating point popups cleanly
	if not teaser_mode and _pending_popup_pts > 0.0:
		_popup_timer += dt
		if _popup_timer >= 0.24 or (not _is_dragging and _popup_timer >= 0.08):
			var whole: float = floorf(_pending_popup_pts)
			if whole >= 1.0:
				_pending_popup_pts -= whole
				points_earned.emit(whole, _last_popup_pos, false, "")
			_popup_timer = 0.0

	# Upload modified R8 mask once per frame
	if _mask_dirty:
		_upload_mask()

	# Update shader live uniforms
	if _foil_mat != null and _foil_rect.visible:
		_foil_mat.set_shader_parameter("shimmer_time", _shimmer_time)
		var cuv: Vector2 = Vector2(0.5, 0.5)
		if _is_dragging:
			cuv = Vector2(_coin_mask_pos.x / float(_mask_w), _coin_mask_pos.y / float(_mask_h))
		elif _is_hovering and _photo_rect.size.x > 1.0 and _photo_rect.size.y > 1.0:
			cuv = ((_pointer_local - _photo_rect.position) / _photo_rect.size).clamp(Vector2.ZERO, Vector2.ONE)
		_foil_mat.set_shader_parameter("cursor_uv", cuv)
		_foil_mat.set_shader_parameter("cursor_active", 1.0 if _is_dragging else (0.45 if _is_hovering else 0.0))

	# Debounced mask save
	if _save_mask_dirty and not teaser_mode:
		_save_mask_timer += dt
		if _save_mask_timer >= 1.4:
			save_mask_now()

	# Update particles
	_update_particles(dt)

	# Only redraw overlay when visible elements change
	if _is_hovering or _is_dragging or not _particles.is_empty() or not _orbs.is_empty() or not _glints.is_empty() or _sharpen_flash > 0.0 or _complete_glow > 0.0 or _is_peeling:
		_overlay_draw.queue_redraw()


func _update_player_scratch(dt: float) -> void:
	if not _is_dragging:
		_coin_vel_screen = _coin_vel_screen.lerp(Vector2.ZERO, minf(1.0, dt * 14.0))
		return

	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		# Safety release in case pointer exited window before releasing
		if not DisplayServer.is_touchscreen_available():
			_is_dragging = false
			return

	var target_mask: Vector2 = _local_to_mask(_pointer_local)
	if _overheated and not teaser_mode:
		# Coin still gently nudges toward cursor while cooling down, without scraping
		_coin_mask_pos = _coin_mask_pos.move_toward(target_mask, 22.0 * dt)
		return

	var speed: float = 115.0 if teaser_mode else GameState.get_scratch_speed()
	var radius: float = 13.5 if teaser_mode else GameState.get_brush_radius()
	var pressure: float = 2.0 if teaser_mode else GameState.get_foil_pressure()
	var hardness: float = 1.0 if teaser_mode else photo_data.foil_hardness

	var to_target: Vector2 = target_mask - _coin_mask_pos
	var dist: float = to_target.length()
	var max_step: float = speed * dt
	var prev_pos: Vector2 = _coin_mask_pos

	if dist > 0.25:
		var move_dist: float = minf(dist, max_step)
		var next_pos: Vector2 = _coin_mask_pos + (to_target / dist) * move_dist
		var step_spacing: float = maxf(1.3, radius * 0.34)
		var steps: int = maxi(1, int(ceilf(move_dist / step_spacing)))
		var ds: float = move_dist / float(steps)
		# Frame-rate & radius-independent abrasion pass formula!
		var wear_per_step: float = (255.0 * (pressure / maxf(0.1, hardness))) * (ds / maxf(1.0, radius * 1.42))
		wear_per_step = clampf(wear_per_step, 2.0, 255.0)

		var removed: int = _stamp_segment(prev_pos, next_pos, radius, wear_per_step, true, steps)
		_coin_mask_pos = next_pos
		var screen_delta: Vector2 = _mask_to_local(next_pos) - _mask_to_local(prev_pos)
		_coin_vel_screen = screen_delta / maxf(0.001, dt)
		_coin_angle = lerp_angle(_coin_angle, clampf(_coin_vel_screen.x * 0.0012, -0.35, 0.35), minf(1.0, dt * 12.0))

		if removed > 0:
			var intensity: float = clampf(float(removed) / maxf(120.0, radius * radius * 28.0), 0.22, 1.0)
			_handle_foil_removed(removed, _mask_to_local(next_pos), true, intensity)
	else:
		# Holding stationary directly on tough foil gently scrubs/rubs away remaining thickness
		_coin_vel_screen = _coin_vel_screen.lerp(Vector2.ZERO, minf(1.0, dt * 12.0))
		_stationary_accum += dt
		if _stationary_accum >= 0.06:
			var tick_dt: float = _stationary_accum
			_stationary_accum = 0.0
			var wear: float = (255.0 * (pressure / maxf(0.1, hardness))) * tick_dt * 1.35
			var removed: int = _stamp_circle(_coin_mask_pos, radius * 0.86, clampf(wear, 2.0, 180.0), true)
			if removed > 0:
				_handle_foil_removed(removed, _mask_to_local(_coin_mask_pos), true, 0.38)


func _update_auto_orbs(dt: float) -> void:
	if _orbs.is_empty() or _is_finished or _is_peeling:
		return
	var orb_speed: float = GameState.get_auto_orb_speed()
	var orb_radius: float = GameState.get_auto_orb_radius()
	var orb_pressure: float = GameState.get_foil_pressure() * GameState.get_auto_orb_power_ratio()
	var hardness: float = photo_data.foil_hardness

	for orb in _orbs:
		var pos: Vector2 = orb["pos"] as Vector2
		var target: Vector2 = orb["target"] as Vector2
		var phase: float = float(orb["phase"]) + dt * 3.4
		var retarget: float = float(orb["retarget"]) - dt
		orb["phase"] = phase

		var to_t: Vector2 = target - pos
		var dist: float = to_t.length()
		if dist < 6.0 or retarget <= 0.0:
			target = _pick_unscratched_point()
			orb["target"] = target
			orb["retarget"] = randf_range(1.6, 3.2)
			to_t = target - pos
			dist = maxf(0.001, to_t.length())

		var dir: Vector2 = to_t / dist
		var perp := Vector2(-dir.y, dir.x)
		var wobble: Vector2 = perp * sin(phase) * 0.36
		var move_dir: Vector2 = (dir + wobble).normalized()
		var move_dist: float = minf(dist, orb_speed * dt)
		var next_pos: Vector2 = (pos + move_dir * move_dist).clamp(Vector2(2.0, 2.0), Vector2(float(_mask_w - 3), float(_mask_h - 3)))

		var step_spacing: float = maxf(1.5, orb_radius * 0.38)
		var steps: int = maxi(1, int(ceilf(move_dist / step_spacing)))
		var ds: float = move_dist / float(steps)
		var wear: float = clampf((255.0 * (orb_pressure / maxf(0.1, hardness))) * (ds / maxf(1.0, orb_radius * 1.48)), 2.0, 255.0)
		var removed: int = _stamp_segment(pos, next_pos, orb_radius, wear, false, steps)
		orb["pos"] = next_pos

		if removed > 0:
			_handle_foil_removed(removed, _mask_to_local(next_pos), false, 0.25)


func _update_charge_recharge(dt: float) -> void:
	if _charge >= _max_charge and not _overheated:
		return
	if _active_scratch_this_frame and not _overheated:
		return
	var bonus_mult: float = 1.38 if not _is_dragging else (1.15 if _overheated else 0.72)
	_charge = minf(_max_charge, _charge + GameState.get_recharge_rate() * bonus_mult * dt)
	if _overheated and _charge >= _max_charge * 0.22:
		_overheated = false
	charge_changed.emit(_charge, _max_charge, _overheated)


func _update_streak(dt: float) -> void:
	if _active_scratch_this_frame:
		_streak = minf(2.5, _streak + dt * 0.22)
		_streak_hold_timer = 1.35
		streak_changed.emit(_streak)
	else:
		if _streak_hold_timer > 0.0:
			_streak_hold_timer -= dt
		elif _streak > 1.0:
			_streak = maxf(1.0, _streak - dt * 0.45)
			streak_changed.emit(_streak)


func _handle_foil_removed(removed_bytes: int, screen_pos: Vector2, is_player: bool, intensity: float) -> void:
	var prev_ratio: float = _revealed_ratio
	_remaining_foil_sum = maxi(0, _remaining_foil_sum - removed_bytes)
	_revealed_ratio = clampf(1.0 - float(_remaining_foil_sum) / float(_initial_foil_sum), 0.0, 1.0)
	var delta_frac: float = float(removed_bytes) / float(_initial_foil_sum)

	if teaser_mode:
		if GameState.particles_enabled and randf() < 0.75:
			_spawn_foil_shavings(screen_pos, randi_range(2, 4), _coin_vel_screen)
		if _scrape_sfx_timer <= 0.0 and is_player:
			SfxPlayer.play_scrape_tick(intensity * 0.75, 1.05)
			_scrape_sfx_timer = 0.055
		if _revealed_ratio >= 0.88:
			# Auto-recoat teaser smoothly when player clears almost all of it
			_mask_bytes.fill(255)
			_remaining_foil_sum = _initial_foil_sum
			_revealed_ratio = 0.0
			_mask_dirty = true
			_spawn_confetti_burst(_photo_rect.get_center(), 28)
		progress_changed.emit(_revealed_ratio)
		return

	# Economy payout
	var replay_mult: float = GameState.get_photo_replay_multiplier(photo_index)
	var earned: float = delta_frac * photo_data.total_foil_points * GameState.get_value_multiplier() * _streak * replay_mult
	_pending_points_frac += earned
	var whole_add: float = floorf(_pending_points_frac)
	if whole_add >= 1.0:
		_pending_points_frac -= whole_add
		GameState.add_points(whole_add)
		_pending_popup_pts += whole_add
		_last_popup_pos = screen_pos

	GameState.update_photo_progress(photo_index, _revealed_ratio, delta_frac * 100.0)
	_save_mask_dirty = true

	# Drain Coin Charge only for player strokes
	if is_player:
		_active_scratch_this_frame = true
		var drain: float = delta_frac * 100.0 * pow(maxf(0.5, photo_data.foil_hardness), 0.32)
		_charge = maxf(0.0, _charge - drain)
		if _charge <= 0.001 and not _overheated:
			_overheated = true
			SfxPlayer.play_overheat()
			_spawn_spark_burst(screen_pos, 10, Color("#FF7B6B"))
			coin_overheated.emit()
		charge_changed.emit(_charge, _max_charge, _overheated)

	# Shaving particles
	if GameState.particles_enabled:
		if is_player:
			var count: int = clampi(int(roundf(intensity * 5.0)), 1, 5)
			_spawn_foil_shavings(screen_pos, count, _coin_vel_screen)
		elif randf() < 0.32:
			_spawn_foil_shavings(screen_pos, 1, Vector2(randf_range(-40, 40), randf_range(-40, 40)))

	# Tactile metallic scrape audio tick
	if is_player and _scrape_sfx_timer <= 0.0:
		var pitch_boost: float = clampf(0.92 + (_streak - 1.0) * 0.14 + (photo_data.foil_hardness - 1.0) * 0.012, 0.85, 1.32)
		SfxPlayer.play_scrape_tick(intensity, pitch_boost)
		_scrape_sfx_timer = lerpf(0.064, 0.036, clampf((GameState.get_scratch_speed() - 46.0) / 300.0, 0.0, 1.0))

	# Check hidden Lucky Glints
	for g in _glints:
		if bool(g["popped"]):
			continue
		var guv: Vector2 = g["uv"] as Vector2
		var gx: int = clampi(int(guv.x * float(_mask_w)), 0, _mask_w - 1)
		var gy: int = clampi(int(guv.y * float(_mask_h)), 0, _mask_h - 1)
		if _mask_bytes[gy * _mask_w + gx] < 115:
			g["popped"] = true
			_award_glint(g)

	# Check 25% / 50% / 75% milestones
	for m_idx in range(MILESTONE_THRESHOLDS.size()):
		var thresh: float = MILESTONE_THRESHOLDS[m_idx]
		if prev_ratio < thresh and _revealed_ratio >= thresh:
			var bonus: float = GameState.claim_milestone(photo_index, m_idx)
			if bonus > 0.0:
				SfxPlayer.play_milestone(m_idx)
				_spawn_confetti_burst(screen_pos, 22)
				milestone_reached.emit(m_idx, bonus)
				var pct_lbl: String = "%d%% MILESTONE" % int(roundf(thresh * 100.0))
				points_earned.emit(bonus, _photo_rect.get_center() + Vector2(0, -32), true, pct_lbl)

	progress_changed.emit(_revealed_ratio)

	# Auto-peel completion check
	var comp_thresh: float = GameState.pack.completion_threshold if GameState.pack != null else 0.92
	if _revealed_ratio >= 0.996 or (GameState.auto_peel_enabled and _revealed_ratio >= comp_thresh):
		start_peel_completion()


func _award_glint(glint: Dictionary) -> void:
	var guv: Vector2 = glint["uv"] as Vector2
	var g_screen: Vector2 = _photo_rect.position + guv * _photo_rect.size
	var replay_mult: float = GameState.get_photo_replay_multiplier(photo_index)
	var bonus: float = maxf(10.0, roundf(photo_data.total_foil_points * 0.075 * GameState.get_value_multiplier() * _streak * replay_mult))
	GameState.add_points(bonus)
	GameState.record_glint_found()
	# Generously restore +25% coin charge on every Lucky Glint hit!
	_charge = minf(_max_charge, _charge + _max_charge * 0.25)
	if _overheated and _charge >= _max_charge * 0.22:
		_overheated = false
	charge_changed.emit(_charge, _max_charge, _overheated)
	SfxPlayer.play_glint_pop(_streak)
	_spawn_spark_burst(g_screen, 18, UiThemeFactory.ACCENT_GOLD)
	glint_popped.emit(bonus, g_screen)
	points_earned.emit(bonus, g_screen, true, "LUCKY GLINT!")


func _update_peel_animation(dt: float) -> void:
	_peel_progress = minf(1.0, _peel_progress + dt * 1.18)
	var eased: float = 1.0 - pow(1.0 - _peel_progress, 2.2)
	if _foil_mat != null:
		_foil_mat.set_shader_parameter("peel_progress", eased)

	if GameState.particles_enabled:
		_peel_particles_accum += dt
		while _peel_particles_accum >= 0.025:
			_peel_particles_accum -= 0.025
			var front: float = lerpf(-0.08, 1.08, eased)
			var uy: float = randf_range(0.04, 0.96)
			var ux: float = (front - uy * 0.32) / 0.68
			if ux >= 0.0 and ux <= 1.0:
				var p_local: Vector2 = _photo_rect.position + Vector2(ux, uy) * _photo_rect.size
				_spawn_foil_shavings(p_local, 2, Vector2(120.0, -90.0))

	if _peel_progress >= 1.0:
		_is_peeling = false
		_is_finished = true
		_mask_bytes.fill(0)
		_remaining_foil_sum = 0
		_revealed_ratio = 1.0
		_upload_mask()
		_foil_rect.visible = false
		_complete_glow = 1.0
		_spawn_confetti_burst(_photo_rect.get_center(), 64)
		SfxPlayer.play_photo_complete()
		var result: Dictionary = GameState.mark_photo_completed(photo_index)
		progress_changed.emit(1.0)
		photo_completed.emit(result)


func _stamp_segment(p0: Vector2, p1: Vector2, radius: float, wear: float, is_player: bool, steps: int = 0) -> int:
	var dist: float = p0.distance_to(p1)
	var count: int = steps if steps > 0 else maxi(1, int(ceilf(dist / maxf(1.3, radius * 0.35))))
	var total_removed: int = 0
	for i in range(1, count + 1):
		var t: float = float(i) / float(count)
		var pt: Vector2 = p0.lerp(p1, t)
		total_removed += _stamp_circle(pt, radius, wear, is_player)
	return total_removed


func _stamp_circle(center: Vector2, radius: float, max_wear: float, jagged: bool) -> int:
	if radius <= 0.4 or max_wear <= 0.1:
		return 0
	var cx: float = center.x
	var cy: float = center.y
	var x0: int = maxi(0, int(floorf(cx - radius - 1.0)))
	var x1: int = mini(_mask_w - 1, int(ceilf(cx + radius + 1.0)))
	var y0: int = maxi(0, int(floorf(cy - radius - 1.0)))
	var y1: int = mini(_mask_h - 1, int(ceilf(cy + radius + 1.0)))
	var inv_r2: float = 1.0 / maxf(0.25, radius * radius)
	var removed_total: int = 0

	for y in range(y0, y1 + 1):
		var dy: float = float(y) - cy
		var dy2: float = dy * dy
		var row_off: int = y * _mask_w
		for x in range(x0, x1 + 1):
			var idx: int = row_off + x
			var cur: int = _mask_bytes[idx]
			if cur == 0:
				continue
			var dx: float = float(x) - cx
			var d2_norm: float = (dx * dx + dy2) * inv_r2
			if d2_norm >= 1.0:
				continue
			# Smooth natural coin-edge profile with subtle organic micro-grit near rim
			var falloff: float = 1.0 - d2_norm * 0.82
			if jagged and d2_norm > 0.52:
				var grit: float = float(((x * 73 + y * 151) & 31)) / 31.0
				falloff *= (0.72 + grit * 0.45)
			var delta_val: int = int(ceilf(max_wear * falloff))
			if delta_val <= 0:
				continue
			var next_v: int = maxi(0, cur - delta_val)
			var diff: int = cur - next_v
			if diff > 0:
				_mask_bytes[idx] = next_v
				removed_total += diff

	if removed_total > 0:
		_mask_dirty = true
	return removed_total


func _upload_mask() -> void:
	_mask_dirty = false
	if _mask_image == null or _mask_texture == null:
		return
	_mask_image.set_data(_mask_w, _mask_h, false, Image.FORMAT_R8, _mask_bytes)
	_mask_texture.update(_mask_image)


func _recompute_foil_sum() -> void:
	var sum: int = 0
	for i in range(_mask_bytes.size()):
		sum += _mask_bytes[i]
	_remaining_foil_sum = sum
	_revealed_ratio = clampf(1.0 - float(sum) / float(maxi(1, _initial_foil_sum)), 0.0, 1.0)


func _pick_unscratched_point() -> Vector2:
	var best := Vector2(randf_range(0.08, 0.92) * float(_mask_w), randf_range(0.08, 0.92) * float(_mask_h))
	var best_val: int = -1
	for _i in range(20):
		var rx: int = randi_range(4, maxi(4, _mask_w - 5))
		var ry: int = randi_range(4, maxi(4, _mask_h - 5))
		var v: int = _mask_bytes[ry * _mask_w + rx]
		if v > best_val:
			best_val = v
			best = Vector2(float(rx), float(ry))
			if v >= 220:
				break
	return best


func _local_to_mask(local_pt: Vector2) -> Vector2:
	if _photo_rect.size.x <= 1.0 or _photo_rect.size.y <= 1.0:
		return Vector2.ZERO
	var uv: Vector2 = ((local_pt - _photo_rect.position) / _photo_rect.size).clamp(Vector2.ZERO, Vector2.ONE)
	return Vector2(uv.x * float(_mask_w - 1), uv.y * float(_mask_h - 1))


func _mask_to_local(mask_pt: Vector2) -> Vector2:
	var uv := Vector2(mask_pt.x / maxf(1.0, float(_mask_w - 1)), mask_pt.y / maxf(1.0, float(_mask_h - 1)))
	return _photo_rect.position + uv * _photo_rect.size


func _mask_radius_to_screen(mask_r: float) -> float:
	if _mask_w <= 0:
		return 16.0
	return mask_r * (_photo_rect.size.x / float(_mask_w))


# --- Pooled Particles ---

func _spawn_foil_shavings(pos: Vector2, count: int, vel_hint: Vector2) -> void:
	if photo_data == null:
		return
	for _i in range(count):
		if _particles.size() >= MAX_PARTICLES:
			_particles.pop_front()
		var spread := Vector2(randf_range(-95.0, 95.0), randf_range(-135.0, -35.0))
		var v: Vector2 = vel_hint * -0.18 + spread
		var pick: float = randf()
		var c: Color = photo_data.foil_color_a if pick < 0.45 else (photo_data.foil_color_b if pick < 0.78 else photo_data.foil_accent)
		_particles.append({
			"pos": pos + Vector2(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0)),
			"vel": v,
			"gravity": 340.0,
			"life": 0.0,
			"max_life": randf_range(0.32, 0.64),
			"size": randf_range(3.2, 6.8),
			"rot": randf_range(0.0, TAU),
			"vrot": randf_range(-11.0, 11.0),
			"color": c,
			"kind": 0, # foil curl
		})


func _spawn_spark_burst(pos: Vector2, count: int, tint: Color) -> void:
	if not GameState.particles_enabled:
		return
	for i in range(count):
		if _particles.size() >= MAX_PARTICLES:
			_particles.pop_front()
		var ang: float = (TAU * float(i) / float(maxi(1, count))) + randf_range(-0.22, 0.22)
		var spd: float = randf_range(65.0, 210.0)
		_particles.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"gravity": 160.0,
			"life": 0.0,
			"max_life": randf_range(0.35, 0.72),
			"size": randf_range(3.5, 7.5),
			"rot": ang,
			"vrot": randf_range(-8.0, 8.0),
			"color": tint.lightened(randf_range(0.0, 0.35)),
			"kind": 1, # star spark
		})


func _spawn_confetti_burst(pos: Vector2, count: int) -> void:
	if not GameState.particles_enabled:
		return
	var palette: Array[Color] = [
		UiThemeFactory.ACCENT_GOLD,
		UiThemeFactory.ACCENT_TEAL,
		UiThemeFactory.ACCENT_COPPER,
		UiThemeFactory.ACCENT_ROSE,
		UiThemeFactory.ACCENT_EMERALD,
		Color("#FFFFFF"),
	]
	for _i in range(count):
		if _particles.size() >= MAX_PARTICLES:
			_particles.pop_front()
		var ang: float = randf_range(0.0, TAU)
		var spd: float = randf_range(90.0, 340.0)
		_particles.append({
			"pos": pos + Vector2(randf_range(-40.0, 40.0), randf_range(-20.0, 20.0)),
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd - 120.0),
			"gravity": 290.0,
			"life": 0.0,
			"max_life": randf_range(0.75, 1.45),
			"size": randf_range(5.0, 9.5),
			"rot": randf_range(0.0, TAU),
			"vrot": randf_range(-10.0, 10.0),
			"color": palette[randi() % palette.size()],
			"kind": 2, # confetti ribbon
		})


func _update_particles(dt: float) -> void:
	var i: int = _particles.size() - 1
	while i >= 0:
		var p: Dictionary = _particles[i]
		var life: float = float(p["life"]) + dt
		var max_life: float = float(p["max_life"])
		if life >= max_life:
			_particles.remove_at(i)
		else:
			p["life"] = life
			var vel: Vector2 = p["vel"] as Vector2
			vel.y += float(p["gravity"]) * dt
			vel *= (1.0 - minf(0.4, dt * 1.4))
			p["vel"] = vel
			p["pos"] = (p["pos"] as Vector2) + vel * dt
			p["rot"] = float(p["rot"]) + float(p["vrot"]) * dt
		i -= 1


# --- Custom crisp vector overlay drawing (Lucky Glints, Auto-Buffer Orbs, Brass Coin, Tether, Particles) ---

func _draw_overlay(canvas: Control) -> void:
	# Crisp inset border separating bright photos from ivory Polaroid mat
	if _photo_rect.size.x > 2.0 and _photo_rect.size.y > 2.0:
		canvas.draw_rect(_photo_rect, Color(0.08, 0.08, 0.12, 0.24), false, 1.5)

	# 1. Hidden Lucky Glints shimmering on unscratched foil
	if not _is_finished and not _is_peeling and not teaser_mode:
		for g in _glints:
			if bool(g["popped"]):
				continue
			var guv: Vector2 = g["uv"] as Vector2
			var gp: Vector2 = _photo_rect.position + guv * _photo_rect.size
			var pulse: float = 0.5 + 0.5 * sin(_shimmer_time * 3.8 + float(g["phase"]))
			var r_outer: float = lerpf(7.5, 13.5, pulse)
			var r_inner: float = r_outer * 0.24
			canvas.draw_circle(gp, r_outer * 1.35, Color(1.0, 0.86, 0.40, 0.14 * pulse))
			_draw_four_star(canvas, gp, r_outer, r_inner, Color(1.0, 0.96, 0.72, 0.55 + 0.42 * pulse))

	# 2. Autonomous Auto-Buffer Orbs
	if not _is_finished and not _is_peeling and not _orbs.is_empty():
		var orb_r: float = clampf(_mask_radius_to_screen(GameState.get_auto_orb_radius()) * 0.72, 10.0, 28.0)
		for orb in _orbs:
			var op: Vector2 = _mask_to_local(orb["pos"] as Vector2)
			var spin: float = float(orb["phase"])
			canvas.draw_circle(op + Vector2(0, 3), orb_r, Color(0, 0, 0, 0.28))
			canvas.draw_circle(op, orb_r + 3.0, Color(0.64, 0.54, 1.0, 0.26))
			canvas.draw_circle(op, orb_r, Color("#A28BFF"))
			canvas.draw_circle(op, orb_r * 0.76, Color("#241F3B"))
			canvas.draw_arc(op, orb_r * 0.88, spin, spin + PI * 1.35, 18, Color("#FFE28A"), 2.4, true)
			_draw_four_star(canvas, op, orb_r * 0.48, orb_r * 0.16, Color("#FFF3C4"))

	# 3. Completion radiant flash border
	if _complete_glow > 0.01:
		var glow_col := Color(1.0, 0.88, 0.48, _complete_glow * 0.52)
		canvas.draw_rect(_photo_rect, glow_col, false, 10.0 * _complete_glow + 2.0)

	# 4. Particles (shavings, sparks, confetti)
	for p in _particles:
		var t: float = float(p["life"]) / maxf(0.01, float(p["max_life"]))
		var alpha: float = clampf(1.0 - t * t, 0.0, 1.0)
		var c: Color = p["color"] as Color
		c.a *= alpha
		var pos: Vector2 = p["pos"] as Vector2
		var sz: float = float(p["size"]) * (1.0 - t * 0.35)
		var rot: float = float(p["rot"])
		var kind: int = int(p["kind"])
		if kind == 0:
			# Curling metallic foil flake
			var dx := Vector2(cos(rot), sin(rot)) * sz
			var dy := Vector2(-sin(rot), cos(rot)) * (sz * 0.52)
			var pts := PackedVector2Array([pos - dx - dy, pos + dx - dy * 0.6, pos + dx + dy, pos - dx + dy * 0.6])
			canvas.draw_colored_polygon(pts, c)
		elif kind == 1:
			_draw_four_star(canvas, pos, sz * 1.25, sz * 0.34, c)
		else:
			var dx := Vector2(cos(rot), sin(rot)) * sz * 0.9
			var dy := Vector2(-sin(rot), cos(rot)) * (sz * 0.48 * absf(cos(rot * 1.8)))
			var pts := PackedVector2Array([pos - dx - dy, pos + dx - dy, pos + dx + dy, pos - dx + dy])
			canvas.draw_colored_polygon(pts, c)

	# 5. Hover brush preview & active weighted brass scratch coin!
	if not _is_finished and not _is_peeling:
		var brush_screen_r: float = _mask_radius_to_screen(13.5 if teaser_mode else GameState.get_brush_radius())
		if _is_dragging:
			var coin_pos: Vector2 = _mask_to_local(_coin_mask_pos)
			var target_clamped: Vector2 = _pointer_local.clamp(_photo_rect.position, _photo_rect.position + _photo_rect.size)
			var lag_dist: float = coin_pos.distance_to(target_clamped)

			# Dashed golden tether showing weighted drag speed when cursor leads the coin
			if lag_dist > 10.0 and (teaser_mode or GameState.show_cursor_tether):
				_draw_dashed_line(canvas, coin_pos, target_clamped, Color(1.0, 0.85, 0.42, 0.55), 2.0, 6.0, 5.0)
				canvas.draw_arc(target_clamped, 6.5, 0.0, TAU, 16, Color(1.0, 0.92, 0.65, 0.72), 1.8, true)

			# Exact scratch radius halo
			var halo_col: Color = Color(1.0, 0.42, 0.38, 0.55) if _overheated else Color(1.0, 0.88, 0.48, 0.42)
			canvas.draw_arc(coin_pos, brush_screen_r, 0.0, TAU, 36, halo_col, 2.0, true)

			# Physical gleaming brushed-brass coin
			var visual_r: float = clampf(brush_screen_r * 0.62, 13.0, 30.0)
			canvas.draw_circle(coin_pos + Vector2(3.0, 5.0), visual_r, Color(0.0, 0.0, 0.0, 0.38))
			var rim_c: Color = Color("#F26D5B") if _overheated else Color("#F5C451")
			var face_c: Color = Color("#7A2B26") if _overheated else Color("#C99628")
			canvas.draw_circle(coin_pos, visual_r, rim_c)
			canvas.draw_circle(coin_pos, visual_r * 0.82, face_c)
			canvas.draw_arc(coin_pos, visual_r * 0.66, 0.0, TAU, 24, rim_c.lightened(0.35), 1.4, true)
			_draw_four_star(canvas, coin_pos, visual_r * 0.44, visual_r * 0.16, Color("#FFF4CC"))
			# Specular crescent highlight
			canvas.draw_arc(coin_pos, visual_r * 0.88, -PI * 0.85, -PI * 0.18, 16, Color(1, 1, 1, 0.68), 2.2, true)

			# Radial Coin Charge ring right around the coin (glanceable without looking away!)
			if not teaser_mode:
				var ring_r: float = maxf(brush_screen_r + 5.0, visual_r + 7.0)
				var frac: float = clampf(_charge / maxf(0.01, _max_charge), 0.0, 1.0)
				canvas.draw_arc(coin_pos, ring_r, 0.0, TAU, 32, Color(0.08, 0.10, 0.16, 0.55), 3.4, true)
				var arc_col: Color = Color("#FF6B6B") if _overheated else (UiThemeFactory.ACCENT_EMERALD if frac > 0.35 else UiThemeFactory.ACCENT_GOLD)
				if frac > 0.01:
					canvas.draw_arc(coin_pos, ring_r, -PI * 0.5, -PI * 0.5 + TAU * frac, 32, arc_col, 3.0, true)

		elif _is_hovering and _photo_rect.grow(10.0).has_point(_pointer_local):
			var hp: Vector2 = _pointer_local.clamp(_photo_rect.position, _photo_rect.position + _photo_rect.size)
			canvas.draw_circle(hp, brush_screen_r, Color(1.0, 0.88, 0.52, 0.09))
			canvas.draw_arc(hp, brush_screen_r, 0.0, TAU, 36, Color(1.0, 0.92, 0.66, 0.72), 2.0, true)
			canvas.draw_circle(hp, 3.0, Color(1.0, 0.94, 0.72, 0.85))

	# 6. Sharpen pulse flash ring
	if _sharpen_flash > 0.01:
		var cp: Vector2 = _mask_to_local(_coin_mask_pos)
		var rr: float = lerpf(14.0, 62.0, 1.0 - _sharpen_flash)
		canvas.draw_arc(cp, rr, 0.0, TAU, 28, Color(1.0, 0.88, 0.45, _sharpen_flash * 0.85), 3.2, true)


func _draw_four_star(canvas: Control, c: Vector2, r_out: float, r_in: float, color: Color) -> void:
	var pts := PackedVector2Array([
		c + Vector2(0.0, -r_out),
		c + Vector2(r_in, -r_in),
		c + Vector2(r_out, 0.0),
		c + Vector2(r_in, r_in),
		c + Vector2(0.0, r_out),
		c + Vector2(-r_in, r_in),
		c + Vector2(-r_out, 0.0),
		c + Vector2(-r_in, -r_in),
	])
	canvas.draw_colored_polygon(pts, color)


func _draw_dashed_line(canvas: Control, a: Vector2, b: Vector2, color: Color, width: float, dash: float, gap: float) -> void:
	var d: float = a.distance_to(b)
	if d <= 0.5:
		return
	var dir: Vector2 = (b - a) / d
	var cursor: float = 0.0
	while cursor < d:
		var seg_end: float = minf(d, cursor + dash)
		canvas.draw_line(a + dir * cursor, a + dir * seg_end, color, width, true)
		cursor += dash + gap


class _CanvasOverlay extends Control:
	var owner_canvas: ScratchCanvas

	func _init(p_owner: ScratchCanvas) -> void:
		owner_canvas = p_owner

	func _draw() -> void:
		if owner_canvas != null:
			owner_canvas._draw_overlay(self)
