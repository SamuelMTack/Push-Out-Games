class_name MeadowCanvas
extends Control
## Living Hypnotic Storybook 2D Night Meadow Renderer (4K Crisp Vector & Shader Art).
## Renders the breathing crescent moon, 4-7-8 breathing halo, animated counting sheep
## leaping over a rustic fence, purring fence cat, fireflies, drifting lanterns,
## weeping willow wind chimes, origami brook boats, constellations, cloud pillows,
## attic rain mist, celestial dream whale, and soft floating Zzz / Dream Dew motes.

signal sheep_leaped(world_pos: Vector2)
signal gentle_click_at(world_pos: Vector2, hit_moon: bool)
signal breath_cycle_completed

var state: SleepState = null

var _sky_rect: ColorRect
var _sky_mat: ShaderMaterial

# Smooth crossfading palette colors
var _cur_pal: Dictionary = {}
var _target_pal: Dictionary = {}
var _time: float = 0.0

# Guided Breathing Cycle State
var breath_phase_t: float = 0.0
var breath_expand: float = 0.0       # 0.0 (exhaled) .. 1.0 (full inhale)
var breath_cue_text: String = "Breathe in softly..."
var breath_sub_text: String = ""
var _prev_cycle_idx: int = 0
var _whisper_idx: int = 0
var _whisper_timer: float = 0.0
var _whisper_alpha: float = 0.0

# Dynamic animated world entities
var _sheep: Array[Dictionary] = []
var _fireflies: Array[Dictionary] = []
var _lanterns: Array[Dictionary] = []
var _clouds: Array[Dictionary] = []
var _boats: Array[Dictionary] = []
var _rain: Array[Dictionary] = []
var _floaters: Array[Dictionary] = []   # Soft floating "+Dew", "z", "✦" motes
var _ripples: Array[Dictionary] = []    # Soft expanding click/breath rings
var _seeds: Array[Dictionary] = []      # Drifting dandelion wishes
var _whale_x: float = -0.25
var _whale_y: float = 0.24
var _cat_z_timer: float = 0.0
var _music_note_timer: float = 0.0
var _sandglass_particles: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_cur_pal = SleepData.get_palette(GameSettings.sky_palette_id).duplicate()
	_target_pal = _cur_pal.duplicate()

	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = load("res://shaders/night_sky.gdshader")
	_sky_rect = ColorRect.new()
	_sky_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sky_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky_rect.material = _sky_mat
	add_child(_sky_rect)

	_seed_ambient_entities()
	GameSettings.settings_changed.connect(_on_settings_changed)
	_on_settings_changed()


func _on_settings_changed() -> void:
	_target_pal = SleepData.get_palette(GameSettings.sky_palette_id).duplicate()


func _seed_ambient_entities() -> void:
	# Seed 1 initial meadow sheep so counting starts immediately
	_spawn_sheep(0.18)

	for i_f in range(36):
		_fireflies.append({
			"x": randf_range(0.05, 0.95),
			"y": randf_range(0.56, 0.92),
			"ph": randf_range(0.0, TAU),
			"spd": randf_range(0.32, 0.65),
			"rad": randf_range(2.2, 4.4),
		})

	for i_l in range(14):
		_lanterns.append({
			"x": randf_range(0.08, 0.92),
			"y": randf_range(0.12, 0.72),
			"ph": randf_range(0.0, TAU),
			"spd": randf_range(0.008, 0.018),
			"sc": randf_range(0.75, 1.25),
		})

	for i_c in range(8):
		_clouds.append({
			"x": randf_range(-0.1, 1.1),
			"y": randf_range(0.12, 0.44),
			"spd": randf_range(0.005, 0.012),
			"w": randf_range(0.09, 0.16),
			"a": randf_range(0.12, 0.24),
		})

	for i_b in range(6):
		_boats.append({
			"x": float(i_b) / 6.0 + randf_range(-0.04, 0.04),
			"ph": randf_range(0.0, TAU),
			"spd": randf_range(0.014, 0.022),
		})

	for i_r in range(95):
		_rain.append({
			"x": randf_range(0.0, 1.0),
			"y": randf_range(0.0, 1.0),
			"spd": randf_range(0.38, 0.62),
			"len": randf_range(16.0, 32.0),
		})

	for i_s in range(28):
		_sandglass_particles.append({
			"x": randf_range(0.0, 1.0),
			"y": randf_range(0.0, 1.0),
			"spd": randf_range(0.03, 0.08),
			"ph": randf_range(0.0, TAU),
		})


func _spawn_sheep(start_x: float = -0.08) -> void:
	_sheep.append({
		"x": start_x,
		"spd": randf_range(0.042, 0.056),  # Slow, dreamy hypnotic stroll speed!
		"sc": randf_range(0.84, 1.14),
		"ph": randf_range(0.0, TAU),
		"counted": false,
		"tint": Color(
			randf_range(0.92, 0.99),
			randf_range(0.89, 0.96),
			randf_range(0.84, 0.92)
		),
		"lane_y": randf_range(-0.015, 0.028),
	})


func spawn_floater(pos: Vector2, text: String, col: Color, size_px: int = 16) -> void:
	if _floaters.size() > 42:
		_floaters.pop_front()
	_floaters.append({
		"pos": pos,
		"vel": Vector2(randf_range(-10.0, 10.0), randf_range(-28.0, -18.0)),
		"text": text,
		"col": col,
		"size": size_px,
		"life": 2.4,
		"max_life": 2.4,
	})


func spawn_ripple(pos: Vector2, max_r: float, col: Color) -> void:
	if _ripples.size() > 16:
		_ripples.pop_front()
	_ripples.append({
		"pos": pos,
		"r": 8.0,
		"max_r": max_r,
		"col": col,
		"life": 1.65,
		"max_life": 1.65,
	})


