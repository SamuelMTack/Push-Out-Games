class_name ShadowStage
extends Control
## Living Storybook Stage for My Shadow & Me (4K Crisp Vector & Shader Art).
## Renders the sunlit room, YOU and YOUR LIVING SHADOW aging side by side across
## 6 life chapters, all 8 shadow-puppet forms, tossed dusk treats, direct petting,
## Rhythm Training rings, Firefly Tag mini-game, and Mirror Dance choreography!

signal shadow_petted(world_pos: Vector2)
signal training_finished(hits: int)
signal firefly_game_finished(score: int)
signal mirror_game_finished(score: int)
signal activity_status_changed(status_text: String)

enum Mode { NORMAL, TRAINING, FIREFLY, MIRROR }

var state: ShadowState = null
var mode: int = Mode.NORMAL

var _atmo_rect: ColorRect
var _atmo_mat: ShaderMaterial

var _time: float = 0.0
var _nap_blend: float = 0.0
var _height_cur: float = 0.66
var _squish_t: float = 0.0
var _happy_t: float = 0.0
var _chomp_t: float = 0.0
var _blink_t: float = 0.0
var _next_blink: float = 3.2
var _pose_bounce: float = 0.0
var _cur_dance_pose: int = -1   # 0=Wave, 1=Bunny, 2=Spin, 3=Bow

# Tossed treats, hearts, sparkles, dust motes, speech bubble
var _treats_flying: Array[Dictionary] = []
var _floaters: Array[Dictionary] = []
var _dust: Array[Dictionary] = []
var _bubble_text: String = ""
var _bubble_t: float = 0.0

# Training mini-challenge state (3 soothing rhythm rings!)
var _train_rings: Array[Dictionary] = []
var _train_hits: int = 0
var _train_spawned: int = 0
var _train_next_t: float = 0.0

# Firefly Tag mini-game state
var _fireflies: Array[Dictionary] = []
var _ff_timer: float = 0.0
var _ff_score: int = 0
var _ff_lunge_offset := Vector2.ZERO
var _ff_lunge_target := Vector2.ZERO

# Mirror Dance mini-game state
var _mirror_seq: Array[int] = []
var _mirror_step: int = 0
var _mirror_showing: bool = false
var _mirror_show_t: float = 0.0
var _mirror_score: int = 0
var _mirror_input_idx: int = 0
var _mirror_btn_rects: Array[Rect2] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	for _i in range(36):
		_dust.append({
			"x": randf_range(0.18, 0.88),
			"y": randf_range(0.14, 0.86),
			"ph": randf_range(0.0, TAU),
			"r": randf_range(1.4, 3.0),
			"spd": randf_range(0.005, 0.012),
		})

	_atmo_mat = ShaderMaterial.new()
	_atmo_mat.shader = load("res://shaders/sunroom_bg.gdshader")
	_atmo_rect = ColorRect.new()
	_atmo_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_atmo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_atmo_rect.material = _atmo_mat
	add_child(_atmo_rect)


func show_shadow_bubble(text: String, duration: float = 4.2) -> void:
	_bubble_text = text
	_bubble_t = duration


func trigger_happy_bounce() -> void:
	_happy_t = 1.6
	_squish_t = 0.45
	_pose_bounce = 1.0


func spawn_floater(pos: Vector2, txt: String, col: Color, sz: int = 16) -> void:
	if _floaters.size() > 38:
		_floaters.pop_front()
	_floaters.append({
		"pos": pos,
		"vel": Vector2(randf_range(-12.0, 12.0), randf_range(-34.0, -20.0)),
		"text": txt,
		"col": col,
		"size": sz,
		"life": 1.9,
		"max_life": 1.9,
	})


func toss_treat(treat: Dictionary) -> void:
	var start_p := Vector2(size.x * 0.34, size.y * 0.62)
	var end_p: Vector2 = _get_shadow_head_pos()
	_treats_flying.append({
		"start": start_p,
		"end": end_p,
		"t": 0.0,
		"dur": 0.58,
		"col": treat["col"],
		"name": String(treat["name"]),
	})
	SfxPlayer.play("toss_treat", randf_range(0.95, 1.06), 0.72)


func start_training() -> void:
	if mode != Mode.NORMAL:
		return
	mode = Mode.TRAINING
	_train_rings.clear()
	_train_hits = 0
	_train_spawned = 0
	_train_next_t = 0.45
	show_shadow_bubble("Watch the golden rings! Tap or press Space as each one touches me!", 4.5)
	activity_status_changed.emit("Training: Tap or press Space as each golden ring meets your shadow (0/3)")


func start_firefly_game() -> void:
	if mode != Mode.NORMAL:
		return
	mode = Mode.FIREFLY
	_fireflies.clear()
	_ff_timer = 16.0
	_ff_score = 0
	_ff_lunge_offset = Vector2.ZERO
	_ff_lunge_target = Vector2.ZERO
	for _k in range(5):
		_spawn_game_firefly()
	show_shadow_bubble("Firefly Tag! Click the glowing fireflies so I can leap and catch them!", 4.0)
	activity_status_changed.emit("Firefly Tag · Caught: 0 · Time: 16s")


func start_mirror_game() -> void:
	if mode != Mode.NORMAL:
		return
	mode = Mode.MIRROR
	_mirror_seq.clear()
	for _k in range(4):
		_mirror_seq.append(randi_range(0, 3))
	_mirror_step = 0
	_mirror_showing = true
	_mirror_show_t = 0.75
	_mirror_score = 0
	_mirror_input_idx = 0
	_cur_dance_pose = -1
	show_shadow_bubble("Watch my 4 little poses, then mirror them back to me!", 3.8)
	activity_status_changed.emit("Mirror Dance: Watch your shadow's 4 poses...")


