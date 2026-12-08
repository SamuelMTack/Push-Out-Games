class_name PlayerController
extends CharacterBody3D
## Responsive arcade boomer-shooter FPS CharacterBody3D controller.
## Features WASD + Arrows, mouse look + keyboard yaw fallback, jump w/ coyote & buffer,
## sprint, tactical dash, ADS/scope zoom, 7-weapon arsenal w/ hitscan/pierce/projectile,
## HP + Shield armor, and all 5 timed super power-up buffs.

signal weapon_changed(weapon_id: String)
signal ammo_changed(weapon_id: String, mag: int, reserve: int, infinite: bool, reloading: bool)
signal stats_changed(hp: float, max_hp: float, shield: float, max_shield: float)
signal player_damaged(amount: float, hit_angle_rad: float, blocked_by_invuln: bool)
signal player_healed(amount: float)
signal player_died
signal shot_fired(weapon_id: String)
signal hit_confirmed(is_crit: bool, killed: bool)
signal tracer_requested(from_pos: Vector3, to_pos: Vector3, color: Color, width: float, life: float)
signal impact_requested(pos: Vector3, normal: Vector3, color: Color)
signal projectile_requested(start_pos: Vector3, dir: Vector3, speed: float, dmg: float, color: Color, splash: float, knockback: float, is_rocket: bool)
signal buff_picked_up(powerup_id: String, label: String, color: Color)

const EYE_HEIGHT := 1.56
const BASE_SPEED := 7.8
const SPRINT_MULT := 1.40
const JUMP_VEL := 7.6
const GRAVITY := 20.5
const DASH_SPEED := 19.5
const DASH_DURATION := 0.18
const DASH_COOLDOWN := 1.55

var head: Node3D
var camera: Camera3D
var viewmodel: WeaponViewmodel

var max_hp: float = 100.0
var hp: float = 100.0
var max_shield: float = 100.0
var shield: float = 25.0
var alive: bool = true
var input_enabled: bool = true

var owned_weapons: Dictionary = {} # weapon_id -> bool
var mag_ammo: Dictionary = {}      # weapon_id -> int
var reserve_ammo: Dictionary = {}  # weapon_id -> int
var current_weapon_id: String = "pistol"
var last_weapon_id: String = "pistol"

var shots_fired_count: int = 0
var shots_hit_count: int = 0

# Timed super power-up remaining durations (seconds)
var buffs: Dictionary = {
	"quad_damage": 0.0,
	"hyper_speed": 0.0,
	"overdrive": 0.0,
	"invuln": 0.0,
	"radar": 0.0,
}

var _yaw: float = 0.0
var _pitch: float = 0.0
var _coyote_t: float = 0.0
var _jump_buf_t: float = 0.0
var _dash_t: float = 0.0
var _dash_cd_t: float = 0.0
var _dash_dir := Vector3.ZERO
var _fire_cd: float = 0.0
var _reloading: bool = false
var _reload_t: float = 0.0
var _reload_dur: float = 1.0
var _spinup_t: float = 0.0
var _ads_alpha: float = 0.0
var _bob_t: float = 0.0
var _step_dist: float = 0.0
var _shake_amp: float = 0.0
var _bloom_deg: float = 0.0
var _chill_t: float = 0.0
var _semi_lock: bool = false
var _hazard_tick_t: float = 0.0


func _ready() -> void:
	collision_layer = 2 # Player
	collision_mask = 1  # World
	floor_max_angle = deg_to_rad(46.0)
	add_to_group("player")

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.46
	cap.height = 1.82
	col.shape = cap
	col.position = Vector3(0.0, 0.91, 0.0)
	add_child(col)

	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0.0, EYE_HEIGHT, 0.0)
	add_child(head)

	camera = Camera3D.new()
	camera.name = "FpsCamera"
	camera.current = true
	camera.fov = GameState.base_fov
	camera.near = 0.04
	camera.far = 140.0
	head.add_child(camera)

	viewmodel = WeaponViewmodel.new()
	viewmodel.name = "WeaponViewmodel"
	camera.add_child(viewmodel)