func spawn_dandelion_seeds(pos: Vector2, count: int = 5) -> void:
	for _k in range(count):
		if _seeds.size() > 40:
			_seeds.pop_front()
		_seeds.append({
			"pos": pos + Vector2(randf_range(-12.0, 12.0), randf_range(-8.0, 8.0)),
			"vel": Vector2(randf_range(12.0, 34.0), randf_range(-24.0, -8.0)),
			"ph": randf_range(0.0, TAU),
			"life": randf_range(3.2, 5.4),
			"max_life": 5.4,
		})


func get_moon_center() -> Vector2:
	return Vector2(size.x * 0.50, size.y * 0.25)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var mc: Vector2 = get_moon_center()
			var hit_moon: bool = mb.position.distance_to(mc) <= maxf(76.0, size.y * 0.13)
			var acc: Color = _cur_pal.get("accent", Color(0.92, 0.78, 0.52))
			spawn_ripple(mb.position, 120.0 if hit_moon else 78.0, acc)
			spawn_dandelion_seeds(mb.position, 6 if hit_moon else 4)
			gentle_click_at.emit(mb.position, hit_moon)
			accept_event()


func _hill_y(nx: float, layer: int) -> float:
	# Normalized Y (0=top, 1=bottom) of each smooth rolling meadow hill
	if layer == 0:
		return 0.61 + sin(nx * PI * 1.4 + 0.4) * 0.045 + cos(nx * PI * 2.6) * 0.018
	elif layer == 1:
		return 0.69 + sin(nx * PI * 1.15 - 0.6) * 0.042 + sin(nx * PI * 2.4 + 1.1) * 0.015
	else:
		return 0.83 + sin(nx * PI * 1.3 + 1.4) * 0.028 + cos(nx * PI * 2.8) * 0.010


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_time += dt

	# Smoothly crossfade sky & hill colors when switching celestial night palettes
	var blend_k: float = minf(1.0, dt * 2.2)
	for ck in ["sky_top", "sky_mid", "sky_horizon", "hill_far", "hill_mid", "hill_near", "moon_col", "accent"]:
		var c_cur: Color = _cur_pal.get(ck, Color.BLACK)
		var c_tgt: Color = _target_pal.get(ck, c_cur)
		_cur_pal[ck] = c_cur.lerp(c_tgt, blend_k)

	# Step Guided Sleep Breathing Cadence (4-7-8 Deep Sleep / 4-4-6 Box / Free Drift)
	var bm: Dictionary = SleepData.BREATHING_MODES[clampi(GameSettings.breathing_mode, 0, SleepData.BREATHING_MODES.size() - 1)]
	var t_in: float = float(bm["inhale"])
	var t_hold: float = float(bm["hold"])
	var t_ex: float = float(bm["exhale"])
	var t_rest: float = float(bm["rest"])
	var cycle_len: float = t_in + t_hold + t_ex + t_rest
	breath_phase_t += dt
	var cyc_idx: int = int(floor(breath_phase_t / cycle_len))
	if cyc_idx > _prev_cycle_idx:
		_prev_cycle_idx = cyc_idx
		breath_cycle_completed.emit()
		spawn_ripple(get_moon_center(), minf(size.x, size.y) * 0.24, _cur_pal["moon_col"])
	var u_t: float = fmod(breath_phase_t, cycle_len)

	if u_t < t_in:
		var p_in: float = u_t / maxf(0.01, t_in)
		breath_expand = 0.5 - 0.5 * cos(p_in * PI)
		breath_cue_text = "Breathe in..."
		breath_sub_text = "%.0f" % ceilf(t_in - u_t)
	elif u_t < t_in + t_hold:
		breath_expand = 1.0
		breath_cue_text = "Hold softly..."
		breath_sub_text = "%.0f" % ceilf(t_in + t_hold - u_t)
	elif u_t < t_in + t_hold + t_ex:
		var p_ex: float = (u_t - t_in - t_hold) / maxf(0.01, t_ex)
		breath_expand = 0.5 + 0.5 * cos(p_ex * PI)
		breath_cue_text = "Let go slowly..."
		breath_sub_text = "%.0f" % ceilf(t_in + t_hold + t_ex - u_t)
	else:
		breath_expand = 0.0
		breath_cue_text = "Rest..."
		breath_sub_text = ""

	# Rotate slow comforting bedtime whispers gently every 18 seconds
	_whisper_timer += dt
	if _whisper_timer > 18.0:
		_whisper_timer = 0.0
		_whisper_idx = (_whisper_idx + 1) % SleepData.WHISPERS.size()
	var w_in: float = smoothstep(0.5, 3.2, _whisper_timer)
	var w_out: float = 1.0 - smoothstep(14.5, 17.5, _whisper_timer)
	_whisper_alpha = w_in * w_out

	# Update night sky shader uniforms
	var stillness_01: float = 0.0
	if state != null:
		stillness_01 = clampf(state.stillness_sec / 120.0, 0.0, 1.0)
	_sky_mat.set_shader_parameter("sky_top", _cur_pal["sky_top"])
	_sky_mat.set_shader_parameter("sky_mid", _cur_pal["sky_mid"])
	_sky_mat.set_shader_parameter("sky_horizon", _cur_pal["sky_horizon"])
	_sky_mat.set_shader_parameter("moon_color", _cur_pal["moon_col"])
	_sky_mat.set_shader_parameter("accent_color", _cur_pal["accent"])
	_sky_mat.set_shader_parameter("moon_uv", Vector2(0.50, 0.25))
	_sky_mat.set_shader_parameter("breath_amount", breath_expand)
	_sky_mat.set_shader_parameter("stillness_glow", stillness_01)
	_sky_mat.set_shader_parameter("aspect_ratio", size.x / maxf(1.0, size.y))

	# Update Meadow Sheep Flock (scale visual count gracefully up to 14 sheep)
	var sheep_owned: int = state.get_companion_count("meadow_sheep") if state != null else 1
	var desired_sheep: int = clampi(1 + int(sqrt(float(sheep_owned)) * 1.4), 1, 14)
	while _sheep.size() < desired_sheep:
		_spawn_sheep(randf_range(-0.45, -0.06) - float(_sheep.size()) * 0.06)
	while _sheep.size() > desired_sheep:
		_sheep.pop_back()

	var fence_nx: float = 0.50
	for s_i in range(_sheep.size()):
		var sh: Dictionary = _sheep[s_i]
		var nx: float = float(sh["x"]) + float(sh["spd"]) * dt
		if not bool(sh["counted"]) and nx >= fence_nx:
			sh["counted"] = true
			var sy: float = (_hill_y(fence_nx, 1) + float(sh["lane_y"])) * size.y - 54.0 * float(sh["sc"])
			var leap_pos := Vector2(fence_nx * size.x, sy)
			spawn_floater(leap_pos + Vector2(0.0, -24.0), "z z", Color(0.95, 0.90, 0.78, 0.85), 14)
			sheep_leaped.emit(leap_pos)
		if nx > 1.12:
			nx = randf_range(-0.16, -0.06)
			sh["counted"] = false
			sh["spd"] = randf_range(0.040, 0.056)
			sh["lane_y"] = randf_range(-0.015, 0.028)
		sh["x"] = nx

	# Purring fence cat rising "z" motes
	if state != null and state.get_companion_count("barn_cat") > 0:
		_cat_z_timer += dt
		if _cat_z_timer > 3.8:
			_cat_z_timer = 0.0
			var cat_pos := Vector2(size.x * 0.445, _hill_y(0.445, 1) * size.y - 52.0)
			spawn_floater(cat_pos, "z", Color(0.96, 0.84, 0.64, 0.72), 13)

	# Grandmother's Music Box floating translucent musical notes
	if state != null and state.get_companion_count("music_box") > 0:
		_music_note_timer += dt
		if _music_note_timer > 3.2:
			_music_note_timer = 0.0
			var mb_pos := Vector2(size.x * 0.84, _hill_y(0.84, 1) * size.y - 44.0)
			spawn_floater(mb_pos, "♪", _cur_pal["accent"], 17)

	# Drift Clouds, Lanterns, Origami Boats, Rain, Celestial Dream Whale, Sandglass
	for cl in _clouds:
		cl["x"] = float(cl["x"]) + float(cl["spd"]) * dt
		if float(cl["x"]) > 1.22:
			cl["x"] = -0.22
	for ln in _lanterns:
		ln["y"] = float(ln["y"]) - float(ln["spd"]) * dt
		if float(ln["y"]) < -0.08:
			ln["y"] = 0.78
			ln["x"] = randf_range(0.08, 0.92)
	for bt in _boats:
		bt["x"] = float(bt["x"]) + float(bt["spd"]) * dt
		if float(bt["x"]) > 1.08:
			bt["x"] = -0.08
	for rn in _rain:
		rn["y"] = float(rn["y"]) + float(rn["spd"]) * dt
		rn["x"] = float(rn["x"]) - float(rn["spd"]) * 0.14 * dt
		if float(rn["y"]) > 1.02:
			rn["y"] = -0.04
			rn["x"] = randf_range(0.0, 1.12)
	for sp in _sandglass_particles:
		sp["y"] = float(sp["y"]) + float(sp["spd"]) * dt
		if float(sp["y"]) > 0.78:
			sp["y"] = 0.02
			sp["x"] = randf_range(0.76, 0.94)

	# Celestial Dream Whale gliding slowly across the upper starfield
	_whale_x += 0.011 * dt
	if _whale_x > 1.28:
		_whale_x = -0.28
	_whale_y = 0.21 + sin(_time * 0.38) * 0.035

	# Update floating text motes, ripples & dandelion wishes
	var i_fl: int = _floaters.size() - 1
	while i_fl >= 0:
		var fl: Dictionary = _floaters[i_fl]
		fl["life"] = float(fl["life"]) - dt
		if float(fl["life"]) <= 0.0:
			_floaters.remove_at(i_fl)
		else:
			var p: Vector2 = fl["pos"]
			var v: Vector2 = fl["vel"]
			p += v * dt
			p.x += sin(_time * 2.2 + float(i_fl)) * 8.0 * dt
			fl["pos"] = p
		i_fl -= 1

	var i_rp: int = _ripples.size() - 1
	while i_rp >= 0:
		var rp: Dictionary = _ripples[i_rp]
		rp["life"] = float(rp["life"]) - dt
		if float(rp["life"]) <= 0.0:
			_ripples.remove_at(i_rp)
		else:
			var prog: float = 1.0 - float(rp["life"]) / float(rp["max_life"])
			var ease_p: float = 1.0 - (1.0 - prog) * (1.0 - prog)
			rp["r"] = lerpf(8.0, float(rp["max_r"]), ease_p)
		i_rp -= 1

	var i_sd: int = _seeds.size() - 1
	while i_sd >= 0:
		var sd: Dictionary = _seeds[i_sd]
		sd["life"] = float(sd["life"]) - dt
		if float(sd["life"]) <= 0.0:
			_seeds.remove_at(i_sd)
		else:
			var sp_p: Vector2 = sd["pos"]
			var sp_v: Vector2 = sd["vel"]
			sp_p += sp_v * dt
			sp_p.y += sin(_time * 1.9 + float(sd["ph"])) * 10.0 * dt
			sd["pos"] = sp_p
		i_sd -= 1

	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 10.0 or h < 10.0:
		return

	var moon_col: Color = _cur_pal.get("moon_col", Color(0.99, 0.90, 0.68))
	var acc_col: Color = _cur_pal.get("accent", Color(0.92, 0.78, 0.52))
	var hill_far: Color = _cur_pal.get("hill_far", Color(0.07, 0.085, 0.165))
	var hill_mid: Color = _cur_pal.get("hill_mid", Color(0.055, 0.078, 0.14))
	var hill_near: Color = _cur_pal.get("hill_near", Color(0.045, 0.068, 0.112))

	# 1. Starlight Constellations (upper twilight sky)
	var const_cnt: int = state.get_companion_count("constellation") if state != null else 0
	if const_cnt > 0:
		_draw_constellations(w, h, acc_col, clampi(1 + const_cnt / 2, 1, 3))

	# 2. Celestial Dream Whale swimming slowly through the cosmos
	if state != null and state.get_companion_count("dream_whale") > 0:
		_draw_dream_whale(Vector2(_whale_x * w, _whale_y * h), minf(w, h) * 0.085, acc_col, moon_col)

	# 3. Astral Sandglass shimmering stardust waterfall (upper right)
	if state != null and state.get_companion_count("astral_glass") > 0:
		_draw_astral_sandglass(w, h, moon_col)

	# 4. Breathing Crescent Moon & Guided 4-7-8 Halo Rings
	_draw_breathing_moon(w, h, moon_col, acc_col)

	# 5. Fluffy Drifting Cloud-Pillow Flock
	var cloud_cnt: int = state.get_companion_count("cloud_flock") if state != null else 0
	var vis_clouds: int = 3 if cloud_cnt == 0 else clampi(4 + cloud_cnt, 4, _clouds.size())
	_draw_clouds(w, h, vis_clouds, moon_col)

	# 6. Floating Warm Paper Lanterns
	var lant_cnt: int = state.get_companion_count("paper_lantern") if state != null else 0
	if lant_cnt > 0:
		_draw_lanterns(w, h, clampi(2 + lant_cnt, 2, _lanterns.size()))

	# 7. Far Rolling Silhouette Hill
	_draw_hill_layer(w, h, 0, hill_far)

	# 8. Weeping Wind-Chime Willow on Left Ridge
	if state != null and state.get_companion_count("willow_chime") > 0:
		_draw_weeping_willow(w, h, hill_mid.darkened(0.28), acc_col)

	# 9. Middle Rolling Sheep Meadow Hill
	_draw_hill_layer(w, h, 1, hill_mid)

	# 10. Rustic Wooden Sheep Fence & Purring Barn Cat
	_draw_sheep_fence(w, h, hill_near)
	if state != null and state.get_companion_count("barn_cat") > 0:
		_draw_sleeping_cat(Vector2(w * 0.445, _hill_y(0.445, 1) * h - 38.0), moon_col)

	# 11. Animated Fluffy Counting Sheep Leaping Over the Fence!
	for sh in _sheep:
		_draw_sheep(w, h, sh, moon_col)

	# 12. Dream Brook & Glowing Origami Paper Boats
	if state != null and state.get_companion_count("dream_brook") > 0:
		_draw_dream_brook(w, h, moon_col, acc_col, clampi(1 + state.get_companion_count("dream_brook"), 1, _boats.size()))

	# 13. Foreground Dark Velvet Meadow Silhouette + Gently Swaying Tall Grass
	_draw_hill_layer(w, h, 2, hill_near)
	_draw_swaying_grass(w, h, hill_near.darkened(0.22))

	# 14. Glowing Lazy Fireflies
	var ff_cnt: int = state.get_companion_count("firefly_jar") if state != null else 0
	var vis_ff: int = 5 if ff_cnt == 0 else clampi(8 + ff_cnt * 3, 8, _fireflies.size())
	_draw_fireflies(w, h, vis_ff, moon_col)

	# 15. Attic Rain Mist Streaks (shown when Rain companion owned OR Rain audio slider > 0.35!)
	var rain_owned: int = state.get_companion_count("rain_window") if state != null else 0
	var rain_vol: float = GameSettings.get_channel_volume("rain")
	if (rain_owned > 0 or rain_vol > 0.35) and GameSettings.soft_particles:
		var rain_alpha: float = clampf(0.10 + float(rain_owned) * 0.03 + rain_vol * 0.14, 0.08, 0.28)
		_draw_soft_rain(w, h, rain_alpha, moon_col)

	# 16. Expanding Breath / Click Ripples, Dandelion Wishes & Floating Dew / Zzz Motes
	for rp in _ripples:
		var a_r: float = clampf(float(rp["life"]) / float(rp["max_life"]), 0.0, 1.0)
		var rc: Color = rp["col"]
		rc.a = a_r * a_r * 0.38
		draw_arc(rp["pos"], float(rp["r"]), 0.0, TAU, 48, rc, 1.8, true)

	for sd in _seeds:
		var a_s: float = clampf(float(sd["life"]) / float(sd["max_life"]), 0.0, 1.0)
		var sc_col := Color(moon_col.r, moon_col.g, moon_col.b, a_s * 0.65)
		var sp_pos: Vector2 = sd["pos"]
		draw_circle(sp_pos, 2.2, sc_col)
		draw_line(sp_pos, sp_pos + Vector2(-4.0, -7.0), Color(sc_col.r, sc_col.g, sc_col.b, a_s * 0.38), 1.0, true)
		draw_line(sp_pos, sp_pos + Vector2(3.0, -7.0), Color(sc_col.r, sc_col.g, sc_col.b, a_s * 0.38), 1.0, true)

	var fnt: Font = ThemeDB.fallback_font
	for fl in _floaters:
		var a_f: float = clampf(float(fl["life"]) / float(fl["max_life"]), 0.0, 1.0)
		var fc: Color = fl["col"]
		fc.a *= smoothstep(0.0, 0.25, a_f) * smoothstep(0.0, 0.15, 1.0 - a_f + 0.15)
		draw_string(fnt, fl["pos"], String(fl["text"]), HORIZONTAL_ALIGNMENT_CENTER, -1, int(fl["size"]), fc)


