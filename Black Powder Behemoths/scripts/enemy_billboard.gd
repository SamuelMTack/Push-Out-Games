class_name EnemyBillboard
extends CharacterBody3D
## 2D Pixel-Art Billboard Enemy & Boss Controller for Black Powder Behemoths.
## Supports all 5 distinct dungeon archetypes + The Iron Belfry Behemoth Boss:
##   - "skeleton" : Armored Shield-Bearer (blocks sword until Iron Buckshot shatters tower shield, or Parry halberd!)
##   - "hound"    : Leaping Crypt-Hound (fast crouched pounce — Sword Parry stops it cold!)
##   - "ghoul"    : Charging Crypt Ghoul (aggressive pack rusher — blast backward into spikes/braziers!)
##   - "wraith"   : Spectral Wraith (resists ordinary steel/iron — scatter with Silver Rock-Salt!)
##   - "cultist"  : Hovering Blood Cultist (floats high channeling hex orbs — snipe with Slug or interrupt!)
##   - "boss"     : THE IRON BELFRY BEHEMOTH (2-phase cathedral boss with parryable bell-flail & exposed furnace core!)

signal enemy_killed(enemy: EnemyBillboard)
signal boss_hp_changed(cur_hp: int, max_hp: int, phase: int)
signal spawn_minion_requested(kind: String, pos: Vector3)

enum State { IDLE, CHASE, TELEGRAPH, ATTACK_RECOVER, STAGGERED, DEAD }

var kind: String = "ghoul"
var max_hp: int = 80
var hp: int = 80
var has_shield: bool = false
var is_spectral: bool = false
var is_flying: bool = false
var is_boss: bool = false
var is_dead: bool = false
var aggro_range: float = 16.0
var move_speed: float = 3.4
var attack_range: float = 2.4
var attack_damage: int = 16
var hit_radius: float = 0.85
var hit_height: float = 1.05
var home_y: float = 0.0

var state: int = State.IDLE
var _state_timer: float = 0.0
var _attack_cd: float = 0.0
var _stagger_timer: float = 0.0
var _flash_timer: float = 0.0
var _burn_timer: float = 0.0
var _burn_tick: float = 0.0
var _knockback := Vector3.ZERO
var _anim_t: float = 0.0
var _boss_phase: int = 1
var _boss_summoned_p2: bool = false
var _awake: bool = false

var sprite: Sprite3D
var _hp_bar_bg: MeshInstance3D
var _hp_bar_fg: MeshInstance3D
var _glow_light: OmniLight3D = null

var _tex_idle: Texture2D
var _tex_alt: Texture2D
var _tex_attack: Texture2D
var _tex_stagger: Texture2D

var player_ref: PlayerController
var vfx_ref: VfxManager
var dungeon_ref: Node3D


