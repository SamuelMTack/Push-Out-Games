class_name BattleArena
extends Control
## Core Osu!-Style Timed Click Battler Arena!
## Layers (Back -> Front):
##   1. Animated Shader Arena Backdrop (themed per Villain + combat reactivity)
##   2. Random/Custom Villain Center-Midground (full opacity, animations, live image swap)
##   3. Translucent Foreground Hero (slight opacity so Villain is clearly visible!)
##   4. Osu! Approach-Ring Combat Spots (Attack / Block / Counter) + Slash/Parry/Burst VFX

signal state_updated(info: Dictionary)
signal villain_defeated(villain_index: int, wave: int, stats: Dictionary)
signal hero_defeated(wave: int, stats: Dictionary)
signal judgment_occurred(kind: String, spot_type: int, delta_ms: int)

enum SpotType {
	ATTACK = 0,
	BLOCK = 1,
	COUNTER = 2,
}

# Run & Combat State
var is_running: bool = false
var is_paused: bool = false
var wave: int = 1
var current_villain_idx: int = 0

var hero_max_hp: float = 120.0
var hero_hp: float = 120.0
var villain_max_hp: float = 240.0
var villain_hp: float = 240.0
var counter_gauge: float = 0.0         # 0..100; at 100 triggers Counter Overdrive Barrage!

var score: int = 0
var combo: int = 0
var max_combo: int = 0
var total_hits: int = 0
var total_judged: int = 0
var perfect_count: int = 0
var great_count: int = 0
var ok_count: int = 0
var miss_count: int = 0
var parry_count: int = 0
var counter_count: int = 0
var run_kos: int = 0

# Roguelite Perk Modifiers (earned between rounds!)
var perk_attack_mult: float = 1.0
var perk_counter_mult: float = 1.0
var perk_timing_bonus: float = 0.0     # Extra seconds added to timing windows
var perk_vamp_counter: float = 0.0     # HP healed on Counter hit
var perk_gauge_mult: float = 1.0       # Faster Counter Gauge charge
var perk_armor_reduce: float = 0.0     # Flat % reduction on failed blocks

# Internal Node References
var _bg_rect: ColorRect
var _bg_mat: ShaderMaterial
var _stage_shake_root: Control
var _villain_holder: Control
var _villain_rect: TextureRect
var _villain_mat: ShaderMaterial
var _hero_view: HeroFighterView
var _combat_layer: _CombatSpotsLayer

# Visual Animation State
var _time: float = 0.0
var _hit_stop_timer: float = 0.0
var _shake_amp: float = 0.0
var _counter_bg_pulse: float = 0.0
var _danger_bg_pulse: float = 0.0

var _villain_hit_flash: float = 0.0
var _villain_telegraph: float = 0.0
var _villain_stun_timer: float = 0.0
var _villain_ko_timer: float = 0.0
var _villain_ko_active: bool = false
var _villain_lunge_offset: Vector2 = Vector2.ZERO
var _villain_recoil: Vector2 = Vector2.ZERO
var _villain_scale_punch: float = 0.0

# Osu! Pattern & Spot Queue
var _spots: Array[Dictionary] = []
var _scheduled_spots: Array[Dictionary] = []
var _next_spot_id: int = 1
var _pattern_cooldown: float = 0.85
var _pattern_step: int = 0
var _intro_banner_timer: float = 0.0
var _overdrive_active: bool = false

# VFX Lists (passed into _combat_layer)
var _slashes: Array[Dictionary] = []
var _bursts: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _particles: Array[Dictionary] = []
var _click_ripples: Array[Dictionary] = []
var _cursor_pos: Vector2 = Vector2(640.0, 360.0)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true

	# 1. Dynamic Arena Background
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_sh: Shader = load("res://shaders/battle_arena.gdshader") as Shader
	if bg_sh != null:
		_bg_mat = ShaderMaterial.new()
		_bg_mat.shader = bg_sh
		_bg_rect.material = _bg_mat
	add_child(_bg_rect)

	# Shake wrapper for Villain + Hero + Spots
	_stage_shake_root = Control.new()
	_stage_shake_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage_shake_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage_shake_root)

	# 2. Villain Center-Midground Stage (Full Opacity, Expressive)
	_villain_holder = Control.new()
	_villain_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_shake_root.add_child(_villain_holder)

	_villain_rect = TextureRect.new()
	_villain_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_villain_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_villain_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_villain_rect.stretch_mode = TextureRect.STRETCH_SCALE
	var v_sh: Shader = load("res://shaders/enemy_portrait.gdshader") as Shader
	if v_sh != null:
		_villain_mat = ShaderMaterial.new()
		_villain_mat.shader = v_sh
		_villain_rect.material = _villain_mat
	_villain_holder.add_child(_villain_rect)

	# 3. Foreground Translucent Hero (In front of Villain with slight opacity!)
	_hero_view = HeroFighterView.new()
	_hero_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_shake_root.add_child(_hero_view)

	# 4. Osu! Timed Spots & Combat VFX Layer (Top interactive layer)
	_combat_layer = _CombatSpotsLayer.new()
	_combat_layer.arena = self
	_combat_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_combat_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_combat_layer.gui_input.connect(_on_arena_gui_input)
	_stage_shake_root.add_child(_combat_layer)

	GameState.enemies_updated.connect(refresh_villain_visuals)
	resized.connect(_layout_stage)
	_layout_stage()
	_layout_stage.call_deferred()


func start_new_run() -> void:
	wave = 1
	score = 0
	combo = 0
	max_combo = 0
	total_hits = 0
	total_judged = 0
	perfect_count = 0
	great_count = 0
	ok_count = 0
	miss_count = 0
	parry_count = 0
	counter_count = 0
	run_kos = 0

	hero_max_hp = 120.0
	hero_hp = hero_max_hp
	counter_gauge = 0.0

	perk_attack_mult = 1.0
	perk_counter_mult = 1.0
	perk_timing_bonus = 0.0
	perk_vamp_counter = 0.0
	perk_gauge_mult = 1.0
	perk_armor_reduce = 0.0

	begin_wave(1)


func begin_wave(wave_num: int) -> void:
	wave = maxi(1, wave_num)
	current_villain_idx = GameState.pick_next_villain_index(wave)
	var vd: VillainData = GameState.get_villain_data(current_villain_idx)
	var diff: Dictionary = GameState.get_difficulty_profile()

	var wave_hp_scale: float = 1.0 + float(wave - 1) * 0.24
	villain_max_hp = round(vd.base_hp * float(diff["enemy_hp_mult"]) * wave_hp_scale)
	villain_hp = villain_max_hp

	# Reset transient wave battle state
	_spots.clear()
	_scheduled_spots.clear()
	_slashes.clear()
	_bursts.clear()
	_popups.clear()
	_particles.clear()
	_villain_ko_active = false
	_villain_ko_timer = 0.0
	_villain_stun_timer = 0.0
	_villain_telegraph = 0.0
	_villain_hit_flash = 0.0
	_villain_lunge_offset = Vector2.ZERO
	_villain_recoil = Vector2.ZERO
	_overdrive_active = false
	_pattern_step = 0
	_pattern_cooldown = 1.05
	_intro_banner_timer = 1.45

	is_running = true
	is_paused = false

	refresh_villain_visuals()
	_layout_stage()
	_emit_state()