func _draw_breathing_moon(w: float, h: float, moon_col: Color, acc_col: Color) -> void:
	var mc := Vector2(w * 0.50, h * 0.25)
	var base_r: float = clampf(minf(w, h) * 0.056, 32.0, 58.0)

	# Concentric soft breathing halo rings synced to 4-7-8 cadence
	for ring_i in range(3):
		var spread: float = float(ring_i + 1) * (16.0 + breath_expand * 24.0)
		var r_ring: float = base_r + spread
		var alpha: float = (0.14 - float(ring_i) * 0.035) * (0.45 + 0.55 * breath_expand)
		draw_arc(mc, r_ring, 0.0, TAU, 64, Color(moon_col.r, moon_col.g, moon_col.b, alpha), 2.2 - float(ring_i) * 0.4, true)

	# Soft inner corona disc
	draw_circle(mc, base_r * (1.28 + breath_expand * 0.18), Color(moon_col.r, moon_col.g, moon_col.b, 0.10 + breath_expand * 0.06))

	# Luminous Crescent Moon (drawn cleanly with glowing full disc + twilight night-shadow bite)
	draw_circle(mc, base_r, moon_col)
	var bite_col: Color = _cur_pal.get("sky_mid", Color(0.075, 0.095, 0.195))
	draw_circle(mc + Vector2(base_r * 0.34, -base_r * 0.16), base_r * 0.84, bite_col)
	# Subtle golden crescent inner edge highlight
	draw_arc(mc, base_r * 0.99, PI * 0.62, PI * 1.62, 42, Color(1.0, 0.97, 0.88, 0.55), 2.0, true)

	# Calm Breathing Prompt & Rotating Bedtime Whisper right under the moon
	var fnt: Font = ThemeDB.fallback_font
	if GameSettings.show_breath_text and GameSettings.breathing_mode != 2:
		var cue_pos := Vector2(mc.x - 160.0, mc.y + base_r + 36.0)
		var cue_label: String = breath_cue_text if breath_sub_text.is_empty() else ("%s  %s" % [breath_cue_text, breath_sub_text])
		draw_string(fnt, cue_pos, cue_label, HORIZONTAL_ALIGNMENT_CENTER, 320.0, 17, Color(moon_col.r, moon_col.g, moon_col.b, 0.78))

	if _whisper_alpha > 0.02 and GameSettings.show_breath_text:
		var wh_pos := Vector2(mc.x - 260.0, mc.y + base_r + 62.0)
		var wh_text: String = String(SleepData.WHISPERS[_whisper_idx])
		draw_string(fnt, wh_pos, wh_text, HORIZONTAL_ALIGNMENT_CENTER, 520.0, 13, Color(acc_col.r, acc_col.g, acc_col.b, _whisper_alpha * 0.54))