func init_loadout(spawn_pos: Vector3, spawn_yaw: float, starting_weapons: Array[String]) -> void:
	global_position = spawn_pos
	velocity = Vector3.ZERO
	_yaw = spawn_yaw
	_pitch = 0.0
	rotation.y = _yaw
	head.rotation.x = 0.0

	alive = true
	hp = max_hp
	shield = 25.0
	shots_fired_count = 0
	shots_hit_count = 0
	_reloading = false
	_reload_t = 0.0
	_fire_cd = 0.0
	_dash_t = 0.0
	_dash_cd_t = 0.0
	_chill_t = 0.0
	_shake_amp = 0.0
	_bloom_deg = 0.0
	for k in buffs.keys():
		buffs[k] = 0.0

	owned_weapons.clear()
	mag_ammo.clear()
	reserve_ammo.clear()
	for wid in WeaponDatabase.ORDER:
		var d: Dictionary = WeaponDatabase.get_weapon(wid)
		owned_weapons[wid] = starting_weapons.has(wid)
		mag_ammo[wid] = int(d["mag_size"])
		reserve_ammo[wid] = int(d["start_reserve"])

	owned_weapons["pistol"] = true
	var best_start: String = starting_weapons[starting_weapons.size() - 1] if not starting_weapons.is_empty() else "pistol"
	current_weapon_id = best_start
	last_weapon_id = "pistol"
	viewmodel.equip(current_weapon_id, true)
	_emit_ammo()
	stats_changed.emit(hp, max_hp, shield, max_shield)
	weapon_changed.emit(current_weapon_id)


func unlock_or_refill_weapon(weapon_id: String) -> bool:
	## Returns true if this was a brand-new weapon unlock (false = converted to big ammo refill).
	var d: Dictionary = WeaponDatabase.get_weapon(weapon_id)
	var is_new: bool = not bool(owned_weapons.get(weapon_id, false))
	owned_weapons[weapon_id] = true
	GameState.register_campaign_weapon(weapon_id)
	if is_new:
		mag_ammo[weapon_id] = int(d["mag_size"])
		reserve_ammo[weapon_id] = int(d["start_reserve"])
		switch_weapon(weapon_id)
		SfxPlayer.play_gun_unlock()
		return true
	var max_r: int = int(d["max_reserve"])
	var add_a: int = int(d["pickup_ammo"]) * 2
	reserve_ammo[weapon_id] = mini(max_r, int(reserve_ammo.get(weapon_id, 0)) + add_a)
	mag_ammo[weapon_id] = int(d["mag_size"])
	_emit_ammo()
	SfxPlayer.play_pickup()
	return false