func apply_perk(perk_id: String) -> void:
	match perk_id:
		"blade_edge":
			perk_attack_mult += 0.22
		"riposte_master":
			perk_counter_mult += 0.32
		"chrono_focus":
			perk_timing_bonus += 0.024
		"vamp_counter":
			perk_vamp_counter += 10.0
		"overdrive_core":
			perk_gauge_mult += 0.30
		"aegis_plate":
			hero_max_hp += 25.0
			hero_hp = minf(hero_max_hp, hero_hp + 35.0)
			perk_armor_reduce = minf(0.45, perk_armor_reduce + 0.14)
		"field_medic":
			hero_hp = minf(hero_max_hp, hero_hp + hero_max_hp * 0.45)
	_emit_state()


func swap_to_specific_villain(slot_index: int) -> void:
	## Instantly hot-swaps the active battle opponent when the player selects "Fight Now" in Enemy Studio!
	current_villain_idx = clampi(slot_index, 0, GameState.get_villain_count() - 1)
	refresh_villain_visuals()
	_emit_state()


func refresh_villain_visuals() -> void:
	var vd: VillainData = GameState.get_villain_data(current_villain_idx)
	var tex: Texture2D = GameState.get_villain_texture(current_villain_idx)
	if _villain_rect != null and tex != null:
		_villain_rect.texture = tex
	if _villain_mat != null:
		var aspect: float = 1.0
		if tex != null and tex.get_height() > 0:
			aspect = float(tex.get_width()) / float(tex.get_height())
		_villain_mat.set_shader_parameter("frame_mode", GameState.get_villain_frame_mode(current_villain_idx))
		_villain_mat.set_shader_parameter("tex_aspect", aspect)
		_villain_mat.set_shader_parameter("flip_h", GameState.get_villain_flip_h(current_villain_idx))
		_villain_mat.set_shader_parameter("rim_color", vd.primary_color)
		_villain_mat.set_shader_parameter("secondary_color", vd.secondary_color)
	if _bg_mat != null:
		_bg_mat.set_shader_parameter("top_color", vd.arena_tint_top)
		_bg_mat.set_shader_parameter("bottom_color", vd.arena_tint_bottom)
		_bg_mat.set_shader_parameter("accent_color", vd.primary_color)
		_bg_mat.set_shader_parameter("secondary_color", vd.secondary_color)
	_layout_stage()
	_emit_state()


func get_accuracy_percent() -> float:
	if total_judged <= 0:
		return 100.0
	var weighted: float = float(perfect_count) * 1.0 + float(great_count) * 0.72 + float(ok_count) * 0.40
	return clampf((weighted / float(total_judged)) * 100.0, 0.0, 100.0)


func get_rank_grade() -> String:
	var acc: float = get_accuracy_percent()
	if acc >= 96.0 and miss_count == 0:
		return "SS"
	if acc >= 91.0:
		return "S"
	if acc >= 82.0:
		return "A"
	if acc >= 70.0:
		return "B"
	if acc >= 55.0:
		return "C"
	return "D"


func get_run_summary() -> Dictionary:
	return {
		"score": score,
		"wave": wave,
		"max_combo": max_combo,
		"accuracy": get_accuracy_percent(),
		"rank": get_rank_grade(),
		"perfects": perfect_count,
		"greats": great_count,
		"oks": ok_count,
		"misses": miss_count,
		"parries": parry_count,
		"counters": counter_count,
		"kos": run_kos,
	}


func trigger_key_hit() -> void:
	## Osu!-style Z / X keyboard tap hits the spot under the mouse cursor!
	if not is_running or is_paused or _villain_ko_active:
		return
	_handle_click_at(_cursor_pos)


func _layout_stage() -> void:
	var sz: Vector2 = size
	if sz.x < 10.0 or sz.y < 10.0:
		return

	# Villain center-midground (prominent, towering facing the player)
	var v_scale: float = GameState.get_villain_scale(current_villain_idx)
	var v_yoff: float = GameState.get_villain_y_offset(current_villain_idx)
	var v_dim: float = clampf(minf(sz.x * 0.48, sz.y * 0.68), 320.0, 560.0) * v_scale
	if _villain_holder != null:
		_villain_holder.size = Vector2(v_dim, v_dim)
		_villain_holder.pivot_offset = Vector2(v_dim * 0.5, v_dim * 0.55)
		_villain_holder.position = Vector2(
			(sz.x - v_dim) * 0.5,
			sz.y * 0.45 - v_dim * 0.50 + v_yoff
		)

	# Foreground Translucent Hero (lower-center overlapping the Villain so opacity showcases the Villain!)
	var h_dim: float = clampf(minf(sz.x * 0.40, sz.y * 0.62), 290.0, 480.0)
	if _hero_view != null:
		_hero_view.size = Vector2(h_dim, h_dim)
		_hero_view.position = Vector2(
			(sz.x - h_dim) * 0.5,
			sz.y - h_dim * 0.86
		)