func _draw_clouds(w: float, h: float, count: int, moon_col: Color) -> void:
	for i in range(mini(count, _clouds.size())):
		var cl: Dictionary = _clouds[i]
		var cx: float = float(cl["x"]) * w
		var cy: float = float(cl["y"]) * h + sin(_time * 0.35 + float(i)) * 5.0
		var cw: float = float(cl["w"]) * w
		var c_col := Color(moon_col.r * 0.88, moon_col.g * 0.88, moon_col.b * 0.95, float(cl["a"]))
		draw_circle(Vector2(cx - cw * 0.34, cy + 4.0), cw * 0.24, c_col)
		draw_circle(Vector2(cx, cy - 5.0), cw * 0.32, c_col)
		draw_circle(Vector2(cx + cw * 0.35, cy + 5.0), cw * 0.22, c_col)


func _draw_constellations(w: float, h: float, acc_col: Color, count: int) -> void:
	var groups := [
		[Vector2(0.14, 0.16), Vector2(0.19, 0.13), Vector2(0.24, 0.17), Vector2(0.29, 0.14), Vector2(0.26, 0.22)],
		[Vector2(0.74, 0.14), Vector2(0.80, 0.18), Vector2(0.86, 0.15), Vector2(0.83, 0.24), Vector2(0.76, 0.22)],
		[Vector2(0.32, 0.28), Vector2(0.36, 0.23), Vector2(0.41, 0.25), Vector2(0.38, 0.32)],
	]
	var pulse: float = 0.26 + 0.14 * sin(_time * 0.55)
	var line_c := Color(acc_col.r, acc_col.g, acc_col.b, pulse)
	var star_c := Color(1.0, 0.96, 0.86, 0.72)
	for g_i in range(mini(count, groups.size())):
		var pts: Array = groups[g_i]
		for p_i in range(pts.size()):
			var p0 := Vector2(float((pts[p_i] as Vector2).x) * w, float((pts[p_i] as Vector2).y) * h)
			draw_circle(p0, 2.6, star_c)
			if p_i + 1 < pts.size():
				var p1 := Vector2(float((pts[p_i + 1] as Vector2).x) * w, float((pts[p_i + 1] as Vector2).y) * h)
				draw_line(p0, p1, line_c, 1.2, true)


