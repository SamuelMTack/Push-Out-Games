class_name JumperArena
extends Control
## Core 2D Infinite Platform Jumper physics, procedural generator, power-ups,
## particles, milestone altitude dividers, horizontal wrap-around rendering,
## and real-time Points + Platforms-driven Character Image Evolution.

const CHAR_SHADER := preload("res://shaders/character_sprite.gdshader")

const PLAY_W := 540.0
const PLAY_H := 720.0

const GRAVITY := 1580.0
const BASE_JUMP_VEL := -785.0
const SPRING_MULT := 1.72
const BOOTS_MULT := 1.36
const BOOST_PAD_MULT := 1.28
const AIR_HOP_MULT := 0.86
const SHIELD_SAVE_MULT := 1.74
const JETPACK_VEL := -950.0
const MAX_FALL_SPEED := 940.0
const BASE_MOVE_SPEED := 475.0
const MOVE_ACCEL := 3050.0
const MOVE_DRAG := 2100.0
const FAST_DROP_ACCEL := 950.0

const PLAYER_BASE_DRAW_SIZE := 84.0
const PLAYER_FOOT_HALF_W := 26.0
const PLAT_HEIGHT := 16.0

enum PlatType {
	STANDARD = 0,
	MOVING = 1,
	SPRING = 2,
	FRAGILE = 3,
	GOLD = 4,
	BOOST = 5,
}

enum PowerType {
	NONE = 0,
	JETPACK = 1,
	BOOTS = 2,
	MAGNET = 3,
	SHIELD = 4,
}

const BIOME_NAMES: Array[String] = [
	"Sunlit Meadow Sky",
	"Golden Cloudline",
	"Twilight Stratosphere",
	"Aurora Mesosphere",
	"Starlight Cosmos",
	"Astral Prism Core",
]

signal stats_updated(
	points: int,
	platforms_passed: int,
	stage_index: int,
	combo: int,
	altitude_progress: float,
	air_hops: int,
	max_air_hops: int,
	active_powers: Dictionary
)
signal stage_evolved(
	new_stage_index: int,
	stage_name: String,
	aura_color: Color,
	is_first_discovery: bool,
	ascension_tier: int
)
signal run_ended(final_points: int, final_platforms: int, max_stage_index: int, ascension_tier: int)

@export var demo_mode: bool = false

var _active_char_idx: int = 0
var _active_char: CharacterData
var _current_stage_idx: int = 0
var _max_stage_reached: int = 0
var _ascension_tier: int = 0
var _next_ascension_pts: int = 3000
var _next_ascension_plats: int = 135

var _paused: bool = false
var _game_over: bool = false
var _run_started: bool = false
var _time_sec: float = 0.0

# Player physics state (logical coordinates: X in [0, PLAY_W], Y goes negative upward!)
var _px: float = PLAY_W * 0.5
var _py: float = PLAY_H - 96.0
var _vx: float = 0.0
var _vy: float = 0.0
var _facing: float = 1.0
var _squash: Vector2 = Vector2.ONE
var _tilt: float = 0.0
var _camera_y: float = 0.0
var _highest_y: float = PLAY_H - 96.0

# Run scoring & progression
var _run_points: int = 0
var _height_points_awarded: int = 0
var _bonus_points: int = 0
var _platforms_passed: int = 0
var _combo: int = 1
var _combo_timer: float = 0.0
var _gem_streak: int = 0
var _air_hops: int = 1
var _max_air_hops: int = 1
var _landings_since_recharge: int = 0

# Power-up timers
var _jetpack_timer: float = 0.0
var _jetpack_sfx_timer: float = 0.0
var _boots_charges: int = 0
var _magnet_timer: float = 0.0
var _has_shield: bool = false

# Visual juice & evolution FX
var _evolve_flash: float = 0.0
var _evolve_pop_scale: float = 1.0
var _evolve_ring_r: float = 0.0
var _evolve_ring_alpha: float = 0.0
var _evolve_ring_color: Color = UiThemeFactory.ACCENT_GOLD
var _shake_mag: float = 0.0
var _shake_offset: Vector2 = Vector2.ZERO
var _mouse_dragging: bool = false

# World entities
var _platforms: Array[Dictionary] = []
var _gems: Array[Dictionary] = []
var _powerups: Array[Dictionary] = []
var _particles: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _trail: Array[Dictionary] = []
var _bg_decor: Array[Dictionary] = []
var _crossed_gates: Dictionary = {} # stage_idx -> true
var _next_plat_id: int = 0
var _top_spawn_y: float = PLAY_H - 64.0
var _last_was_fragile: bool = false
var _last_solid_x: float = PLAY_W * 0.5

# Sprite rendering nodes (main + horizontal wrap ghost!) with custom shader
var _sprite_main: Sprite2D
var _sprite_ghost: Sprite2D
var _sprite_mat: ShaderMaterial

# Demo preview override
var _demo_forced_stage: int = -1
var _demo_auto_cycle_timer: float = 0.0


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS

	_sprite_mat = ShaderMaterial.new()
	_sprite_mat.shader = CHAR_SHADER

	_sprite_main = Sprite2D.new()
	_sprite_main.centered = true
	_sprite_main.material = _sprite_mat
	_sprite_main.z_index = 4
	add_child(_sprite_main)

	_sprite_ghost = Sprite2D.new()
	_sprite_ghost.centered = true
	_sprite_ghost.material = _sprite_mat
	_sprite_ghost.z_index = 4
	_sprite_ghost.visible = false
	add_child(_sprite_ghost)

	_seed_bg_decor()
	start_new_run(GameState.selected_character_index)


func start_new_run(char_index: int) -> void:
	_active_char_idx = clampi(char_index, 0, GameState.get_character_count() - 1)
	_active_char = GameState.get_character(_active_char_idx)

	_paused = false
	_game_over = false
	_run_started = true
	_current_stage_idx = 0
	if demo_mode and _demo_forced_stage >= 0:
		_current_stage_idx = clampi(_demo_forced_stage, 0, GameState.get_stage_count(_active_char_idx) - 1)
	_max_stage_reached = _current_stage_idx
	_ascension_tier = 0
	_refresh_next_ascension_targets()

	_px = PLAY_W * 0.5
	_py = PLAY_H - 110.0
	_vx = 0.0
	_vy = _compute_jump_velocity(1.0)
	_facing = 1.0
	_squash = Vector2(0.86, 1.18)
	_tilt = 0.0
	_camera_y = 0.0
	_highest_y = _py

	_run_points = 0
	_height_points_awarded = 0
	_bonus_points = 0
	_platforms_passed = 0
	_combo = 1
	_combo_timer = 0.0
	_gem_streak = 0
	_max_air_hops = 1 + _active_char.bonus_air_hops
	_air_hops = _max_air_hops
	_landings_since_recharge = 0

	_jetpack_timer = 0.0
	_jetpack_sfx_timer = 0.0
	_boots_charges = 0
	_magnet_timer = 0.0
	_has_shield = _active_char.start_with_shield

	_evolve_flash = 0.0
	_evolve_pop_scale = 1.0
	_evolve_ring_alpha = 0.0
	_shake_mag = 0.0
	_shake_offset = Vector2.ZERO

	_platforms.clear()
	_gems.clear()
	_powerups.clear()
	_particles.clear()
	_popups.clear()
	_trail.clear()
	_crossed_gates.clear()
	_next_plat_id = 0
	_last_was_fragile = false
	_last_solid_x = PLAY_W * 0.5

	# Wide safe starting launchpad
	_platforms.append({
		"id": 0,
		"x": PLAY_W * 0.5,
		"y": PLAY_H - 52.0,
		"w": 220.0,
		"type": PlatType.STANDARD,
		"vx": 0.0,
		"broken": false,
		"bounce_anim": 0.0,
		"spring_anim": 0.0,
		"touched": true,
	})
	_next_plat_id = 1
	_top_spawn_y = PLAY_H - 52.0
	_spawn_platforms_up_to(_camera_y - 360.0)

	_apply_character_visuals()
	_emit_stats()
	queue_redraw()