func _spawn_game_firefly() -> void:
	_fireflies.append({
		"pos": Vector2(randf_range(size.x * 0.24, size.x * 0.84), randf_range(size.y * 0.34, size.y * 0.78)),
		"vel": Vector2(randf_range(-58.0, 58.0), randf_range(-42.0, 42.0)),
		"ph": randf_range(0.0, TAU),
		"r": randf_range(10.0, 14.0),
	})


func _get_human_foot_pos() -> Vector2:
	return Vector2(size.x * 0.37, size.y * 0.78)


func _get_shadow_center_pos() -> Vector2:
	var foot: Vector2 = _get_human_foot_pos()
	var ang: float = state.sun_angle if state != null else 0.28
	var stretch_x: float = lerpf(115.0, 225.0, (ang + 1.0) * 0.5)
	return Vector2(foot.x + stretch_x, foot.y - 46.0 * _height_cur) + _ff_lunge_offset


func _get_shadow_head_pos() -> Vector2:
	var sc: Vector2 = _get_shadow_center_pos()
	return sc + Vector2(0.0, -42.0 * _height_cur)


func handle_training_tap() -> void:
	if mode != Mode.TRAINING:
		return
	var best_i: int = -1
	var best_err: float = 999.0
	for i in range(_train_rings.size()):
		var rg: Dictionary = _train_rings[i]
		var err: float = absf(float(rg["r"]) - float(rg["target_r"]))
		if err < best_err:
			best_err = err
			best_i = i
	if best_i >= 0 and best_err < 38.0:
		_train_rings.remove_at(best_i)
		_train_hits += 1
		trigger_happy_bounce()
		SfxPlayer.play("train_hit", 0.96 + float(_train_hits) * 0.12, 0.80)
		var word: String = "Perfect Harmony!" if best_err < 16.0 else "Lovely!"
		spawn_floater(_get_shadow_head_pos() + Vector2(0.0, -24.0), word, Color(1.0, 0.90, 0.56), 17)
		activity_status_changed.emit("Training: %d / 3 in rhythm!" % _train_hits)
	else:
		spawn_floater(_get_shadow_head_pos() + Vector2(0.0, -18.0), "Almost!", Color(0.84, 0.80, 0.76), 14)


