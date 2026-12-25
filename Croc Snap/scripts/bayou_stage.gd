class_name BayouStage
extends Node2D
## Crisp 2D Bayou Platformer Engine for "Croc Snap".
## Chef Chompy moveset:
##   - Run + Variable Jump (Coyote Time & Jump Buffer)
##   - Tail-Whip Double Jump [Space mid-air]
##   - Chomp Bite [J / Z / LMB] (snaps crabs, skeeters, crates & reaches shrimp!)
##   - Lunge Snap Dash [K / X / Shift / RMB] (mid-air jaws-first dash through foes & gaps!)
##   - Belly-Flop Ground Pound [S / Down mid-air] (shockwave crushes turtles/crates + mega lily bounce!)
##   - Effortless Crocodile Swimming & Water Breaching in Bayou Pools!

signal hud_updated(state: Dictionary)
signal callout_triggered(text: String, col: Color)
signal stage_cleared(summary: Dictionary)
signal player_defeated(summary: Dictionary)

const VIEW_W := 1280.0
const VIEW_H := 720.0
const GRAVITY := 1420.0
const MAX_FALL := 860.0
const CROC_W := 46.0
const CROC_H := 44.0

enum State { PREVIEW, PLAYING, BOIL_CELEBRATE, ENDED }

var state: int = State.PREVIEW
var current_level_idx: int = 0
var lvl_cfg: Dictionary = {}

# Player (Chef Chompy the Cajun Crocodile)
var pos := Vector2(120.0, 510.0)
var vel := Vector2.ZERO
var facing: float = 1.0
var on_ground: bool = false
var in_water: bool = false
var hp: int = 4
var max_hp: int = 4

# Moveset Timers & Flags
var _coyote_t: float = 0.0
var _jump_buf_t: float = 0.0
var _can_double_jump: bool = true
var _can_air_dash: bool = true
var _bite_t: float = 0.0
var _bite_cd: float = 0.0
var _dash_t: float = 0.0
var _dash_cd: float = 0.0
var _pounding: bool = false
var _invuln_t: float = 0.0
var _hitstop_t: float = 0.0
var _run_anim: float = 0.0

# Stage Collectibles & Score
var shrimp_count: int = 0
var shrimp_total: int = 18
var prawns_count: int = 0
var enemies_chomped: int = 0
var score: int = 0
var _shrimp_streak: int = 0
var _streak_t: float = 0.0
var _stage_time: float = 0.0
var _celebrate_t: float = 0.0

# Camera & Juice
var cam_x: float = 0.0
var _shake: float = 0.0
var _time: float = 0.0
var _hud_tick: float = 0.0

# Level World Entities
var _platforms: Array[Dictionary] = []
var _movers: Array[Dictionary] = []
var _springs: Array[Dictionary] = []
var _waters: Array[Rect2] = []
var _thorns: Array[Rect2] = []
var _crates: Array[Dictionary] = []
var _enemies: Array[Dictionary] = []
var _shrimps: Array[Dictionary] = []
var _prawns: Array[Dictionary] = []
var _boil_pos := Vector2(3320.0, 560.0)
var _particles: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _fireflies: Array[Dictionary] = []
var _thrown_shrimp: Array[Dictionary] = []

# Preloaded Cartoon Sprites
var _tex_idle: Texture2D
var _tex_run: Texture2D
var _tex_bite: Texture2D
var _tex_jump: Texture2D
var _tex_pound: Texture2D
var _tex_shrimp: Texture2D
var _tex_prawn: Texture2D
var _tex_crab: Texture2D
var _tex_skeeter: Texture2D
var _tex_turtle: Texture2D
var _tex_crate: Texture2D
var _tex_pot: Texture2D
var _tex_friends: Texture2D


func _ready() -> void:
	_tex_idle = TextureLoader.tex("res://assets/sprites/croc_idle.png")
	_tex_run = TextureLoader.tex("res://assets/sprites/croc_run.png")
	_tex_bite = TextureLoader.tex("res://assets/sprites/croc_bite.png")
	_tex_jump = TextureLoader.tex("res://assets/sprites/croc_jump.png")
	_tex_pound = TextureLoader.tex("res://assets/sprites/croc_pound.png")
	_tex_shrimp = TextureLoader.tex("res://assets/sprites/shrimp.png")
	_tex_prawn = TextureLoader.tex("res://assets/sprites/king_prawn.png")
	_tex_crab = TextureLoader.tex("res://assets/sprites/crab.png")
	_tex_skeeter = TextureLoader.tex("res://assets/sprites/skeeter.png")
	_tex_turtle = TextureLoader.tex("res://assets/sprites/turtle.png")
	_tex_crate = TextureLoader.tex("res://assets/sprites/crate.png")
	_tex_pot = TextureLoader.tex("res://assets/sprites/boil_pot.png")
	_tex_friends = TextureLoader.tex("res://assets/sprites/friends.png")

	for _i in range(28):
		_fireflies.append({
			"x": randf_range(0.0, VIEW_W),
			"y": randf_range(90.0, 540.0),
			"ph": randf_range(0.0, TAU),
		})
	set_preview_stage(0)


func set_preview_stage(lvl_idx: int) -> void:
	_load_stage_data(lvl_idx)
	state = State.PREVIEW
	pos = Vector2(260.0, 538.0)
	cam_x = 0.0
	queue_redraw()


func start_level(lvl_idx: int) -> void:
	_load_stage_data(lvl_idx)
	state = State.PLAYING
	_emit_hud()
	callout_triggered.emit("🐊 %s — CHOMP [J/LMB] · LUNGE [Shift/RMB] · POUND [Down] · COLLECT SHRIMP!" % String(lvl_cfg["name"]).to_upper(), lvl_cfg["accent"])


