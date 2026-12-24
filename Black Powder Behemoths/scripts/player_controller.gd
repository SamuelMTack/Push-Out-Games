class_name PlayerController
extends CharacterBody3D
## First-Person "Steel & Buckshot" Dual-Wield Controller for Black Powder Behemoths.
## - Right Hand: Heavy Steel Arming Sword (3-hit slash/thrust combo + timed Parry [F / MMB])
## - Left Hand: Brass-Bound Sawed-Off Blunderbuss (4 Medieval Shell Types [1-4 / Wheel],
##   hip-flick Break-Action Reload [R], + Aggressive Alchemy auto-reload on Parries & Slashes!)

enum AmmoType { BUCKSHOT = 0, SILVER_SALT = 1, DRAGONS_BREATH = 2, CANNON_SLUG = 3 }

const AMMO_INFO := [
	{"id": "buckshot", "name": "Iron Buckshot", "short": "BUCKSHOT", "col": Color(0.95, 0.72, 0.34), "desc": "Shatters wooden shields, cracked secret walls & blasts foes into traps."},
	{"id": "salt", "name": "Silver Rock-Salt", "short": "ROCK-SALT", "col": Color(0.62, 0.92, 1.0), "desc": "Pierces armor & tears apart Spectral Wraiths."},
	{"id": "dragon", "name": "Dragon's Breath Pitch", "short": "DRAGON PITCH", "col": Color(1.0, 0.48, 0.16), "desc": "Blazing oil cone — lights dark halls, burns cobwebs & ignites tar pools."},
	{"id": "slug", "name": "Heavy Cannon Slugs", "short": "CANNON SLUG", "col": Color(0.76, 0.80, 0.88), "desc": "Long-range punch — snaps chandelier/portcullis chains & snipes cultists."},
]

signal hud_updated
signal combat_callout(text: String, col: Color)
signal screen_flash(col: Color, strength: float)
signal player_died
signal weapon_event(hand: String, anim: String)

const MOVE_SPEED := 7.4
const JUMP_VEL := 6.3
const GRAVITY := 18.0
const MOUSE_SENS := 0.0024

var head: Node3D
var camera: Camera3D
var vfx: VfxManager
var dungeon_ref: Node3D

# Health & combat stats
var hp: int = 100
var max_hp: int = 100
var is_dead: bool = false
var controls_enabled: bool = false

# Blunderbuss twin chamber + reserve shells for all 4 medieval ammo types
var active_ammo: int = AmmoType.BUCKSHOT
var chamber_shells: int = 2
const MAX_CHAMBER := 2
var reserve_ammo: Array[int] = [18, 12, 10, 10]

# Sword & Parry state
var _sword_cd: float = 0.0
var _sword_combo: int = 0
var _sword_combo_reset: float = 0.0
var _alchemy_hit_counter: int = 0
var _parry_active: float = 0.0
var _parry_cd: float = 0.0

# Blunderbuss & Reload state
var _gun_cd: float = 0.0
var _reload_timer: float = 0.0
var _is_reloading: bool = false

# Dash, Head-Bob & Juice
var _dash_cd: float = 0.0
var _dash_vel := Vector3.ZERO
var _bob_t: float = 0.0
var _shake_amp: float = 0.0
var _recoil_pitch: float = 0.0
var _fov_kick: float = 0.0
var _hurt_invuln: float = 0.0
var _hitstop_t: float = 0.0

# Run telemetry
var stat_parries: int = 0
var stat_signature_combos: int = 0
var stat_shields_broken: int = 0
var stat_secrets_found: int = 0
var stat_kills: int = 0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1

	var col_sh := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.75
	col_sh.shape = cap
	col_sh.position = Vector3(0.0, 0.88, 0.0)
	add_child(col_sh)

	head = Node3D.new()
	head.position = Vector3(0.0, 1.56, 0.0)
	add_child(head)

	camera = Camera3D.new()
	camera.fov = 78.0
	camera.near = 0.08
	camera.far = 90.0
	camera.current = true
	head.add_child(camera)

	# Subtle warm belt-lantern fill so crypt stone around the player always reads clearly
	var belt_light := OmniLight3D.new()
	belt_light.position = Vector3(0.0, 1.25, 0.0)
	belt_light.light_color = Color(1.0, 0.76, 0.46)
	belt_light.light_energy = 1.15
	belt_light.omni_range = 7.5
	belt_light.omni_attenuation = 1.65
	belt_light.shadow_enabled = false
	add_child(belt_light)