func setup(enemy_kind: String, spawn_pos: Vector3, player: PlayerController, vfx: VfxManager, dungeon: Node3D) -> void:
	kind = enemy_kind
	player_ref = player
	vfx_ref = vfx
	dungeon_ref = dungeon
	position = spawn_pos
	home_y = spawn_pos.y
	_anim_t = randf_range(0.0, 10.0)

	collision_layer = 4
	collision_mask = 1

	var col_sh := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	match kind:
		"skeleton":
			max_hp = 115; has_shield = true; move_speed = 3.1; attack_range = 2.7; attack_damage = 20
			hit_radius = 0.92; hit_height = 1.15; aggro_range = 17.0
			_tex_idle = SpriteLoader.tex("res://assets/sprites/skel_shield.png")
			_tex_alt = SpriteLoader.tex("res://assets/sprites/skel_unshielded.png")
			_tex_attack = SpriteLoader.tex("res://assets/sprites/skel_attack.png")
			_tex_stagger = SpriteLoader.tex("res://assets/sprites/skel_stagger.png")
			cap.radius = 0.48; cap.height = 2.1
		"hound":
			max_hp = 72; move_speed = 5.4; attack_range = 4.6; attack_damage = 16
			hit_radius = 0.85; hit_height = 0.72; aggro_range = 19.0
			_tex_idle = SpriteLoader.tex("res://assets/sprites/hound_idle.png")
			_tex_alt = _tex_idle
			_tex_attack = SpriteLoader.tex("res://assets/sprites/hound_leap.png")
			_tex_stagger = _tex_idle
			cap.radius = 0.42; cap.height = 1.1
		"wraith":
			max_hp = 95; is_spectral = true; is_flying = true; move_speed = 3.7; attack_range = 2.8; attack_damage = 15
			hit_radius = 0.90; hit_height = 1.35; aggro_range = 20.0
			_tex_idle = SpriteLoader.tex("res://assets/sprites/wraith_idle.png")
			_tex_alt = _tex_idle; _tex_attack = _tex_idle; _tex_stagger = _tex_idle
			cap.radius = 0.45; cap.height = 1.9
		"cultist":
			max_hp = 82; is_flying = true; move_speed = 2.6; attack_range = 18.0; attack_damage = 14
			hit_radius = 0.95; hit_height = 1.15; aggro_range = 24.0
			_tex_idle = SpriteLoader.tex("res://assets/sprites/cultist_idle.png")
			_tex_alt = _tex_idle
			_tex_attack = SpriteLoader.tex("res://assets/sprites/cultist_cast.png")
			_tex_stagger = _tex_idle
			cap.radius = 0.45; cap.height = 1.9
		"boss":
			max_hp = 780; is_boss = true; move_speed = 3.5; attack_range = 4.2; attack_damage = 28
			hit_radius = 1.65; hit_height = 2.15; aggro_range = 26.0
			_tex_idle = SpriteLoader.tex("res://assets/sprites/boss_idle.png")
			_tex_alt = _tex_idle
			_tex_attack = SpriteLoader.tex("res://assets/sprites/boss_windup.png")
			_tex_stagger = SpriteLoader.tex("res://assets/sprites/boss_stagger.png")
			cap.radius = 0.95; cap.height = 3.8
		_:
			# Crypt Ghoul
			kind = "ghoul"
			max_hp = 68; move_speed = 4.6; attack_range = 2.2; attack_damage = 13
			hit_radius = 0.85; hit_height = 1.02; aggro_range = 17.5
			_tex_idle = SpriteLoader.tex("res://assets/sprites/ghoul_idle.png")
			_tex_alt = _tex_idle
			_tex_attack = SpriteLoader.tex("res://assets/sprites/ghoul_attack.png")
			_tex_stagger = _tex_idle
			cap.radius = 0.42; cap.height = 1.8

	hp = max_hp
	col_sh.shape = cap
	col_sh.position = Vector3(0.0, cap.height * 0.5, 0.0)
	add_child(col_sh)

	# Crisp 2D Pixel-Art Billboard Sprite3D!
	var px_sz: float = 0.044 if is_boss else (0.029 if kind == "hound" else 0.036)
	sprite = Sprite3D.new()
	sprite.texture = _tex_idle
	sprite.pixel_size = px_sz
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.shaded = not is_spectral
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD if not is_spectral else SpriteBase3D.ALPHA_CUT_DISABLED
	if is_spectral:
		sprite.transparency = 0.16
		sprite.modulate = Color(0.86, 0.98, 1.0, 0.86)
	var spr_h: float = float(_tex_idle.get_height()) * px_sz if _tex_idle != null else 2.0
	sprite.position = Vector3(0.0, spr_h * 0.5, 0.0)
	add_child(sprite)

	if is_spectral or kind == "cultist" or is_boss:
		_glow_light = OmniLight3D.new()
		_glow_light.position = Vector3(0.0, hit_height, 0.0)
		_glow_light.light_color = Color(0.45, 0.88, 1.0) if is_spectral else (Color(1.0, 0.42, 0.14) if is_boss else Color(1.0, 0.24, 0.34))
		_glow_light.light_energy = 2.6 if is_boss else 1.4
		_glow_light.omni_range = 7.5 if is_boss else 4.5
		_glow_light.shadow_enabled = false
		add_child(_glow_light)

	if not is_boss:
		_build_floating_hp_bar(spr_h + 0.18)