func _process(delta: float) -> void:
	var raw_dt: float = minf(delta, 0.05)
	_time += raw_dt

	if _bg_mat != null:
		_bg_mat.set_shader_parameter("time_sec", _time)
		var enrage_f: float = 1.0 if (villain_hp > 0.0 and villain_hp / maxf(1.0, villain_max_hp) <= 0.35) else 0.0
		_bg_mat.set_shader_parameter("enrage_amt", enrage_f)
		_bg_mat.set_shader_parameter("counter_pulse", _counter_bg_pulse)
		_bg_mat.set_shader_parameter("danger_pulse", _danger_bg_pulse)
		_bg_mat.set_shader_parameter("combo_energy", clampf(float(combo) / 20.0, 0.0, 1.0))

	if is_paused:
		return

	# Micro hit-stop freeze for meaty anime impact feel on Perfect Counter / KO
	if _hit_stop_timer > 0.0:
		_hit_stop_timer = maxf(0.0, _hit_stop_timer - raw_dt)
		_update_screen_shake(raw_dt)
		_combat_layer.queue_redraw()
		return

	var dt: float = raw_dt
	_counter_bg_pulse = maxf(0.0, _counter_bg_pulse - dt * 2.2)
	_danger_bg_pulse = maxf(0.0, _danger_bg_pulse - dt * 2.6)
	_villain_hit_flash = maxf(0.0, _villain_hit_flash - dt * 5.2)
	_villain_scale_punch = lerpf(_villain_scale_punch, 0.0, clampf(dt * 12.0, 0.0, 1.0))
	_villain_lunge_offset = _villain_lunge_offset.lerp(Vector2.ZERO, clampf(dt * 8.5, 0.0, 1.0))
	_villain_recoil = _villain_recoil.lerp(Vector2.ZERO, clampf(dt * 10.5, 0.0, 1.0))
	if _villain_stun_timer > 0.0:
		_villain_stun_timer = maxf(0.0, _villain_stun_timer - dt)
	if _intro_banner_timer > 0.0:
		_intro_banner_timer = maxf(0.0, _intro_banner_timer - dt)

	_update_screen_shake(dt)
	_update_villain_transform()
	_update_vfx(dt)

	if _villain_ko_active:
		_villain_ko_timer += dt
		if _villain_mat != null:
			_villain_mat.set_shader_parameter("ko_dissolve", clampf(_villain_ko_timer / 1.15, 0.0, 1.0))
		if _villain_ko_timer >= 1.25:
			_villain_ko_active = false
			is_running = false
			villain_defeated.emit(current_villain_idx, wave, get_run_summary())
		_combat_layer.queue_redraw()
		return

	if not is_running:
		_combat_layer.queue_redraw()
		return

	# Update scheduled chain spots
	var i_sched: int = _scheduled_spots.size() - 1
	while i_sched >= 0:
		var sc: Dictionary = _scheduled_spots[i_sched]
		sc["delay"] = float(sc["delay"]) - dt
		if float(sc["delay"]) <= 0.0:
			_activate_spot(sc)
			_scheduled_spots.remove_at(i_sched)
		i_sched -= 1

	# Update active Osu! combat spots & check expirations
	var has_active_block: bool = false
	var diff: Dictionary = GameState.get_difficulty_profile()
	var grace: float = float(diff["ok_window"]) * 0.68 + perk_timing_bonus * 0.5

	var idx: int = _spots.size() - 1
	while idx >= 0:
		var sp: Dictionary = _spots[idx]
		sp["elapsed"] = float(sp["elapsed"]) + dt
		var rem: float = float(sp["approach"]) - float(sp["elapsed"])
		if int(sp["type"]) == SpotType.BLOCK and rem > -0.05:
			has_active_block = true
		if rem < -grace:
			_on_spot_missed(sp)
			_spots.remove_at(idx)
		idx -= 1

	# Villain telegraph glow smoothly reflects active incoming Block spots
	var target_tel: float = 1.0 if has_active_block else 0.0
	_villain_telegraph = lerpf(_villain_telegraph, target_tel, clampf(dt * 9.0, 0.0, 1.0))
	if has_active_block:
		_villain_lunge_offset = _villain_lunge_offset.lerp(Vector2(0.0, 18.0), clampf(dt * 4.0, 0.0, 1.0))

	# Trigger Counter Overdrive Barrage automatically when Counter Gauge reaches 100%!
	if counter_gauge >= 100.0 and not _overdrive_active and not has_active_block and _scheduled_spots.is_empty():
		_trigger_counter_overdrive()

	# Spawn next Osu! pattern when ready
	if _spots.is_empty() and _scheduled_spots.is_empty():
		_overdrive_active = false
		_pattern_cooldown -= dt
		if _pattern_cooldown <= 0.0:
			_spawn_next_pattern()

	_combat_layer.queue_redraw()


func _update_screen_shake(dt: float) -> void:
	if _shake_amp > 0.2 and GameState.screen_shake_enabled:
		_stage_shake_root.position = Vector2(
			randf_range(-_shake_amp, _shake_amp),
			randf_range(-_shake_amp, _shake_amp)
		)
		_shake_amp = lerpf(_shake_amp, 0.0, clampf(dt * 15.0, 0.0, 1.0))
	else:
		_shake_amp = 0.0
		_stage_shake_root.position = Vector2.ZERO


func _update_villain_transform() -> void:
	if _villain_holder == null:
		return
	var sz: Vector2 = size
	if sz.x < 10.0 or sz.y < 10.0:
		return
	var v_scale: float = GameState.get_villain_scale(current_villain_idx)
	var v_yoff: float = GameState.get_villain_y_offset(current_villain_idx)
	var v_dim: float = clampf(minf(sz.x * 0.48, sz.y * 0.68), 320.0, 560.0) * v_scale
	if absf(_villain_holder.size.x - v_dim) > 1.0:
		_villain_holder.size = Vector2(v_dim, v_dim)
		_villain_holder.pivot_offset = Vector2(v_dim * 0.5, v_dim * 0.55)
	var base_pos := Vector2(
		(sz.x - v_dim) * 0.5,
		sz.y * 0.45 - v_dim * 0.50 + v_yoff
	)

	var enrage: bool = (villain_hp > 0.0 and villain_hp / maxf(1.0, villain_max_hp) <= 0.35)
	var bob_speed: float = 3.8 if enrage else 2.5
	var bob := Vector2(sin(_time * bob_speed * 0.6) * 7.0, sin(_time * bob_speed) * 9.0)
	if _villain_stun_timer > 0.0:
		bob.x += sin(_time * 42.0) * 8.0 * minf(1.0, _villain_stun_timer)

	_villain_holder.position = base_pos + bob + _villain_lunge_offset + _villain_recoil
	var sc: float = 1.0 + _villain_scale_punch + (0.045 if _villain_telegraph > 0.4 else 0.0)
	_villain_holder.scale = Vector2(sc, sc)

	if _villain_mat != null:
		_villain_mat.set_shader_parameter("time_sec", _time)
		_villain_mat.set_shader_parameter("hit_flash", _villain_hit_flash)
		_villain_mat.set_shader_parameter("telegraph_glow", _villain_telegraph)
		_villain_mat.set_shader_parameter("stun_tint", clampf(_villain_stun_timer / 1.0, 0.0, 1.0))
		_villain_mat.set_shader_parameter("enrage_aura", 1.0 if enrage else 0.0)
		if not _villain_ko_active:
			_villain_mat.set_shader_parameter("ko_dissolve", 0.0)


func _spawn_next_pattern() -> void:
	var vd: VillainData = GameState.get_villain_data(current_villain_idx)
	var diff: Dictionary = GameState.get_difficulty_profile()
	var enrage: bool = (villain_hp / maxf(1.0, villain_max_hp) <= 0.35)
	var wave_speed_mult: float = clampf(1.0 - float(wave - 1) * 0.032, 0.72, 1.0)
	var enrage_mult: float = 0.87 if enrage else 1.0
	var base_approach: float = clampf(
		(float(diff["approach_base"]) / maxf(0.75, vd.tempo_mult)) * wave_speed_mult * enrage_mult,
		0.56,
		1.48
	)
	var gap_mult: float = float(diff["spawn_gap_mult"]) * enrage_mult

	_pattern_step += 1
	var roll: float = randf()

	# Decide between: Attack Combo Chain, Villain Block Flurry, or Mixed Duel Exchange!
	if _pattern_step == 1:
		# Always open with a crisp 2-hit Attack opener so player locks onto the rhythm immediately!
		_queue_chain(SpotType.ATTACK, 2, base_approach, 0.36 * gap_mult)
		_pattern_cooldown = 0.42 * gap_mult
	elif roll < vd.block_ratio or _pattern_step % 3 == 2:
		# Villain Telegraph Assault! 1 to max_flurry_hits Block spots
		var hits: int = 1
		if wave >= 2 or vd.is_boss or enrage:
			var max_h: int = mini(vd.max_flurry_hits, 2 + int(wave >= 3) + int(enrage))
			hits = randi_range(1, maxi(1, max_h))
		_queue_chain(SpotType.BLOCK, hits, base_approach * 1.02, 0.42 * gap_mult)
		_pattern_cooldown = 0.50 * gap_mult
	elif roll < vd.block_ratio + 0.26 and wave >= 2:
		# Dynamic Duel Exchange: Attack -> Block!
		var p1: Vector2 = _pick_spot_position(SpotType.ATTACK, [])
		var p2: Vector2 = _pick_spot_position(SpotType.BLOCK, [p1])
		_schedule_spot(SpotType.ATTACK, p1, base_approach, 0.0, 1, 1)
		_schedule_spot(SpotType.BLOCK, p2, base_approach * 1.04, 0.48 * gap_mult, 1, 1)
		_pattern_cooldown = 0.48 * gap_mult
	else:
		# Osu!-style Attack Stream (2 to 4 linked Strike spots!)
		var atk_hits: int = randi_range(2, mini(4, 2 + int(wave >= 2) + int(enrage)))
		_queue_chain(SpotType.ATTACK, atk_hits, base_approach * 0.96, 0.34 * gap_mult)
		_pattern_cooldown = 0.44 * gap_mult