func reset_for_run(spawn_pos: Vector3, spawn_yaw: float) -> void:
	position = spawn_pos
	rotation = Vector3(0.0, spawn_yaw, 0.0)
	head.rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	hp = max_hp
	is_dead = false
	active_ammo = AmmoType.BUCKSHOT
	chamber_shells = MAX_CHAMBER
	reserve_ammo.assign([18, 12, 10, 10])
	_sword_cd = 0.0
	_gun_cd = 0.0
	_parry_active = 0.0
	_parry_cd = 0.0
	_is_reloading = false
	_reload_timer = 0.0
	_alchemy_hit_counter = 0
	_shake_amp = 0.0
	_recoil_pitch = 0.0
	_fov_kick = 0.0
	stat_parries = 0
	stat_signature_combos = 0
	stat_shields_broken = 0
	stat_secrets_found = 0
	stat_kills = 0
	hud_updated.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled or is_dead:
		return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		rotate_y(-mm.relative.x * MOUSE_SENS)
		head.rotation.x = clampf(head.rotation.x - mm.relative.y * MOUSE_SENS, -1.32, 1.32)
	elif event is InputEventMouseButton and event.pressed:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			return
		match mb.button_index:
			MOUSE_BUTTON_LEFT:
				_try_sword_slash()
			MOUSE_BUTTON_RIGHT:
				_try_blunderbuss_fire()
			MOUSE_BUTTON_MIDDLE:
				_try_sword_parry()
			MOUSE_BUTTON_WHEEL_UP:
				_select_ammo((active_ammo + 3) % 4)
			MOUSE_BUTTON_WHEEL_DOWN:
				_select_ammo((active_ammo + 1) % 4)
	elif event is InputEventKey and event.pressed and not event.echo:
		var ke: InputEventKey = event as InputEventKey
		match ke.keycode:
			KEY_F, KEY_Q:
				_try_sword_parry()
			KEY_R:
				_try_start_reload()
			KEY_1:
				_select_ammo(AmmoType.BUCKSHOT)
			KEY_2:
				_select_ammo(AmmoType.SILVER_SALT)
			KEY_3:
				_select_ammo(AmmoType.DRAGONS_BREATH)
			KEY_4:
				_select_ammo(AmmoType.CANNON_SLUG)
			KEY_SHIFT:
				_try_dash()