func _load_stage_data(lvl_idx: int) -> void:
	current_level_idx = clampi(lvl_idx, 0, CrocData.LEVELS.size() - 1)
	lvl_cfg = CrocData.LEVELS[current_level_idx]
	var bp: Dictionary = CrocData.build_level_blueprint(current_level_idx)

	pos = Vector2(120.0, 515.0)
	vel = Vector2.ZERO
	facing = 1.0
	on_ground = false
	in_water = false
	hp = max_hp
	_coyote_t = 0.0
	_jump_buf_t = 0.0
	_can_double_jump = true
	_can_air_dash = true
	_bite_t = 0.0
	_bite_cd = 0.0
	_dash_t = 0.0
	_dash_cd = 0.0
	_pounding = false
	_invuln_t = 0.0
	_hitstop_t = 0.0
	_shake = 0.0
	_celebrate_t = 0.0

	shrimp_count = 0
	prawns_count = 0
	enemies_chomped = 0
	score = 0
	_shrimp_streak = 0
	_streak_t = 0.0
	_stage_time = 0.0
	cam_x = 0.0

	_platforms.clear()
	for p in bp["platforms"]:
		_platforms.append(p)

	_movers.clear()
	for m in bp["movers"]:
		var md: Dictionary = (m as Dictionary).duplicate()
		md["base_x"] = float(md["x"])
		md["base_y"] = float(md["y"])
		md["prev_x"] = float(md["x"])
		md["prev_y"] = float(md["y"])
		md["ph"] = randf_range(0.0, TAU)
		_movers.append(md)

	_springs.clear()
	for sp in bp["springs"]:
		_springs.append({"pos": sp, "squash": 0.0})

	_waters.clear()
	for w in bp["waters"]:
		_waters.append(w)

	_thorns.clear()
	for th in bp["thorns"]:
		_thorns.append(th)

	_crates.clear()
	for cr in bp["crates"]:
		_crates.append({"pos": cr, "broken": false})

	_enemies.clear()
	for en in bp["enemies"]:
		var ed: Dictionary = (en as Dictionary).duplicate()
		ed["vx"] = 95.0 if String(ed["kind"]) == "skeeter" else (78.0 if String(ed["kind"]) == "crab" else 56.0)
		ed["alive"] = true
		ed["base_y"] = float(ed["y"])
		ed["ph"] = randf_range(0.0, TAU)
		_enemies.append(ed)

	_shrimps.clear()
	for sh in bp["shrimps"]:
		_shrimps.append({"pos": sh, "vel": Vector2.ZERO, "loose": false, "taken": false, "ph": randf_range(0.0, TAU)})
	shrimp_total = _shrimps.size() + _crates.size() * 2

	_prawns.clear()
	for pr in bp["prawns"]:
		_prawns.append({"pos": pr, "taken": false, "ph": randf_range(0.0, TAU)})

	_boil_pos = Vector2(float(bp["boil_x"]), 560.0)
	_particles.clear()
	_popups.clear()
	_thrown_shrimp.clear()


# =============================================================================
# INPUT HANDLING (CRISP PLATFORMER CONTROLS + MOUSE BITE/DASH)
# =============================================================================
func _unhandled_input(event: InputEvent) -> void:
	if state != State.PLAYING:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = (event as InputEventKey).keycode
		if kc == KEY_SPACE or kc == KEY_W or kc == KEY_UP:
			_jump_buf_t = 0.14
			_try_jump_now()
		elif kc == KEY_J or kc == KEY_Z:
			_try_chomp_bite()
		elif kc == KEY_K or kc == KEY_X or kc == KEY_SHIFT:
			_try_lunge_dash()
		elif kc == KEY_S or kc == KEY_DOWN:
			_try_belly_pound()
	elif event is InputEventKey and not event.pressed:
		var kc2: int = (event as InputEventKey).keycode
		if (kc2 == KEY_SPACE or kc2 == KEY_W or kc2 == KEY_UP) and vel.y < -220.0 and not in_water:
			# Crisp variable jump height release!
			vel.y *= 0.58
	elif event is InputEventMouseButton and event.pressed:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_try_chomp_bite()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_try_lunge_dash()


func _try_jump_now() -> void:
	if in_water:
		vel.y = -585.0 if pos.y < 638.0 else -390.0
		_can_double_jump = true
		_can_air_dash = true
		_pounding = false
		_jump_buf_t = 0.0
		AudioEngine.play("splash", randf_range(1.0, 1.18), 0.85)
		_spawn_burst(pos + Vector2(0.0, 18.0), 12, Color(0.65, 0.96, 1.0), 180.0)
		return
	if on_ground or _coyote_t > 0.0:
		vel.y = -575.0
		on_ground = false
		_coyote_t = 0.0
		_jump_buf_t = 0.0
		_pounding = false
		AudioEngine.play("jump", randf_range(0.96, 1.08), 0.90)
		_spawn_burst(pos + Vector2(0.0, 22.0), 8, Color(0.88, 0.82, 0.62), 120.0)
	elif _can_double_jump:
		# Tail-Whip Double Jump!
		_can_double_jump = false
		_jump_buf_t = 0.0
		_pounding = false
		_dash_t = 0.0
		vel.y = -510.0
		AudioEngine.play("tail_jump", randf_range(0.98, 1.12), 0.92)
		_spawn_burst(pos + Vector2(-facing * 18.0, 16.0), 12, Color(0.54, 0.98, 0.68), 160.0)
		_spawn_popup(pos + Vector2(0.0, -28.0), "TAIL WHIP!", Color(0.56, 1.0, 0.66))