func _draw_dream_whale(center: Vector2, sc: float, acc_col: Color, moon_col: Color) -> void:
	var body_c := Color(acc_col.r, acc_col.g, acc_col.b, 0.22)
	var edge_c := Color(moon_col.r, moon_col.g, moon_col.b, 0.42)
	var tail_wag: float = sin(_time * 1.1) * sc * 0.18

	# Flowing celestial whale body silhouette (head right, fluke left)
	var poly := PackedVector2Array([
		center + Vector2(sc * 1.15, -sc * 0.05),
		center + Vector2(sc * 0.85, -sc * 0.44),
		center + Vector2(sc * 0.12, -sc * 0.48),
		center + Vector2(-sc * 0.65, -sc * 0.20 + tail_wag * 0.4),
		center + Vector2(-sc * 1.22, -sc * 0.04 + tail_wag),
		center + Vector2(-sc * 1.56, -sc * 0.42 + tail_wag),
		center + Vector2(-sc * 1.38, tail_wag),
		center + Vector2(-sc * 1.58, sc * 0.36 + tail_wag),
		center + Vector2(-sc * 1.15, sc * 0.12 + tail_wag),
		center + Vector2(-sc * 0.48, sc * 0.24 + tail_wag * 0.3),
		center + Vector2(sc * 0.35, sc * 0.38),
		center + Vector2(sc * 1.05, sc * 0.24),
	])
	draw_colored_polygon(poly, body_c)
	draw_polyline(poly, edge_c, 1.6, true)
	# Gentle pectoral fin & calm closed eye
	draw_circle(center + Vector2(sc * 0.68, -sc * 0.02), 2.5, edge_c)
	# Trailing stardust sparkles behind fluke
	for t_i in range(5):
		var tp := center + Vector2(-sc * (1.72 + float(t_i) * 0.34), tail_wag + sin(_time * 1.6 + float(t_i)) * 9.0)
		draw_circle(tp, 2.2 - float(t_i) * 0.3, Color(moon_col.r, moon_col.g, moon_col.b, 0.38 - float(t_i) * 0.06))