func _queue_chain(stype: int, count: int, approach: float, step_delay: float) -> void:
	var used: Array[Vector2] = []
	var prev_id: int = -1
	for i in range(count):
		var pos: Vector2 = _pick_spot_position(stype, used)
		used.append(pos)
		var sid: int = _schedule_spot(stype, pos, approach, float(i) * step_delay, i + 1, count, prev_id)
		prev_id = sid


func _trigger_counter_overdrive() -> void:
	_overdrive_active = true
	counter_gauge = 0.0
	_villain_stun_timer = 1.9
	_counter_bg_pulse = 1.0
	_spawn_popup(Vector2(size.x * 0.5, size.y * 0.25), "COUNTER OVERDRIVE!!", UiThemeFactory.ACCENT_COUNTER, 28)
	SfxPlayer.play_perk_select()

	var diff: Dictionary = GameState.get_difficulty_profile()
	var app: float = clampf(float(diff["approach_base"]) * 0.92, 0.68, 1.15)
	_queue_chain(SpotType.COUNTER, 3, app, 0.30)
	_pattern_cooldown = 0.62
	_emit_state()


func _spawn_riposte_counter_spot(near_pos: Vector2) -> void:
	## Reward for a Perfect Block (Parry) — immediately erupts a Golden Counter Spot!
	var diff: Dictionary = GameState.get_difficulty_profile()
	var app: float = clampf(float(diff["approach_base"]) * 0.94, 0.70, 1.22)
	var avoid: Array[Vector2] = [near_pos]
	for sp in _spots:
		avoid.append(sp["pos"] as Vector2)
	var cpos: Vector2 = _pick_spot_position(SpotType.COUNTER, avoid)
	_schedule_spot(SpotType.COUNTER, cpos, app, 0.14, 1, 1)


func _schedule_spot(
	stype: int,
	pos: Vector2,
	approach: float,
	delay: float,
	seq_num: int,
	seq_total: int,
	link_from_id: int = -1
) -> int:
	var sid: int = _next_spot_id
	_next_spot_id += 1
	var entry: Dictionary = {
		"id": sid,
		"type": stype,
		"pos": pos,
		"radius": 44.0 if stype == SpotType.COUNTER else 42.0,
		"approach": approach,
		"elapsed": 0.0,
		"delay": delay,
		"seq_num": seq_num,
		"seq_total": seq_total,
		"link_from_id": link_from_id,
	}
	if delay <= 0.001:
		_activate_spot(entry)
	else:
		_scheduled_spots.append(entry)
	return sid


func _activate_spot(entry: Dictionary) -> void:
	entry["elapsed"] = 0.0
	_spots.append(entry)
	var stype: int = int(entry["type"])
	if stype == SpotType.BLOCK:
		SfxPlayer.play_telegraph()
		_villain_scale_punch = 0.06
	elif stype == SpotType.COUNTER:
		_counter_bg_pulse = maxf(_counter_bg_pulse, 0.55)


func _pick_spot_position(stype: int, extra_avoid: Array[Vector2]) -> Vector2:
	var w: float = maxf(640.0, size.x)
	var h: float = maxf(480.0, size.y)

	# Keep comfortably clear of Top HUD bar and Bottom Hero HP/Counter bar
	var min_x: float = 115.0
	var max_x: float = w - 115.0
	var min_y: float = 148.0
	var max_y: float = h - 135.0

	# Subtle tactical zoning: Attack & Counter favor across/around Villain; Block sweeps wider arena!
	if stype == SpotType.COUNTER:
		min_x = w * 0.24
		max_x = w * 0.76
		min_y = maxf(155.0, h * 0.22)
		max_y = minf(h - 160.0, h * 0.66)
	elif stype == SpotType.ATTACK:
		min_x = w * 0.16
		max_x = w * 0.84
		min_y = maxf(150.0, h * 0.20)
		max_y = minf(h - 145.0, h * 0.72)

	var avoid: Array[Vector2] = []
	for p in extra_avoid:
		avoid.append(p)
	for sp in _spots:
		avoid.append(sp["pos"] as Vector2)
	for sc in _scheduled_spots:
		avoid.append(sc["pos"] as Vector2)

	var best := Vector2(w * 0.5, h * 0.45)
	var best_dist: float = -1.0
	for _attempt in range(28):
		var cand := Vector2(randf_range(min_x, max_x), randf_range(min_y, max_y))
		var min_d: float = 9999.0
		for ap in avoid:
			min_d = minf(min_d, cand.distance_to(ap))
		# Also avoid giant awkward screen-wide jumps within a chain (Osu! jump flow!)
		if not extra_avoid.is_empty():
			var prev: Vector2 = extra_avoid[extra_avoid.size() - 1]
			var jump_d: float = cand.distance_to(prev)
			if jump_d > minf(w * 0.46, 460.0):
				continue
		if min_d >= 122.0:
			return cand
		if min_d > best_dist:
			best_dist = min_d
			best = cand
	return best


func _on_arena_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_cursor_pos = (event as InputEventMouseMotion).position
		return
	if not is_running or is_paused or _villain_ko_active:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT):
			_cursor_pos = mb.position
			_handle_click_at(mb.position)


func _handle_click_at(pos: Vector2) -> void:
	_click_ripples.append({"pos": pos, "t": 0.0, "dur": 0.24, "col": Color(1.0, 1.0, 1.0, 0.55)})

	# Find the earliest-expiring active spot that contains the click (with generous +18px Osu forgiveness!)
	var best_idx: int = -1
	var best_rem: float = 999.0
	for i in range(_spots.size()):
		var sp: Dictionary = _spots[i]
		var dist: float = pos.distance_to(sp["pos"] as Vector2)
		var hit_r: float = float(sp["radius"]) + 18.0
		if dist <= hit_r:
			var rem: float = float(sp["approach"]) - float(sp["elapsed"])
			if rem < best_rem:
				best_rem = rem
				best_idx = i

	if best_idx < 0:
		return

	var spot: Dictionary = _spots[best_idx]
	var rem_s: float = float(spot["approach"]) - float(spot["elapsed"])
	var abs_err: float = absf(rem_s)

	var diff: Dictionary = GameState.get_difficulty_profile()
	var w_perf: float = float(diff["perfect_window"]) + perk_timing_bonus
	var w_great: float = float(diff["great_window"]) + perk_timing_bonus * 1.15
	var w_ok: float = float(diff["ok_window"]) + perk_timing_bonus * 1.25

	# If player clicked way too early before the approach circle is close, nudge "WAIT" without killing the spot!
	if rem_s > w_ok * 1.55:
		_spawn_popup(spot["pos"] as Vector2 + Vector2(0.0, -34.0), "WAIT...", UiThemeFactory.TEXT_MUTED, 14)
		return

	_spots.remove_at(best_idx)
	var delta_ms: int = int(round(-rem_s * 1000.0)) # negative = early, positive = late

	var grade: int = 0 # 3=PERFECT, 2=GREAT, 1=OK, 0=MISS
	if abs_err <= w_perf:
		grade = 3
	elif abs_err <= w_great:
		grade = 2
	elif abs_err <= w_ok:
		grade = 1
	else:
		grade = 0

	if grade == 0:
		_on_spot_missed(spot, "TOO EARLY!")
	else:
		_on_spot_hit(spot, grade, delta_ms)