func set_paused(p: bool) -> void:
	_paused = p


func is_game_over() -> bool:
	return _game_over


func get_current_stage_index() -> int:
	return _current_stage_idx


func get_active_character_index() -> int:
	return _active_char_idx


func get_run_points() -> int:
	return _run_points


func get_platforms_passed() -> int:
	return _platforms_passed


func get_evolve_flash() -> float:
	return _evolve_flash


func get_evolve_flash_color() -> Color:
	return _evolve_ring_color


func get_altitude_progress() -> float:
	# Smooth 0.0 .. 5.0+ altitude progress driven by platforms climbed (matches 6 sky biomes!)
	# 0->1: 0..8, 1->2: 8..20, 2->3: 20..38, 3->4: 38..60, 4->5: 60..90
	var p: float = float(_platforms_passed)
	if p < 8.0:
		return p / 8.0
	elif p < 20.0:
		return 1.0 + (p - 8.0) / 12.0
	elif p < 38.0:
		return 2.0 + (p - 20.0) / 18.0
	elif p < 60.0:
		return 3.0 + (p - 38.0) / 22.0
	elif p < 90.0:
		return 4.0 + (p - 60.0) / 30.0
	return minf(5.5, 5.0 + (p - 90.0) / 80.0)


func get_current_biome_name() -> String:
	var idx: int = clampi(int(floor(get_altitude_progress())), 0, BIOME_NAMES.size() - 1)
	return BIOME_NAMES[idx]


func get_scroll_y() -> float:
	return -_camera_y


func refresh_live_character_assets() -> void:
	## Called immediately when player uploads custom images or tweaks frame style / thresholds live!
	_active_char = GameState.get_character(_active_char_idx)
	if not demo_mode:
		_check_stage_evolution()
	_apply_character_visuals()
	_emit_stats()
	queue_redraw()


func set_demo_character_and_stage(char_index: int, forced_stage: int = -1, trigger_fx: bool = false) -> void:
	_demo_forced_stage = forced_stage
	var char_changed: bool = (char_index != _active_char_idx)
	_active_char_idx = clampi(char_index, 0, GameState.get_character_count() - 1)
	_active_char = GameState.get_character(_active_char_idx)
	var st_count: int = GameState.get_stage_count(_active_char_idx)
	var target_stage: int = clampi(forced_stage, 0, st_count - 1) if forced_stage >= 0 else (_current_stage_idx % st_count)
	var stage_changed: bool = (target_stage != _current_stage_idx)
	_current_stage_idx = target_stage
	_apply_character_visuals()
	if (trigger_fx or stage_changed or char_changed) and is_inside_tree():
		_trigger_evolution_visual_fx(GameState.get_stage_data(_active_char_idx, _current_stage_idx).aura_color)
	queue_redraw()


func _refresh_next_ascension_targets() -> void:
	var last_s: int = GameState.get_stage_count(_active_char_idx) - 1
	var base_pts: int = GameState.get_stage_min_points(_active_char_idx, last_s)
	var base_plats: int = GameState.get_stage_min_platforms(_active_char_idx, last_s)
	_next_ascension_pts = base_pts + (_ascension_tier + 1) * 1000
	_next_ascension_plats = base_plats + (_ascension_tier + 1) * 45


func _apply_character_visuals() -> void:
	if _sprite_main == null:
		return
	var tex: Texture2D = GameState.get_stage_texture(_active_char_idx, _current_stage_idx)
	_sprite_main.texture = tex
	_sprite_ghost.texture = tex
	var st: CharacterStageData = GameState.get_stage_data(_active_char_idx, _current_stage_idx)
	_sprite_mat.set_shader_parameter("frame_style", GameState.get_character_frame_style(_active_char_idx))
	_sprite_mat.set_shader_parameter("aura_color", st.aura_color)


func _gui_input(event: InputEvent) -> void:
	if demo_mode or _paused or _game_over:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_mouse_dragging = mb.pressed
			if mb.pressed and not GameState.mouse_steering:
				_try_air_hop()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		_mouse_dragging = st.pressed


func _unhandled_input(event: InputEvent) -> void:
	if demo_mode or _paused or _game_over:
		return
	if event.is_action_pressed("boost_jump"):
		_try_air_hop()
		get_viewport().set_input_as_handled()


func _try_air_hop() -> void:
	if _jetpack_timer > 0.0:
		return
	if _air_hops <= 0:
		return
	if _vy < -480.0:
		return
	_air_hops -= 1
	_vy = _compute_jump_velocity(AIR_HOP_MULT)
	_squash = Vector2(0.80, 1.24)
	SfxPlayer.play_air_hop()
	var st: CharacterStageData = GameState.get_stage_data(_active_char_idx, _current_stage_idx)
	_spawn_burst(Vector2(_px, _py + 28.0), st.aura_color.lightened(0.25), 14, 190.0)
	_add_popup(Vector2(_px, _py - 28.0), "AIR HOP!", st.aura_color.lightened(0.25), 14)
	_emit_stats()


func _compute_jump_velocity(mult: float) -> float:
	var char_jump: float = _active_char.jump_multiplier if _active_char != null else 1.0
	return BASE_JUMP_VEL * char_jump * mult


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.04)
	_time_sec += dt
	_sprite_mat.set_shader_parameter("time_sec", _time_sec)

	if _paused:
		return

	# Decay visual FX even on game over so explosions finish cleanly
	_evolve_flash = maxf(0.0, _evolve_flash - dt * 1.65)
	_evolve_pop_scale = lerpf(_evolve_pop_scale, 1.0, minf(1.0, dt * 8.5))
	if _evolve_ring_alpha > 0.001:
		_evolve_ring_r += dt * 430.0
		_evolve_ring_alpha = maxf(0.0, _evolve_ring_alpha - dt * 1.45)

	if _shake_mag > 0.1 and GameState.screen_shake_enabled:
		_shake_mag = maxf(0.0, _shake_mag - dt * 36.0)
		_shake_offset = Vector2(randf_range(-_shake_mag, _shake_mag), randf_range(-_shake_mag, _shake_mag))
	else:
		_shake_offset = Vector2.ZERO

	_update_particles(dt)
	_update_popups(dt)
	_update_trail(dt)

	if _game_over:
		_sync_sprite_transforms()
		queue_redraw()
		return

	_step_simulation(dt)
	_sync_sprite_transforms()
	queue_redraw()