func _build_floating_hp_bar(y_pos: float) -> void:
	var bg_m := QuadMesh.new(); bg_m.size = Vector2(1.05, 0.11)
	var bg_mat := StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bg_mat.albedo_color = Color(0.06, 0.05, 0.07, 0.82)
	bg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hp_bar_bg = MeshInstance3D.new()
	_hp_bar_bg.mesh = bg_m
	_hp_bar_bg.material_override = bg_mat
	_hp_bar_bg.position = Vector3(0.0, y_pos, 0.0)
	_hp_bar_bg.visible = false
	add_child(_hp_bar_bg)

	var fg_m := QuadMesh.new(); fg_m.size = Vector2(0.98, 0.07)
	var fg_mat := StandardMaterial3D.new()
	fg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fg_mat.albedo_color = Color(0.90, 0.24, 0.20, 0.96)
	_hp_bar_fg = MeshInstance3D.new()
	_hp_bar_fg.mesh = fg_m
	_hp_bar_fg.material_override = fg_mat
	_hp_bar_fg.position = Vector3(0.0, y_pos, 0.0)
	_hp_bar_fg.visible = false
	add_child(_hp_bar_fg)


func get_hit_center() -> Vector3:
	return global_position + Vector3(0.0, hit_height, 0.0)


func is_staggered() -> bool:
	return state == State.STAGGERED and _stagger_timer > 0.0


func is_parryable_now() -> bool:
	return state == State.TELEGRAPH and kind != "cultist" and kind != "wraith"


func wake_boss() -> void:
	if is_boss and not _awake:
		_awake = true
		state = State.CHASE
		AudioEngine.play("boss_gong", 0.95, 1.0)
		boss_hp_changed.emit(hp, max_hp, _boss_phase)


func apply_parry_stagger(duration: float) -> void:
	if is_dead:
		return
	state = State.STAGGERED
	_stagger_timer = duration if not is_boss else duration * 0.95
	_attack_cd = 1.2
	sprite.texture = _tex_stagger
	sprite.modulate = Color(1.0, 0.92, 0.56)


func ignite_burn(duration: float) -> void:
	if is_dead:
		return
	_burn_timer = maxf(_burn_timer, duration)