func _on_spot_hit(spot: Dictionary, grade: int, delta_ms: int) -> void:
	var stype: int = int(spot["type"])
	var pos: Vector2 = spot["pos"] as Vector2
	var rel_dir := Vector2(
		clampf((pos.x - size.x * 0.5) / maxf(1.0, size.x * 0.42), -1.0, 1.0),
		clampf((pos.y - size.y * 0.5) / maxf(1.0, size.y * 0.42), -1.0, 1.0)
	)
	var diff: Dictionary = GameState.get_difficulty_profile()
	var score_mult: float = float(diff["score_mult"])

	total_judged += 1
	total_hits += 1
	combo += 1
	if combo > max_combo:
		max_combo = combo

	var is_perf: bool = (grade == 3)
	if grade == 3:
		perfect_count += 1
	elif grade == 2:
		great_count += 1
	else:
		ok_count += 1

	var combo_bonus: float = 1.0 + minf(1.5, float(combo) * 0.03)
	var ms_tag: String = ""
	if GameState.show_timing_ms:
		ms_tag = " (%+dms)" % delta_ms

	if stype == SpotType.ATTACK:
		var base_dmg: float = 28.0 if grade == 3 else (20.0 if grade == 2 else 12.0)
		var dmg: float = round(base_dmg * perk_attack_mult * (1.0 + minf(0.45, float(combo) * 0.015)))
		_apply_villain_damage(dmg, pos, UiThemeFactory.ACCENT_ATTACK, is_perf)
		counter_gauge = minf(100.0, counter_gauge + (15.0 if is_perf else (9.0 if grade == 2 else 5.0)) * perk_gauge_mult)

		_hero_view.trigger_attack(rel_dir, is_perf)
		SfxPlayer.play_attack(is_perf, combo)
		_spawn_slash_vfx(pos, UiThemeFactory.ACCENT_ORANGE if is_perf else UiThemeFactory.ACCENT_ATTACK, is_perf, false)
		_spawn_ring_burst(pos, UiThemeFactory.ACCENT_ATTACK, 84.0 if is_perf else 66.0)
		_spawn_sparks(pos, UiThemeFactory.ACCENT_ORANGE if is_perf else UiThemeFactory.ACCENT_ATTACK, 16 if is_perf else 10)

		var lbl: String = ("PERFECT!" if is_perf else ("GREAT" if grade == 2 else "OK")) + ms_tag
		var col: Color = UiThemeFactory.ACCENT_COUNTER if is_perf else (UiThemeFactory.ACCENT_ATTACK if grade == 2 else UiThemeFactory.TEXT_SECONDARY)
		_spawn_popup(pos + Vector2(0.0, -34.0), lbl, col, 18 if is_perf else 15)
		_spawn_popup(pos + Vector2(randf_range(-18.0, 18.0), 14.0), "-%d" % int(dmg), Color("#FFFFFF"), 24 if is_perf else 20)
		score += int(round((300.0 if is_perf else (180.0 if grade == 2 else 90.0)) * combo_bonus * score_mult))
		judgment_occurred.emit("PERFECT" if is_perf else ("GREAT" if grade == 2 else "OK"), stype, delta_ms)

	elif stype == SpotType.BLOCK:
		_hero_view.trigger_block(rel_dir, is_perf)
		SfxPlayer.play_block(is_perf)
		_spawn_ring_burst(pos, UiThemeFactory.ACCENT_BLOCK, 118.0 if is_perf else 84.0)
		_spawn_sparks(pos, UiThemeFactory.ACCENT_BLOCK, 22 if is_perf else 12)
		_villain_lunge_offset = Vector2(0.0, -28.0)

		if is_perf:
			parry_count += 1
			_villain_stun_timer = maxf(_villain_stun_timer, 1.35)
			counter_gauge = minf(100.0, counter_gauge + 30.0 * perk_gauge_mult)
			_shake_amp = maxf(_shake_amp, 8.5)
			if GameState.hit_stop_enabled:
				_hit_stop_timer = 0.045
			_spawn_popup(pos + Vector2(0.0, -36.0), "PERFECT PARRY!" + ms_tag, UiThemeFactory.ACCENT_BLOCK, 22)
			score += int(round(450.0 * combo_bonus * score_mult))
			# Immediate Riposte Counter Spot reward!
			_spawn_riposte_counter_spot(pos)
			judgment_occurred.emit("PARRY", stype, delta_ms)
		else:
			counter_gauge = minf(100.0, counter_gauge + (16.0 if grade == 2 else 8.0) * perk_gauge_mult)
			var chip: float = 0.0 if grade == 2 else 3.0
			if chip > 0.0:
				hero_hp = maxf(1.0, hero_hp - chip)
			_shake_amp = maxf(_shake_amp, 4.5)
			var b_lbl: String = ("GUARD BLOCK" if grade == 2 else "GRAZE BLOCK") + ms_tag
			_spawn_popup(pos + Vector2(0.0, -34.0), b_lbl, UiThemeFactory.ACCENT_BLOCK, 17)
			score += int(round((240.0 if grade == 2 else 120.0) * combo_bonus * score_mult))
			judgment_occurred.emit("BLOCK", stype, delta_ms)

	elif stype == SpotType.COUNTER:
		counter_count += 1
		var c_base: float = 78.0 if grade == 3 else (58.0 if grade == 2 else 36.0)
		var c_dmg: float = round(c_base * perk_attack_mult * perk_counter_mult * (1.0 + minf(0.55, float(combo) * 0.02)))
		_apply_villain_damage(c_dmg, pos, UiThemeFactory.ACCENT_COUNTER, true)
		_counter_bg_pulse = 1.0
		_hero_view.trigger_counter(rel_dir, is_perf)
		SfxPlayer.play_counter(is_perf)
		_spawn_slash_vfx(pos, UiThemeFactory.ACCENT_COUNTER, true, true)
		_spawn_ring_burst(pos, UiThemeFactory.ACCENT_COUNTER, 136.0 if is_perf else 102.0)
		_spawn_sparks(pos, UiThemeFactory.ACCENT_COUNTER, 28 if is_perf else 18)
		_spawn_sparks(pos, UiThemeFactory.ACCENT_VIOLET, 12)
		_shake_amp = maxf(_shake_amp, 13.0 if is_perf else 8.5)
		if GameState.hit_stop_enabled:
			_hit_stop_timer = 0.058 if is_perf else 0.032

		# Vampiric Counter perk + small base heal on Perfect Counter!
		var heal_amt: float = perk_vamp_counter + (4.0 if is_perf else 0.0)
		if heal_amt > 0.0 and hero_hp < hero_max_hp:
			hero_hp = minf(hero_max_hp, hero_hp + heal_amt)
			_spawn_popup(Vector2(size.x * 0.5, size.y - 120.0), "+%d HP" % int(heal_amt), UiThemeFactory.ACCENT_MINT, 17)

		var c_lbl: String = ("COUNTER CRIT!!" if is_perf else "COUNTER!") + ms_tag
		_spawn_popup(pos + Vector2(0.0, -40.0), c_lbl, UiThemeFactory.ACCENT_COUNTER, 24 if is_perf else 20)
		_spawn_popup(pos + Vector2(0.0, 14.0), "-%d!!" % int(c_dmg), Color("#FFF6BD"), 30 if is_perf else 25)
		score += int(round((680.0 if is_perf else (440.0 if grade == 2 else 240.0)) * combo_bonus * score_mult))
		judgment_occurred.emit("COUNTER", stype, delta_ms)

	_emit_state()