func _physics_process(delta: float) -> void:
	if _hitstop_t > 0.0:
		_hitstop_t -= delta
		return

	if _sword_cd > 0.0: _sword_cd = maxf(0.0, _sword_cd - delta)
	if _sword_combo_reset > 0.0:
		_sword_combo_reset -= delta
		if _sword_combo_reset <= 0.0:
			_sword_combo = 0
	if _gun_cd > 0.0: _gun_cd = maxf(0.0, _gun_cd - delta)
	if _parry_active > 0.0: _parry_active = maxf(0.0, _parry_active - delta)
	if _parry_cd > 0.0: _parry_cd = maxf(0.0, _parry_cd - delta)
	if _dash_cd > 0.0: _dash_cd = maxf(0.0, _dash_cd - delta)
	if _hurt_invuln > 0.0: _hurt_invuln = maxf(0.0, _hurt_invuln - delta)

	# Break-Action Hip-Flick Reload completion (sword stays usable the entire time!)
	if _is_reloading:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			_is_reloading = false
			var need: int = MAX_CHAMBER - chamber_shells
			var load_n: int = mini(need, reserve_ammo[active_ammo])
			chamber_shells += load_n
			reserve_ammo[active_ammo] -= load_n
			AudioEngine.play("reload_click", 1.12, 0.85)
			hud_updated.emit()

	if not controls_enabled or is_dead:
		return

	# Crisp Boomer-Shooter WASD movement + jump + dash
	var in_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): in_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): in_dir.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): in_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): in_dir.x += 1.0
	if in_dir.length_squared() > 0.01:
		in_dir = in_dir.normalized()

	var fwd: Vector3 = -global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right: Vector3 = global_transform.basis.x
	right.y = 0.0
	right = right.normalized()

	var wish_vel: Vector3 = (right * in_dir.x - fwd * in_dir.y) * MOVE_SPEED
	_dash_vel = _dash_vel.lerp(Vector3.ZERO, minf(1.0, delta * 9.5))
	velocity.x = lerpf(velocity.x, wish_vel.x + _dash_vel.x, minf(1.0, delta * 14.0))
	velocity.z = lerpf(velocity.z, wish_vel.z + _dash_vel.z, minf(1.0, delta * 14.0))

	if is_on_floor():
		if Input.is_key_pressed(KEY_SPACE):
			velocity.y = JUMP_VEL
	else:
		velocity.y -= GRAVITY * delta

	move_and_slide()

	# Head bob, recoil recovery & camera shake
	var horiz_spd: float = Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horiz_spd > 0.6:
		_bob_t += delta * horiz_spd * 1.45
	_shake_amp = maxf(0.0, _shake_amp - delta * 2.8)
	_recoil_pitch = lerpf(_recoil_pitch, 0.0, minf(1.0, delta * 11.0))
	_fov_kick = lerpf(_fov_kick, 0.0, minf(1.0, delta * 10.0))

	var bob_y: float = sin(_bob_t) * 0.045 if (is_on_floor() and horiz_spd > 0.6) else 0.0
	var shk := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * _shake_amp * 0.08
	camera.position = Vector3(0.0, bob_y, 0.0) + shk
	camera.rotation.x = _recoil_pitch
	camera.fov = 78.0 + _fov_kick


func _try_dash() -> void:
	if _dash_cd > 0.0:
		return
	var in_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W): in_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S): in_dir.y += 1.0
	if Input.is_key_pressed(KEY_A): in_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D): in_dir.x += 1.0
	if in_dir.length_squared() < 0.01:
		in_dir = Vector2(0.0, -1.0)
	in_dir = in_dir.normalized()
	var fwd: Vector3 = -global_transform.basis.z; fwd.y = 0.0; fwd = fwd.normalized()
	var right: Vector3 = global_transform.basis.x; right.y = 0.0; right = right.normalized()
	_dash_vel = (right * in_dir.x - fwd * in_dir.y) * 14.5
	_dash_cd = 0.72
	_fov_kick = maxf(_fov_kick, 3.2)
	AudioEngine.play("sword_swing", 1.35, 0.45)


func _select_ammo(new_type: int) -> void:
	if new_type == active_ammo:
		return
	# Return currently chambered shells back to old reserve, load up to 2 of the new shell type!
	reserve_ammo[active_ammo] += chamber_shells
	active_ammo = clampi(new_type, 0, 3)
	var load_n: int = mini(MAX_CHAMBER, reserve_ammo[active_ammo])
	chamber_shells = load_n
	reserve_ammo[active_ammo] -= load_n
	_is_reloading = false
	_reload_timer = 0.0
	AudioEngine.play("reload_click", 0.92 + float(active_ammo) * 0.08, 0.78)
	weapon_event.emit("gun", "reload")
	var info: Dictionary = AMMO_INFO[active_ammo]
	combat_callout.emit("LOADED: %s" % String(info["name"]).to_upper(), info["col"])
	hud_updated.emit()


func _try_start_reload() -> void:
	if _is_reloading or chamber_shells >= MAX_CHAMBER:
		return
	if reserve_ammo[active_ammo] <= 0:
		combat_callout.emit("NO %s LEFT — SWITCH SHELLS [1-4] OR PARRY!" % String(AMMO_INFO[active_ammo]["short"]), Color(1.0, 0.45, 0.35))
		return
	_is_reloading = true
	_reload_timer = 0.62
	AudioEngine.play("reload_click", 0.98, 0.88)
	weapon_event.emit("gun", "reload")
	hud_updated.emit()