func _try_chomp_bite() -> void:
	if _bite_cd > 0.0:
		return
	_bite_t = 0.24
	_bite_cd = 0.30
	_pounding = false
	AudioEngine.play("chomp", randf_range(0.94, 1.08), 0.98)
	var snap_p: Vector2 = pos + Vector2(facing * 52.0, -4.0)
	_spawn_burst(snap_p, 10, Color(1.0, 0.96, 0.82), 140.0)
	_apply_bite_hitbox(snap_p, 48.0, false)


func _try_lunge_dash() -> void:
	if _dash_cd > 0.0 or (not on_ground and not in_water and not _can_air_dash):
		return
	if not on_ground and not in_water:
		_can_air_dash = false
	_dash_t = 0.22
	_dash_cd = 0.56
	_bite_t = 0.26
	_pounding = false
	vel.x = facing * 700.0
	vel.y = -40.0
	AudioEngine.play("dash", randf_range(0.95, 1.08), 0.95)
	AudioEngine.play("chomp", 1.12, 0.82)
	_spawn_burst(pos + Vector2(-facing * 20.0, 0.0), 14, Color(0.58, 0.96, 1.0), 190.0)
	_spawn_popup(pos + Vector2(0.0, -34.0), "LUNGE SNAP!", Color(1.0, 0.90, 0.42))


func _try_belly_pound() -> void:
	if on_ground or in_water or _pounding:
		return
	_pounding = true
	_dash_t = 0.0
	vel.x *= 0.25
	vel.y = 820.0
	AudioEngine.play("dash", 0.72, 0.85)
	_spawn_popup(pos + Vector2(0.0, -28.0), "BELLY FLOP!", Color(1.0, 0.76, 0.34))


# =============================================================================
# SIMULATION LOOP
# =============================================================================
func _process(delta: float) -> void:
	_time += delta
	_update_particles_and_popups(delta)

	if _shake > 0.0: _shake = maxf(0.0, _shake - delta * 28.0)

	if state == State.PREVIEW:
		_run_anim += delta * 4.0
		pos.x = 260.0 + sin(_time * 0.9) * 140.0
		facing = 1.0 if cos(_time * 0.9) >= 0.0 else -1.0
		queue_redraw()
		return

	if state == State.BOIL_CELEBRATE:
		_process_boil_celebration(delta)
		queue_redraw()
		return

	if state != State.PLAYING:
		queue_redraw()
		return

	if _hitstop_t > 0.0:
		_hitstop_t -= delta
		queue_redraw()
		return

	_stage_time += delta
	if _coyote_t > 0.0: _coyote_t = maxf(0.0, _coyote_t - delta)
	if _jump_buf_t > 0.0: _jump_buf_t = maxf(0.0, _jump_buf_t - delta)
	if _bite_t > 0.0: _bite_t = maxf(0.0, _bite_t - delta)
	if _bite_cd > 0.0: _bite_cd = maxf(0.0, _bite_cd - delta)
	if _dash_t > 0.0: _dash_t = maxf(0.0, _dash_t - delta)
	if _dash_cd > 0.0: _dash_cd = maxf(0.0, _dash_cd - delta)
	if _invuln_t > 0.0: _invuln_t = maxf(0.0, _invuln_t - delta)
	if _streak_t > 0.0:
		_streak_t -= delta
		if _streak_t <= 0.0: _shrimp_streak = 0

	_update_moving_platforms(delta)
	_update_player_physics(delta)
	_update_springs(delta)
	_update_enemies(delta)
	_update_collectibles(delta)
	_check_hazards_and_goal()

	# Smooth horizontal platformer camera
	var max_cam: float = maxf(0.0, float(lvl_cfg["length"]) - VIEW_W)
	var tgt_cam: float = clampf(pos.x - VIEW_W * 0.36 + facing * 70.0, 0.0, max_cam)
	cam_x = lerpf(cam_x, tgt_cam, minf(1.0, delta * 7.5))

	_hud_tick += delta
	if _hud_tick >= 0.08:
		_hud_tick = 0.0
		_emit_hud()
	queue_redraw()


func _update_moving_platforms(delta: float) -> void:
	for m in _movers:
		m["prev_x"] = float(m["x"])
		m["prev_y"] = float(m["y"])
		var s: float = sin(_time * float(m["spd"]) + float(m["ph"]))
		m["x"] = float(m["base_x"]) + float(m["dx"]) * s
		m["y"] = float(m["base_y"]) + float(m["dy"]) * s