func try_collect_powerup(powerup_id: String) -> bool:
	var d: Dictionary = PowerupDatabase.get_powerup(powerup_id)
	var col: Color = d["color"] as Color
	match powerup_id:
		"medkit":
			if hp >= max_hp - 0.5:
				return false
			var heal: float = float(d["value"])
			hp = minf(max_hp, hp + heal)
			stats_changed.emit(hp, max_hp, shield, max_shield)
			player_healed.emit(heal)
			SfxPlayer.play_pickup()
			buff_picked_up.emit(powerup_id, "+%d HEALTH" % int(heal), col)
			return true
		"armor":
			if shield >= max_shield - 0.5:
				return false
			var add_s: float = float(d["value"])
			shield = minf(max_shield, shield + add_s)
			stats_changed.emit(hp, max_hp, shield, max_shield)
			SfxPlayer.play_pickup()
			buff_picked_up.emit(powerup_id, "+%d SHIELD" % int(add_s), col)
			return true
		"ammo":
			var gained: bool = false
			for wid in WeaponDatabase.ORDER:
				if not bool(owned_weapons.get(wid, false)):
					continue
				var wd: Dictionary = WeaponDatabase.get_weapon(wid)
				if bool(wd["infinite_reserve"]):
					continue
				var max_r: int = int(wd["max_reserve"])
				var cur_r: int = int(reserve_ammo.get(wid, 0))
				var bonus: int = maxi(int(wd["pickup_ammo"]), int(round(float(max_r) * 0.45)))
				if cur_r < max_r:
					reserve_ammo[wid] = mini(max_r, cur_r + bonus)
					gained = true
			if not gained:
				# Still allow picking up ammo if current mag is partial
				var cwd: Dictionary = WeaponDatabase.get_weapon(current_weapon_id)
				if int(mag_ammo[current_weapon_id]) < int(cwd["mag_size"]):
					mag_ammo[current_weapon_id] = int(cwd["mag_size"])
				else:
					return false
			_emit_ammo()
			SfxPlayer.play_pickup()
			buff_picked_up.emit(powerup_id, "AMMO REFILLED!", col)
			return true
		_:
			if buffs.has(powerup_id):
				var dur: float = float(d["duration"])
				buffs[powerup_id] = maxf(float(buffs[powerup_id]), dur)
				if powerup_id == "overdrive":
					# Top off active magazine instantly for instant gratification!
					var cwd: Dictionary = WeaponDatabase.get_weapon(current_weapon_id)
					mag_ammo[current_weapon_id] = int(cwd["mag_size"])
					_reloading = false
					_emit_ammo()
				SfxPlayer.play_powerup()
				buff_picked_up.emit(powerup_id, "%s (%ds)" % [String(d["name"]).to_upper(), int(dur)], col)
				return true
	return false


func is_buff_active(bid: String) -> bool:
	return float(buffs.get(bid, 0.0)) > 0.0


func get_buff_time(bid: String) -> float:
	return float(buffs.get(bid, 0.0))


func get_dash_ready_ratio() -> float:
	if _dash_cd_t <= 0.0:
		return 1.0
	return clampf(1.0 - _dash_cd_t / DASH_COOLDOWN, 0.0, 1.0)


func get_reload_ratio() -> float:
	if not _reloading or _reload_dur <= 0.01:
		return 0.0
	return clampf(1.0 - _reload_t / _reload_dur, 0.0, 1.0)


func is_reloading() -> bool:
	return _reloading


func get_bloom_ratio() -> float:
	return clampf(_bloom_deg / 6.5, 0.0, 1.0)


func get_scope_zoom_alpha() -> float:
	if current_weapon_id == "rail":
		return _ads_alpha
	return 0.0


func get_speed_lines_alpha() -> float:
	var a: float = 0.0
	if _dash_t > 0.0:
		a = maxf(a, 0.92)
	if is_buff_active("hyper_speed") and Vector2(velocity.x, velocity.z).length() > 8.5:
		a = maxf(a, 0.42)
	return a


func get_accuracy_percent() -> float:
	if shots_fired_count <= 0:
		return 0.0
	return clampf(100.0 * float(shots_hit_count) / float(shots_fired_count), 0.0, 100.0)


func switch_weapon(weapon_id: String) -> void:
	if weapon_id == current_weapon_id:
		return
	if not bool(owned_weapons.get(weapon_id, false)):
		return
	last_weapon_id = current_weapon_id
	current_weapon_id = weapon_id
	_reloading = false
	_reload_t = 0.0
	_spinup_t = 0.0
	_fire_cd = 0.14
	viewmodel.equip(weapon_id, false)
	SfxPlayer.play_swap()
	weapon_changed.emit(weapon_id)
	_emit_ammo()


func cycle_weapon(step: int) -> void:
	var owned_list: Array[String] = []
	for wid in WeaponDatabase.ORDER:
		if bool(owned_weapons.get(wid, false)):
			owned_list.append(wid)
	if owned_list.size() <= 1:
		return
	var idx: int = owned_list.find(current_weapon_id)
	var next_i: int = (idx + step + owned_list.size()) % owned_list.size()
	switch_weapon(owned_list[next_i])