func _grant_alchemy_shell(reason: String) -> void:
	## Aggressive Alchemy: clean sword parries or slash streaks snap an ember-charged shell right into the chamber!
	if chamber_shells < MAX_CHAMBER:
		chamber_shells += 1
		AudioEngine.play("alchemy_charge", 1.05, 0.85)
		weapon_event.emit("gun", "reload")
		combat_callout.emit("✦ ALCHEMY SHELL LOADED (%s)" % reason, Color(1.0, 0.82, 0.34))
	else:
		reserve_ammo[active_ammo] += 1
		AudioEngine.play("alchemy_charge", 1.18, 0.72)
		combat_callout.emit("✦ +1 EMBER SHELL (%s)" % reason, Color(1.0, 0.82, 0.34))
	hud_updated.emit()


# =============================================================================
# RIGHT HAND: HEAVY STEEL ARMING SWORD (SLASH / THRUST / TIMED PARRY)
# =============================================================================
func _try_sword_slash() -> void:
	if _sword_cd > 0.0:
		return
	_sword_combo = (_sword_combo + 1) % 3
	_sword_combo_reset = 0.95
	var is_thrust: bool = (_sword_combo == 0)
	_sword_cd = 0.38 if is_thrust else 0.27
	var reach: float = 3.65 if is_thrust else 3.05
	var dmg: int = 38 if is_thrust else 26

	AudioEngine.play("sword_swing", 0.86 if is_thrust else randf_range(0.98, 1.14), 0.90)
	weapon_event.emit("sword", "thrust" if is_thrust else "slash")

	# Slight forward momentum on heavy lunging thrust
	if is_thrust:
		var fwd_f: Vector3 = -global_transform.basis.z; fwd_f.y = 0.0
		_dash_vel += fwd_f.normalized() * 4.2

	var cam_pos: Vector3 = camera.global_position
	var cam_fwd: Vector3 = -camera.global_transform.basis.z
	var hit_any_enemy: bool = false
	var hit_armor_or_stone: bool = false

	# Check all enemies in wide forward melee cleave arc!
	if dungeon_ref != null and dungeon_ref.has_method("get_active_enemies"):
		for enemy in dungeon_ref.get_active_enemies():
			if not is_instance_valid(enemy) or enemy.is_dead:
				continue
			var to_e: Vector3 = (enemy.global_position + Vector3(0.0, 1.0, 0.0)) - cam_pos
			var dist: float = to_e.length()
			if dist > reach:
				continue
			var dot_f: float = cam_fwd.dot(to_e.normalized())
			if dot_f < (0.72 if is_thrust else 0.42):
				continue
			var res: Dictionary = enemy.take_hit(dmg, "steel", cam_fwd * (4.5 if is_thrust else 2.6), cam_pos + cam_fwd * minf(dist, 1.8))
			hit_any_enemy = true
			if bool(res.get("blocked_by_shield", false)) or bool(res.get("resisted", false)):
				hit_armor_or_stone = true
				if vfx != null:
					vfx.spawn_sparks(enemy.global_position + Vector3(0.0, 1.1, 0.0) - cam_fwd * 0.35, 18, Color(1.0, 0.64, 0.18), 6.2)
				AudioEngine.play("steel_clang", randf_range(0.92, 1.08), 0.92)
				if bool(res.get("blocked_by_shield", false)):
					combat_callout.emit("BLOCKED BY TOWER SHIELD! BLAST WITH IRON BUCKSHOT [1]", Color(1.0, 0.76, 0.36))
				else:
					combat_callout.emit("SPECTRAL IMMUNITY! USE SILVER ROCK-SALT [2]", Color(0.58, 0.92, 1.0))
			else:
				if vfx != null:
					vfx.spawn_sparks(enemy.global_position + Vector3(0.0, 1.05, 0.0), 10, Color(1.0, 0.52, 0.16), 4.6)
				_alchemy_hit_counter += 1
				if _alchemy_hit_counter >= 3:
					_alchemy_hit_counter = 0
					_grant_alchemy_shell("STEEL STREAK")
				if bool(res.get("killed", false)):
					stat_kills += 1

	# Steel-on-Stone spark shower if blade strikes dungeon masonry!
	if not hit_any_enemy:
		var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(cam_pos, cam_pos + cam_fwd * 2.45)
		q.collision_mask = 1
		q.exclude = [get_rid()]
		var r: Dictionary = space.intersect_ray(q)
		if not r.is_empty():
			hit_armor_or_stone = true
			if vfx != null:
				vfx.spawn_sparks(r["position"] + r["normal"] * 0.08, 18, Color(1.0, 0.62, 0.18), 5.8)
				vfx.spawn_light_flash(r["position"] + r["normal"] * 0.12, Color(1.0, 0.64, 0.22), 3.2, 5.0, 0.16)
			AudioEngine.play("steel_clang", randf_range(0.90, 1.15), 0.85)

	if hit_any_enemy or hit_armor_or_stone:
		_shake_amp = maxf(_shake_amp, 0.32)