func take_hit(dmg: int, dmg_type: String, knockback_vec: Vector3, hit_pos: Vector3) -> Dictionary:
	var result := {
		"blocked_by_shield": false,
		"shield_shattered": false,
		"resisted": false,
		"interrupted": false,
		"killed": false,
	}
	if is_dead:
		return result

	_awake = true

	# 1. Spectral Wraith resists non-Silver / non-fire hits!
	if is_spectral and dmg_type != "silver_salt" and dmg_type != "dragon_breath" and dmg_type != "hazard":
		result["resisted"] = true
		dmg = maxi(3, int(round(float(dmg) * 0.16)))
		if vfx_ref != null:
			vfx_ref.spawn_sparks(hit_pos, 8, Color(0.55, 0.90, 1.0), 4.0)
	elif is_spectral and dmg_type == "silver_salt":
		dmg = int(round(float(dmg) * 2.35))
		apply_parry_stagger(1.35)
		if vfx_ref != null:
			vfx_ref.spawn_sparks(hit_pos, 20, Color(0.70, 0.98, 1.0), 7.5)

	# 2. Skeleton Knight's Wooden Tower Shield!
	if has_shield and not is_staggered():
		if dmg_type == "buckshot" or dmg_type == "cannon_slug" or dmg_type == "hazard":
			has_shield = false
			result["shield_shattered"] = true
			_tex_idle = _tex_alt
			apply_parry_stagger(2.1)
			AudioEngine.play("shield_splinter", randf_range(0.92, 1.08), 1.0)
			if vfx_ref != null:
				vfx_ref.spawn_splinters(get_hit_center(), 22, Color(0.58, 0.36, 0.18))
				vfx_ref.spawn_sparks(get_hit_center(), 10, Color(1.0, 0.72, 0.25), 5.0)
		elif dmg_type == "steel":
			result["blocked_by_shield"] = true
			_knockback += knockback_vec * 0.25
			return result
		elif dmg_type == "silver_salt":
			# Silver rock-salt passes right through shields & armor!
			pass

	# 3. Interrupt Hovering Cultist mid-spell with Blunderbuss!
	if kind == "cultist" and state == State.TELEGRAPH and dmg_type != "steel":
		result["interrupted"] = true
		apply_parry_stagger(1.8)

	# 4. SIGNATURE COMBO: Staggered enemies take 2.6× visceral blunderbuss crit!
	var final_dmg: int = dmg
	if is_staggered() and dmg_type in ["buckshot", "silver_salt", "dragon_breath", "cannon_slug"]:
		final_dmg = int(round(float(dmg) * 2.6))
		_stagger_timer = 0.0
		state = State.CHASE
		if vfx_ref != null:
			vfx_ref.spawn_sparks(hit_pos, 26, Color(1.0, 0.76, 0.24), 8.2)
			vfx_ref.spawn_splinters(hit_pos, 14, Color(0.78, 0.18, 0.16))

	hp = maxi(0, hp - final_dmg)
	_flash_timer = 0.14
	var kb_mult: float = 0.22 if is_boss else 1.0
	_knockback += Vector3(knockback_vec.x, 0.0, knockback_vec.z) * kb_mult

	if is_boss:
		if _boss_phase == 1 and hp <= int(max_hp * 0.50) and not _boss_summoned_p2:
			_boss_phase = 2
			_boss_summoned_p2 = true
			move_speed = 4.6
			AudioEngine.play("boss_gong", 1.15, 1.0)
			if vfx_ref != null:
				vfx_ref.spawn_flame_cone(get_hit_center(), Vector3(0.0, 0.2, 1.0), 22)
				vfx_ref.spawn_light_flash(get_hit_center(), Color(1.0, 0.46, 0.12), 8.5, 16.0, 0.65)
			spawn_minion_requested.emit("wraith", position + Vector3(-4.2, 1.4, 3.0))
			spawn_minion_requested.emit("hound", position + Vector3(4.2, 0.0, 3.0))
		boss_hp_changed.emit(hp, max_hp, _boss_phase)
	else:
		_update_hp_bar()

	AudioEngine.play("enemy_hit", randf_range(0.88, 1.16), 0.85)
	if vfx_ref != null:
		var b_col: Color = Color(0.58, 0.94, 1.0) if is_spectral else Color(0.86, 0.22, 0.18)
		vfx_ref.spawn_splinters(hit_pos, 7, b_col)

	if hp <= 0:
		_die()
		result["killed"] = true
	return result


func _update_hp_bar() -> void:
	if _hp_bar_bg == null or _hp_bar_fg == null:
		return
	var frac: float = clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)
	_hp_bar_bg.visible = (frac < 0.999 and not is_dead)
	_hp_bar_fg.visible = _hp_bar_bg.visible
	_hp_bar_fg.scale.x = maxf(0.01, frac)


func _die() -> void:
	is_dead = true
	state = State.DEAD
	AudioEngine.play("boss_gong" if is_boss else "enemy_die", 0.72 if is_boss else randf_range(0.88, 1.12), 1.0)
	if vfx_ref != null:
		var c_spl: Color = Color(0.55, 0.92, 1.0) if is_spectral else (Color(1.0, 0.62, 0.18) if is_boss else Color(0.82, 0.76, 0.66))
		vfx_ref.spawn_splinters(get_hit_center(), 30 if is_boss else 14, c_spl)
		vfx_ref.spawn_gunsmoke(get_hit_center(), Vector3.UP, 14 if is_boss else 5, Color(0.86, 0.84, 0.82, 0.78))
		if is_boss:
			vfx_ref.spawn_sparks(get_hit_center(), 38, Color(1.0, 0.78, 0.28), 9.0)
	enemy_killed.emit(self)
	queue_free()