func apply_damage(amount: float, source_pos: Vector3, apply_chill: bool = false, is_self: bool = false) -> void:
	if not alive or amount <= 0.0:
		return
	var flat_to: Vector3 = source_pos - global_position
	flat_to.y = 0.0
	var local_dir: Vector3 = global_transform.basis.inverse() * flat_to
	var angle: float = atan2(local_dir.x, -local_dir.z)

	if is_buff_active("invuln") and not is_self:
		SfxPlayer.play_shield_block()
		player_damaged.emit(0.0, angle, true)
		return

	if apply_chill:
		_chill_t = maxf(_chill_t, 1.9)

	var dmg_left: float = amount
	if shield > 0.0:
		var absorbed: float = minf(shield, dmg_left * 0.60)
		shield -= absorbed
		dmg_left -= absorbed
	hp = maxf(0.0, hp - dmg_left)
	_shake_amp = maxf(_shake_amp, clampf(amount * 0.0085, 0.03, 0.16))
	SfxPlayer.play_hurt()
	stats_changed.emit(hp, max_hp, shield, max_shield)
	player_damaged.emit(amount, angle, false)

	if hp <= 0.0:
		alive = false
		player_died.emit()


func apply_hazard_tick(delta: float, on_hazard: bool, dps: float) -> void:
	if not alive or not on_hazard or not is_on_floor():
		_hazard_tick_t = 0.18
		return
	_hazard_tick_t -= delta
	if _hazard_tick_t <= 0.0:
		_hazard_tick_t = 0.45
		apply_damage(dps * 0.45, global_position + Vector3(0, -1, 0), false)


func add_screen_shake(amp: float) -> void:
	_shake_amp = maxf(_shake_amp, amp)


func unlock_all_sandbox_weapons() -> void:
	for wid in WeaponDatabase.ORDER:
		owned_weapons[wid] = true
		var wd: Dictionary = WeaponDatabase.get_weapon(wid)
		if int(reserve_ammo.get(wid, 0)) < int(wd["start_reserve"]):
			reserve_ammo[wid] = int(wd["start_reserve"])
	weapon_changed.emit(current_weapon_id)
	_emit_ammo()


func _unhandled_input(event: InputEvent) -> void:
	if not alive or not input_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		var sens: float = GameState.mouse_sensitivity * lerpf(1.0, 0.48, get_scope_zoom_alpha())
		_yaw -= mm.relative.x * sens
		var dy: float = mm.relative.y * sens * (-1.0 if GameState.invert_y else 1.0)
		_pitch = clampf(_pitch - dy, deg_to_rad(-82.0), deg_to_rad(82.0))
		rotation.y = _yaw
		viewmodel.add_mouse_sway(mm.relative)
	elif event is InputEventMouseButton and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				cycle_weapon(-1)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				cycle_weapon(1)
	elif event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			match k.keycode:
				KEY_1: switch_weapon("pistol")
				KEY_2: switch_weapon("shotgun")
				KEY_3: switch_weapon("smg")
				KEY_4: switch_weapon("plasma")
				KEY_5: switch_weapon("rail")
				KEY_6: switch_weapon("minigun")
				KEY_7: switch_weapon("rocket")
				KEY_Q:
					if last_weapon_id != current_weapon_id and bool(owned_weapons.get(last_weapon_id, false)):
						switch_weapon(last_weapon_id)
					else:
						cycle_weapon(1)