func _try_sword_parry() -> void:
	if _parry_cd > 0.0:
		return
	_parry_active = 0.38
	_parry_cd = 0.62
	AudioEngine.play("sword_swing", 1.24, 0.72)
	weapon_event.emit("sword", "parry")

	# Proactive parry check: if an enemy is right in front in its parryable windup/leap, snap-parry immediately!
	if dungeon_ref != null and dungeon_ref.has_method("get_active_enemies"):
		var cam_pos: Vector3 = camera.global_position
		var cam_fwd: Vector3 = -camera.global_transform.basis.z
		for enemy in dungeon_ref.get_active_enemies():
			if not is_instance_valid(enemy) or enemy.is_dead:
				continue
			if not enemy.is_parryable_now():
				continue
			var to_e: Vector3 = (enemy.global_position + Vector3(0.0, 1.0, 0.0)) - cam_pos
			if to_e.length() <= 4.6 and cam_fwd.dot(to_e.normalized()) > 0.38:
				trigger_successful_parry(enemy)
				return


func is_parry_window_open() -> bool:
	return _parry_active > 0.0


func trigger_successful_parry(attacker: Node3D) -> void:
	## Iconic Steel Parry: bright spark burst, crisp bell-steel clang, enemy guard snaps WIDE OPEN,
	## brief hitstop, and Aggressive Alchemy auto-loads an ember shell into the blunderbuss!
	_parry_active = 0.0
	_parry_cd = 0.22
	stat_parries += 1
	_hitstop_t = 0.068
	_shake_amp = 0.85
	_fov_kick = 4.2

	var spark_pos: Vector3 = camera.global_position - camera.global_transform.basis.z * 1.35
	if attacker != null and is_instance_valid(attacker):
		spark_pos = camera.global_position.lerp(attacker.global_position + Vector3(0.0, 1.1, 0.0), 0.55)
		if attacker.has_method("apply_parry_stagger"):
			attacker.apply_parry_stagger(2.8)

	if vfx != null:
		vfx.spawn_sparks(spark_pos, 28, Color(1.0, 0.84, 0.30), 7.6)
		vfx.spawn_light_flash(spark_pos, Color(1.0, 0.82, 0.36), 6.5, 9.0, 0.28)
	AudioEngine.play("parry_ring", randf_range(0.96, 1.06), 1.0)
	screen_flash.emit(Color(1.0, 0.84, 0.34), 0.42)
	_grant_alchemy_shell("STEEL PARRY")
	combat_callout.emit("⚔ PARRIED! GUARD BROKEN — BLAST WITH BLUNDERBUSS [RMB]!", Color(1.0, 0.88, 0.36))
	hud_updated.emit()