func _on_spot_missed(spot: Dictionary, custom_label: String = "MISS") -> void:
	var stype: int = int(spot["type"])
	var pos: Vector2 = spot["pos"] as Vector2
	total_judged += 1
	miss_count += 1
	combo = 0

	if stype == SpotType.BLOCK:
		# Villain lands their strike on the Hero!
		var vd: VillainData = GameState.get_villain_data(current_villain_idx)
		var diff: Dictionary = GameState.get_difficulty_profile()
		var wave_dmg_scale: float = 1.0 + float(wave - 1) * 0.12
		var dmg: float = maxf(4.0, round(vd.attack_damage * float(diff["enemy_dmg_mult"]) * wave_dmg_scale * (1.0 - perk_armor_reduce)))
		hero_hp = maxf(0.0, hero_hp - dmg)

		_hero_view.trigger_hurt()
		SfxPlayer.play_hero_hurt()
		_danger_bg_pulse = 1.0
		_shake_amp = maxf(_shake_amp, 14.0)
		_villain_lunge_offset = Vector2(0.0, 48.0)
		_villain_scale_punch = 0.12
		_spawn_ring_burst(pos, UiThemeFactory.ACCENT_CRIMSON, 95.0)
		_spawn_sparks(pos, UiThemeFactory.ACCENT_CRIMSON, 18)
		_spawn_popup(pos + Vector2(0.0, -30.0), "GUARD BROKEN!", UiThemeFactory.ACCENT_CRIMSON, 21)
		_spawn_popup(pos + Vector2(0.0, 12.0), "-%d HP" % int(dmg), Color("#FF8A9E"), 22)
		judgment_occurred.emit("HURT", stype, 0)

		if hero_hp <= 0.0:
			is_running = false
			_spots.clear()
			_scheduled_spots.clear()
			SfxPlayer.play_defeat()
			GameState.record_run_stats(score, wave, max_combo, 0, perfect_count, counter_count)
			hero_defeated.emit(wave, get_run_summary())
	else:
		SfxPlayer.play_miss()
		_spawn_popup(pos, custom_label, Color("#9AA8C7"), 16)
		judgment_occurred.emit("MISS", stype, 0)

	_emit_state()


func _apply_villain_damage(dmg: float, hit_pos: Vector2, _col: Color, heavy: bool) -> void:
	villain_hp = maxf(0.0, villain_hp - dmg)
	_villain_hit_flash = 1.0
	var push_x: float = -18.0 if hit_pos.x > size.x * 0.5 else 18.0
	_villain_recoil = Vector2(push_x * (1.4 if heavy else 0.8), -14.0 if heavy else -8.0)
	_villain_scale_punch = -0.075 if heavy else -0.04
	_shake_amp = maxf(_shake_amp, 7.5 if heavy else 4.0)

	if villain_hp <= 0.0 and not _villain_ko_active:
		_trigger_villain_ko()


func _trigger_villain_ko() -> void:
	_villain_ko_active = true
	_villain_ko_timer = 0.0
	_spots.clear()
	_scheduled_spots.clear()
	_villain_telegraph = 0.0
	run_kos += 1
	score += 1000 * wave
	_shake_amp = 18.0
	_counter_bg_pulse = 1.0
	if GameState.hit_stop_enabled:
		_hit_stop_timer = 0.09

	var center := Vector2(size.x * 0.5, size.y * 0.42)
	_spawn_ring_burst(center, UiThemeFactory.ACCENT_COUNTER, 280.0)
	_spawn_sparks(center, UiThemeFactory.ACCENT_COUNTER, 42)
	_spawn_sparks(center, UiThemeFactory.ACCENT_ATTACK, 26)
	_spawn_popup(center, "K.O.!!", UiThemeFactory.ACCENT_COUNTER, 44)
	SfxPlayer.play_ko_fanfare()
	GameState.record_single_ko(score, wave, max_combo)
	_emit_state()


func _spawn_slash_vfx(pos: Vector2, col: Color, heavy: bool, cross: bool) -> void:
	var ang: float = randf_range(-0.95, 0.95) - PI * 0.25
	var len_val: float = 210.0 if heavy else 155.0
	_slashes.append({
		"pos": pos,
		"angle": ang,
		"length": len_val,
		"width": 16.0 if heavy else 11.0,
		"col": col,
		"t": 0.0,
		"dur": 0.26 if heavy else 0.20,
	})
	if cross:
		_slashes.append({
			"pos": pos,
			"angle": ang + PI * 0.52,
			"length": len_val * 1.15,
			"width": 18.0,
			"col": UiThemeFactory.ACCENT_VIOLET,
			"t": 0.0,
			"dur": 0.30,
		})


func _spawn_ring_burst(pos: Vector2, col: Color, max_r: float) -> void:
	_bursts.append({
		"pos": pos,
		"col": col,
		"max_r": max_r,
		"t": 0.0,
		"dur": 0.34,
	})


func _spawn_sparks(pos: Vector2, col: Color, count: int) -> void:
	for _i in range(count):
		var a: float = randf() * TAU
		var spd: float = randf_range(120.0, 440.0)
		_particles.append({
			"pos": pos,
			"vel": Vector2(cos(a), sin(a)) * spd,
			"col": col.lightened(randf_range(0.0, 0.35)),
			"sz": randf_range(2.5, 6.2),
			"t": 0.0,
			"dur": randf_range(0.24, 0.52),
		})


func _spawn_popup(pos: Vector2, text_val: String, col: Color, font_sz: int) -> void:
	_popups.append({
		"pos": pos,
		"text": text_val,
		"col": col,
		"size": font_sz,
		"t": 0.0,
		"dur": 0.72,
	})