func _physics_process(delta: float) -> void:
	if not alive or not input_enabled:
		return

	# Tick timed power-ups
	for bid in buffs.keys():
		var cur: float = float(buffs[bid])
		if cur > 0.0:
			buffs[bid] = maxf(0.0, cur - delta)
	if _chill_t > 0.0:
		_chill_t = maxf(0.0, _chill_t - delta)

	# Trackpad/keyboard yaw fallback via Left/Right arrow keys
	var turn_axis: float = Input.get_axis("turn_right", "turn_left")
	if absf(turn_axis) > 0.01:
		_yaw += turn_axis * delta * 2.35
		rotation.y = _yaw

	var wdata: Dictionary = WeaponDatabase.get_weapon(current_weapon_id)
	var hyper_mult: float = 1.48 if is_buff_active("hyper_speed") else 1.0
	var chill_mult: float = 0.68 if _chill_t > 0.0 else 1.0
	var weapon_move_mult: float = float(wdata["move_mult"])

	var input_vec := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_forward", "move_back")
	)
	if input_vec.length() > 1.0:
		input_vec = input_vec.normalized()

	var move_dir: Vector3 = (global_transform.basis * Vector3(input_vec.x, 0.0, input_vec.y))
	move_dir.y = 0.0
	if move_dir.length_squared() > 0.001:
		move_dir = move_dir.normalized()

	var wants_ads: bool = Input.is_action_pressed("alt_fire") and not _reloading and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var sprinting: bool = Input.is_action_pressed("sprint") and input_vec.y < -0.15 and not wants_ads

	# Dash burst (C / Ctrl)
	if _dash_cd_t > 0.0:
		_dash_cd_t = maxf(0.0, _dash_cd_t - delta)
	if Input.is_action_just_pressed("dash") and _dash_cd_t <= 0.0:
		_dash_t = DASH_DURATION
		_dash_cd_t = DASH_COOLDOWN * (0.65 if is_buff_active("hyper_speed") else 1.0)
		_dash_dir = move_dir if move_dir.length_squared() > 0.01 else (-global_transform.basis.z)
		_dash_dir.y = 0.0
		_dash_dir = _dash_dir.normalized()
		SfxPlayer.play_dash()

	# Jump with coyote time & jump buffer
	if is_on_floor():
		_coyote_t = 0.12
	else:
		_coyote_t = maxf(0.0, _coyote_t - delta)

	if Input.is_action_just_pressed("jump"):
		_jump_buf_t = 0.12
	else:
		_jump_buf_t = maxf(0.0, _jump_buf_t - delta)

	if _jump_buf_t > 0.0 and _coyote_t > 0.0:
		velocity.y = JUMP_VEL * (1.16 if is_buff_active("hyper_speed") else 1.0)
		_jump_buf_t = 0.0
		_coyote_t = 0.0
		SfxPlayer.play_jump()

	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	if _dash_t > 0.0:
		_dash_t -= delta
		velocity.x = _dash_dir.x * DASH_SPEED * hyper_mult
		velocity.z = _dash_dir.z * DASH_SPEED * hyper_mult
	else:
		var spd: float = BASE_SPEED * weapon_move_mult * hyper_mult * chill_mult
		if sprinting:
			spd *= SPRINT_MULT
		elif wants_ads:
			spd *= 0.72
		var accel: float = 14.0 if is_on_floor() else 5.2
		var fric: float = 12.5 if is_on_floor() else 2.2
		if move_dir.length_squared() > 0.01:
			velocity.x = lerpf(velocity.x, move_dir.x * spd, minf(1.0, delta * accel))
			velocity.z = lerpf(velocity.z, move_dir.z * spd, minf(1.0, delta * accel))
		else:
			velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * fric))
			velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * fric))

	move_and_slide()

	# Footstep cadence
	var horiz_spd: float = Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horiz_spd > 1.8 and _dash_t <= 0.0:
		_step_dist += horiz_spd * delta
		var stride: float = 2.65 if sprinting else 2.35
		if _step_dist >= stride:
			_step_dist = 0.0
			SfxPlayer.play_step()
	else:
		_step_dist = 0.0

	# Reload & firing logic
	_tick_weapons(delta, wdata)

	# Smooth ADS FOV, sprint FOV boost, head-bob & screen shake
	_ads_alpha = lerpf(_ads_alpha, 1.0 if wants_ads else 0.0, minf(1.0, delta * 12.5))
	var target_fov: float = GameState.base_fov
	if sprinting and horiz_spd > 3.0:
		target_fov += 6.5
	if is_buff_active("hyper_speed"):
		target_fov += 6.0
	if _dash_t > 0.0:
		target_fov += 10.0
	var zoom_fov: float = float(wdata["zoom_fov"])
	camera.fov = lerpf(camera.fov, lerpf(target_fov, zoom_fov, _ads_alpha), minf(1.0, delta * 12.0))

	_shake_amp = maxf(0.0, _shake_amp - delta * 0.65)
	_bloom_deg = lerpf(_bloom_deg, 0.0, minf(1.0, delta * 8.5))
	var head_bob_y: float = 0.0
	if is_on_floor() and horiz_spd > 0.6 and GameState.head_bob_enabled and _ads_alpha < 0.5:
		_bob_t += delta * (11.2 if sprinting else 8.2)
		head_bob_y = sin(_bob_t) * (0.062 if sprinting else 0.038) * clampf(horiz_spd / BASE_SPEED, 0.0, 1.3)
	else:
		_bob_t = lerpf(_bob_t, 0.0, minf(1.0, delta * 6.0))

	var sx: float = randf_range(-_shake_amp, _shake_amp)
	var sy: float = randf_range(-_shake_amp, _shake_amp)
	head.position = Vector3(sx * 0.45, EYE_HEIGHT + head_bob_y + sy * 0.45, 0.0)
	head.rotation.x = clampf(_pitch + sy * 0.25, deg_to_rad(-84.0), deg_to_rad(84.0))
	head.rotation.z = lerpf(head.rotation.z, -input_vec.x * 0.022, minf(1.0, delta * 9.0))

	var minigun_spin: bool = (current_weapon_id == "minigun" and Input.is_action_pressed("fire") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not _reloading and int(mag_ammo["minigun"]) > 0)
	var hide_vm: bool = (current_weapon_id == "rail" and _ads_alpha > 0.65)
	viewmodel.update_state(
		delta, horiz_spd / BASE_SPEED, is_on_floor(), sprinting,
		_reloading, get_reload_ratio(), _ads_alpha, minigun_spin,
		is_buff_active("quad_damage"), hide_vm
	)