# =============================================================================
# LEFT HAND: BRASS-BOUND SAW-OFF BLUNDERBUSS (4 MEDIEVAL SHELL TYPES!)
# =============================================================================
func _try_blunderbuss_fire() -> void:
	if _gun_cd > 0.0:
		return
	if chamber_shells <= 0:
		_try_start_reload()
		return

	_is_reloading = false
	_reload_timer = 0.0
	chamber_shells -= 1
	_gun_cd = 0.42
	_shake_amp = 0.95
	_recoil_pitch = 0.14
	_fov_kick = 5.4

	var cam_pos: Vector3 = camera.global_position
	var cam_fwd: Vector3 = -camera.global_transform.basis.z
	var cam_right: Vector3 = camera.global_transform.basis.x
	var muzzle_pos: Vector3 = cam_pos - cam_right * 0.36 - Vector3(0.0, 0.22, 0.0) + cam_fwd * 0.55

	weapon_event.emit("gun", "fire")
	hud_updated.emit()

	# Belch thick white black-powder smoke + muzzle light flash!
	match active_ammo:
		AmmoType.BUCKSHOT:
			AudioEngine.play("boom_buckshot", randf_range(0.95, 1.05), 1.0)
			if vfx != null:
				vfx.spawn_gunsmoke(muzzle_pos, cam_fwd, 13, Color(0.96, 0.95, 0.92, 0.88))
				vfx.spawn_sparks(muzzle_pos + cam_fwd * 0.25, 12, Color(1.0, 0.72, 0.24), 7.0)
				vfx.spawn_light_flash(muzzle_pos + cam_fwd * 0.35, Color(1.0, 0.74, 0.34), 7.0, 12.0, 0.22)
			_fire_pellet_spread(8, 0.145, 13.5, 13, "buckshot", 12.0)

		AmmoType.SILVER_SALT:
			AudioEngine.play("boom_salt", randf_range(0.97, 1.06), 0.96)
			if vfx != null:
				vfx.spawn_gunsmoke(muzzle_pos, cam_fwd, 10, Color(0.76, 0.94, 1.0, 0.80))
				vfx.spawn_sparks(muzzle_pos + cam_fwd * 0.25, 16, Color(0.68, 0.96, 1.0), 8.2)
				vfx.spawn_light_flash(muzzle_pos + cam_fwd * 0.35, Color(0.64, 0.94, 1.0), 6.4, 12.0, 0.24)
			_fire_pellet_spread(6, 0.095, 17.0, 14, "silver_salt", 6.5)

		AmmoType.DRAGONS_BREATH:
			AudioEngine.play("boom_dragon", randf_range(0.94, 1.04), 1.0)
			if vfx != null:
				vfx.spawn_flame_cone(muzzle_pos, cam_fwd, 20)
				vfx.spawn_gunsmoke(muzzle_pos, cam_fwd, 8, Color(0.45, 0.40, 0.38, 0.72))
			_fire_dragons_breath_cone(cam_pos, cam_fwd)

		AmmoType.CANNON_SLUG:
			AudioEngine.play("boom_slug", randf_range(0.95, 1.03), 1.0)
			if vfx != null:
				vfx.spawn_gunsmoke(muzzle_pos, cam_fwd, 12, Color(0.95, 0.95, 0.95, 0.90))
				vfx.spawn_sparks(muzzle_pos + cam_fwd * 0.30, 14, Color(1.0, 0.80, 0.36), 9.0)
				vfx.spawn_light_flash(muzzle_pos + cam_fwd * 0.35, Color(1.0, 0.82, 0.44), 7.2, 13.0, 0.22)
			_fire_pellet_spread(1, 0.008, 42.0, 82, "cannon_slug", 9.5)

	# Auto-cue break-action reload smoothly if both barrels spent and reserve exists
	if chamber_shells == 0 and reserve_ammo[active_ammo] > 0:
		_is_reloading = true
		_reload_timer = 0.74
		hud_updated.emit()


func is_reloading() -> bool:
	return _is_reloading