func _update_vfx(dt: float) -> void:
	var i: int = _slashes.size() - 1
	while i >= 0:
		_slashes[i]["t"] = float(_slashes[i]["t"]) + dt
		if float(_slashes[i]["t"]) >= float(_slashes[i]["dur"]):
			_slashes.remove_at(i)
		i -= 1

	i = _bursts.size() - 1
	while i >= 0:
		_bursts[i]["t"] = float(_bursts[i]["t"]) + dt
		if float(_bursts[i]["t"]) >= float(_bursts[i]["dur"]):
			_bursts.remove_at(i)
		i -= 1

	i = _popups.size() - 1
	while i >= 0:
		_popups[i]["t"] = float(_popups[i]["t"]) + dt
		_popups[i]["pos"] = (_popups[i]["pos"] as Vector2) + Vector2(0.0, -48.0 * dt)
		if float(_popups[i]["t"]) >= float(_popups[i]["dur"]):
			_popups.remove_at(i)
		i -= 1

	i = _particles.size() - 1
	while i >= 0:
		var pt: Dictionary = _particles[i]
		pt["t"] = float(pt["t"]) + dt
		var vel: Vector2 = pt["vel"] as Vector2
		pt["pos"] = (pt["pos"] as Vector2) + vel * dt
		pt["vel"] = vel * maxf(0.0, 1.0 - dt * 4.5) + Vector2(0.0, 260.0 * dt)
		if float(pt["t"]) >= float(pt["dur"]):
			_particles.remove_at(i)
		i -= 1

	i = _click_ripples.size() - 1
	while i >= 0:
		_click_ripples[i]["t"] = float(_click_ripples[i]["t"]) + dt
		if float(_click_ripples[i]["t"]) >= float(_click_ripples[i]["dur"]):
			_click_ripples.remove_at(i)
		i -= 1


func _emit_state() -> void:
	var vd: VillainData = GameState.get_villain_data(current_villain_idx)
	state_updated.emit({
		"wave": wave,
		"villain_idx": current_villain_idx,
		"villain_name": GameState.get_effective_villain_name(current_villain_idx),
		"villain_title": GameState.get_effective_villain_title(current_villain_idx),
		"villain_color": vd.primary_color,
		"villain_is_boss": vd.is_boss,
		"villain_hp": villain_hp,
		"villain_max_hp": villain_max_hp,
		"hero_hp": hero_hp,
		"hero_max_hp": hero_max_hp,
		"counter_gauge": counter_gauge,
		"score": score,
		"combo": combo,
		"max_combo": max_combo,
		"accuracy": get_accuracy_percent(),
		"rank": get_rank_grade(),
	})