func _tick_weapons(delta: float, wdata: Dictionary) -> void:
	if _fire_cd > 0.0:
		_fire_cd = maxf(0.0, _fire_cd - delta)

	if _reloading:
		var rspeed: float = 1.45 if is_buff_active("hyper_speed") else 1.0
		_reload_t -= delta * rspeed
		if _reload_t <= 0.0:
			_finish_reload()
		return

	if Input.is_action_just_pressed("reload"):
		_try_start_reload()
		return

	var trigger_held: bool = Input.is_action_pressed("fire") and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Input.is_key_pressed(KEY_F))
	if not trigger_held:
		_semi_lock = false
		_spinup_t = maxf(0.0, _spinup_t - delta * 2.5)
		return

	var is_auto: bool = bool(wdata["auto"]) or is_buff_active("overdrive")
	if not is_auto and _semi_lock:
		return

	var need_spin: float = float(wdata["spinup"])
	if need_spin > 0.0 and not is_buff_active("overdrive"):
		_spinup_t = minf(need_spin, _spinup_t + delta)
		if _spinup_t < need_spin:
			return

	if _fire_cd > 0.0:
		return

	var overdrive: bool = is_buff_active("overdrive")
	var cur_mag: int = int(mag_ammo.get(current_weapon_id, 0))
	if cur_mag <= 0 and not overdrive:
		if bool(wdata["infinite_reserve"]) or int(reserve_ammo.get(current_weapon_id, 0)) > 0:
			_try_start_reload()
		else:
			SfxPlayer.play_empty()
			_fire_cd = 0.30
			# Auto-fallback to pistol when a gun runs completely dry!
			if current_weapon_id != "pistol":
				switch_weapon("pistol")
		return

	_semi_lock = true
	if not overdrive:
		mag_ammo[current_weapon_id] = cur_mag - 1

	var rate_mult: float = 1.75 if overdrive else 1.0
	_fire_cd = 1.0 / (float(wdata["fire_rate"]) * rate_mult)

	_fire_weapon(wdata)
	_emit_ammo()

	if int(mag_ammo[current_weapon_id]) <= 0 and not overdrive:
		if bool(wdata["infinite_reserve"]) or int(reserve_ammo.get(current_weapon_id, 0)) > 0:
			_try_start_reload()