func _step_simulation(dt: float) -> void:
	if demo_mode:
		_demo_auto_cycle_timer += dt
		if _demo_forced_stage < 0 and _demo_auto_cycle_timer >= 3.4:
			_demo_auto_cycle_timer = 0.0
			var st_count: int = GameState.get_stage_count(_active_char_idx)
			_current_stage_idx = (_current_stage_idx + 1) % st_count
			_apply_character_visuals()
			_trigger_evolution_visual_fx(GameState.get_stage_data(_active_char_idx, _current_stage_idx).aura_color)

	# Combo decay
	if _combo > 1:
		_combo_timer -= dt
		if _combo_timer <= 0.0:
			_combo = 1
			_gem_streak = 0

	# Move moving platforms & tick platform bounce/spring animations
	for plat in _platforms:
		if int(plat["type"]) == PlatType.MOVING and not bool(plat["broken"]):
			var pw: float = float(plat["w"])
			var nx: float = float(plat["x"]) + float(plat["vx"]) * dt
			var margin: float = pw * 0.5 + 14.0
			if nx < margin:
				nx = margin
				plat["vx"] = absf(float(plat["vx"]))
			elif nx > PLAY_W - margin:
				nx = PLAY_W - margin
				plat["vx"] = -absf(float(plat["vx"]))
			plat["x"] = nx
		if float(plat["bounce_anim"]) > 0.0:
			plat["bounce_anim"] = maxf(0.0, float(plat["bounce_anim"]) - dt * 5.2)
		if float(plat["spring_anim"]) > 0.0:
			plat["spring_anim"] = maxf(0.0, float(plat["spring_anim"]) - dt * 4.0)

	# Horizontal input
	var speed_mult: float = _active_char.speed_multiplier if _active_char != null else 1.0
	var max_vx: float = BASE_MOVE_SPEED * speed_mult
	var input_dir: float = 0.0

	if demo_mode:
		input_dir = _compute_demo_steer()
	else:
		if Input.is_action_pressed("move_left"):
			input_dir -= 1.0
		if Input.is_action_pressed("move_right"):
			input_dir += 1.0

		if absf(input_dir) < 0.05 and (GameState.mouse_steering or _mouse_dragging):
			var local_mouse: Vector2 = get_local_mouse_position()
			var rect: Rect2 = _get_play_rect()
			if rect.size.x > 1.0:
				var target_x: float = ((local_mouse.x - rect.position.x) / rect.size.x) * PLAY_W
				var dx: float = target_x - _px
				if absf(dx) > 10.0:
					input_dir = clampf(dx / 95.0, -1.0, 1.0)

	if absf(input_dir) > 0.02:
		_vx = move_toward(_vx, input_dir * max_vx, MOVE_ACCEL * speed_mult * dt)
		_facing = 1.0 if input_dir > 0.0 else -1.0
	else:
		_vx = move_toward(_vx, 0.0, MOVE_DRAG * dt)

	# Vertical physics
	var prev_py: float = _py
	if _jetpack_timer > 0.0:
		_jetpack_timer = maxf(0.0, _jetpack_timer - dt)
		_vy = lerpf(_vy, JETPACK_VEL, minf(1.0, dt * 10.0))
		_jetpack_sfx_timer -= dt
		if _jetpack_sfx_timer <= 0.0:
			_jetpack_sfx_timer = 0.14
			if not demo_mode:
				SfxPlayer.play_jetpack_tick()
		if GameState.particles_enabled:
			_particles.append({
				"pos": Vector2(_px + randf_range(-14.0, 14.0), _py + 30.0),
				"vel": Vector2(randf_range(-40.0, 40.0), randf_range(120.0, 260.0)),
				"size": randf_range(5.0, 11.0),
				"life": 0.32,
				"max_life": 0.32,
				"color": Color("#FFD447") if randf() < 0.5 else Color("#FF6B35"),
			})
	else:
		var g: float = GRAVITY
		if not demo_mode and Input.is_action_pressed("fast_drop") and _vy > -100.0:
			g += FAST_DROP_ACCEL
		_vy = minf(MAX_FALL_SPEED, _vy + g * dt)

	_px += _vx * dt
	_py += _vy * dt

	# Seamless horizontal wrap-around
	if _px < 0.0:
		_px += PLAY_W
	elif _px >= PLAY_W:
		_px -= PLAY_W

	# Squash recovery & velocity tilt
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, dt * 10.5))
	var target_tilt: float = clampf(_vx / max_vx, -1.0, 1.0) * 0.20
	_tilt = lerpf(_tilt, target_tilt, minf(1.0, dt * 12.0))

	# Emit subtle glowing trail when ascending rapidly or evolved
	if (_vy < -560.0 or _current_stage_idx >= 3 or _jetpack_timer > 0.0) and GameState.particles_enabled:
		if int(_time_sec * 60.0) % 2 == 0:
			var st: CharacterStageData = GameState.get_stage_data(_active_char_idx, _current_stage_idx)
			_trail.append({
				"pos": Vector2(_px, _py + 12.0),
				"life": 0.24,
				"max_life": 0.24,
				"radius": 14.0 + float(_current_stage_idx) * 2.2,
				"color": st.aura_color,
			})

	# One-way platform collision (descending only!)
	if _vy > 0.0 and _jetpack_timer <= 0.0:
		var foot_offset: float = 30.0
		var prev_foot: float = prev_py + foot_offset
		var curr_foot: float = _py + foot_offset
		for plat in _platforms:
			if bool(plat["broken"]):
				continue
			var plat_top: float = float(plat["y"]) - PLAT_HEIGHT * 0.5
			if prev_foot <= plat_top + 12.0 and curr_foot >= plat_top - 4.0:
				var half_w: float = float(plat["w"]) * 0.5 + PLAYER_FOOT_HALF_W
				var dx_direct: float = absf(_px - float(plat["x"]))
				var dx_wrap: float = PLAY_W - dx_direct
				if minf(dx_direct, dx_wrap) <= half_w:
					_handle_platform_landing(plat, plat_top - foot_offset)
					break

	# Magnet timer
	if _magnet_timer > 0.0:
		_magnet_timer = maxf(0.0, _magnet_timer - dt)

	# Collect Star Gems & Power-Ups (gameplay mode only)
	if not demo_mode:
		_step_gems(dt)
		_step_powerups(dt)

	# Camera tracks highest point upward (classic infinite jumper upward-only camera!)
	if _py < _highest_y:
		_highest_y = _py
	var target_cam: float = _highest_y - PLAY_H * 0.44
	if target_cam < _camera_y:
		_camera_y = lerpf(_camera_y, target_cam, minf(1.0, dt * 11.0))

	# Update climb height points & platforms passed
	if not demo_mode:
		_update_climb_score_and_platforms()

	# Spawn more platforms ahead & prune old ones below camera
	_spawn_platforms_up_to(_camera_y - 380.0)
	_prune_below(_camera_y + PLAY_H + 140.0)

	# Bottom fall check (Cloud Shield save OR Game Over)
	if _py - 46.0 > _camera_y + PLAY_H:
		if demo_mode:
			_vy = _compute_jump_velocity(1.45)
			_py = _camera_y + PLAY_H - 40.0
		elif _has_shield:
			_has_shield = false
			_py = _camera_y + PLAY_H - 36.0
			_vy = _compute_jump_velocity(SHIELD_SAVE_MULT)
			_squash = Vector2(0.76, 1.30)
			_shake_mag = 10.0
			SfxPlayer.play_shield_save()
			_spawn_burst(Vector2(_px, _py + 24.0), Color("#6EF7FF"), 28, 280.0)
			_add_popup(Vector2(_px, _py - 32.0), "SHIELD SAVE!", Color("#7CF7FF"), 18)
			_emit_stats()
		else:
			_trigger_game_over()