func _draw_astral_sandglass(w: float, h: float, moon_col: Color) -> void:
	for sp in _sandglass_particles:
		var px: float = float(sp["x"]) * w + sin(_time * 0.9 + float(sp["ph"])) * 6.0
		var py: float = float(sp["y"]) * h
		var fade: float = sin(clampf(float(sp["y"]) / 0.78, 0.0, 1.0) * PI)
		draw_circle(Vector2(px, py), 1.8, Color(moon_col.r, moon_col.g, moon_col.b, fade * 0.46))


func _draw_lanterns(w: float, h: float, count: int) -> void:
	for i in range(mini(count, _lanterns.size())):
		var ln: Dictionary = _lanterns[i]
		var lx: float = float(ln["x"]) * w + sin(_time * 0.65 + float(ln["ph"])) * 14.0
		var ly: float = float(ln["y"]) * h
		var sc: float = float(ln["sc"])
		var flick: float = 0.85 + 0.15 * sin(_time * 2.4 + float(ln["ph"]))
		draw_circle(Vector2(lx, ly), 18.0 * sc, Color(1.0, 0.72, 0.34, 0.14 * flick))
		var r := Rect2(lx - 6.0 * sc, ly - 8.5 * sc, 12.0 * sc, 16.0 * sc)
		draw_rect(r, Color(0.98, 0.74, 0.38, 0.84 * flick), true)
		draw_rect(Rect2(lx - 4.5 * sc, ly - 1.0 * sc, 9.0 * sc, 7.0 * sc), Color(1.0, 0.92, 0.68, 0.78 * flick), true)


func _draw_hill_layer(w: float, h: float, layer: int, col: Color) -> void:
	var segs: int = 36
	var pts := PackedVector2Array()
	pts.append(Vector2(0.0, h + 4.0))
	for i in range(segs + 1):
		var nx: float = float(i) / float(segs)
		pts.append(Vector2(nx * w, _hill_y(nx, layer) * h))
	pts.append(Vector2(w, h + 4.0))
	draw_colored_polygon(pts, col)


func _draw_weeping_willow(w: float, h: float, trunk_col: Color, acc_col: Color) -> void:
	var bx: float = w * 0.13
	var by: float = _hill_y(0.13, 1) * h + 12.0
	var top := Vector2(bx + 18.0, by - h * 0.22)
	draw_line(Vector2(bx, by), top, trunk_col, 14.0, true)
	draw_line(top, top + Vector2(56.0, -24.0), trunk_col, 7.0, true)
	draw_line(top, top + Vector2(-42.0, -18.0), trunk_col, 6.5, true)
	# Swaying willow leaf drapes
	var sway: float = sin(_time * 0.72) * 12.0
	for k in range(11):
		var ox: float = -58.0 + float(k) * 13.5
		var p0 := top + Vector2(ox, -20.0 + absf(ox) * 0.18)
		var len_d: float = 88.0 + sin(float(k) * 1.7) * 28.0
		var p1 := p0 + Vector2(sway * (0.7 + float(k % 3) * 0.2), len_d)
		draw_line(p0, p1, Color(trunk_col.r * 1.1, trunk_col.g * 1.2, trunk_col.b * 1.2, 0.85), 3.0, true)
	# Soft glowing wind chime hanging beneath the right willow bough
	var ch_top := top + Vector2(52.0, -18.0)
	var ch_bot := ch_top + Vector2(sway * 0.35, 22.0)
	draw_line(ch_top, ch_bot, Color(acc_col.r, acc_col.g, acc_col.b, 0.75), 2.0, true)
	draw_circle(ch_bot, 4.0, Color(acc_col.r, acc_col.g, acc_col.b, 0.55))