func _fire_pellet_spread(pellets: int, spread: float, max_range: float, dmg_per_pellet: int, dmg_type: String, knockback_force: float) -> void:
	var cam_pos: Vector3 = camera.global_position
	var cam_fwd: Vector3 = -camera.global_transform.basis.z
	var cam_r: Vector3 = camera.global_transform.basis.x
	var cam_u: Vector3 = camera.global_transform.basis.y
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state

	var enemy_dmg_tally: Dictionary = {}
	var enemy_hit_pos: Dictionary = {}
	var enemy_dir_sum: Dictionary = {}
	var hit_destructibles: Dictionary = {}

	for _p in range(pellets):
		var dir: Vector3 = (cam_fwd + cam_r * randf_range(-spread, spread) + cam_u * randf_range(-spread * 0.72, spread * 0.72)).normalized()
		var end_pt: Vector3 = cam_pos + dir * max_range

		# 1. Check wall/environment hit first to get wall distance limit
		var q := PhysicsRayQueryParameters3D.create(cam_pos, end_pt)
		q.collision_mask = 1 | 8  # World walls (1) + Interactive dungeon targets (8)
		q.exclude = [get_rid()]
		var r: Dictionary = space.intersect_ray(q)
		var wall_dist: float = max_range
		if not r.is_empty():
			wall_dist = cam_pos.distance_to(r["position"])
			var collider: Object = r["collider"]
			if collider != null and collider.has_method("on_shot_hit"):
				var cid: int = collider.get_instance_id()
				if not hit_destructibles.has(cid):
					hit_destructibles[cid] = true
					collider.call("on_shot_hit", dmg_type, r["position"])
			elif vfx != null and randf() < 0.55:
				var scol: Color = Color(0.68, 0.96, 1.0) if dmg_type == "silver_salt" else Color(1.0, 0.68, 0.24)
				vfx.spawn_sparks(r["position"] + r["normal"] * 0.06, 4, scol, 4.2)

		# 2. Ray-sphere test against all active 2D billboard enemies (crisp forgiving boomer-shooter hitboxes!)
		if dungeon_ref != null and dungeon_ref.has_method("get_active_enemies"):
			var best_e: Node3D = null
			var best_t: float = wall_dist
			for enemy in dungeon_ref.get_active_enemies():
				if not is_instance_valid(enemy) or enemy.is_dead:
					continue
				var center: Vector3 = enemy.get_hit_center()
				var rad: float = enemy.hit_radius
				var oc: Vector3 = center - cam_pos
				var proj: float = oc.dot(dir)
				if proj < 0.1 or proj > best_t:
					continue
				var perp2: float = oc.length_squared() - proj * proj
				if perp2 <= rad * rad:
					best_t = proj
					best_e = enemy
			if best_e != null:
				var eid: int = best_e.get_instance_id()
				enemy_dmg_tally[eid] = int(enemy_dmg_tally.get(eid, 0)) + dmg_per_pellet
				enemy_hit_pos[eid] = cam_pos + dir * best_t
				enemy_dir_sum[eid] = dir

	# Apply accumulated pellet damage & knockback cleanly per enemy
	if dungeon_ref != null and dungeon_ref.has_method("get_active_enemies"):
		for enemy in dungeon_ref.get_active_enemies():
			if not is_instance_valid(enemy) or enemy.is_dead:
				continue
			var eid2: int = enemy.get_instance_id()
			if not enemy_dmg_tally.has(eid2):
				continue
			var tot_dmg: int = int(enemy_dmg_tally[eid2])
			var hit_p: Vector3 = enemy_hit_pos[eid2]
			var kb_dir: Vector3 = enemy_dir_sum[eid2]
			var was_staggered: bool = enemy.is_staggered()
			var res: Dictionary = enemy.take_hit(tot_dmg, dmg_type, kb_dir * knockback_force, hit_p)
			if bool(res.get("shield_shattered", false)):
				stat_shields_broken += 1
				combat_callout.emit("💥 TOWER SHIELD SHATTERED INTO SPLINTERS!", Color(1.0, 0.78, 0.34))
			if was_staggered:
				stat_signature_combos += 1
				_hitstop_t = 0.055
				screen_flash.emit(Color(1.0, 0.72, 0.24), 0.36)
				combat_callout.emit("🔥 SIGNATURE COMBO! POINT-BLANK VISCERAL BLAST!", Color(1.0, 0.86, 0.34))
			if bool(res.get("interrupted", false)):
				combat_callout.emit("✦ SPELL INTERRUPTED!", Color(0.65, 0.92, 1.0))
			if bool(res.get("killed", false)):
				stat_kills += 1
			if bool(res.get("resisted", false)):
				combat_callout.emit("SPECTRAL WRAITH! SWITCH TO SILVER ROCK-SALT [2]", Color(0.62, 0.92, 1.0))

	# Also check overhead snappable chains specifically with a generous aim cone for Heavy Cannon Slugs!
	if dmg_type == "cannon_slug" and dungeon_ref != null and dungeon_ref.has_method("try_snap_chains_in_ray"):
		dungeon_ref.try_snap_chains_in_ray(cam_pos, cam_fwd, max_range)