func _handle_platform_landing(plat: Dictionary, snap_y: float) -> void:
	_py = snap_y
	plat["bounce_anim"] = 1.0
	var ptype: int = int(plat["type"])
	var jump_mult: float = 1.0

	if _boots_charges > 0:
		_boots_charges -= 1
		jump_mult = maxf(jump_mult, BOOTS_MULT)

	var plat_id: int = int(plat["id"])
	var first_touch: bool = not bool(plat["touched"])
	plat["touched"] = true

	match ptype:
		PlatType.SPRING:
			jump_mult = maxf(jump_mult, SPRING_MULT)
			plat["spring_anim"] = 1.0
			_air_hops = _max_air_hops
			_bump_combo(1)
			if not demo_mode:
				_award_bonus_points(20, Vector2(_px, _py - 28.0), "SPRING!", Color("#42F58D"))
				SfxPlayer.play_spring()
			_shake_mag = maxf(_shake_mag, 6.5)
			_spawn_burst(Vector2(_px, _py + 28.0), Color("#42F58D"), 18, 230.0)
		PlatType.FRAGILE:
			plat["broken"] = true
			if not demo_mode:
				SfxPlayer.play_fragile()
			_spawn_burst(Vector2(float(plat["x"]), float(plat["y"])), Color("#E6F4FF"), 16, 180.0)
		PlatType.GOLD:
			jump_mult = maxf(jump_mult, 1.15)
			_air_hops = _max_air_hops
			if first_touch and not demo_mode:
				_bump_combo(1)
				_award_bonus_points(40, Vector2(_px, _py - 30.0), "+GOLD!", UiThemeFactory.ACCENT_GOLD)
				SfxPlayer.play_gold_platform()
			elif not demo_mode:
				SfxPlayer.play_jump(_combo)
			_spawn_burst(Vector2(_px, _py + 28.0), UiThemeFactory.ACCENT_GOLD, 16, 200.0)
		PlatType.BOOST:
			jump_mult = maxf(jump_mult, BOOST_PAD_MULT)
			_air_hops = _max_air_hops
			if not demo_mode:
				SfxPlayer.play_air_hop()
			_spawn_burst(Vector2(_px, _py + 28.0), UiThemeFactory.ACCENT_VIOLET, 16, 210.0)
		_:
			if not demo_mode:
				SfxPlayer.play_jump(_combo)
			var st: CharacterStageData = GameState.get_stage_data(_active_char_idx, _current_stage_idx)
			_spawn_burst(Vector2(_px, _py + 30.0), st.aura_color.lightened(0.3), 7, 120.0)

	_vy = _compute_jump_velocity(jump_mult)
	_squash = Vector2(1.26, 0.76)

	# Recharge air-hop every 2 landings
	if _air_hops < _max_air_hops:
		_landings_since_recharge += 1
		if _landings_since_recharge >= 2:
			_landings_since_recharge = 0
			_air_hops = mini(_max_air_hops, _air_hops + 1)

	if not demo_mode and plat_id > _platforms_passed:
		_platforms_passed = plat_id
		_check_milestone_gates_and_evolution()
		_emit_stats()


func _update_climb_score_and_platforms() -> void:
	var changed: bool = false
	# Points from climbing height (scaled by character multiplier)
	var climbed_px: float = maxf(0.0, (PLAY_H - 110.0) - _highest_y)
	var mult: float = _active_char.points_multiplier if _active_char != null else 1.0
	var target_height_pts: int = int(floor(climbed_px * 0.16 * mult))
	if target_height_pts > _height_points_awarded:
		_height_points_awarded = target_height_pts
		changed = true

	# Also count every platform the player's feet have cleanly soared above!
	for plat in _platforms:
		var pid: int = int(plat["id"])
		if pid > _platforms_passed and _py + 22.0 < float(plat["y"]):
			_platforms_passed = pid
			changed = true

	if changed:
		_run_points = _height_points_awarded + _bonus_points
		_check_milestone_gates_and_evolution()
		_emit_stats()


func _award_bonus_points(raw_pts: int, pos: Vector2, label_prefix: String, color: Color) -> void:
	var mult: float = _active_char.points_multiplier if _active_char != null else 1.0
	var combo_mult: float = 1.0 + float(mini(_combo - 1, 6)) * 0.25
	var gained: int = maxi(1, int(round(float(raw_pts) * mult * combo_mult)))
	_bonus_points += gained
	_run_points = _height_points_awarded + _bonus_points
	var text: String = "%s +%d" % [label_prefix, gained] if not label_prefix.is_empty() else "+%d" % gained
	_add_popup(pos, text, color, 15 if gained >= 35 else 13)
	_check_milestone_gates_and_evolution()
	_emit_stats()


func _bump_combo(amount: int) -> void:
	_combo = mini(9, _combo + amount)
	_combo_timer = 5.2


func _check_milestone_gates_and_evolution() -> void:
	if demo_mode:
		return
	# Burst milestone divider line if newly crossed by platform count
	var st_count: int = GameState.get_stage_count(_active_char_idx)
	for s in range(1, st_count):
		if _crossed_gates.has(s):
			continue
		var req_p: int = GameState.get_stage_min_platforms(_active_char_idx, s)
		if req_p > 0 and _platforms_passed >= req_p:
			_crossed_gates[s] = true
			var st: CharacterStageData = GameState.get_stage_data(_active_char_idx, s)
			_spawn_burst(Vector2(PLAY_W * 0.5, _py - 20.0), st.aura_color, 18, 260.0)

	_check_stage_evolution()


func _check_stage_evolution() -> void:
	var earned: int = GameState.evaluate_stage_for_run(_active_char_idx, _run_points, _platforms_passed)
	if earned > _current_stage_idx:
		_current_stage_idx = earned
		_max_stage_reached = maxi(_max_stage_reached, earned)
		var is_new: bool = GameState.mark_stage_discovered(_active_char_idx, earned)
		_apply_character_visuals()
		var st: CharacterStageData = GameState.get_stage_data(_active_char_idx, earned)
		var st_name: String = GameState.get_stage_name(_active_char_idx, earned)
		_trigger_evolution_visual_fx(st.aura_color)
		SfxPlayer.play_evolve(earned)
		_add_popup(Vector2(_px, _py - 56.0), "EVOLVED: %s!" % st_name.to_upper(), st.aura_color.lightened(0.25), 17)
		stage_evolved.emit(earned, st_name, st.aura_color, is_new, _ascension_tier)
	elif _current_stage_idx >= GameState.get_stage_count(_active_char_idx) - 1:
		# Endless Ascension Overdrive tiers beyond max stage!
		var pts_ok: bool = _run_points >= _next_ascension_pts
		var plat_ok: bool = _platforms_passed >= _next_ascension_plats
		var qualifies: bool = false
		match GameState.evolution_mode:
			GameState.EvolutionMode.BOTH:
				qualifies = pts_ok and plat_ok
			GameState.EvolutionMode.EITHER:
				qualifies = pts_ok or plat_ok
			GameState.EvolutionMode.POINTS:
				qualifies = pts_ok
			GameState.EvolutionMode.PLATFORMS:
				qualifies = plat_ok
		if qualifies:
			_ascension_tier += 1
			_refresh_next_ascension_targets()
			_air_hops = _max_air_hops
			_trigger_evolution_visual_fx(UiThemeFactory.ACCENT_GOLD)
			SfxPlayer.play_evolve(GameState.get_stage_count(_active_char_idx) + _ascension_tier)
			_award_bonus_points(150, Vector2(_px, _py - 58.0), "ASCENSION +%d!" % _ascension_tier, UiThemeFactory.ACCENT_GOLD)
			var last_name: String = GameState.get_stage_name(_active_char_idx, _current_stage_idx)
			stage_evolved.emit(_current_stage_idx, "%s +%d" % [last_name, _ascension_tier], UiThemeFactory.ACCENT_GOLD, false, _ascension_tier)


func _trigger_evolution_visual_fx(col: Color) -> void:
	_evolve_flash = 1.0
	_evolve_pop_scale = 1.48
	_evolve_ring_r = 26.0
	_evolve_ring_alpha = 1.0
	_evolve_ring_color = col
	_shake_mag = maxf(_shake_mag, 9.5)
	_spawn_burst(Vector2(_px, _py), col.lightened(0.25), 34, 330.0)
	_spawn_burst(Vector2(_px, _py), Color("#FFF7C2"), 18, 220.0)