func _physics_process(delta: float) -> void:
	if is_dead or player_ref == null or not is_instance_valid(player_ref):
		return
	_anim_t += delta
	if not player_ref.controls_enabled:
		return

	# Burn damage-over-time from Dragon's Breath Pitch or Fire Braziers / Ignited Tar!
	if _burn_timer > 0.0:
		_burn_timer = maxf(0.0, _burn_timer - delta)
		_burn_tick += delta
		if _burn_tick >= 0.45:
			_burn_tick = 0.0
			if vfx_ref != null:
				vfx_ref.spawn_sparks(get_hit_center(), 4, Color(1.0, 0.48, 0.12), 2.8)
			take_hit(10, "hazard", Vector3.ZERO, get_hit_center())
			if is_dead:
				return

	# Hit flash / stagger tint recovery
	if _flash_timer > 0.0:
		_flash_timer -= delta
		sprite.modulate = Color(1.0, 0.38, 0.30)
	elif state == State.STAGGERED:
		var pulse: float = 0.78 + 0.22 * sin(_anim_t * 14.0)
		sprite.modulate = Color(1.0, 0.90 * pulse + 0.10, 0.45)
	elif state == State.TELEGRAPH:
		var tp: float = 0.65 + 0.35 * sin(_anim_t * 22.0)
		sprite.modulate = Color(1.0, 0.72 + 0.28 * tp, 0.48)
	elif _burn_timer > 0.0:
		sprite.modulate = Color(1.0, 0.65, 0.35)
	elif is_spectral:
		sprite.modulate = Color(0.86, 0.98, 1.0, 0.82 + 0.12 * sin(_anim_t * 3.5))
	else:
		sprite.modulate = Color.WHITE

	if _attack_cd > 0.0:
		_attack_cd = maxf(0.0, _attack_cd - delta)

	var to_p: Vector3 = player_ref.global_position - global_position
	var dist_xz: float = Vector2(to_p.x, to_p.z).length()
	var dir_xz: Vector3 = Vector3(to_p.x, 0.0, to_p.z).normalized() if dist_xz > 0.05 else Vector3.FORWARD

	# Aggro wake check
	if not _awake and not is_boss and dist_xz <= aggro_range:
		# Line-of-sight check so enemies don't aggro through solid crypt walls
		var sp_st: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(get_hit_center(), player_ref.camera.global_position)
		q.collision_mask = 1
		var r: Dictionary = sp_st.intersect_ray(q)
		if r.is_empty():
			_awake = true
			state = State.CHASE

	# Knockback damping & physical sliding (can push enemies straight into spikes & fire braziers!)
	_knockback = _knockback.lerp(Vector3.ZERO, minf(1.0, delta * 5.2))
	var move_v := Vector3.ZERO

	if state == State.STAGGERED:
		_stagger_timer -= delta
		sprite.texture = _tex_stagger
		if _stagger_timer <= 0.0:
			state = State.CHASE
			sprite.texture = _tex_idle
	elif _awake and not player_ref.is_dead:
		match state:
			State.IDLE, State.CHASE:
				sprite.texture = _tex_idle
				if kind == "cultist":
					# Hovering cultist keeps mid-distance & channels crimson hex orbs!
					if dist_xz > 11.0:
						move_v = dir_xz * move_speed
					elif dist_xz < 5.5:
						move_v = -dir_xz * move_speed * 0.75
					else:
						var strafe := Vector3(-dir_xz.z, 0.0, dir_xz.x) * sin(_anim_t * 1.4)
						move_v = strafe * 1.8
					if dist_xz <= attack_range and _attack_cd <= 0.0:
						state = State.TELEGRAPH
						_state_timer = 0.95
						sprite.texture = _tex_attack
				else:
					if dist_xz > attack_range * 0.85:
						move_v = dir_xz * move_speed
					if dist_xz <= attack_range and _attack_cd <= 0.0:
						state = State.TELEGRAPH
						_state_timer = 0.62 if is_boss else (0.48 if kind == "hound" else (0.58 if kind == "skeleton" else 0.42))
						if is_boss and _boss_phase == 2:
							_state_timer = 0.48
						sprite.texture = _tex_attack
						if is_boss:
							AudioEngine.play("boss_gong", 1.25, 0.72)

			State.TELEGRAPH:
				sprite.texture = _tex_attack
				_state_timer -= delta
				# Hound & Boss lunge slightly during windup
				if kind == "hound" and _state_timer < 0.22:
					move_v = dir_xz * 9.5
				elif is_boss and _state_timer < 0.20:
					move_v = dir_xz * 5.2
				if _state_timer <= 0.0:
					_execute_attack(dist_xz, dir_xz)
					state = State.ATTACK_RECOVER
					_state_timer = 0.42 if not is_boss else (0.55 if _boss_phase == 1 else 0.38)
					_attack_cd = 1.65 if kind == "cultist" else (1.35 if is_boss else 1.15)
					if is_boss and _boss_phase == 2:
						_attack_cd = 0.88

			State.ATTACK_RECOVER:
				sprite.texture = _tex_idle
				_state_timer -= delta
				if _state_timer <= 0.0:
					state = State.CHASE

	velocity.x = move_v.x + _knockback.x
	velocity.z = move_v.z + _knockback.z
	if is_flying:
		var hover_target: float = (2.65 if kind == "cultist" else 1.05) + sin(_anim_t * 2.4) * 0.25
		velocity.y = (hover_target - position.y) * 4.0
	else:
		if not is_on_floor():
			velocity.y -= 18.0 * delta
		else:
			velocity.y = 0.0

	move_and_slide()

	# Crisp sprite bob while striding
	if not is_flying and Vector2(velocity.x, velocity.z).length() > 0.5 and state == State.CHASE:
		var px_sz: float = sprite.pixel_size
		var base_h: float = float(sprite.texture.get_height()) * px_sz * 0.5 if sprite.texture != null else 1.0
		sprite.position.y = base_h + absf(sin(_anim_t * 8.5)) * 0.09