func _draw_sheep_fence(w: float, h: float, col: Color) -> void:
	var f_col: Color = col.lightened(0.18)
	var rim_c: Color = _cur_pal.get("moon_col", Color(0.98, 0.90, 0.70))
	rim_c.a = 0.28
	var fx1: float = w * 0.445
	var fx2: float = w * 0.555
	var fy1: float = _hill_y(0.445, 1) * h
	var fy2: float = _hill_y(0.555, 1) * h
	var post_h: float = 36.0
	# Two fence posts
	draw_rect(Rect2(fx1 - 5.0, fy1 - post_h, 10.0, post_h + 10.0), f_col, true)
	draw_rect(Rect2(fx2 - 5.0, fy2 - post_h, 10.0, post_h + 10.0), f_col, true)
	# Two weathered horizontal rails with soft moonlight top highlight
	draw_line(Vector2(fx1 - 12.0, fy1 - post_h + 8.0), Vector2(fx2 + 12.0, fy2 - post_h + 8.0), f_col, 6.0, true)
	draw_line(Vector2(fx1 - 12.0, fy1 - post_h + 6.0), Vector2(fx2 + 12.0, fy2 - post_h + 6.0), rim_c, 1.5, true)
	draw_line(Vector2(fx1 - 10.0, fy1 - post_h + 22.0), Vector2(fx2 + 10.0, fy2 - post_h + 22.0), f_col, 5.0, true)


func _draw_sleeping_cat(pos: Vector2, moon_col: Color) -> void:
	var breath: float = sin(_time * 1.45) * 1.4
	var fur := Color(0.76, 0.48, 0.28, 0.95)
	var fur_dark := Color(0.54, 0.32, 0.18, 0.95)
	# Curled warm body
	draw_circle(pos + Vector2(0.0, 2.0 - breath * 0.5), 11.5 + breath * 0.4, fur)
	# Sleeping head & tiny pointed ears
	draw_circle(pos + Vector2(8.0, -3.0), 7.2, fur)
	var ear_l := PackedVector2Array([pos + Vector2(4.0, -8.0), pos + Vector2(6.0, -15.0), pos + Vector2(9.0, -9.0)])
	var ear_r := PackedVector2Array([pos + Vector2(9.0, -9.0), pos + Vector2(12.5, -15.0), pos + Vector2(13.5, -8.0)])
	draw_colored_polygon(ear_l, fur_dark)
	draw_colored_polygon(ear_r, fur_dark)
	# Slow curling tail hanging down fence post
	var tail_sway: float = sin(_time * 1.1) * 4.0
	draw_line(pos + Vector2(-9.0, 6.0), pos + Vector2(-13.0 + tail_sway, 22.0), fur_dark, 3.6, true)
	# Happy closed sleeping eye arc
	draw_arc(pos + Vector2(10.0, -3.0), 2.5, 0.2, PI - 0.2, 8, Color(0.18, 0.11, 0.08), 1.3, true)
	# Subtle cozy aura around purring cat
	draw_circle(pos, 18.0, Color(moon_col.r, moon_col.g, moon_col.b, 0.06))


func _draw_sheep(w: float, h: float, sh: Dictionary, moon_col: Color) -> void:
	var nx: float = float(sh["x"])
	if nx < -0.10 or nx > 1.10:
		return
	var sc: float = float(sh["sc"])
	var ph: float = float(sh["ph"])
	var base_y: float = (_hill_y(clampf(nx, 0.0, 1.0), 1) + float(sh["lane_y"])) * h

	# Smooth parabolic leap arc centered over the wooden fence (nx = 0.50, span +-0.12)
	var fence_d: float = absf(nx - 0.50)
	var leap_y: float = 0.0
	var tilt: float = 0.0
	if fence_d < 0.12:
		var u_l: float = 1.0 - (fence_d / 0.12)
		leap_y = sin(u_l * PI * 0.5)
		leap_y = leap_y * leap_y * 62.0 * sc
		tilt = (nx - 0.50) * 3.2
	else:
		# Gentle drowsy walking bob
		leap_y = absf(sin(_time * 3.8 + ph)) * 4.5 * sc

	var p := Vector2(nx * w, base_y - 16.0 * sc - leap_y)
	var wool: Color = sh["tint"]
	var wool_sh: Color = wool.darkened(0.20)
	var face_c := Color(0.20, 0.18, 0.24)

	# Soft moonlight shadow beneath sheep on the grass
	var sh_alpha: float = clampf(0.24 - leap_y * 0.0022, 0.05, 0.24)
	draw_circle(Vector2(p.x, base_y + 2.0), 14.0 * sc, Color(0.02, 0.03, 0.06, sh_alpha))

	# 4 tiny legs (tuck smoothly during fence leap!)
	var leg_swing: float = sin(_time * 4.5 + ph) * 3.5 * sc if leap_y < 10.0 else 5.0 * sc
	draw_line(p + Vector2(-9.0 * sc, 6.0 * sc), p + Vector2(-10.0 * sc - leg_swing, 17.0 * sc - leap_y * 0.08), face_c, 2.8 * sc, true)
	draw_line(p + Vector2(-3.0 * sc, 7.0 * sc), p + Vector2(-3.0 * sc + leg_swing, 17.0 * sc - leap_y * 0.08), face_c, 2.8 * sc, true)
	draw_line(p + Vector2(5.0 * sc, 7.0 * sc), p + Vector2(5.0 * sc - leg_swing, 17.0 * sc - leap_y * 0.08), face_c, 2.8 * sc, true)
	draw_line(p + Vector2(10.0 * sc, 6.0 * sc), p + Vector2(11.0 * sc + leg_swing, 16.0 * sc - leap_y * 0.08), face_c, 2.8 * sc, true)

	# Fluffy scalloped storybook wool cloud body
	var puffs := [
		Vector2(-10.0, 2.0), Vector2(0.0, 4.0), Vector2(10.0, 2.0),
		Vector2(-7.0, -5.0), Vector2(4.0, -6.0), Vector2(-14.0, -2.0),
	]
	for pf in puffs:
		var rp: Vector2 = pf.rotated(tilt * 0.25) * sc
		draw_circle(p + rp + Vector2(0.0, 2.0 * sc), 9.2 * sc, wool_sh)
	for pf2 in puffs:
		var rp2: Vector2 = pf2.rotated(tilt * 0.25) * sc
		draw_circle(p + rp2, 8.8 * sc, wool)

	# Soft sleepy head facing right + floppy ear + top wool tuft
	var head := p + Vector2(16.0, -3.0).rotated(tilt * 0.3) * sc
	draw_circle(head, 7.0 * sc, face_c)
	draw_circle(head + Vector2(-4.0 * sc, -4.5 * sc), 4.6 * sc, wool)  # Forehead wool puff
	draw_circle(head + Vector2(-5.5 * sc, 1.5 * sc), 3.0 * sc, face_c.lightened(0.08))  # Floppy ear
	# Peaceful closed crescent sleeping eye
	draw_arc(head + Vector2(2.2 * sc, -0.5 * sc), 2.3 * sc, 0.15, PI - 0.15, 8, moon_col, 1.4, true)