func _step_gems(dt: float) -> void:
	var mag_mult: float = _active_char.magnet_radius_mult if _active_char != null else 1.0
	var pull_radius: float = (265.0 if _magnet_timer > 0.0 else 72.0) * mag_mult
	var pull_speed: float = 640.0 if _magnet_timer > 0.0 else 360.0
	for i in range(_gems.size() - 1, -1, -1):
		var g: Dictionary = _gems[i]
		var gp: Vector2 = g["pos"]
		var diff: Vector2 = Vector2(_px, _py) - gp
		var dist: float = diff.length()
		if dist < pull_radius and dist > 0.1:
			gp += diff.normalized() * pull_speed * dt
			g["pos"] = gp
		if dist < 38.0:
			_gem_streak += 1
			_bump_combo(1 if _gem_streak % 3 == 0 else 0)
			SfxPlayer.play_gem(_gem_streak)
			_spawn_burst(gp, Color("#FFE866"), 10, 150.0)
			_award_bonus_points(20, gp + Vector2(0.0, -14.0), "", Color("#FFE866"))
			_gems.remove_at(i)


func _step_powerups(dt: float) -> void:
	for i in range(_powerups.size() - 1, -1, -1):
		var pw: Dictionary = _powerups[i]
		pw["bob"] = float(pw["bob"]) + dt * 3.5
		var pos: Vector2 = pw["pos"]
		if pos.distance_to(Vector2(_px, _py)) < 46.0:
			var kind: int = int(pw["type"])
			SfxPlayer.play_powerup()
			match kind:
				PowerType.JETPACK:
					_jetpack_timer = 2.35
					_air_hops = _max_air_hops
					_spawn_burst(pos, Color("#FF9442"), 24, 260.0)
					_add_popup(pos, "ROCKET JETPACK!", Color("#FFB84D"), 17)
				PowerType.BOOTS:
					_boots_charges = maxi(_boots_charges, 5)
					_spawn_burst(pos, Color("#42F58D"), 20, 220.0)
					_add_popup(pos, "SPRING BOOTS x5!", Color("#42F58D"), 16)
				PowerType.MAGNET:
					_magnet_timer = 10.5
					_spawn_burst(pos, Color("#FF5CA8"), 20, 220.0)
					_add_popup(pos, "STAR MAGNET!", Color("#FF78C2"), 16)
				PowerType.SHIELD:
					_has_shield = true
					_spawn_burst(pos, Color("#3CE8FF"), 22, 240.0)
					_add_popup(pos, "CLOUD SHIELD!", Color("#61F5FF"), 16)
			_powerups.remove_at(i)
			_emit_stats()


func _trigger_game_over() -> void:
	if _game_over:
		return
	_game_over = true
	SfxPlayer.play_game_over()
	_emit_stats()
	run_ended.emit(_run_points, _platforms_passed, _max_stage_reached, _ascension_tier)


# ============================ PROCEDURAL GENERATION ============================

func _spawn_platforms_up_to(target_top_y: float) -> void:
	while _top_spawn_y > target_top_y:
		var idx: int = _next_plat_id
		var diff: float = clampf(float(idx) / 110.0, 0.0, 1.0)
		# Guaranteed mathematically reachable vertical spacing (max jump ~194px, max gap <= 132px!)
		var min_dy: float = lerpf(56.0, 82.0, diff)
		var max_dy: float = lerpf(78.0, 130.0, diff)
		var dy: float = randf_range(min_dy, max_dy)
		var ny: float = _top_spawn_y - dy

		# Platform width shrinks gently but always stays comfortably playable
		var pw: float = lerpf(116.0, 76.0, diff) + randf_range(-6.0, 8.0)

		# Choose platform type cleanly with zero impossible traps
		var ptype: int = PlatType.STANDARD
		var r: float = randf()
		if idx >= 18 and not _last_was_fragile and r < lerpf(0.08, 0.22, diff):
			ptype = PlatType.FRAGILE
		elif idx >= 10 and r < lerpf(0.22, 0.44, diff):
			ptype = PlatType.MOVING
		elif r < 0.52 and idx >= 4:
			ptype = PlatType.SPRING
		elif r < 0.59 and idx >= 5:
			ptype = PlatType.GOLD
		elif idx >= 26 and r < 0.66:
			ptype = PlatType.BOOST

		# Ensure horizontal reachability from last solid platform (accounting for wrap-around!)
		var margin: float = pw * 0.5 + 16.0
		var nx: float
		if idx <= 2:
			nx = clampf(PLAY_W * 0.5 + randf_range(-130.0, 130.0), margin, PLAY_W - margin)
		else:
			var max_dx: float = lerpf(210.0, 250.0, diff)
			nx = fposmod(_last_solid_x + randf_range(-max_dx, max_dx), PLAY_W)
			nx = clampf(nx, margin, PLAY_W - margin)

		var pvx: float = 0.0
		if ptype == PlatType.MOVING:
			var spd: float = lerpf(78.0, 168.0, diff)
			pvx = spd if randf() < 0.5 else -spd

		_platforms.append({
			"id": idx,
			"x": nx,
			"y": ny,
			"w": pw,
			"type": ptype,
			"vx": pvx,
			"broken": false,
			"bounce_anim": 0.0,
			"spring_anim": 0.0,
			"touched": false,
		})

		# Always spawn a nearby safe standard fallback if fragile was generated on a big vertical step
		if ptype == PlatType.FRAGILE:
			_last_was_fragile = true
			if dy > 102.0:
				var safe_x: float = clampf(fposmod(nx + PLAY_W * 0.45, PLAY_W), 68.0, PLAY_W - 68.0)
				_platforms.append({
					"id": idx,
					"x": safe_x,
					"y": ny + randf_range(-10.0, 12.0),
					"w": pw * 0.94,
					"type": PlatType.STANDARD,
					"vx": 0.0,
					"broken": false,
					"bounce_anim": 0.0,
					"spring_anim": 0.0,
					"touched": false,
				})
				_last_solid_x = safe_x
				_last_was_fragile = false
		else:
			_last_was_fragile = false
			_last_solid_x = nx

		# Spawn fun Star Gem arcs & occasional Power-Ups above platforms
		if not demo_mode and idx >= 2:
			var roll_item: float = randf()
			if idx >= 7 and roll_item < 0.055:
				var pkind: int = PowerType.BOOTS
				var pr: float = randf()
				if pr < 0.24:
					pkind = PowerType.JETPACK
				elif pr < 0.52:
					pkind = PowerType.BOOTS
				elif pr < 0.78:
					pkind = PowerType.MAGNET
				else:
					pkind = PowerType.SHIELD
				_powerups.append({
					"pos": Vector2(nx, ny - 38.0),
					"type": pkind,
					"bob": randf() * TAU,
				})
			elif roll_item < 0.36:
				var arc_count: int = 3 if (ptype == PlatType.SPRING or randf() < 0.35) else 1
				for k in range(arc_count):
					var off_x: float = (float(k) - float(arc_count - 1) * 0.5) * 32.0
					var off_y: float = -34.0 - (18.0 if (arc_count == 3 and k == 1) else 0.0)
					_gems.append({
						"pos": Vector2(clampf(nx + off_x, 26.0, PLAY_W - 26.0), ny + off_y),
						"phase": randf() * TAU,
					})

		_top_spawn_y = ny
		_next_plat_id += 1


func _prune_below(limit_y: float) -> void:
	while not _platforms.is_empty() and float(_platforms[0]["y"]) > limit_y:
		_platforms.remove_at(0)
	for i in range(_gems.size() - 1, -1, -1):
		if (_gems[i]["pos"] as Vector2).y > limit_y:
			_gems.remove_at(i)
	for i in range(_powerups.size() - 1, -1, -1):
		if (_powerups[i]["pos"] as Vector2).y > limit_y:
			_powerups.remove_at(i)


func _compute_demo_steer() -> float:
	# Gentle smart AI steering for the Main Menu live bouncing diorama!
	var best_plat: Dictionary = {}
	var best_score: float = 1e9
	for plat in _platforms:
		if bool(plat["broken"]):
			continue
		var py: float = float(plat["y"])
		if py < _py + 8.0 or py > _py + 290.0:
			continue
		var dx: float = absf(float(plat["x"]) - _px)
		var sc: float = (py - _py) + dx * 0.55
		if sc < best_score:
			best_score = sc
			best_plat = plat
	if best_plat.is_empty():
		return sin(_time_sec * 1.4) * 0.45
	var diff_x: float = float(best_plat["x"]) - _px
	if absf(diff_x) < 12.0:
		return 0.0
	return clampf(diff_x / 85.0, -0.88, 0.88)