class _CombatSpotsLayer extends Control:
	var arena: BattleArena

	func _draw() -> void:
		if arena == null:
			return
		var font: Font = ThemeDB.fallback_font
		var v_center := Vector2(size.x * 0.5, size.y * 0.40)

		# 1. Click ripples
		for r in arena._click_ripples:
			var p: float = clampf(float(r["t"]) / float(r["dur"]), 0.0, 1.0)
			var col: Color = r["col"] as Color
			draw_arc(r["pos"] as Vector2, lerpf(8.0, 34.0, p), 0.0, TAU, 24, Color(col.r, col.g, col.b, (1.0 - p) * 0.55), 2.2, true)

		# 2. Osu! Chain dotted guide lines between linked active spots
		for sp in arena._spots:
			var link_id: int = int(sp["link_from_id"])
			if link_id < 0:
				continue
			for other in arena._spots:
				if int(other["id"]) == link_id:
					_draw_chain_connector(other["pos"] as Vector2, sp["pos"] as Vector2, _spot_color(int(sp["type"])))
					break

		# 3. Villain Telegraph Beam pointing to active BLOCK spots
		for sp in arena._spots:
			if int(sp["type"]) == SpotType.BLOCK:
				var p_norm: float = clampf(float(sp["elapsed"]) / maxf(0.01, float(sp["approach"])), 0.0, 1.0)
				var sp_pos: Vector2 = sp["pos"] as Vector2
				var beam_col := Color(1.0, 0.28, 0.36, 0.22 + 0.38 * p_norm)
				draw_line(v_center, sp_pos, beam_col, 2.5 + 2.5 * p_norm, true)
				# Traveling threat pulse bead along beam
				var bead_pos: Vector2 = v_center.lerp(sp_pos, p_norm)
				draw_circle(bead_pos, 6.0 + 4.0 * p_norm, Color(1.0, 0.45, 0.45, 0.85))
				draw_circle(bead_pos, 3.0, Color("#FFFFFF"))

		# 4. Active Osu! Timed Spots (draw newest first so earliest expiring renders crispest on top!)
		for i in range(arena._spots.size() - 1, -1, -1):
			_draw_osu_spot(arena._spots[i], font)

		# 5. Expanding Hit Burst Rings
		for b in arena._bursts:
			var p: float = clampf(float(b["t"]) / float(b["dur"]), 0.0, 1.0)
			var ease_p: float = 1.0 - pow(1.0 - p, 3.0)
			var col: Color = b["col"] as Color
			var rad: float = lerpf(24.0, float(b["max_r"]), ease_p)
			draw_arc(b["pos"] as Vector2, rad, 0.0, TAU, 36, Color(col.r, col.g, col.b, (1.0 - p) * 0.90), lerpf(7.0, 1.5, p), true)

		# 6. Dynamic Slash Arcs
		for sl in arena._slashes:
			var p: float = clampf(float(sl["t"]) / float(sl["dur"]), 0.0, 1.0)
			var col: Color = sl["col"] as Color
			var pos: Vector2 = sl["pos"] as Vector2
			var ang: float = float(sl["angle"])
			var half_l: float = float(sl["length"]) * 0.5 * (0.65 + 0.45 * sin(minf(1.0, p * 2.2) * PI * 0.5))
			var dir_v := Vector2(cos(ang), sin(ang))
			var p0: Vector2 = pos - dir_v * half_l
			var p1: Vector2 = pos + dir_v * half_l
			var alpha: float = (1.0 - p)
			var w: float = float(sl["width"]) * (1.0 - p * 0.7)
			draw_line(p0, p1, Color(col.r, col.g, col.b, alpha * 0.88), w * 1.65, true)
			draw_line(p0, p1, Color(1.0, 1.0, 1.0, alpha), w * 0.55, true)

		# 7. Impact Sparks
		for pt in arena._particles:
			var p: float = clampf(float(pt["t"]) / float(pt["dur"]), 0.0, 1.0)
			var col: Color = pt["col"] as Color
			var alpha: float = 1.0 - p
			draw_circle(pt["pos"] as Vector2, float(pt["sz"]) * (1.0 - p * 0.55), Color(col.r, col.g, col.b, alpha))

		# 8. Floating Timing Judgments & Damage Numbers
		for pop in arena._popups:
			var p: float = clampf(float(pop["t"]) / float(pop["dur"]), 0.0, 1.0)
			var alpha: float = 1.0 if p < 0.6 else clampf(1.0 - (p - 0.6) / 0.4, 0.0, 1.0)
			var col: Color = pop["col"] as Color
			var pos: Vector2 = pop["pos"] as Vector2
			var fsz: int = int(pop["size"])
			var txt: String = String(pop["text"])
			var tw: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
			var draw_p := Vector2(pos.x - tw * 0.5, pos.y)
			draw_string(font, draw_p + Vector2(2.0, 2.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.0, 0.0, 0.0, alpha * 0.80))
			draw_string(font, draw_p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(col.r, col.g, col.b, alpha))

		# 9. Brief Wave / Challenger Intro Banner
		if arena._intro_banner_timer > 0.0:
			var bp: float = clampf(arena._intro_banner_timer / 1.45, 0.0, 1.0)
			var ba: float = sin(bp * PI)
			var vname: String = GameState.get_effective_villain_name(arena.current_villain_idx).to_upper()
			var wave_txt: String = "WAVE %d  —  VS %s" % [arena.wave, vname]
			var fsz_b: int = 26
			var bw: float = font.get_string_size(wave_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz_b).x
			var by: float = size.y * 0.24
			var box_rect := Rect2((size.x - bw) * 0.5 - 32.0, by - 32.0, bw + 64.0, 48.0)
			draw_rect(box_rect, Color(0.04, 0.05, 0.11, 0.78 * ba), true)
			draw_rect(box_rect, Color(1.0, 0.84, 0.30, 0.85 * ba), false, 2.0)
			draw_string(font, Vector2((size.x - bw) * 0.5, by), wave_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz_b, Color(1.0, 0.96, 0.88, ba))

	func _spot_color(stype: int) -> Color:
		if stype == SpotType.BLOCK:
			return UiThemeFactory.ACCENT_BLOCK
		if stype == SpotType.COUNTER:
			return UiThemeFactory.ACCENT_COUNTER
		return UiThemeFactory.ACCENT_ATTACK

	func _draw_chain_connector(a: Vector2, b: Vector2, col: Color) -> void:
		var steps: int = 8
		for i in range(1, steps):
			var f: float = float(i) / float(steps)
			var p: Vector2 = a.lerp(b, f)
			draw_circle(p, 3.0, Color(col.r, col.g, col.b, 0.42))

	func _draw_osu_spot(sp: Dictionary, font: Font) -> void:
		var stype: int = int(sp["type"])
		var pos: Vector2 = sp["pos"] as Vector2
		var r: float = float(sp["radius"])
		var app: float = maxf(0.01, float(sp["approach"]))
		var elapsed: float = float(sp["elapsed"])
		var p: float = clampf(elapsed / app, 0.0, 1.35)
		var fade_in: float = clampf(elapsed / 0.12, 0.0, 1.0)
		var col: Color = _spot_color(stype)

		# Approach ring converges cleanly from 2.75*r down to 1.0*r at p == 1.0!
		var ring_mult: float = maxf(0.84, lerpf(2.75, 1.0, minf(1.12, p)))
		var ring_r: float = r * ring_mult
		var near_perfect: bool = absf(1.0 - p) < 0.14

		# Outer dark shadow backdrop + translucent dark hit-circle core
		draw_circle(pos, r + 4.0, Color(0.0, 0.0, 0.02, 0.55 * fade_in))
		draw_circle(pos, r, Color(0.055, 0.070, 0.135, 0.84 * fade_in))
		# Soft inner colored glow fill
		draw_circle(pos, r * 0.88, Color(col.r, col.g, col.b, (0.28 if near_perfect else 0.16) * fade_in))

		# Target circle border (brightens to pure white-gold when in PERFECT sweet spot!)
		var border_col: Color = Color("#FFFFFF") if near_perfect else col
		draw_arc(pos, r, 0.0, TAU, 40, Color(border_col.r, border_col.g, border_col.b, 0.96 * fade_in), 4.6 if near_perfect else 3.6, true)

		# Crisp Osu! Shrinking Approach Circle
		var app_alpha: float = clampf(fade_in * (0.95 if p <= 1.05 else maxf(0.25, 1.35 - p)), 0.0, 1.0)
		var app_col: Color = Color("#FFFFFF") if near_perfect else col.lightened(0.22)
		draw_arc(pos, ring_r, 0.0, TAU, 48, Color(app_col.r, app_col.g, app_col.b, app_alpha), 4.2 if near_perfect else 3.2, true)

		# Distinct Geometric Center Icon + Label per Combat Type
		if stype == SpotType.ATTACK:
			# Crossed Blade Strike Icon
			var ic := Color(1.0, 0.88, 0.86, 0.95 * fade_in)
			draw_line(pos + Vector2(-13, -13), pos + Vector2(13, 13), ic, 3.6, true)
			draw_line(pos + Vector2(13, -13), pos + Vector2(-13, 13), ic, 3.6, true)
			draw_line(pos + Vector2(-16, 8), pos + Vector2(-8, 16), col, 2.8, true)
			draw_line(pos + Vector2(16, 8), pos + Vector2(8, 16), col, 2.8, true)
		elif stype == SpotType.BLOCK:
			# Hexagonal Aegis Shield Icon
			var hpts := PackedVector2Array()
			for k in range(6):
				var a: float = float(k) * TAU / 6.0 - PI * 0.5
				hpts.append(pos + Vector2(cos(a), sin(a)) * 18.0)
			draw_colored_polygon(hpts, Color(col.r, col.g, col.b, 0.35 * fade_in))
			var hclosed: PackedVector2Array = hpts.duplicate()
			hclosed.append(hpts[0])
			draw_polyline(hclosed, Color(0.92, 0.99, 1.0, 0.96 * fade_in), 3.0, true)
			draw_circle(pos, 5.0, Color(1.0, 1.0, 1.0, 0.9 * fade_in))
		else:
			# Radiant 4-Point Counter Riposte Starburst!
			var rot: float = elapsed * 2.4
			var spts := PackedVector2Array()
			for k in range(8):
				var a: float = rot + float(k) * TAU / 8.0
				var sr: float = 21.0 if (k % 2 == 0) else 8.5
				spts.append(pos + Vector2(cos(a), sin(a)) * sr)
			draw_colored_polygon(spts, Color(1.0, 0.93, 0.58, 0.95 * fade_in))
			draw_arc(pos, r + 9.0, rot, rot + PI * 1.4, 24, Color(0.75, 0.50, 1.0, 0.72 * fade_in), 2.8, true)

		# Action Type Pill Tag right beneath circle ("ATTACK", "BLOCK", "COUNTER!")
		var tag: String = "ATTACK" if stype == SpotType.ATTACK else ("BLOCK" if stype == SpotType.BLOCK else "COUNTER!")
		var seq_total: int = int(sp["seq_total"])
		var seq_num: int = int(sp["seq_num"])
		if seq_total > 1:
			tag = "%s %d" % [tag, seq_num]
		var tag_fsz: int = 12
		var tw: float = font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_fsz).x
		var pill := Rect2(pos.x - tw * 0.5 - 8.0, pos.y + r + 5.0, tw + 16.0, 19.0)
		draw_rect(pill, Color(0.03, 0.04, 0.09, 0.85 * fade_in), true)
		draw_rect(pill, Color(col.r, col.g, col.b, 0.85 * fade_in), false, 1.4)
		draw_string(font, Vector2(pos.x - tw * 0.5, pos.y + r + 19.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_fsz, Color(1.0, 1.0, 1.0, fade_in))