func _fire_dragons_breath_cone(cam_pos: Vector3, cam_fwd: Vector3) -> void:
	# 1. Burn enemies in a wide 9.5m blazing cone!
	if dungeon_ref != null and dungeon_ref.has_method("get_active_enemies"):
		for enemy in dungeon_ref.get_active_enemies():
			if not is_instance_valid(enemy) or enemy.is_dead:
				continue
			var to_e: Vector3 = (enemy.global_position + Vector3(0.0, 1.0, 0.0)) - cam_pos
			var d: float = to_e.length()
			if d <= 9.5 and cam_fwd.dot(to_e.normalized()) > 0.72:
				var was_stag: bool = enemy.is_staggered()
				var res: Dictionary = enemy.take_hit(42, "dragon_breath", cam_fwd * 4.5, enemy.global_position + Vector3(0.0, 1.0, 0.0))
				enemy.ignite_burn(4.5)
				if was_stag:
					stat_signature_combos += 1
					combat_callout.emit("🔥 BLAZING SIGNATURE COMBO!", Color(1.0, 0.62, 0.20))
				if bool(res.get("killed", false)):
					stat_kills += 1

	# 2. Ignite Crypt Tar Pools & burn away Cobweb Walls in the cone!
	if dungeon_ref != null and dungeon_ref.has_method("apply_dragons_breath_cone"):
		dungeon_ref.apply_dragons_breath_cone(cam_pos, cam_fwd, 9.8)


# =============================================================================
# DAMAGE, HEALING & PICKUPS
# =============================================================================
func receive_attack(dmg: int, attacker: Node3D, parryable: bool = true) -> bool:
	## Returns true if attack was PARRIED!
	if is_dead:
		return false
	if parryable and is_parry_window_open():
		trigger_successful_parry(attacker)
		return true
	if _hurt_invuln > 0.0:
		return false
	hp = maxi(0, hp - dmg)
	_hurt_invuln = 0.35
	_shake_amp = maxf(_shake_amp, 0.75)
	AudioEngine.play("player_hurt", randf_range(0.92, 1.08), 0.92)
	screen_flash.emit(Color(0.88, 0.14, 0.14), 0.45)
	hud_updated.emit()
	if hp <= 0:
		is_dead = true
		controls_enabled = false
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		player_died.emit()
	return false


func add_health(amount: int) -> void:
	hp = mini(max_hp, hp + amount)
	AudioEngine.play("pickup", 1.05, 0.85)
	screen_flash.emit(Color(0.88, 0.26, 0.34), 0.22)
	combat_callout.emit("+%d HEALTH (BLOOD VIAL)" % amount, Color(0.96, 0.46, 0.52))
	hud_updated.emit()


func add_ammo_crate() -> void:
	reserve_ammo[AmmoType.BUCKSHOT] += 8
	reserve_ammo[AmmoType.SILVER_SALT] += 6
	reserve_ammo[AmmoType.DRAGONS_BREATH] += 5
	reserve_ammo[AmmoType.CANNON_SLUG] += 5
	AudioEngine.play("pickup", 0.92, 0.88)
	screen_flash.emit(Color(0.96, 0.76, 0.36), 0.20)
	combat_callout.emit("+BANDOLIER REPLENISHED (ALL 4 SHELL TYPES)", Color(1.0, 0.82, 0.38))
	hud_updated.emit()


func collect_secret_relic() -> void:
	stat_secrets_found += 1
	hp = max_hp
	reserve_ammo[AmmoType.BUCKSHOT] += 10
	reserve_ammo[AmmoType.SILVER_SALT] += 8
	reserve_ammo[AmmoType.DRAGONS_BREATH] += 8
	reserve_ammo[AmmoType.CANNON_SLUG] += 8
	AudioEngine.play("parry_ring", 1.25, 0.90)
	screen_flash.emit(Color(1.0, 0.86, 0.38), 0.32)
	combat_callout.emit("✦ SECRET CRYPT RELIC FOUND! FULL HEALTH & SHELLS!", Color(1.0, 0.90, 0.42))
	hud_updated.emit()