# ============================ PARTICLES & POPUPS ============================

func _spawn_burst(pos: Vector2, color: Color, count: int, max_speed: float) -> void:
	if not GameState.particles_enabled:
		return
	for i in range(count):
		var ang: float = randf() * TAU
		var spd: float = randf_range(max_speed * 0.28, max_speed)
		var life: float = randf_range(0.28, 0.62)
		_particles.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"size": randf_range(3.5, 8.5),
			"life": life,
			"max_life": life,
			"color": color,
		})


func _add_popup(pos: Vector2, text: String, color: Color, font_size: int) -> void:
	_popups.append({
		"pos": pos,
		"text": text,
		"color": color,
		"size": font_size,
		"life": 0.92,
		"max_life": 0.92,
	})


func _update_particles(dt: float) -> void:
	for i in range(_particles.size() - 1, -1, -1):
		var p: Dictionary = _particles[i]
		p["life"] = float(p["life"]) - dt
		if float(p["life"]) <= 0.0:
			_particles.remove_at(i)
			continue
		var vel: Vector2 = p["vel"]
		vel.y += 420.0 * dt
		p["vel"] = vel
		p["pos"] = (p["pos"] as Vector2) + vel * dt


func _update_popups(dt: float) -> void:
	for i in range(_popups.size() - 1, -1, -1):
		var pop: Dictionary = _popups[i]
		pop["life"] = float(pop["life"]) - dt
		if float(pop["life"]) <= 0.0:
			_popups.remove_at(i)
			continue
		pop["pos"] = (pop["pos"] as Vector2) + Vector2(0.0, -56.0 * dt)


func _update_trail(dt: float) -> void:
	for i in range(_trail.size() - 1, -1, -1):
		var tr: Dictionary = _trail[i]
		tr["life"] = float(tr["life"]) - dt
		if float(tr["life"]) <= 0.0:
			_trail.remove_at(i)


func _seed_bg_decor() -> void:
	_bg_decor.clear()
	for i in range(14):
		_bg_decor.append({
			"x": randf_range(30.0, PLAY_W - 30.0),
			"y": randf_range(0.0, PLAY_H),
			"w": randf_range(68.0, 145.0),
			"speed": randf_range(0.18, 0.42),
			"alpha": randf_range(0.07, 0.17),
		})


func _emit_stats() -> void:
	stats_updated.emit(
		_run_points,
		_platforms_passed,
		_current_stage_idx,
		_combo,
		get_altitude_progress(),
		_air_hops,
		_max_air_hops,
		{
			"jetpack": _jetpack_timer,
			"boots": _boots_charges,
			"magnet": _magnet_timer,
			"shield": _has_shield,
			"ascension": _ascension_tier,
		}
	)


# ============================ COORDINATE MAPPING & DRAWING ============================

func _get_play_rect() -> Rect2:
	var sz: Vector2 = size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return Rect2(Vector2.ZERO, Vector2(PLAY_W, PLAY_H))
	var scale_f: float = minf(sz.x / PLAY_W, sz.y / PLAY_H)
	var rw: float = PLAY_W * scale_f
	var rh: float = PLAY_H * scale_f
	return Rect2(Vector2((sz.x - rw) * 0.5, (sz.y - rh) * 0.5), Vector2(rw, rh))


func _world_to_canvas(world_pos: Vector2, rect: Rect2) -> Vector2:
	var s: float = rect.size.x / PLAY_W
	return rect.position + Vector2(world_pos.x, world_pos.y - _camera_y) * s + _shake_offset


func _sync_sprite_transforms() -> void:
	if _sprite_main == null:
		return
	var rect: Rect2 = _get_play_rect()
	var s: float = rect.size.x / PLAY_W
	var st_scale: float = GameState.get_stage_scale(_active_char_idx, _current_stage_idx)
	var draw_px: float = PLAYER_BASE_DRAW_SIZE * st_scale * _evolve_pop_scale * s

	var tex: Texture2D = _sprite_main.texture
	var tex_dim: float = 512.0
	if tex != null:
		tex_dim = maxf(1.0, float(maxi(tex.get_width(), tex.get_height())))
	var base_sc: float = draw_px / tex_dim
	var final_scale := Vector2(base_sc * _squash.x * _facing, base_sc * _squash.y)

	_sprite_mat.set_shader_parameter("flash_amount", _evolve_flash)
	_sprite_mat.set_shader_parameter("shield_amount", 1.0 if _has_shield else 0.0)

	var main_pos: Vector2 = _world_to_canvas(Vector2(_px, _py - 6.0), rect)
	_sprite_main.position = main_pos
	_sprite_main.scale = final_scale
	_sprite_main.rotation = _tilt
	_sprite_main.visible = not _game_over

	# Seamless horizontal wrap ghost sprite near left/right edge
	var edge_zone: float = 64.0
	if not _game_over and (_px < edge_zone or _px > PLAY_W - edge_zone):
		var ghost_x: float = _px + PLAY_W if _px < edge_zone else _px - PLAY_W
		_sprite_ghost.position = _world_to_canvas(Vector2(ghost_x, _py - 6.0), rect)
		_sprite_ghost.scale = final_scale
		_sprite_ghost.rotation = _tilt
		_sprite_ghost.visible = true
	else:
		_sprite_ghost.visible = false