func _update_player_physics(delta: float) -> void:
	var dir: float = 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): dir -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): dir += 1.0
	if dir != 0.0 and _dash_t <= 0.0:
		facing = dir

	# Check Bayou Swim Water!
	var was_water: bool = in_water
	in_water = false
	for wr in _waters:
		if wr.has_point(pos + Vector2(0.0, 10.0)):
			in_water = true
			break
	if in_water and not was_water:
		_pounding = false
		_can_double_jump = true
		_can_air_dash = true
		AudioEngine.play("splash", randf_range(0.9, 1.05), 0.88)
		_spawn_burst(pos + Vector2(0.0, 14.0), 16, Color(0.55, 0.94, 1.0), 210.0)

	# Horizontal & Vertical acceleration
	if _dash_t > 0.0:
		vel.x = facing * 700.0
		vel.y = 0.0
		_apply_bite_hitbox(pos + Vector2(facing * 42.0, 0.0), 46.0, true)
	elif _pounding:
		vel.x = lerpf(vel.x, dir * 130.0, minf(1.0, delta * 6.0))
		vel.y = MAX_FALL
	elif in_water:
		var v_in: float = 0.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_SPACE): v_in -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): v_in += 1.0
		vel.x = lerpf(vel.x, dir * 285.0, minf(1.0, delta * 9.0))
		vel.y = lerpf(vel.y, v_in * 240.0 + 38.0, minf(1.0, delta * 7.5))
	else:
		var accel: float = 16.0 if on_ground else 9.5
		vel.x = lerpf(vel.x, dir * 370.0, minf(1.0, delta * accel))
		vel.y = minf(MAX_FALL, vel.y + GRAVITY * delta)

	# Move X + solid ground side checks
	pos.x = clampf(pos.x + vel.x * delta, 32.0, float(lvl_cfg["length"]) - 40.0)
	var pre_y: float = pos.y
	pos.y += vel.y * delta

	var was_ground: bool = on_ground
	on_ground = false

	# Platform & Moving Ferry Raft Landing Collision
	var foot_prev: float = pre_y + CROC_H * 0.5
	var foot_now: float = pos.y + CROC_H * 0.5
	var half_w: float = CROC_W * 0.45

	if vel.y >= 0.0:
		for p in _platforms:
			var r: Rect2 = p["rect"]
			if pos.x + half_w > r.position.x and pos.x - half_w < r.position.x + r.size.x:
				if foot_prev <= r.position.y + 14.0 and foot_now >= r.position.y:
					pos.y = r.position.y - CROC_H * 0.5
					_handle_landing()
					break

		if not on_ground:
			for m in _movers:
				var mw: float = float(m["w"])
				var mx: float = float(m["x"]) - mw * 0.5
				var my: float = float(m["y"])
				if pos.x + half_w > mx and pos.x - half_w < mx + mw:
					if foot_prev <= my + 16.0 and foot_now >= my:
						pos.y = my - CROC_H * 0.5
						pos.x += float(m["x"]) - float(m["prev_x"])
						_handle_landing()
						break

	# Clamp bottom of Bayou swim pools so Chompy never falls out of the world!
	if pos.y > 700.0:
		pos.y = 700.0
		vel.y = minf(0.0, vel.y)
		on_ground = true
		_can_double_jump = true
		_can_air_dash = true

	if was_ground and not on_ground and vel.y >= 0.0:
		_coyote_t = 0.13
	if on_ground and _jump_buf_t > 0.0:
		_try_jump_now()
	if on_ground and absf(vel.x) > 35.0:
		_run_anim += delta * 14.0
	if _bite_t > 0.0 and _dash_t <= 0.0:
		_apply_bite_hitbox(pos + Vector2(facing * 50.0, -4.0), 46.0, false)


func _handle_landing() -> void:
	var was_pound: bool = _pounding
	vel.y = 0.0
	on_ground = true
	_can_double_jump = true
	_can_air_dash = true
	_pounding = false
	if was_pound:
		_shake = 12.0
		_hitstop_t = 0.045
		AudioEngine.play("pound", 1.0, 1.0)
		_spawn_burst(pos + Vector2(0.0, 22.0), 22, Color(1.0, 0.86, 0.42), 260.0)
		_spawn_popup(pos + Vector2(0.0, -24.0), "KA-SPLASH!!", Color(1.0, 0.88, 0.36))
		_apply_bite_hitbox(pos + Vector2(0.0, 8.0), 132.0, true)


func _update_springs(delta: float) -> void:
	for sp in _springs:
		if float(sp["squash"]) > 0.0:
			sp["squash"] = maxf(0.0, float(sp["squash"]) - delta * 4.5)
		var sp_p: Vector2 = sp["pos"]
		if vel.y >= 0.0 and absf(pos.x - sp_p.x) <= 44.0 and absf((pos.y + 22.0) - sp_p.y) <= 24.0:
			var super_bounce: bool = _pounding
			_pounding = false
			on_ground = false
			_can_double_jump = true
			_can_air_dash = true
			vel.y = -820.0 if super_bounce else -705.0
			sp["squash"] = 1.0
			AudioEngine.play("spring", 1.15 if super_bounce else 1.0, 0.96)
			_spawn_burst(sp_p, 16, Color(0.56, 1.0, 0.68), 220.0)
			_spawn_popup(sp_p + Vector2(0.0, -28.0), "MEGA LILY LAUNCH!!" if super_bounce else "BOING!!", Color(0.54, 1.0, 0.66))


func _apply_bite_hitbox(center: Vector2, rad: float, heavy_crush: bool) -> void:
	# 1. Smash cracked Shrimp Crates!
	for cr in _crates:
		if bool(cr["broken"]):
			continue
		var cp: Vector2 = cr["pos"]
		if center.distance_to(cp) <= rad + 28.0:
			cr["broken"] = true
			score += 120
			_shake = maxf(_shake, 7.0)
			AudioEngine.play("crate_smash", randf_range(0.92, 1.12), 0.92)
			_spawn_burst(cp, 18, Color(0.76, 0.50, 0.24), 210.0)
			_spawn_popup(cp + Vector2(0.0, -24.0), "CRUNCH! +2 SHRIMP!", Color(1.0, 0.78, 0.42))
			# Pop 2 fresh bouncy shrimp out of the smashed driftwood crate!
			for s_dir in [-1.0, 1.0]:
				_shrimps.append({
					"pos": cp + Vector2(s_dir * 12.0, -14.0),
					"vel": Vector2(s_dir * 130.0, -290.0),
					"loose": true,
					"taken": false,
					"ph": randf_range(0.0, TAU),
				})

	# 2. Chomp / Smash Bayou Enemies!
	for en in _enemies:
		if not bool(en["alive"]):
			continue
		var ep := Vector2(float(en["x"]), float(en["y"]))
		if center.distance_to(ep) <= rad + 28.0:
			var k: String = String(en["kind"])
			if k == "turtle" and not heavy_crush:
				# Armored snapping turtle deflects light bite — rewards Lunge Dash or Belly-Flop!
				vel.x = -facing * 240.0
				AudioEngine.play("chomp", 1.45, 0.72)
				_spawn_popup(ep + Vector2(0.0, -34.0), "ARMORED! POUND [DOWN] OR LUNGE [SHIFT]!", Color(1.0, 0.82, 0.36))
				continue
			en["alive"] = false
			enemies_chomped += 1
			score += 200 if k == "turtle" else 150
			_hitstop_t = 0.04
			_shake = maxf(_shake, 9.0)
			AudioEngine.play("enemy_bonk", randf_range(0.88, 1.15), 0.96)
			_spawn_burst(ep, 22, Color(1.0, 0.88, 0.36), 240.0)
			_spawn_popup(ep + Vector2(0.0, -28.0), "SNAP!! +%d" % (200 if k == "turtle" else 150), Color(1.0, 0.92, 0.40))

	# 3. Extended Bite-Reach Shrimp Snatch!
	for sh in _shrimps:
		if not bool(sh["taken"]) and center.distance_to(sh["pos"]) <= rad + 18.0:
			_collect_shrimp(sh)