func _execute_attack(dist_xz: float, dir_xz: Vector3) -> void:
	if kind == "cultist":
		if dungeon_ref != null and dungeon_ref.has_method("spawn_hex_orb"):
			var aim_dir: Vector3 = (player_ref.camera.global_position - get_hit_center()).normalized()
			dungeon_ref.spawn_hex_orb(get_hit_center() + aim_dir * 0.6, aim_dir, 13.5, attack_damage, self)
			AudioEngine.play("web_burn", 1.45, 0.55)
		return

	if is_boss:
		# Colossal bell-flail slam + Phase 2 furnace ember wave!
		AudioEngine.play("chandelier_crash", 0.85, 0.90)
		if vfx_ref != null:
			vfx_ref.spawn_sparks(global_position + dir_xz * 2.2 + Vector3(0.0, 0.5, 0.0), 22, Color(1.0, 0.62, 0.20), 6.5)
		if dist_xz <= attack_range + 0.9:
			player_ref.receive_attack(attack_damage, self, true)
		if _boss_phase == 2 and dungeon_ref != null and dungeon_ref.has_method("spawn_hex_orb"):
			for ang_off in [-0.24, 0.0, 0.24]:
				var d2: Vector3 = (player_ref.camera.global_position - get_hit_center()).normalized().rotated(Vector3.UP, ang_off)
				dungeon_ref.spawn_hex_orb(get_hit_center() + d2 * 1.1, d2, 14.5, 14, self)
		return

	# Standard melee hit (parryable by right-hand Steel Sword!)
	if dist_xz <= attack_range + 0.75:
		player_ref.receive_attack(attack_damage, self, true)