func _draw_dream_brook(w: float, h: float, moon_col: Color, acc_col: Color, boat_count: int) -> void:
	# Shimmering moonlit ribbon creek winding softly along the foreground valley
	var segs: int = 32
	var top_pts := PackedVector2Array()
	var bot_pts := PackedVector2Array()
	for i in range(segs + 1):
		var nx: float = float(i) / float(segs)
		var cy: float = (_hill_y(nx, 2) - 0.032) * h
		var half_h: float = 11.0 + sin(nx * PI) * 8.0
		top_pts.append(Vector2(nx * w, cy - half_h))
		bot_pts.append(Vector2(nx * w, cy + half_h))
	bot_pts.reverse()
	var poly := PackedVector2Array()
	poly.append_array(top_pts)
	poly.append_array(bot_pts)
	draw_colored_polygon(poly, Color(0.11, 0.16, 0.28, 0.72))

	# Gentle shimmering moonlight ripples along the water
	for r_i in range(10):
		var rx: float = fmod(float(r_i) * 0.11 + _time * 0.015, 1.0)
		var ry: float = (_hill_y(rx, 2) - 0.032) * h + sin(_time * 1.4 + float(r_i)) * 3.0
		var r_a: float = 0.22 + 0.14 * sin(_time * 1.8 + float(r_i) * 1.3)
		draw_line(Vector2(rx * w - 14.0, ry), Vector2(rx * w + 14.0, ry), Color(moon_col.r, moon_col.g, moon_col.b, r_a), 1.6, true)

	# Tiny glowing Origami Paper Boats gliding peacefully downstream
	for b_i in range(mini(boat_count, _boats.size())):
		var bt: Dictionary = _boats[b_i]
		var bx: float = float(bt["x"]) * w
		var by: float = (_hill_y(clampf(float(bt["x"]), 0.0, 1.0), 2) - 0.034) * h + sin(_time * 2.0 + float(bt["ph"])) * 2.5
		draw_circle(Vector2(bx, by - 4.0), 14.0, Color(acc_col.r, acc_col.g, acc_col.b, 0.18))
		var hull := PackedVector2Array([Vector2(bx - 12.0, by), Vector2(bx + 12.0, by), Vector2(bx + 8.0, by + 5.0), Vector2(bx - 8.0, by + 5.0)])
		var sail := PackedVector2Array([Vector2(bx - 5.0, by), Vector2(bx, by - 11.0), Vector2(bx + 6.0, by)])
		draw_colored_polygon(hull, Color(0.96, 0.91, 0.80, 0.90))
		draw_colored_polygon(sail, Color(1.0, 0.95, 0.85, 0.92))


func _draw_swaying_grass(w: float, h: float, col: Color) -> void:
	for i in range(44):
		var nx: float = (float(i) + 0.5) / 44.0
		var bx: float = nx * w
		var by: float = _hill_y(nx, 2) * h + 4.0
		var sway: float = sin(_time * 1.05 + nx * 9.0) * 6.5
		var gh: float = 16.0 + fmod(float(i * 17), 18.0)
		draw_line(Vector2(bx, by + 6.0), Vector2(bx + sway, by - gh), col, 2.2, true)


func _draw_fireflies(w: float, h: float, count: int, moon_col: Color) -> void:
	for i in range(mini(count, _fireflies.size())):
		var ff: Dictionary = _fireflies[i]
		var ph: float = float(ff["ph"])
		var spd: float = float(ff["spd"])
		var fx: float = float(ff["x"]) * w + sin(_time * spd + ph) * 26.0
		var fy: float = float(ff["y"]) * h + sin(_time * spd * 1.8 + ph * 1.4) * 14.0
		var glow: float = 0.25 + 0.75 * pow(0.5 + 0.5 * sin(_time * 1.6 + ph * 2.1), 2.0)
		var r: float = float(ff["rad"])
		draw_circle(Vector2(fx, fy), r * 3.4, Color(moon_col.r, moon_col.g * 0.92, 0.45, glow * 0.16))
		draw_circle(Vector2(fx, fy), r * 0.85, Color(1.0, 0.94, 0.65, glow * 0.88))


func _draw_soft_rain(w: float, h: float, alpha: float, moon_col: Color) -> void:
	var c := Color(moon_col.r * 0.82, moon_col.g * 0.88, 1.0, alpha)
	for rn in _rain:
		var p0 := Vector2(float(rn["x"]) * w, float(rn["y"]) * h)
		var l: float = float(rn["len"])
		draw_line(p0, p0 + Vector2(-l * 0.14, l), c, 1.1, true)