func _update_enemies(delta: float) -> void:
	for en in _enemies:
		if not bool(en["alive"]):
			continue
		var k: String = String(en["kind"])
		var ex: float = float(en["x"]) + float(en["vx"]) * delta
		if ex < float(en["min_x"]):
			ex = float(en["min_x"]); en["vx"] = absf(float(en["vx"]))
		elif ex > float(en["max_x"]):
			ex = float(en["max_x"]); en["vx"] = -absf(float(en["vx"]))
		en["x"] = ex
		if k == "skeeter":
			en["y"] = float(en["base_y"]) + sin(_time * 4.5 + float(en["ph"])) * 24.0

		var ep := Vector2(ex, float(en["y"]))
		if pos.distance_to(ep) <= 38.0:
			# Stomping from above (or pounding / dashing!) defeats non-armored foes!
			if _pounding or _dash_t > 0.0:
				_apply_bite_hitbox(pos, 56.0, true)
			elif vel.y > 60.0 and pos.y < ep.y - 12.0 and k != "turtle":
				en["alive"] = false
				enemies_chomped += 1
				score += 150
				vel.y = -460.0
				_can_double_jump = true
				AudioEngine.play("enemy_bonk", 1.1, 0.90)
				_spawn_burst(ep, 16, Color(1.0, 0.88, 0.42), 200.0)
				_spawn_popup(ep + Vector2(0.0, -24.0), "STOMP! +150", Color(1.0, 0.92, 0.44))
			else:
				_hurt_player(ep)


func _update_collectibles(delta: float) -> void:
	for sh in _shrimps:
		if bool(sh["taken"]):
			continue
		if bool(sh["loose"]):
			var sv: Vector2 = sh["vel"]
			sv.y = minf(520.0, sv.y + 920.0 * delta)
			var sp_n: Vector2 = (sh["pos"] as Vector2) + sv * delta
			for p in _platforms:
				var r: Rect2 = p["rect"]
				if sp_n.x > r.position.x and sp_n.x < r.position.x + r.size.x and sp_n.y + 14.0 >= r.position.y and sp_n.y < r.position.y + 24.0 and sv.y > 0.0:
					sp_n.y = r.position.y - 14.0
					sv = Vector2.ZERO
					sh["loose"] = false
					break
			sh["pos"] = sp_n
			sh["vel"] = sv
		if pos.distance_to(sh["pos"]) <= 44.0:
			_collect_shrimp(sh)

	for pr in _prawns:
		if bool(pr["taken"]):
			continue
		if pos.distance_to(pr["pos"]) <= 50.0:
			pr["taken"] = true
			prawns_count += 1
			score += 500
			AudioEngine.play("king_prawn", 1.0, 1.0)
			_spawn_burst(pr["pos"], 28, Color(1.0, 0.88, 0.30), 260.0)
			_spawn_popup(pr["pos"] + Vector2(0.0, -24.0), "👑 GOLDEN KING PRAWN! (%d/3)" % prawns_count, Color(1.0, 0.92, 0.34))
			callout_triggered.emit("👑 FOUND GOLDEN KING PRAWN %d / 3! (+500 PTS)" % prawns_count, Color(1.0, 0.90, 0.34))


func _collect_shrimp(sh: Dictionary) -> void:
	sh["taken"] = true
	shrimp_count += 1
	_shrimp_streak += 1
	_streak_t = 3.2
	var pts: int = 100 + mini(100, (_shrimp_streak - 1) * 15)
	score += pts
	AudioEngine.play("shrimp", 0.94 + minf(0.65, float(_shrimp_streak) * 0.06), 0.85)
	_spawn_burst(sh["pos"], 10, Color(1.0, 0.54, 0.58), 140.0)
	_spawn_popup(sh["pos"] + Vector2(0.0, -18.0), "+%d 🦐" % pts, Color(1.0, 0.72, 0.74))


func _check_hazards_and_goal() -> void:
	var croc_rect := Rect2(pos - Vector2(18.0, 18.0), Vector2(36.0, 36.0))
	for th in _thorns:
		if croc_rect.intersects(th):
			_hurt_player(th.get_center())
			break

	# Reached the Steaming Cast-Iron Seafood Boil Pot & Chompy's Swamp Friends!
	if absf(pos.x - _boil_pos.x) <= 78.0 and absf(pos.y - (_boil_pos.y - 44.0)) <= 84.0:
		state = State.BOIL_CELEBRATE
		_celebrate_t = 0.0
		vel = Vector2.ZERO
		pos = Vector2(_boil_pos.x - 86.0, _boil_pos.y - CROC_H * 0.5)
		facing = 1.0
		_thrown_shrimp.clear()
		var toss_n: int = clampi(shrimp_count, 6, 18)
		for k in range(toss_n):
			_thrown_shrimp.append({
				"delay": float(k) * 0.075,
				"t": 0.0,
				"gold": k < prawns_count,
				"done": false,
			})
		AudioEngine.play("boil_victory", 1.0, 1.0)
		callout_triggered.emit("🍲 SHRIMP IN THE POT!! BAYOU SEAFOOD BOIL TIME WITH ALL YOUR FRIENDS!!", Color(1.0, 0.90, 0.36))
		_emit_hud()