func _try_start_reload() -> void:
	if _reloading:
		return
	var wd: Dictionary = WeaponDatabase.get_weapon(current_weapon_id)
	var max_m: int = int(wd["mag_size"])
	if int(mag_ammo.get(current_weapon_id, 0)) >= max_m:
		return
	if not bool(wd["infinite_reserve"]) and int(reserve_ammo.get(current_weapon_id, 0)) <= 0:
		SfxPlayer.play_empty()
		return
	_reloading = true
	_reload_dur = float(wd["reload_sec"])
	_reload_t = _reload_dur
	SfxPlayer.play_reload()
	_emit_ammo()


func _finish_reload() -> void:
	_reloading = false
	var wd: Dictionary = WeaponDatabase.get_weapon(current_weapon_id)
	var max_m: int = int(wd["mag_size"])
	var cur_m: int = int(mag_ammo.get(current_weapon_id, 0))
	var need: int = max_m - cur_m
	if bool(wd["infinite_reserve"]):
		mag_ammo[current_weapon_id] = max_m
	else:
		var avail: int = int(reserve_ammo.get(current_weapon_id, 0))
		var take: int = mini(need, avail)
		mag_ammo[current_weapon_id] = cur_m + take
		reserve_ammo[current_weapon_id] = avail - take
	_emit_ammo()