func _draw() -> void:
	var rect: Rect2 = _get_play_rect()
	var s: float = rect.size.x / PLAY_W
	var font: Font = ThemeDB.fallback_font
	var st: CharacterStageData = GameState.get_stage_data(_active_char_idx, _current_stage_idx)

	# 1. Soft translucent tower lane glass backing + side altitude rails
	if not demo_mode:
		draw_rect(rect, Color(0.02, 0.04, 0.11, 0.24), true)
		var rail_col := Color(st.aura_color.r, st.aura_color.g, st.aura_color.b, 0.30)
		draw_line(rect.position, rect.position + Vector2(0.0, rect.size.y), rail_col, 2.0, true)
		draw_line(
			rect.position + Vector2(rect.size.x, 0.0),
			rect.position + Vector2(rect.size.x, rect.size.y),
			rail_col,
			2.0,
			true
		)
		# Subtle tick marks scrolling along the tower walls
		var tick_spacing: float = 72.0
		var first_tick_y: float = floor(_camera_y / tick_spacing) * tick_spacing
		for k in range(12):
			var wy: float = first_tick_y + float(k) * tick_spacing
			var sy: float = rect.position.y + (wy - _camera_y) * s
			if sy >= rect.position.y and sy <= rect.position.y + rect.size.y:
				draw_line(Vector2(rect.position.x, sy), Vector2(rect.position.x + 8.0 * s, sy), Color(1, 1, 1, 0.18), 1.5)
				draw_line(Vector2(rect.position.x + rect.size.x - 8.0 * s, sy), Vector2(rect.position.x + rect.size.x, sy), Color(1, 1, 1, 0.18), 1.5)

	# 2. Parallax floating ambient clouds/bokeh inside the shaft
	for dec in _bg_decor:
		var wy: float = fposmod(float(dec["y"]) - _camera_y * float(dec["speed"]), PLAY_H + 80.0) - 40.0
		var cp: Vector2 = rect.position + Vector2(float(dec["x"]), wy) * s
		var cw: float = float(dec["w"]) * s
		var col := Color(1.0, 1.0, 1.0, float(dec["alpha"]))
		draw_circle(cp, cw * 0.24, col)
		draw_circle(cp + Vector2(-cw * 0.22, cw * 0.06), cw * 0.18, col)
		draw_circle(cp + Vector2(cw * 0.22, cw * 0.06), cw * 0.18, col)

	# 3. Milestone altitude divider lines for upcoming Evolution Image Stages!
	if not demo_mode and GameState.show_milestone_lines:
		_draw_milestone_lines(rect, s, font)

	# 4. Platforms
	for plat in _platforms:
		if bool(plat["broken"]):
			continue
		_draw_platform(plat, rect, s)

	# 5. Star Gems
	for g in _gems:
		_draw_gem(g, rect, s)

	# 6. Power-Ups
	for pw in _powerups:
		_draw_powerup(pw, rect, s, font)

	# 7. Glowing ascent trail behind player
	for tr in _trail:
		var frac: float = clampf(float(tr["life"]) / float(tr["max_life"]), 0.0, 1.0)
		var c: Color = tr["color"]
		var tp: Vector2 = _world_to_canvas(tr["pos"], rect)
		draw_circle(tp, float(tr["radius"]) * frac * s, Color(c.r, c.g, c.b, frac * 0.34))

	# 8. Player ambient aura glow + active Cloud Shield / Magnet bubble / Boots rings
	if not _game_over:
		var ppos: Vector2 = _world_to_canvas(Vector2(_px, _py - 4.0), rect)
		var aura_r: float = (34.0 + float(_current_stage_idx) * 5.0) * s
		draw_circle(ppos, aura_r * 1.25, Color(st.aura_color.r, st.aura_color.g, st.aura_color.b, 0.12 + float(_current_stage_idx) * 0.025))
		draw_circle(ppos, aura_r * 0.86, Color(st.aura_color.r, st.aura_color.g, st.aura_color.b, 0.18))

		if _has_shield:
			var sr: float = (48.0 + sin(_time_sec * 5.0) * 3.0) * s
			draw_circle(ppos, sr, Color(0.32, 0.94, 1.0, 0.14))
			draw_arc(ppos, sr, 0.0, TAU, 36, Color(0.55, 0.97, 1.0, 0.85), 2.8 * s, true)

		if _magnet_timer > 0.0:
			var mr: float = (58.0 + sin(_time_sec * 7.0) * 5.0) * s
			draw_arc(ppos, mr, _time_sec * 3.0, _time_sec * 3.0 + PI * 1.35, 28, Color(1.0, 0.45, 0.78, 0.70), 2.2 * s, true)

		if _boots_charges > 0:
			var foot_p: Vector2 = _world_to_canvas(Vector2(_px, _py + 28.0), rect)
			draw_arc(foot_p, 18.0 * s, 0.0, TAU, 20, Color(0.30, 0.96, 0.62, 0.85), 2.4 * s, true)

		# Evolution shockwave ring!
		if _evolve_ring_alpha > 0.001:
			draw_arc(
				ppos,
				_evolve_ring_r * s,
				0.0,
				TAU,
				48,
				Color(_evolve_ring_color.r, _evolve_ring_color.g, _evolve_ring_color.b, _evolve_ring_alpha),
				5.0 * s,
				true
			)
			draw_arc(
				ppos,
				_evolve_ring_r * 0.74 * s,
				0.0,
				TAU,
				40,
				Color(1.0, 1.0, 1.0, _evolve_ring_alpha * 0.75),
				2.5 * s,
				true
			)

	# 9. Particles
	for p in _particles:
		var frac: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var c: Color = p["color"]
		var pp: Vector2 = _world_to_canvas(p["pos"], rect)
		draw_circle(pp, float(p["size"]) * frac * s, Color(c.r, c.g, c.b, frac))

	# 10. Floating popups
	for pop in _popups:
		var frac: float = clampf(float(pop["life"]) / float(pop["max_life"]), 0.0, 1.0)
		var c: Color = pop["color"]
		var txt: String = String(pop["text"])
		var fsz: int = maxi(10, int(round(float(pop["size"]) * s)))
		var pp: Vector2 = _world_to_canvas(pop["pos"], rect)
		var tsize: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
		var draw_p: Vector2 = pp - Vector2(tsize.x * 0.5, 0.0)
		draw_string(font, draw_p + Vector2(1.5, 1.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.02, 0.04, 0.10, frac * 0.85))
		draw_string(font, draw_p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(c.r, c.g, c.b, frac))