func handle_mirror_pose_input(pose_idx: int) -> void:
	if mode != Mode.MIRROR or _mirror_showing:
		return
	_cur_dance_pose = pose_idx
	_pose_bounce = 1.0
	var expected: int = _mirror_seq[_mirror_input_idx]
	if pose_idx == expected:
		_mirror_score += 2
		SfxPlayer.play("mirror_step", 0.90 + float(pose_idx) * 0.14, 0.78)
		spawn_floater(_get_shadow_head_pos() + Vector2(0.0, -24.0), "♥ Sync!", Color(1.0, 0.88, 0.56), 16)
	else:
		SfxPlayer.play("ui_soft", 0.78, 0.60)
		spawn_floater(_get_shadow_head_pos() + Vector2(0.0, -24.0), "Giggle!", Color(0.84, 0.76, 0.92), 15)
	_mirror_input_idx += 1
	if _mirror_input_idx >= _mirror_seq.size():
		mode = Mode.NORMAL
		_cur_dance_pose = -1
		trigger_happy_bounce()
		activity_status_changed.emit("")
		mirror_game_finished.emit(_mirror_score)
	else:
		activity_status_changed.emit("Mirror Dance: Match step %d of %d!" % [_mirror_input_idx + 1, _mirror_seq.size()])


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if mode == Mode.TRAINING:
				handle_training_tap()
				accept_event()
				return
			elif mode == Mode.FIREFLY:
				var hit_any: bool = false
				for f_i in range(_fireflies.size() - 1, -1, -1):
					var ff: Dictionary = _fireflies[f_i]
					if mb.position.distance_to(ff["pos"]) <= float(ff["r"]) + 28.0:
						var catch_p: Vector2 = ff["pos"]
						_fireflies.remove_at(f_i)
						_ff_score += 1
						_ff_lunge_target = (catch_p - _get_shadow_center_pos() + _ff_lunge_offset).clamp(Vector2(-150, -110), Vector2(180, 70))
						_squish_t = 0.4
						SfxPlayer.play("firefly_catch", 0.92 + float(_ff_score % 5) * 0.08, 0.78)
						spawn_floater(catch_p, "✦ +1", Color(1.0, 0.92, 0.48), 16)
						_spawn_game_firefly()
						hit_any = true
						break
				if hit_any:
					activity_status_changed.emit("Firefly Tag · Caught: %d · Time: %ds" % [_ff_score, int(ceilf(_ff_timer))])
				accept_event()
				return
			elif mode == Mode.MIRROR and not _mirror_showing:
				for b_i in range(_mirror_btn_rects.size()):
					if _mirror_btn_rects[b_i].has_point(mb.position):
						handle_mirror_pose_input(b_i)
						accept_event()
						return
			elif mode == Mode.NORMAL:
				# Direct tactile petting of your shadow!
				var sc_p: Vector2 = _get_shadow_center_pos()
				if mb.position.distance_to(sc_p) <= 95.0:
					_squish_t = 0.55
					_happy_t = 1.6
					SfxPlayer.play("pet_giggle", randf_range(0.94, 1.08), 0.75)
					spawn_floater(mb.position + Vector2(0.0, -16.0), "♥", Color(1.0, 0.78, 0.64), 19)
					shadow_petted.emit(mb.position)
					accept_event()


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_time += dt

	if state != null:
		var st: Dictionary = state.get_stage()
		_height_cur = lerpf(_height_cur, float(st["height_scale"]), minf(1.0, dt * 2.5))
		_nap_blend = lerpf(_nap_blend, 1.0 if state.is_napping else 0.0, minf(1.0, dt * 2.4))
		var stage_warm: float = float(state.get_stage_idx()) / float(ShadowData.LIFE_STAGES.size() - 1)
		_atmo_mat.set_shader_parameter("sun_angle", state.sun_angle)
		_atmo_mat.set_shader_parameter("nap_dim", _nap_blend)
		_atmo_mat.set_shader_parameter("stage_warmth", stage_warm)

	if _squish_t > 0.0:
		_squish_t = maxf(0.0, _squish_t - dt * 1.6)
	if _happy_t > 0.0:
		_happy_t = maxf(0.0, _happy_t - dt)
	if _chomp_t > 0.0:
		_chomp_t = maxf(0.0, _chomp_t - dt * 2.2)
	if _pose_bounce > 0.0:
		_pose_bounce = maxf(0.0, _pose_bounce - dt * 2.4)
	if _bubble_t > 0.0:
		_bubble_t = maxf(0.0, _bubble_t - dt)

	# Natural eye blinking
	_next_blink -= dt
	if _next_blink <= 0.0:
		_blink_t = 0.16
		_next_blink = randf_range(2.6, 5.4)
	if _blink_t > 0.0:
		_blink_t = maxf(0.0, _blink_t - dt)

	# Update tossed shadow treats
	var ti: int = _treats_flying.size() - 1
	while ti >= 0:
		var tr: Dictionary = _treats_flying[ti]
		tr["t"] = float(tr["t"]) + dt
		if float(tr["t"]) >= float(tr["dur"]):
			_treats_flying.remove_at(ti)
			_chomp_t = 0.85
			_happy_t = 1.8
			_squish_t = 0.5
			SfxPlayer.play("chomp", randf_range(0.95, 1.08), 0.78)
			spawn_floater(_get_shadow_head_pos() + Vector2(0.0, -24.0), "Yum! ♥", Color(1.0, 0.88, 0.54), 17)
		ti -= 1

	# Update Training Rhythm Rings
	if mode == Mode.TRAINING:
		if _train_spawned < 3:
			_train_next_t -= dt
			if _train_next_t <= 0.0:
				_train_spawned += 1
				_train_next_t = 1.65
				_train_rings.append({"r": 165.0, "target_r": 58.0, "spd": 76.0})
		for ri in range(_train_rings.size() - 1, -1, -1):
			var rg: Dictionary = _train_rings[ri]
			rg["r"] = float(rg["r"]) - float(rg["spd"]) * dt
			if float(rg["r"]) < 20.0:
				_train_rings.remove_at(ri)
		if _train_spawned >= 3 and _train_rings.is_empty():
			mode = Mode.NORMAL
			activity_status_changed.emit("")
			training_finished.emit(_train_hits)

	# Update Firefly Tag Mini-Game
	if mode == Mode.FIREFLY:
		_ff_timer -= dt
		_ff_lunge_offset = _ff_lunge_offset.lerp(_ff_lunge_target, minf(1.0, dt * 9.0))
		_ff_lunge_target = _ff_lunge_target.lerp(Vector2.ZERO, minf(1.0, dt * 2.5))
		for ff in _fireflies:
			var fp: Vector2 = ff["pos"]
			var fv: Vector2 = ff["vel"]
			fp += fv * dt
			fp.y += sin(_time * 3.0 + float(ff["ph"])) * 18.0 * dt
			if fp.x < size.x * 0.16 or fp.x > size.x * 0.88:
				fv.x = -fv.x
			if fp.y < size.y * 0.24 or fp.y > size.y * 0.82:
				fv.y = -fv.y
			ff["pos"] = fp
			ff["vel"] = fv
		activity_status_changed.emit("Firefly Tag · Caught: %d · Time: %ds" % [_ff_score, maxi(0, int(ceilf(_ff_timer)))])
		if _ff_timer <= 0.0:
			mode = Mode.NORMAL
			_fireflies.clear()
			_ff_lunge_target = Vector2.ZERO
			activity_status_changed.emit("")
			firefly_game_finished.emit(_ff_score)
	else:
		_ff_lunge_offset = _ff_lunge_offset.lerp(Vector2.ZERO, minf(1.0, dt * 6.0))

	# Update Mirror Dance sequence playback
	if mode == Mode.MIRROR and _mirror_showing:
		_mirror_show_t -= dt
		if _mirror_show_t <= 0.0:
			if _mirror_step < _mirror_seq.size():
				_cur_dance_pose = _mirror_seq[_mirror_step]
				_pose_bounce = 1.0
				SfxPlayer.play("mirror_step", 0.90 + float(_cur_dance_pose) * 0.14, 0.70)
				_mirror_step += 1
				_mirror_show_t = 0.92
			else:
				_mirror_showing = false
				_cur_dance_pose = -1
				activity_status_changed.emit("Mirror Dance: Your turn! Click the 4 matching pose buttons below (or Arrow keys).")

	# Drifting dust motes & floating hearts
	for d in _dust:
		d["x"] = float(d["x"]) + float(d["spd"]) * dt
		d["y"] = float(d["y"]) - float(d["spd"]) * 0.35 * dt
		if float(d["x"]) > 0.92 or float(d["y"]) < 0.12:
			d["x"] = randf_range(0.16, 0.55)
			d["y"] = randf_range(0.26, 0.82)

	var fi: int = _floaters.size() - 1
	while fi >= 0:
		var fl: Dictionary = _floaters[fi]
		fl["life"] = float(fl["life"]) - dt
		if float(fl["life"]) <= 0.0:
			_floaters.remove_at(fi)
		else:
			fl["pos"] = (fl["pos"] as Vector2) + (fl["vel"] as Vector2) * dt
		fi -= 1

	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 20.0 or h < 20.0 or state == null:
		return

	var st: Dictionary = state.get_stage()
	var st_idx: int = state.get_stage_idx()

	# 1. Warm Sunlit Bedroom / Attic Floorboards & Tall Arched Window
	_draw_sunroom(w, h, st_idx)

	# 2. Sunbeam Light Patch on the Honey-Oak Floor
	var foot: Vector2 = _get_human_foot_pos()
	var beam_cx: float = w * (0.48 + state.sun_angle * 0.12)
	var sun_patch := PackedVector2Array([
		Vector2(beam_cx - w * 0.20, h * 0.66), Vector2(beam_cx + w * 0.22, h * 0.66),
		Vector2(beam_cx + w * 0.30, h * 0.94), Vector2(beam_cx - w * 0.26, h * 0.94),
	])
	var patch_c: Color = Color(1.0, 0.90, 0.64, 0.30).lerp(Color(0.55, 0.65, 0.92, 0.16), _nap_blend)
	draw_colored_polygon(sun_patch, patch_c)

	# 3. YOU (Aging gently from Child -> Youth -> Adult -> Midlife -> Golden Years -> Elder!)
	_draw_human_companion(foot, _height_cur, st_idx)

	# 4. YOUR LIVING SHADOW (Connected gently to you, aging & star-dusted with all 8 puppet forms!)
	_draw_living_shadow(foot, _get_shadow_center_pos(), _height_cur, st, st_idx)

	# 5. Tossed Shadow Treats arcing gracefully through the air
	for tr in _treats_flying:
		var u: float = clampf(float(tr["t"]) / float(tr["dur"]), 0.0, 1.0)
		var p_lin: Vector2 = (tr["start"] as Vector2).lerp(tr["end"] as Vector2, u)
		p_lin.y -= sin(u * PI) * 95.0
		var tc: Color = tr["col"]
		draw_circle(p_lin, 13.0, Color(tc.r, tc.g, tc.b, 0.28))
		draw_circle(p_lin, 6.5, tc)

	# 6. Training Rhythm Rings (if active)
	if mode == Mode.TRAINING:
		var sc_c: Vector2 = _get_shadow_center_pos()
		draw_arc(sc_c, 58.0, 0.0, TAU, 48, Color(1.0, 0.90, 0.56, 0.42), 3.0, true)
		for rg in _train_rings:
			var rad: float = float(rg["r"])
			var near: float = 1.0 - clampf(absf(rad - 58.0) / 36.0, 0.0, 1.0)
			var rc: Color = Color(0.95, 0.85, 0.58, 0.80).lerp(Color(0.62, 0.96, 0.76, 0.96), near)
			draw_arc(sc_c, rad, 0.0, TAU, 56, rc, 3.2 + near * 2.2, true)

	# 7. Firefly Tag glowing targets
	if mode == Mode.FIREFLY:
		for ff in _fireflies:
			var fp: Vector2 = ff["pos"]
			var g: float = 0.72 + 0.28 * sin(_time * 5.0 + float(ff["ph"]))
			draw_circle(fp, float(ff["r"]) * 2.1, Color(1.0, 0.88, 0.36, 0.22 * g))
			draw_circle(fp, float(ff["r"]) * 0.65, Color(1.0, 0.96, 0.68, 0.95 * g))

	# 8. Mirror Dance On-Canvas Pose Buttons (when it's the player's turn!)
	if mode == Mode.MIRROR and not _mirror_showing:
		_draw_mirror_buttons(w, h)

	# 9. Drifting Sunbeam Dust Motes & Floating Hearts/Sparkles
	for d in _dust:
		var da: float = (0.28 + 0.18 * sin(_time * 1.4 + float(d["ph"]))) * (1.0 - _nap_blend * 0.45)
		draw_circle(Vector2(float(d["x"]) * w, float(d["y"]) * h), float(d["r"]), Color(1.0, 0.93, 0.76, da))

	var fnt: Font = ThemeDB.fallback_font
	for fl in _floaters:
		var a_f: float = clampf(float(fl["life"]) / float(fl["max_life"]), 0.0, 1.0)
		var fc: Color = fl["col"]
		fc.a *= smoothstep(0.0, 0.28, a_f)
		draw_string(fnt, fl["pos"], String(fl["text"]), HORIZONTAL_ALIGNMENT_CENTER, -1, int(fl["size"]), fc)

	# 10. Soft Storybook Speech Bubble above Your Shadow
	if _bubble_t > 0.0 and not _bubble_text.is_empty():
		var ba: float = clampf(_bubble_t / 0.6, 0.0, 1.0)
		var bp: Vector2 = _get_shadow_head_pos() + Vector2(0.0, -56.0)
		var max_w: float = minf(380.0, w * 0.45)
		var tw: float = clampf(fnt.get_string_size(_bubble_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 28.0, 140.0, max_w)
		var bx: float = clampf(bp.x - tw * 0.5, 16.0, w - tw - 16.0)
		var by: float = maxf(76.0, bp.y - 34.0)
		draw_rect(Rect2(bx, by, tw, 36.0), Color(0.11, 0.10, 0.17, 0.90 * ba), true)
		draw_rect(Rect2(bx, by, tw, 36.0), Color(0.96, 0.85, 0.56, 0.65 * ba), false, 1.5)
		draw_string(fnt, Vector2(bx + 12.0, by + 23.0), _bubble_text, HORIZONTAL_ALIGNMENT_CENTER, tw - 24.0, 13, Color(0.98, 0.95, 0.88, ba))


func _draw_sunroom(w: float, h: float, st_idx: int) -> void:
	var floor_y: float = h * 0.66
	var wall_day := Color(0.93, 0.87, 0.77)
	var wall_nap := Color(0.18, 0.19, 0.30)
	var wall_c: Color = wall_day.lerp(wall_nap, _nap_blend)
	draw_rect(Rect2(0.0, 0.0, w, floor_y), wall_c, true)
	draw_rect(Rect2(0.0, floor_y - 12.0, w, 14.0), wall_c.darkened(0.15), true)

	# Tall sunlit cottage window on the left-center back wall
	var wr := Rect2(w * 0.14, h * 0.14, w * 0.24, h * 0.36)
	var sky_day := Color(0.98, 0.84, 0.58) if st_idx >= 3 else Color(0.74, 0.86, 0.96)
	var sky_nap := Color(0.08, 0.11, 0.24)
	draw_rect(wr, sky_day.lerp(sky_nap, _nap_blend), true)
	# Soft drifting clouds or twinkling night stars visible outside the window
	if _nap_blend > 0.35:
		for s_k in range(10):
			var sx: float = wr.position.x + fmod(float(s_k * 37 + 13), 100.0) * 0.009 * wr.size.x + 12.0
			var sy: float = wr.position.y + fmod(float(s_k * 53 + 7), 100.0) * 0.007 * wr.size.y + 12.0
			draw_circle(Vector2(sx, sy), 2.0, Color(1.0, 0.95, 0.78, _nap_blend * 0.85))
	else:
		var cl_x: float = wr.position.x + fmod(_time * 7.0, wr.size.x + 60.0) - 30.0
		draw_circle(Vector2(cl_x, wr.position.y + wr.size.y * 0.35), 22.0, Color(1.0, 0.98, 0.94, 0.65))
		draw_circle(Vector2(cl_x + 20.0, wr.position.y + wr.size.y * 0.37), 16.0, Color(1.0, 0.98, 0.94, 0.65))
	draw_rect(wr, Color(0.96, 0.93, 0.88).lerp(Color(0.32, 0.33, 0.44), _nap_blend), false, 9.0)
	draw_line(Vector2(wr.position.x + wr.size.x * 0.5, wr.position.y), Vector2(wr.position.x + wr.size.x * 0.5, wr.end.y), Color(0.96, 0.93, 0.88).lerp(Color(0.32, 0.33, 0.44), _nap_blend), 5.0)
	draw_line(Vector2(wr.position.x, wr.position.y + wr.size.y * 0.52), Vector2(wr.end.x, wr.position.y + wr.size.y * 0.52), Color(0.96, 0.93, 0.88).lerp(Color(0.32, 0.33, 0.44), _nap_blend), 5.0)
	draw_rect(Rect2(wr.position.x - 10.0, wr.end.y, wr.size.x + 20.0, 11.0), Color(0.76, 0.60, 0.42).lerp(Color(0.28, 0.25, 0.32), _nap_blend), true)

	# Subtle wall keepsakes that evolve across your shared life chapters!
	var shelf_x: float = w * 0.64
	var shelf_y: float = h * 0.35
	draw_rect(Rect2(shelf_x, shelf_y, w * 0.22, 10.0), Color(0.68, 0.52, 0.36).lerp(Color(0.28, 0.26, 0.34), _nap_blend), true)
	if st_idx == 0:
		# Childhood colorful wooden blocks & paper star on shelf
		draw_rect(Rect2(shelf_x + 20, shelf_y - 24, 24, 24), Color(0.86, 0.46, 0.38), true)
		draw_rect(Rect2(shelf_x + 48, shelf_y - 20, 20, 20), Color(0.46, 0.68, 0.78), true)
	elif st_idx == 1:
		# Youth stack of storybooks & cassette radio
		draw_rect(Rect2(shelf_x + 18, shelf_y - 32, 14, 32), Color(0.32, 0.48, 0.66), true)
		draw_rect(Rect2(shelf_x + 34, shelf_y - 28, 12, 28), Color(0.78, 0.42, 0.36), true)
		draw_rect(Rect2(shelf_x + 56, shelf_y - 22, 42, 22), Color(0.28, 0.30, 0.36), true)
	else:
		# Adult / Golden Years framed memories + warm glowing hearth lantern!
		draw_rect(Rect2(shelf_x + 18, shelf_y - 36, 30, 36), Color(0.55, 0.40, 0.26), true)
		draw_rect(Rect2(shelf_x + 22, shelf_y - 32, 22, 28), Color(0.95, 0.89, 0.78), true)
		draw_rect(Rect2(shelf_x + 62, shelf_y - 28, 22, 28), Color(0.44, 0.32, 0.22), true)
		draw_circle(Vector2(shelf_x + 73, shelf_y - 14), 16.0, Color(1.0, 0.78, 0.38, 0.24))
		draw_circle(Vector2(shelf_x + 73, shelf_y - 14), 5.0, Color(1.0, 0.90, 0.56, 0.92))

	# Honey-oak floorboards & cozy round braided rug
	var fl_c: Color = Color(0.74, 0.57, 0.39).lerp(Color(0.21, 0.19, 0.26), _nap_blend)
	draw_rect(Rect2(0.0, floor_y, w, h - floor_y), fl_c, true)
	for p_i in range(9):
		var py: float = floor_y + float(p_i) * ((h - floor_y) / 8.0)
		draw_line(Vector2(0.0, py), Vector2(w, py), fl_c.darkened(0.15), 1.4, true)
	# Woven oval rug under you & your shadow
	var rug_c := Vector2(w * 0.48, h * 0.81)
	draw_set_transform(rug_c, 0.0, Vector2(1.0, 0.36))
	draw_circle(Vector2.ZERO, minf(w * 0.34, 340.0), Color(0.84, 0.78, 0.69, 0.82).lerp(Color(0.28, 0.26, 0.34, 0.82), _nap_blend))
	draw_arc(Vector2.ZERO, minf(w * 0.31, 310.0), 0.0, TAU, 48, Color(0.68, 0.56, 0.44, 0.48), 3.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_human_companion(foot: Vector2, h_sc: float, st_idx: int) -> void:
	# Softly backlit warm silhouette of YOU growing up from age 6 -> 80+!
	var body_c: Color = Color(0.26, 0.22, 0.26).lerp(Color(0.16, 0.16, 0.24), _nap_blend)
	var coat_c: Color = Color(0.56, 0.38, 0.32).lerp(Color(0.32, 0.36, 0.46), float(st_idx) * 0.14)
	var hair_c: Color = Color(0.24, 0.18, 0.16).lerp(Color(0.86, 0.87, 0.90), clampf((float(st_idx) - 3.0) * 0.5, 0.0, 1.0))
	var breath: float = sin(_time * 1.8) * 2.2
	var sit_drop: float = _nap_blend * 42.0 * h_sc
	var body_h: float = 115.0 * h_sc

	# Legs
	if _nap_blend < 0.7:
		draw_line(foot + Vector2(-9.0 * h_sc, -38.0 * h_sc), foot + Vector2(-10.0 * h_sc, 0.0), body_c, 9.0 * h_sc, true)
		draw_line(foot + Vector2(9.0 * h_sc, -38.0 * h_sc), foot + Vector2(10.0 * h_sc, 0.0), body_c, 9.0 * h_sc, true)
	else:
		# Sitting cozy cross-legged while napping together
		draw_line(foot + Vector2(-16.0 * h_sc, -6.0), foot + Vector2(16.0 * h_sc, -6.0), body_c, 12.0 * h_sc, true)

	# Torso / cozy sweater or coat
	var torso_top := foot + Vector2(0.0, -body_h + sit_drop + breath)
	var torso_bot := foot + Vector2(0.0, -34.0 * h_sc + sit_drop)
	var coat := PackedVector2Array([
		torso_top + Vector2(-15.0 * h_sc, 6.0),
		torso_top + Vector2(15.0 * h_sc, 6.0),
		torso_bot + Vector2(21.0 * h_sc, 4.0),
		torso_bot + Vector2(-21.0 * h_sc, 4.0),
	])
	draw_colored_polygon(coat, coat_c)

	# Reaching arm toward your shadow (lifts cheerfully during play/petting/feeding!)
	var wave_y: float = -24.0 * h_sc if (_happy_t > 0.0 or _cur_dance_pose == 0) else 12.0 * h_sc
	draw_line(torso_top + Vector2(12.0 * h_sc, 14.0 * h_sc), torso_top + Vector2(36.0 * h_sc, 22.0 * h_sc + wave_y), coat_c.darkened(0.12), 8.0 * h_sc, true)

	# Golden Years / Timeless Elder gentle wooden walking cane!
	if st_idx >= 4 and _nap_blend < 0.5:
		var cane_top := torso_top + Vector2(-26.0 * h_sc, 38.0 * h_sc)
		draw_line(cane_top, Vector2(cane_top.x - 4.0, foot.y), Color(0.48, 0.33, 0.20), 4.5, true)
		draw_arc(cane_top + Vector2(5.0, 0.0), 6.0, PI, TAU, 10, Color(0.48, 0.33, 0.20), 4.2, true)

	# Head & aging hair silhouette (tousled kid -> adult -> silver elder!)
	var head_c := torso_top + Vector2(0.0, -18.0 * h_sc)
	draw_circle(head_c, 20.0 * h_sc, Color(0.92, 0.78, 0.68).lerp(Color(0.56, 0.50, 0.56), _nap_blend))
	draw_arc(head_c, 20.5 * h_sc, PI * 0.85, TAU + 0.15, 24, hair_c, 8.5 * h_sc, true)
	# Midlife / Golden Years cozy scarf + gentle round glasses!
	if st_idx >= 3:
		draw_rect(Rect2(torso_top.x - 16.0 * h_sc, torso_top.y - 2.0, 32.0 * h_sc, 9.0 * h_sc), Color(0.84, 0.62, 0.40), true)
		draw_arc(head_c + Vector2(9.0 * h_sc, -1.0), 5.0 * h_sc, 0.0, TAU, 14, Color(0.95, 0.86, 0.62, 0.85), 1.6, true)
	# Warm happy side-profile smile
	draw_arc(head_c + Vector2(7.0 * h_sc, 5.0 * h_sc), 4.5 * h_sc, 0.1, PI * 0.85, 10, Color(0.25, 0.18, 0.16), 1.6, true)


func _draw_living_shadow(foot: Vector2, center: Vector2, h_sc: float, st: Dictionary, st_idx: int) -> void:
	var sh_col: Color = st["shadow_col"]
	var eye_col: Color = st["eye_col"]
	var form: String = state.active_form
	if _cur_dance_pose == 1:
		form = "bunny"
	elif _cur_dance_pose == 2:
		form = "crow"

	var hop_y: float = absf(sin(_time * 4.2)) * 12.0 * _pose_bounce + (sin(_time * 2.2) * 3.5 if not state.is_napping else 0.0)
	var sq_x: float = 1.0 + sin(_squish_t * PI * 3.0) * 0.18 * _squish_t
	var sq_y: float = 1.0 - sin(_squish_t * PI * 3.0) * 0.14 * _squish_t
	var p := Vector2(center.x, center.y - hop_y + _nap_blend * 26.0)

	# Soft tethered shadow bridge connecting your feet to your living shadow!
	var bridge := PackedVector2Array([
		foot + Vector2(-10.0, 2.0), foot + Vector2(18.0, -4.0),
		p + Vector2(14.0, 32.0 * h_sc), p + Vector2(-24.0, 36.0 * h_sc),
	])
	draw_colored_polygon(bridge, Color(sh_col.r, sh_col.g, sh_col.b, sh_col.a * 0.55))

	# Outer luminous silver-twilight aura (blooms gently in Midlife -> Golden Years -> Elder!)
	if st_idx >= 3 or _happy_t > 0.0:
		var aura_a: float = 0.10 + float(maxi(0, st_idx - 2)) * 0.05 + (_happy_t * 0.08)
		draw_circle(p, 58.0 * h_sc * sq_x, Color(eye_col.r, eye_col.g, eye_col.b, clampf(aura_a, 0.0, 0.30)))

	# Draw Living Shadow Body & Active Shadow-Puppet Form!
	var r_body: float = 36.0 * h_sc
	var head_p := p + Vector2(0.0, -34.0 * h_sc * sq_y)

	# Special Form Silhouettes!
	if form == "umbrella":
		# Protective arched shadow canopy stretching lovingly back toward YOU!
		var umb_c := Vector2((foot.x + p.x) * 0.5, foot.y - 132.0 * h_sc)
		draw_line(p, umb_c, sh_col, 7.0 * h_sc, true)
		draw_arc(umb_c, 74.0 * h_sc, PI, TAU, 28, sh_col, 16.0 * h_sc, true)
	elif form == "crow":
		var flap: float = sin(_time * 5.2) * 24.0 * h_sc
		var wl := PackedVector2Array([p + Vector2(-12, -10), p + Vector2(-84 * h_sc, -38 * h_sc + flap), p + Vector2(-56 * h_sc, 8 * h_sc)])
		var wr := PackedVector2Array([p + Vector2(12, -10), p + Vector2(84 * h_sc, -38 * h_sc + flap), p + Vector2(56 * h_sc, 8 * h_sc)])
		draw_colored_polygon(wl, sh_col)
		draw_colored_polygon(wr, sh_col)
	elif form == "cat":
		# Swishing curled shadow cat tail
		var tsw: float = sin(_time * 2.8) * 16.0
		draw_line(p + Vector2(26 * h_sc, 16 * h_sc), p + Vector2(54 * h_sc + tsw, -16 * h_sc), sh_col, 8.0 * h_sc, true)

	# Main velvety shadow body + head
	draw_set_transform(p, 0.0, Vector2(sq_x, sq_y))
	draw_circle(Vector2(0.0, 8.0 * h_sc), r_body * 1.05, sh_col)
	draw_circle(Vector2(0.0, -28.0 * h_sc), r_body * 0.78, sh_col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Playful shadow arms waving gently toward you!
	var arm_wave: float = sin(_time * 3.0) * 10.0 + (-22.0 if (_happy_t > 0.0 or _cur_dance_pose == 0) else 0.0)
	draw_line(p + Vector2(-24.0 * h_sc, -6.0), p + Vector2(-54.0 * h_sc, -18.0 * h_sc + arm_wave), sh_col, 10.0 * h_sc, true)
	draw_line(p + Vector2(24.0 * h_sc, -6.0), p + Vector2(50.0 * h_sc, -8.0 * h_sc - arm_wave * 0.5), sh_col, 10.0 * h_sc, true)

	# Form-Specific Ears / Crown / Flame Headpieces
	if form == "bunny":
		var ear_w: float = sin(_time * 3.4) * 5.0
		draw_line(head_p + Vector2(-10 * h_sc, -12 * h_sc), head_p + Vector2(-18 * h_sc + ear_w, -56 * h_sc), sh_col, 11.0 * h_sc, true)
		draw_line(head_p + Vector2(10 * h_sc, -12 * h_sc), head_p + Vector2(18 * h_sc - ear_w, -54 * h_sc), sh_col, 11.0 * h_sc, true)
	elif form == "cat" or form == "wolf":
		var eh: float = 28.0 * h_sc if form == "wolf" else 20.0 * h_sc
		draw_colored_polygon(PackedVector2Array([head_p + Vector2(-22 * h_sc, -8 * h_sc), head_p + Vector2(-16 * h_sc, -eh - 12 * h_sc), head_p + Vector2(-4 * h_sc, -14 * h_sc)]), sh_col)
		draw_colored_polygon(PackedVector2Array([head_p + Vector2(22 * h_sc, -8 * h_sc), head_p + Vector2(16 * h_sc, -eh - 12 * h_sc), head_p + Vector2(4 * h_sc, -14 * h_sc)]), sh_col)
	elif form == "flame":
		for fk in range(3):
			var fl_s: float = sin(_time * 6.0 + float(fk) * 2.1) * 7.0
			draw_colored_polygon(PackedVector2Array([head_p + Vector2((-14 + fk * 14) * h_sc, -14 * h_sc), head_p + Vector2((-8 + fk * 12) * h_sc + fl_s, -46 * h_sc), head_p + Vector2((0 + fk * 14) * h_sc, -14 * h_sc)]), sh_col)
	elif form == "crown":
		var cr_y: float = head_p.y - 28.0 * h_sc + sin(_time * 2.4) * 3.0
		var cr_pts := PackedVector2Array([
			Vector2(head_p.x - 18 * h_sc, cr_y + 6), Vector2(head_p.x - 16 * h_sc, cr_y - 10),
			Vector2(head_p.x - 6 * h_sc, cr_y - 2), Vector2(head_p.x, cr_y - 15),
			Vector2(head_p.x + 6 * h_sc, cr_y - 2), Vector2(head_p.x + 16 * h_sc, cr_y - 10),
			Vector2(head_p.x + 18 * h_sc, cr_y + 6),
		])
		draw_colored_polygon(cr_pts, Color(eye_col.r, eye_col.g, eye_col.b, 0.88))

	# Twinkling Memory Stars embedded inside your aging shadow!
	var star_n: int = int(st["stars"])
	for s_i in range(star_n):
		var a_st: float = float(s_i) * 2.39996  # Golden angle phyllotaxis distribution!
		var rad_st: float = sqrt(float(s_i + 1) / float(maxi(1, star_n))) * r_body * 0.92
		var sp := p + Vector2(cos(a_st) * rad_st, sin(a_st) * rad_st * 0.85 + 6.0 * h_sc)
		var tw: float = 0.45 + 0.55 * sin(_time * 2.2 + float(s_i) * 1.3)
		draw_circle(sp, 1.8 + tw * 1.1, Color(eye_col.r, eye_col.g, eye_col.b, tw * 0.85))

	# Expressive Glowing Eyes (Open, Blink, Happy ^ ^, Chomping O, or Sleepy Nap — —!)
	var eye_l := head_p + Vector2(-10.0 * h_sc, -2.0 * h_sc)
	var eye_r := head_p + Vector2(10.0 * h_sc, -2.0 * h_sc)
	if state.is_napping:
		draw_line(eye_l + Vector2(-5, 0), eye_l + Vector2(5, 0), eye_col, 2.2, true)
		draw_line(eye_r + Vector2(-5, 0), eye_r + Vector2(5, 0), eye_col, 2.2, true)
		if int(_time * 1.5) % 3 == 0:
			var fnt_z: Font = ThemeDB.fallback_font
			draw_string(fnt_z, head_p + Vector2(26, -24 - fmod(_time * 18.0, 26.0)), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(eye_col.r, eye_col.g, eye_col.b, 0.72))
	elif _happy_t > 0.0 or _chomp_t > 0.0:
		# Joyful curved ^ ^ eyes!
		draw_arc(eye_l + Vector2(0, 3), 5.5 * h_sc, PI * 1.12, PI * 1.88, 10, eye_col, 2.6, true)
		draw_arc(eye_r + Vector2(0, 3), 5.5 * h_sc, PI * 1.12, PI * 1.88, 10, eye_col, 2.6, true)
		if _chomp_t > 0.0:
			draw_circle(head_p + Vector2(0.0, 9.0 * h_sc), 5.5 * h_sc * _chomp_t, eye_col)
	elif _blink_t > 0.0:
		draw_line(eye_l + Vector2(-4.5, 0), eye_l + Vector2(4.5, 0), eye_col, 2.2, true)
		draw_line(eye_r + Vector2(-4.5, 0), eye_r + Vector2(4.5, 0), eye_col, 2.2, true)
	else:
		var er: float = 5.2 * h_sc
		draw_circle(eye_l, er * 1.5, Color(eye_col.r, eye_col.g, eye_col.b, 0.22))
		draw_circle(eye_r, er * 1.5, Color(eye_col.r, eye_col.g, eye_col.b, 0.22))
		draw_circle(eye_l, er, eye_col)
		draw_circle(eye_r, er, eye_col)


func _draw_mirror_buttons(w: float, h: float) -> void:
	var labels := ["↑ Wave", "← Bunny", "→ Wings", "↓ Bow"]
	_mirror_btn_rects.clear()
	var bw: float = 112.0
	var bh: float = 40.0
	var gap: float = 12.0
	var tot: float = bw * 4.0 + gap * 3.0
	var sx: float = (w - tot) * 0.5
	var sy: float = h - 134.0
	var fnt: Font = ThemeDB.fallback_font
	for i in range(4):
		var r := Rect2(sx + float(i) * (bw + gap), sy, bw, bh)
		_mirror_btn_rects.append(r)
		draw_rect(r, Color(0.14, 0.13, 0.22, 0.92), true)
		draw_rect(r, Color(0.96, 0.85, 0.56, 0.80), false, 1.8)
		draw_string(fnt, Vector2(r.position.x, r.position.y + 25.0), labels[i], HORIZONTAL_ALIGNMENT_CENTER, bw, 14, Color(0.98, 0.95, 0.88))