func _hurt_player(src_pos: Vector2) -> void:
	if _invuln_t > 0.0:
		return
	hp -= 1
	_invuln_t = 1.25
	_pounding = false
	_dash_t = 0.0
	_shake = 14.0
	vel.x = (280.0 if pos.x >= src_pos.x else -280.0)
	vel.y = -360.0
	AudioEngine.play("hurt", 1.0, 0.95)
	_spawn_burst(pos, 16, Color(1.0, 0.34, 0.36), 190.0)
	_emit_hud()
	if hp <= 0:
		state = State.ENDED
		player_defeated.emit(_build_summary())


func _process_boil_celebration(delta: float) -> void:
	_celebrate_t += delta
	# Toss collected shrimp in joyful golden arcs from Chompy straight into the bubbling Boil Pot!
	for ts in _thrown_shrimp:
		if bool(ts["done"]):
			continue
		if _celebrate_t >= float(ts["delay"]):
			ts["t"] = float(ts["t"]) + delta * 2.2
			if float(ts["t"]) >= 1.0:
				ts["done"] = true
				AudioEngine.play("splash", randf_range(1.1, 1.35), 0.55)
				_spawn_burst(_boil_pos + Vector2(0.0, -76.0), 9, Color(1.0, 0.78, 0.34), 160.0)
	if _celebrate_t >= 2.1:
		state = State.ENDED
		var summary: Dictionary = _build_summary()
		CrocData.record_level_clear(current_level_idx, shrimp_count, prawns_count, score)
		stage_cleared.emit(summary)


func _build_summary() -> Dictionary:
	return {
		"level_idx": current_level_idx,
		"level_name": String(lvl_cfg["name"]),
		"shrimp": shrimp_count,
		"shrimp_goal": int(lvl_cfg["shrimp_goal"]),
		"shrimp_total": shrimp_total,
		"prawns": prawns_count,
		"enemies_chomped": enemies_chomped,
		"score": score,
		"time": _stage_time,
	}


func _emit_hud() -> void:
	hud_updated.emit({
		"level_name": String(lvl_cfg.get("name", "")),
		"hp": hp,
		"max_hp": max_hp,
		"shrimp": shrimp_count,
		"shrimp_goal": int(lvl_cfg.get("shrimp_goal", 12)),
		"prawns": prawns_count,
		"score": score,
		"progress": clampf(pos.x / maxf(1.0, _boil_pos.x), 0.0, 1.0),
	})


func _update_particles_and_popups(delta: float) -> void:
	var pi: int = _particles.size() - 1
	while pi >= 0:
		var p: Dictionary = _particles[pi]
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) >= float(p["life"]):
			_particles.remove_at(pi)
		else:
			var v: Vector2 = p["vel"]
			v.y += 420.0 * delta
			p["vel"] = v
			p["pos"] = (p["pos"] as Vector2) + v * delta
		pi -= 1

	var qi: int = _popups.size() - 1
	while qi >= 0:
		var po: Dictionary = _popups[qi]
		po["age"] = float(po["age"]) + delta
		po["pos"] = (po["pos"] as Vector2) + Vector2(0.0, -42.0 * delta)
		if float(po["age"]) >= float(po["life"]):
			_popups.remove_at(qi)
		qi -= 1


func _spawn_burst(p: Vector2, count: int, col: Color, spd: float) -> void:
	for _i in range(count):
		var a: float = randf_range(0.0, TAU)
		var v: float = randf_range(spd * 0.3, spd)
		_particles.append({"pos": p, "vel": Vector2(cos(a), sin(a)) * v - Vector2(0.0, 70.0), "r": randf_range(3.0, 7.5), "col": col, "age": 0.0, "life": randf_range(0.28, 0.65)})


func _spawn_popup(p: Vector2, txt: String, col: Color) -> void:
	_popups.append({"pos": p, "text": txt, "col": col, "age": 0.0, "life": 0.95})