func _fire_weapon(wd: Dictionary) -> void:
	var wid: String = String(wd["id"])
	var quad: bool = is_buff_active("quad_damage")
	var dmg_mult: float = 2.5 if quad else 1.0
	var base_dmg: float = float(wd["damage"]) * dmg_mult
	var crit_mult: float = float(wd["crit_mult"])
	var pellets: int = int(wd["pellets"])
	var spread_deg: float = float(wd["spread_deg"]) * lerpf(1.0, 0.35, _ads_alpha) + _bloom_deg * 0.25
	var max_range: float = float(wd["range"])
	var pierce: int = int(wd["pierce"])
	var kb: float = float(wd["knockback"])
	var col: Color = Color("#FF3B9A") if quad else (wd["color"] as Color)

	var cam_origin: Vector3 = camera.global_position
	var cam_fwd: Vector3 = -camera.global_transform.basis.z
	var cam_right: Vector3 = camera.global_transform.basis.x
	var cam_up: Vector3 = camera.global_transform.basis.y
	var muzzle_pos: Vector3 = viewmodel.get_muzzle_world_pos()
	if current_weapon_id == "rail" and _ads_alpha > 0.65:
		muzzle_pos = cam_origin + cam_fwd * 0.35 - cam_up * 0.08

	SfxPlayer.play_weapon_fire(wid, quad)
	viewmodel.trigger_fire(float(wd["recoil_kick"]), quad)
	var p_kick: float = float(wd["pitch_kick"]) * lerpf(1.0, 0.65, _ads_alpha)
	_pitch = clampf(_pitch + deg_to_rad(p_kick * 0.42), deg_to_rad(-82.0), deg_to_rad(82.0))
	_shake_amp = maxf(_shake_amp, float(wd["recoil_kick"]) * 0.28)
	_bloom_deg = minf(6.5, _bloom_deg + float(wd["recoil_kick"]) * 14.0)

	shots_fired_count += 1
	shot_fired.emit(wid)

	if String(wd["mode"]) == "projectile":
		var dir: Vector3 = _apply_spread(cam_fwd, cam_right, cam_up, spread_deg)
		# Aim convergence from muzzle toward crosshair ray point
		var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		var aim_q := PhysicsRayQueryParameters3D.create(cam_origin, cam_origin + dir * max_range, 1 | 4)
		var aim_hit: Dictionary = space.intersect_ray(aim_q)
		var aim_target: Vector3 = (aim_hit["position"] as Vector3) if not aim_hit.is_empty() else (cam_origin + dir * 40.0)
		var spawn_p: Vector3 = cam_origin + cam_fwd * 0.52 + cam_right * 0.08 - cam_up * 0.06
		var proj_dir: Vector3 = (aim_target - spawn_p).normalized()
		projectile_requested.emit(
			spawn_p, proj_dir, float(wd["proj_speed"]), base_dmg, col,
			float(wd["splash_radius"]), kb, wid == "rocket"
		)
		return

	# Hitscan (supports multi-pellet shotgun & multi-enemy piercing railgun!)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var any_hit: bool = false
	var any_crit: bool = false
	var any_kill: bool = false

	for _pi in range(pellets):
		var dir: Vector3 = _apply_spread(cam_fwd, cam_right, cam_up, spread_deg)
		var excludes: Array[RID] = [get_rid()]
		var end_pos: Vector3 = cam_origin + dir * max_range
		var hits_left: int = pierce

		while hits_left > 0:
			var q := PhysicsRayQueryParameters3D.create(cam_origin, cam_origin + dir * max_range, 1 | 4)
			q.exclude = excludes
			var res: Dictionary = space.intersect_ray(q)
			if res.is_empty():
				break
			var hp_pt: Vector3 = res["position"] as Vector3
			var hn: Vector3 = res["normal"] as Vector3
			var col_obj: Object = res["collider"]
			end_pos = hp_pt

			if col_obj != null and col_obj.has_method("take_damage"):
				any_hit = true
				var is_crit: bool = col_obj.has_method("is_headshot_point") and bool(col_obj.call("is_headshot_point", hp_pt))
				if is_crit:
					any_crit = true
				var dealt: float = base_dmg * (crit_mult if is_crit else 1.0)
				# Slight fair shotgun falloff at very long distances
				if wid == "shotgun":
					var d_dist: float = cam_origin.distance_to(hp_pt)
					dealt *= clampf(1.22 - d_dist / 36.0, 0.35, 1.0)
				var en_node := col_obj as EnemyEntity
				var was_alive: bool = en_node != null and en_node.alive
				col_obj.call("take_damage", roundf(dealt), is_crit, hp_pt, dir, kb / float(maxi(1, pellets / 2)))
				if was_alive and (en_node == null or not en_node.alive):
					any_kill = true
				impact_requested.emit(hp_pt, hn, Color("#FFD24A") if is_crit else col)
				excludes.append(res["rid"] as RID)
				hits_left -= 1
			else:
				impact_requested.emit(hp_pt, hn, col)
				break

		var t_width: float = 0.055 if wid == "rail" else (0.014 if wid == "shotgun" else 0.020)
		var t_life: float = 0.28 if wid == "rail" else 0.065
		tracer_requested.emit(muzzle_pos, end_pos, col, t_width, t_life)

	if any_hit:
		shots_hit_count += 1
		if not any_kill:
			SfxPlayer.play_hit(any_crit)
		hit_confirmed.emit(any_crit, any_kill)


func _apply_spread(fwd: Vector3, right: Vector3, up: Vector3, deg: float) -> Vector3:
	if deg <= 0.001:
		return fwd
	var rad: float = deg_to_rad(deg)
	var a: float = randf_range(0.0, TAU)
	var r: float = sqrt(randf()) * tan(rad)
	return (fwd + right * (cos(a) * r) + up * (sin(a) * r)).normalized()


func _emit_ammo() -> void:
	var wd: Dictionary = WeaponDatabase.get_weapon(current_weapon_id)
	ammo_changed.emit(
		current_weapon_id,
		int(mag_ammo.get(current_weapon_id, 0)),
		int(reserve_ammo.get(current_weapon_id, 0)),
		bool(wd["infinite_reserve"]),
		_reloading
	)