func _draw_milestone_lines(rect: Rect2, s: float, font: Font) -> void:
	var st_count: int = GameState.get_stage_count(_active_char_idx)
	for stage_idx in range(1, st_count):
		var req_plat: int = GameState.get_stage_min_platforms(_active_char_idx, stage_idx)
		if req_plat <= 0:
			continue
		# Find exact platform Y matching req_plat
		var gate_y: float = NAN
		for plat in _platforms:
			if int(plat["id"]) == req_plat:
				gate_y = float(plat["y"]) - 18.0
				break
		if is_nan(gate_y):
			continue
		var sy: float = rect.position.y + (gate_y - _camera_y) * s
		if sy < rect.position.y - 20.0 or sy > rect.position.y + rect.size.y + 20.0:
			continue

		var st: CharacterStageData = GameState.get_stage_data(_active_char_idx, stage_idx)
		var st_name: String = GameState.get_stage_name(_active_char_idx, stage_idx)
		var req_pts: int = GameState.get_stage_min_points(_active_char_idx, stage_idx)
		var passed: bool = _current_stage_idx >= stage_idx
		var line_col: Color = st.aura_color if not passed else Color("#42F58D")
		var alpha: float = 0.72 if not passed else 0.36

		# Dashed laser gate line
		var dash_w: float = 16.0 * s
		var gap_w: float = 10.0 * s
		var x_cur: float = rect.position.x + 8.0 * s
		while x_cur < rect.position.x + rect.size.x - 8.0 * s:
			var x_end: float = minf(x_cur + dash_w, rect.position.x + rect.size.x - 8.0 * s)
			draw_line(Vector2(x_cur, sy), Vector2(x_end, sy), Color(line_col.r, line_col.g, line_col.b, alpha), 2.0 * s)
			x_cur += dash_w + gap_w

		var fsz: int = maxi(10, int(round(11.0 * s)))
		var badge_txt: String = "★ %s: %s  (%d PLATS • %d PTS) ★" % [st.tier_tag, st_name.to_upper(), req_plat, req_pts]
		var tsz: Vector2 = font.get_string_size(badge_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
		var pill_rect := Rect2(
			Vector2(rect.position.x + (rect.size.x - tsz.x) * 0.5 - 10.0 * s, sy - tsz.y - 5.0 * s),
			Vector2(tsz.x + 20.0 * s, tsz.y + 8.0 * s)
		)
		draw_rect(pill_rect, Color(0.05, 0.08, 0.18, 0.82), true)
		draw_rect(pill_rect, Color(line_col.r, line_col.g, line_col.b, 0.75), false, 1.2)
		draw_string(
			font,
			Vector2(pill_rect.position.x + 10.0 * s, pill_rect.position.y + tsz.y + 1.0 * s),
			badge_txt,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			fsz,
			line_col.lightened(0.3)
		)


func _draw_platform(plat: Dictionary, rect: Rect2, s: float) -> void:
	var ptype: int = int(plat["type"])
	var pw: float = float(plat["w"]) * s
	var ph: float = PLAT_HEIGHT * s
	var bounce_dip: float = sin(float(plat["bounce_anim"]) * PI) * 7.0 * s
	var center: Vector2 = _world_to_canvas(Vector2(float(plat["x"]), float(plat["y"])), rect) + Vector2(0.0, bounce_dip)
	var prect := Rect2(center - Vector2(pw * 0.5, ph * 0.5), Vector2(pw, ph))

	# Subtle track guide for Moving platforms
	if ptype == PlatType.MOVING:
		var track_y: float = center.y
		draw_line(
			Vector2(rect.position.x + 24.0 * s, track_y),
			Vector2(rect.position.x + rect.size.x - 24.0 * s, track_y),
			Color(0.24, 0.88, 1.0, 0.16),
			1.8 * s
		)

	var fill_col: Color
	var top_col: Color
	var border_col: Color
	match ptype:
		PlatType.MOVING:
			fill_col = Color("#1B7EC9")
			top_col = Color("#6CEEFF")
			border_col = Color("#A8F7FF")
		PlatType.SPRING:
			fill_col = Color("#1CA664")
			top_col = Color("#6BFFB0")
			border_col = Color("#B8FFD6")
		PlatType.FRAGILE:
			fill_col = Color(0.84, 0.92, 0.98, 0.86)
			top_col = Color(1.0, 1.0, 1.0, 0.96)
			border_col = Color("#7EA8CC")
		PlatType.GOLD:
			fill_col = Color("#D68A18")
			top_col = Color("#FFF08A")
			border_col = Color("#FFF8C4")
		PlatType.BOOST:
			fill_col = Color("#7C3AED")
			top_col = Color("#E09EFF")
			border_col = Color("#F4D4FF")
		_:
			var alt: float = get_altitude_progress()
			fill_col = Color("#2C78E0").lerp(Color("#6F42D6"), clampf(alt / 5.0, 0.0, 1.0))
			top_col = fill_col.lightened(0.42)
			border_col = Color("#D8EEFF")

	# Soft under-shadow
	var shadow_rect := Rect2(prect.position + Vector2(0.0, 4.0 * s), prect.size)
	_draw_pill_rect(shadow_rect, Color(0.01, 0.03, 0.09, 0.42))

	# Main pill body + glossy top highlight strip
	_draw_pill_rect(prect, fill_col)
	var hi_rect := Rect2(prect.position + Vector2(3.0 * s, 1.5 * s), Vector2(maxf(4.0, prect.size.x - 6.0 * s), ph * 0.42))
	_draw_pill_rect(hi_rect, top_col)

	# Crisp subtle border dots / details
	if ptype == PlatType.FRAGILE:
		# Cloud bumps & cute crack line
		draw_line(
			center + Vector2(-8.0 * s, -ph * 0.45),
			center + Vector2(4.0 * s, ph * 0.45),
			Color("#5D7FA3"),
			1.8 * s
		)
		draw_line(
			center + Vector2(4.0 * s, ph * 0.45),
			center + Vector2(12.0 * s, -ph * 0.15),
			Color("#5D7FA3"),
			1.6 * s
		)
	elif ptype == PlatType.SPRING:
		# Bouncy coiled spring pad on top!
		var sp_ext: float = (10.0 + sin(float(plat["spring_anim"]) * PI) * 14.0) * s
		var sp_w: float = 26.0 * s
		var base_y: float = prect.position.y
		var top_y: float = base_y - sp_ext
		draw_line(Vector2(center.x - sp_w * 0.36, base_y), Vector2(center.x + sp_w * 0.36, lerpf(base_y, top_y, 0.35)), Color("#D8F5FF"), 2.4 * s)
		draw_line(Vector2(center.x + sp_w * 0.36, lerpf(base_y, top_y, 0.35)), Vector2(center.x - sp_w * 0.36, lerpf(base_y, top_y, 0.70)), Color("#D8F5FF"), 2.4 * s)
		draw_line(Vector2(center.x - sp_w * 0.36, lerpf(base_y, top_y, 0.70)), Vector2(center.x + sp_w * 0.36, top_y), Color("#D8F5FF"), 2.4 * s)
		_draw_pill_rect(Rect2(Vector2(center.x - sp_w * 0.52, top_y - 5.5 * s), Vector2(sp_w * 1.04, 6.5 * s)), Color("#FF5C8D"))
	elif ptype == PlatType.GOLD:
		var pulse: float = 0.5 + 0.5 * sin(_time_sec * 6.0 + float(plat["id"]))
		draw_circle(center, 4.0 * s + pulse * 2.0 * s, Color(1.0, 0.98, 0.78, 0.85))
	elif ptype == PlatType.BOOST:
		# Upward chevron arrows
		var ay: float = prect.position.y - 4.0 * s
		draw_line(Vector2(center.x - 8.0 * s, ay + 4.0 * s), Vector2(center.x, ay - 3.0 * s), Color("#FFF0FF"), 2.2 * s)
		draw_line(Vector2(center.x, ay - 3.0 * s), Vector2(center.x + 8.0 * s, ay + 4.0 * s), Color("#FFF0FF"), 2.2 * s)

	# Glowing rim line
	draw_line(
		prect.position + Vector2(ph * 0.5, 1.0),
		prect.position + Vector2(prect.size.x - ph * 0.5, 1.0),
		Color(border_col.r, border_col.g, border_col.b, 0.78),
		1.5 * s
	)


func _draw_pill_rect(r: Rect2, col: Color) -> void:
	var rad: float = r.size.y * 0.5
	if r.size.x <= r.size.y:
		draw_circle(r.get_center(), rad, col)
		return
	draw_rect(Rect2(r.position + Vector2(rad, 0.0), Vector2(r.size.x - r.size.y, r.size.y)), col, true)
	draw_circle(Vector2(r.position.x + rad, r.position.y + rad), rad, col)
	draw_circle(Vector2(r.position.x + r.size.x - rad, r.position.y + rad), rad, col)


func _draw_gem(g: Dictionary, rect: Rect2, s: float) -> void:
	var bob: float = sin(_time_sec * 4.5 + float(g["phase"])) * 4.0
	var pos: Vector2 = _world_to_canvas((g["pos"] as Vector2) + Vector2(0.0, bob), rect)
	var r: float = 11.5 * s
	draw_circle(pos, r * 1.65, Color(1.0, 0.86, 0.28, 0.22))
	var pts := PackedVector2Array([
		pos + Vector2(0.0, -r * 1.25),
		pos + Vector2(r * 0.95, 0.0),
		pos + Vector2(0.0, r * 1.25),
		pos + Vector2(-r * 0.95, 0.0),
	])
	draw_colored_polygon(pts, Color("#FFD84D"))
	var inner := PackedVector2Array([
		pos + Vector2(0.0, -r * 0.65),
		pos + Vector2(r * 0.48, 0.0),
		pos + Vector2(0.0, r * 0.65),
		pos + Vector2(-r * 0.48, 0.0),
	])
	draw_colored_polygon(inner, Color("#FFFCE0"))


func _draw_powerup(pw: Dictionary, rect: Rect2, s: float, font: Font) -> void:
	var bob: float = sin(float(pw["bob"])) * 5.0
	var pos: Vector2 = _world_to_canvas((pw["pos"] as Vector2) + Vector2(0.0, bob), rect)
	var kind: int = int(pw["type"])
	var col: Color
	var glyph: String
	match kind:
		PowerType.JETPACK:
			col = Color("#FF8833")
			glyph = "JET"
		PowerType.BOOTS:
			col = Color("#3CF298")
			glyph = "HOP"
		PowerType.MAGNET:
			col = Color("#FF5CA8")
			glyph = "MAG"
		_:
			col = Color("#3CE8FF")
			glyph = "SHD"

	var r: float = 19.0 * s
	draw_circle(pos, r * 1.48, Color(col.r, col.g, col.b, 0.22))
	draw_circle(pos, r, Color(0.07, 0.11, 0.24, 0.92))
	draw_arc(pos, r, 0.0, TAU, 28, col, 3.0 * s, true)
	var fsz: int = maxi(9, int(round(10.5 * s)))
	var tsz: Vector2 = font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
	draw_string(font, pos + Vector2(-tsz.x * 0.5, tsz.y * 0.34), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col.lightened(0.35))