# =============================================================================
# COLORFUL CARTOON BAYOU PLATFORMER RENDERING (_draw)
# =============================================================================
func _draw() -> void:
	var shk := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	var top_c: Color = lvl_cfg.get("sky_top", Color(0.20, 0.36, 0.56))
	var bot_c: Color = lvl_cfg.get("sky_bot", Color(0.95, 0.66, 0.38))
	var tree_c: Color = lvl_cfg.get("tree_col", Color(0.14, 0.28, 0.20))
	var water_c: Color = lvl_cfg.get("water_col", Color(0.10, 0.44, 0.48))
	var acc_c: Color = lvl_cfg.get("accent", Color(1.0, 0.78, 0.32))

	# 1. Warm Bayou Sky Gradient & Giant Golden Moon / Setting Sun
	for b in range(18):
		var u: float = float(b) / 18.0
		draw_rect(Rect2(0.0, u * VIEW_H, VIEW_W, VIEW_H / 18.0 + 2.0), top_c.lerp(bot_c, u))

	var sun_p := Vector2(960.0 - cam_x * 0.04, 175.0)
	draw_circle(sun_p, 110.0, Color(acc_c.r, acc_c.g, acc_c.b, 0.16))
	draw_circle(sun_p, 56.0, Color(1.0, 0.96, 0.82, 0.88))

	# 2. Parallax Bayou Cypress Trees with Hanging Spanish Moss & Fireflies!
	for ti in range(16):
		var tx: float = fmod(float(ti) * 195.0 - cam_x * 0.28 + 3200.0, VIEW_W + 260.0) - 130.0
		draw_rect(Rect2(tx - 16.0, 180.0, 32.0, VIEW_H - 180.0), tree_c.darkened(0.20))
		draw_circle(Vector2(tx, 165.0), 86.0, tree_c)
		draw_circle(Vector2(tx - 54.0, 195.0), 62.0, tree_c.lightened(0.06))
		draw_circle(Vector2(tx + 54.0, 195.0), 62.0, tree_c.lightened(0.06))
		# Swaying Spanish moss tendrils
		for mx in [-42.0, 0.0, 38.0]:
			var sway: float = sin(_time * 2.0 + float(ti) + mx) * 6.0
			draw_line(Vector2(tx + mx, 215.0), Vector2(tx + mx + sway, 290.0), tree_c.lightened(0.22), 3.0)

	for ff in _fireflies:
		var pulse: float = 0.4 + 0.6 * sin(_time * 4.5 + float(ff["ph"]))
		draw_circle(Vector2(float(ff["x"]), float(ff["y"])), 3.2, Color(1.0, 0.94, 0.56, 0.72 * pulse))

	var off := Vector2(-cam_x, 0.0) + shk

	# 3. Shimmering Swimmable Bayou Water Basins
	for wr in _waters:
		var sr := Rect2(wr.position + off, wr.size)
		if sr.position.x + sr.size.x < -60.0 or sr.position.x > VIEW_W + 60.0:
			continue
		draw_rect(sr, Color(water_c.r, water_c.g, water_c.b, 0.84))
		draw_rect(Rect2(sr.position, Vector2(sr.size.x, 12.0)), Color(0.55, 0.96, 0.94, 0.55))

	# 4. Platforms, Wooden Docks, Cypress Branches & Moving Ferry Rafts
	for p in _platforms:
		var r: Rect2 = p["rect"]
		var sr := Rect2(r.position + off, r.size)
		if sr.position.x + sr.size.x < -60.0 or sr.position.x > VIEW_W + 60.0:
			continue
		var k: String = String(p["kind"])
		if k == "ground":
			draw_rect(sr, Color(0.32, 0.22, 0.14))
			draw_rect(Rect2(sr.position, Vector2(sr.size.x, 16.0)), Color(0.26, 0.58, 0.28))
			draw_rect(Rect2(sr.position, Vector2(sr.size.x, 5.0)), Color(0.46, 0.80, 0.36))
		elif k == "dock":
			# Wooden Bayou pilings reaching down into water
			draw_rect(Rect2(sr.position.x + 12.0, sr.position.y + 18.0, 12.0, 260.0), Color(0.28, 0.18, 0.11))
			draw_rect(Rect2(sr.position.x + sr.size.x - 24.0, sr.position.y + 18.0, 12.0, 260.0), Color(0.28, 0.18, 0.11))
			draw_rect(sr, Color(0.56, 0.36, 0.20))
			draw_rect(sr, Color(0.26, 0.15, 0.08), false, 3.0)
		else:
			draw_rect(sr, Color(0.38, 0.26, 0.16))
			draw_rect(Rect2(sr.position, Vector2(sr.size.x, 8.0)), Color(0.34, 0.68, 0.32))
			draw_rect(sr, Color(0.20, 0.14, 0.08), false, 2.5)

	for m in _movers:
		var mw: float = float(m["w"])
		var mr := Rect2(Vector2(float(m["x"]) - mw * 0.5, float(m["y"])) + off, Vector2(mw, 22.0))
		draw_rect(mr, Color(0.68, 0.44, 0.22))
		draw_rect(mr, Color(1.0, 0.84, 0.38), false, 2.8)

	# 5. Bouncy Giant Lily Pads, Thorns & Cracked Crates
	for sp in _springs:
		var sp_p: Vector2 = (sp["pos"] as Vector2) + off
		var sq: float = float(sp["squash"])
		var rx: float = 38.0 * (1.0 + sq * 0.25)
		var ry: float = 12.0 * (1.0 - sq * 0.4)
		draw_set_transform(sp_p, 0.0, Vector2(rx / 38.0, ry / 12.0))
		draw_circle(Vector2.ZERO, 24.0, Color(0.24, 0.78, 0.36))
		draw_circle(Vector2(0.0, -8.0), 10.0, Color(1.0, 0.62, 0.82))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	for th in _thorns:
		var tr := Rect2(th.position + off, th.size)
		draw_rect(tr, Color(0.38, 0.14, 0.28))
		var bx: float = tr.position.x + 8.0
		while bx < tr.position.x + tr.size.x - 4.0:
			draw_colored_polygon(PackedVector2Array([
				Vector2(bx - 7.0, tr.position.y + tr.size.y),
				Vector2(bx, tr.position.y - 8.0),
				Vector2(bx + 7.0, tr.position.y + tr.size.y),
			]), Color(0.76, 0.24, 0.44))
			bx += 16.0

	for cr in _crates:
		if bool(cr["broken"]):
			continue
		var cp: Vector2 = (cr["pos"] as Vector2) + off
		if _tex_crate != null:
			draw_texture_rect(_tex_crate, Rect2(cp - Vector2(30.0, 30.0), Vector2(60.0, 60.0)), false)

	# 6. Steaming Cast-Iron Seafood Boil Pot & Cheering Swamp Friends at the Goal!
	var bp_s: Vector2 = _boil_pos + off
	if _tex_friends != null:
		var cheer_hop: float = absf(sin(_time * (12.0 if state == State.BOIL_CELEBRATE else 4.5))) * (18.0 if state == State.BOIL_CELEBRATE else 6.0)
		draw_texture_rect(_tex_friends, Rect2(bp_s + Vector2(62.0, -108.0 - cheer_hop), Vector2(148.0, 106.0)), false)
	if _tex_pot != null:
		draw_circle(bp_s + Vector2(0.0, -56.0), 86.0, Color(1.0, 0.62, 0.22, 0.16 + 0.06 * sin(_time * 6.0)))
		draw_texture_rect(_tex_pot, Rect2(bp_s + Vector2(-72.0, -138.0), Vector2(144.0, 144.0)), false)

	# 7. Juicy Pink Shrimp & Golden King Prawns!
	for sh in _shrimps:
		if bool(sh["taken"]):
			continue
		var sp2: Vector2 = (sh["pos"] as Vector2) + Vector2(0.0, sin(_time * 4.5 + float(sh["ph"])) * 5.0) + off
		if _tex_shrimp != null:
			draw_texture_rect(_tex_shrimp, Rect2(sp2 - Vector2(26.0, 26.0), Vector2(52.0, 52.0)), false)

	for pr in _prawns:
		if bool(pr["taken"]):
			continue
		var pp2: Vector2 = (pr["pos"] as Vector2) + Vector2(0.0, sin(_time * 3.8 + float(pr["ph"])) * 7.0) + off
		draw_circle(pp2, 36.0 + sin(_time * 6.0) * 4.0, Color(1.0, 0.88, 0.30, 0.24))
		if _tex_prawn != null:
			draw_texture_rect(_tex_prawn, Rect2(pp2 - Vector2(34.0, 34.0), Vector2(68.0, 68.0)), false)

	# Shrimp flying into Boil Pot during celebration!
	for ts in _thrown_shrimp:
		if bool(ts["done"]) or _celebrate_t < float(ts["delay"]):
			continue
		var tu: float = clampf(float(ts["t"]), 0.0, 1.0)
		var p_a: Vector2 = pos + Vector2(20.0, -12.0) + off
		var p_b: Vector2 = bp_s + Vector2(0.0, -82.0)
		var arc_p: Vector2 = p_a.lerp(p_b, tu) + Vector2(0.0, -sin(PI * tu) * 115.0)
		var t_t: Texture2D = _tex_prawn if bool(ts["gold"]) else _tex_shrimp
		if t_t != null:
			draw_texture_rect(t_t, Rect2(arc_p - Vector2(24.0, 24.0), Vector2(48.0, 48.0)), false)

	# 8. Bayou Enemies (Crabs, Swamp Skeeters, Snapping Turtles)
	for en in _enemies:
		if not bool(en["alive"]):
			continue
		var ep: Vector2 = Vector2(float(en["x"]), float(en["y"])) + off
		var k: String = String(en["kind"])
		var flip_x: float = 1.0 if float(en["vx"]) >= 0.0 else -1.0
		if k == "crab" and _tex_crab != null:
			draw_texture_rect(_tex_crab, Rect2(ep - Vector2(36.0, 28.0), Vector2(72.0, 56.0)), false)
		elif k == "skeeter" and _tex_skeeter != null:
			draw_set_transform(ep, 0.0, Vector2(-flip_x, 1.0))
			draw_texture_rect(_tex_skeeter, Rect2(Vector2(-38.0, -32.0), Vector2(76.0, 64.0)), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		elif k == "turtle" and _tex_turtle != null:
			draw_set_transform(ep, 0.0, Vector2(flip_x, 1.0))
			draw_texture_rect(_tex_turtle, Rect2(Vector2(-42.0, -30.0), Vector2(84.0, 60.0)), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 9. Chef Chompy the Bayou Crocodile + Comic SNAP! Bite Arc!
	var blink_hide: bool = (_invuln_t > 0.0 and int(_time * 22.0) % 2 == 0)
	if not blink_hide:
		var cp2: Vector2 = pos + off
		var c_tex: Texture2D = _tex_idle
		if _bite_t > 0.0 or _dash_t > 0.0:
			c_tex = _tex_bite
		elif _pounding:
			c_tex = _tex_pound
		elif not on_ground:
			c_tex = _tex_jump
		elif absf(vel.x) > 40.0 and int(_run_anim) % 2 == 1:
			c_tex = _tex_run

		if _dash_t > 0.0:
			draw_circle(cp2, 46.0, Color(0.56, 0.96, 1.0, 0.30))
		if c_tex != null:
			draw_set_transform(cp2 + Vector2(0.0, -8.0), 0.0, Vector2(facing, 1.0))
			draw_texture_rect(c_tex, Rect2(Vector2(-56.0, -48.0), Vector2(112.0, 88.0)), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Punchy Comic White-Gold Bite Crescent during SNAP!
		if _bite_t > 0.0:
			var bite_p: Vector2 = cp2 + Vector2(facing * 54.0, -4.0)
			var a0: float = -1.1 if facing > 0.0 else (PI - 1.1)
			draw_arc(bite_p, 34.0, a0, a0 + 2.2, 16, Color(1.0, 0.96, 0.64, _bite_t * 4.0), 6.0)

	# 10. Particles & Comic Floating Popups
	for p in _particles:
		var pu: float = 1.0 - float(p["age"]) / float(p["life"])
		var pc: Color = p["col"]
		draw_circle((p["pos"] as Vector2) + off, float(p["r"]) * pu, Color(pc.r, pc.g, pc.b, pu))

	var font: Font = ThemeDB.fallback_font
	if font != null:
		for po in _popups:
			var qu: float = 1.0 - float(po["age"]) / float(po["life"])
			var qp: Vector2 = (po["pos"] as Vector2) + off
			var qc: Color = po["col"]
			draw_string(font, qp + Vector2(-118.0, 2.0), String(po["text"]), HORIZONTAL_ALIGNMENT_CENTER, 236.0, 15, Color(0.05, 0.06, 0.04, qu * 0.9))
			draw_string(font, qp + Vector2(-120.0, 0.0), String(po["text"]), HORIZONTAL_ALIGNMENT_CENTER, 240.0, 15, Color(qc.r, qc.g, qc.b, qu))
