class_name EnemyEntity
extends CharacterBody3D
## 3D billboarded enemy using `enemy_billboard.gdshader` with live custom-uploaded
## image hot-swapping, frame styles (Cutout / Neon Card / Circle / Fit), 10 distinct
## AI archetypes, headshot crit zone, grounded shadow + aura ring, floating HP bar,
## and multi-phase boss patterns.

signal died(enemy: EnemyEntity, killer_crit: bool)
signal damaged(enemy: EnemyEntity, amount: float, is_crit: bool, hit_pos: Vector3)
signal fired_projectile(start_pos: Vector3, dir: Vector3, speed: float, dmg: float, color: Color, splash: float, chill: bool, scale: float)
signal melee_attack(damage: float, source_pos: Vector3)

const BILLBOARD_SHADER := preload("res://shaders/enemy_billboard.gdshader")

var slot_index: int = 0
var enemy_data: FpsEnemyData
var is_boss: bool = false
var display_name: String = "Scrap Drone"
var _orig_boss_title: String = ""

var max_hp: float = 60.0
var hp: float = 60.0
var move_speed: float = 4.2
var attack_damage: float = 10.0
var fire_interval: float = 1.6
var projectile_speed: float = 15.0
var preferred_range: float = 9.0
var score_value: int = 100
var sprite_base_height: float = 2.0
var effective_height: float = 2.0

var alerted: bool = false
var alive: bool = true

var _billboard: MeshInstance3D
var _billboard_mat: ShaderMaterial
var _shadow_ring: MeshInstance3D
var _aura_ring: MeshInstance3D
var _hp_bar_root: Node3D
var _hp_fill: MeshInstance3D
var _hp_fill_mat: StandardMaterial3D
var _col_shape: CollisionShape3D

var _hit_flash: float = 0.0
var _wobble_t: float = 0.0
var _fire_cd: float = 0.9
var _burst_left: int = 0
var _burst_cd: float = 0.0
var _strafe_dir: float = 1.0
var _strafe_timer: float = 1.8
var _knockback_vel := Vector3.ZERO
var _boss_phase_spin: float = 0.0
var _boss_special_cd: float = 4.2
var _los_cache: bool = false
var _los_timer: float = 0.0
var _fog_color := Color("#101520")
var _fog_density: float = 0.02


func setup(p_slot: int, world_pos: Vector3, p_is_boss: bool, boss_title: String, level_idx: int, fog_col: Color, fog_dens: float) -> void:
	slot_index = clampi(p_slot, 0, GameState.get_enemy_count() - 1)
	enemy_data = GameState.get_enemy_data(slot_index)
	is_boss = p_is_boss
	_fog_color = fog_col
	_fog_density = fog_dens

	collision_layer = 4 # Enemies layer
	collision_mask = 1  # Collide with world walls/crates
	add_to_group("enemies")

	position = Vector3(world_pos.x, 0.05, world_pos.z)

	var diff_hp: float = GameState.get_difficulty_hp_mult()
	var diff_dmg: float = GameState.get_difficulty_dmg_mult()
	var lvl_scale: float = 1.0 + float(level_idx) * 0.055

	max_hp = roundf(enemy_data.max_hp * lvl_scale * diff_hp * (5.2 if is_boss else 1.0))
	if is_boss and level_idx == 9:
		max_hp = roundf(max_hp * 1.45) # Epic Level 10 finale boss!
	hp = max_hp
	move_speed = enemy_data.move_speed * (1.06 if is_boss else 1.0)
	attack_damage = enemy_data.attack_damage * diff_dmg * (1.28 if is_boss else 1.0)
	fire_interval = maxf(0.55, enemy_data.fire_interval * (0.72 if is_boss else 1.0) * (0.86 if GameState.difficulty == GameState.Difficulty.NIGHTMARE else 1.0))
	projectile_speed = enemy_data.projectile_speed * (1.12 if is_boss else 1.0)
	preferred_range = enemy_data.preferred_range
	score_value = enemy_data.score_value * (6 if is_boss else 1)
	sprite_base_height = enemy_data.sprite_height * (1.46 if is_boss else 1.0)

	_wobble_t = randf_range(0.0, TAU)
	_fire_cd = randf_range(0.55, fire_interval * 1.15)
	_strafe_dir = 1.0 if randf() < 0.5 else -1.0
	_strafe_timer = randf_range(1.2, 2.8)
	_los_timer = randf_range(0.0, 0.16)

	_orig_boss_title = boss_title
	_update_display_name(boss_title)
	_build_nodes()
	refresh_custom_visual()


func _update_display_name(boss_title: String = "") -> void:
	var custom_n: String = GameState.get_effective_enemy_name(slot_index)
	if is_boss:
		var has_custom: bool = not String(GameState.get_enemy_override(slot_index).get("custom_name", "")).strip_edges().is_empty()
		if has_custom:
			display_name = "%s [BOSS]" % custom_n.to_upper()
		elif not boss_title.is_empty():
			display_name = boss_title
		else:
			display_name = "%s PRIME" % custom_n.to_upper()
	else:
		display_name = custom_n


func _build_nodes() -> void:
	_col_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.92 if is_boss else 0.56
	cap.height = sprite_base_height
	_col_shape.shape = cap
	_col_shape.position = Vector3(0.0, sprite_base_height * 0.5, 0.0)
	add_child(_col_shape)

	# Soft grounded shadow disc
	_shadow_ring = MeshInstance3D.new()
	var sm := CylinderMesh.new()
	var sr: float = 1.08 if is_boss else 0.64
	sm.top_radius = sr
	sm.bottom_radius = sr
	sm.height = 0.02
	sm.radial_segments = 16
	_shadow_ring.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(0.0, 0.0, 0.0, 0.54)
	_shadow_ring.material_override = smat
	_shadow_ring.position = Vector3(0.0, 0.015, 0.0)
	add_child(_shadow_ring)

	# Crisp colored floor aura ring (stronger double glow for bosses!)
	_aura_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = sr * 0.92
	tm.outer_radius = sr * (1.20 if is_boss else 1.09)
	_aura_ring.mesh = tm
	var amat := StandardMaterial3D.new()
	amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var ac: Color = enemy_data.accent_color
	amat.albedo_color = Color(ac.r, ac.g, ac.b, 0.72 if is_boss else 0.28)
	_aura_ring.material_override = amat
	_aura_ring.position = Vector3(0.0, 0.04, 0.0)
	add_child(_aura_ring)

	# Billboard QuadMesh using custom shader (supports transparent cutouts, Neon Card, Circle Badge, Fit Full, hit-flash!)
	_billboard_mat = ShaderMaterial.new()
	_billboard_mat.shader = BILLBOARD_SHADER
	_billboard_mat.set_shader_parameter("rim_color", enemy_data.accent_color)
	_billboard_mat.set_shader_parameter("boss_glow", 1.0 if is_boss else 0.0)
	_billboard_mat.set_shader_parameter("fog_col", _fog_color)
	_billboard_mat.set_shader_parameter("fog_density", _fog_density)
	_billboard_mat.set_shader_parameter("light_tint", 1.06)

	_billboard = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(sprite_base_height, sprite_base_height)
	_billboard.mesh = qm
	_billboard.material_override = _billboard_mat
	_billboard.position = Vector3(0.0, sprite_base_height * 0.5, 0.0)
	add_child(_billboard)

	# Floating 3D mini health bar (hidden until hurt for normal enemies; always visible for bosses)
	_hp_bar_root = Node3D.new()
	_hp_bar_root.position = Vector3(0.0, sprite_base_height + 0.30, 0.0)
	_hp_bar_root.visible = is_boss
	add_child(_hp_bar_root)

	var bw: float = 1.9 if is_boss else 1.12
	var bh: float = 0.16 if is_boss else 0.11

	var bg := MeshInstance3D.new()
	var bgm := QuadMesh.new()
	bgm.size = Vector2(bw + 0.06, bh + 0.06)
	bg.mesh = bgm
	var bgmat := StandardMaterial3D.new()
	bgmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bgmat.albedo_color = Color(0.03, 0.04, 0.08, 0.90)
	bgmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bgmat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	bg.material_override = bgmat
	_hp_bar_root.add_child(bg)

	_hp_fill = MeshInstance3D.new()
	var fm := QuadMesh.new()
	fm.size = Vector2(bw, bh)
	_hp_fill.mesh = fm
	_hp_fill_mat = StandardMaterial3D.new()
	_hp_fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hp_fill_mat.albedo_color = Color("#FF3B5C") if is_boss else enemy_data.accent_color
	_hp_fill_mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_hp_fill_mat.no_depth_test = true
	_hp_fill.material_override = _hp_fill_mat
	_hp_bar_root.add_child(_hp_fill)


func refresh_custom_visual() -> void:
	## Called on spawn AND live whenever the user uploads or changes an enemy image mid-game!
	if _billboard_mat == null or _billboard == null:
		return
	var tex: Texture2D = GameState.get_effective_enemy_texture(slot_index)
	var aspect: float = GameState.get_enemy_texture_aspect(slot_index)
	var frame_mode: int = GameState.get_effective_enemy_frame_mode(slot_index)
	var scale_mult: float = GameState.get_effective_enemy_scale(slot_index)

	_billboard_mat.set_shader_parameter("tex", tex)
	_billboard_mat.set_shader_parameter("tex_aspect", aspect)
	_billboard_mat.set_shader_parameter("frame_mode", frame_mode)

	effective_height = sprite_base_height * scale_mult
	var qm: QuadMesh = _billboard.mesh as QuadMesh
	if qm != null:
		qm.size = Vector2(effective_height, effective_height)
	_billboard.position.y = effective_height * 0.5
	if _col_shape != null and _col_shape.shape is CapsuleShape3D:
		var cap: CapsuleShape3D = _col_shape.shape as CapsuleShape3D
		cap.height = maxf(1.3, effective_height * 0.96)
		cap.radius = (0.94 if is_boss else 0.58) * clampf(scale_mult, 0.85, 1.35)
		_col_shape.position.y = cap.height * 0.5
	if _hp_bar_root != null:
		_hp_bar_root.position.y = effective_height + 0.30
	_update_display_name(_orig_boss_title)


func is_headshot_point(world_hit_pos: Vector3) -> bool:
	var local_y: float = world_hit_pos.y - global_position.y
	return local_y >= effective_height * 0.66


func take_damage(amount: float, is_crit: bool, hit_pos: Vector3, knock_dir: Vector3, knock_force: float) -> void:
	if not alive:
		return
	alerted = true
	hp = maxf(0.0, hp - amount)
	_hit_flash = 1.0
	var kb_resist: float = 0.28 if is_boss else (0.55 if enemy_data.archetype == FpsEnemyData.Archetype.TANK else 1.0)
	var flat_kb := Vector3(knock_dir.x, 0.0, knock_dir.z)
	if flat_kb.length_squared() > 0.001:
		_knockback_vel += flat_kb.normalized() * knock_force * kb_resist

	_update_hp_bar()
	damaged.emit(self, amount, is_crit, hit_pos)

	if hp <= 0.0:
		alive = false
		died.emit(self, is_crit)
		queue_free()


func _update_hp_bar() -> void:
	if _hp_bar_root == null or _hp_fill == null:
		return
	var ratio: float = clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	_hp_bar_root.visible = is_boss or ratio < 0.999
	_hp_fill.scale.x = maxf(0.001, ratio)
	if ratio > 0.55:
		_hp_fill_mat.albedo_color = Color("#FF4769") if is_boss else Color("#42F58D")
	elif ratio > 0.25:
		_hp_fill_mat.albedo_color = Color("#FFD24A")
	else:
		_hp_fill_mat.albedo_color = Color("#FF2E4C")


func tick_ai(delta: float, player_pos: Vector3, all_enemies: Array[EnemyEntity]) -> void:
	if not alive:
		return

	# Hit-flash decay
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta * 7.5)
		_billboard_mat.set_shader_parameter("hit_flash", _hit_flash)

	# Distance & cached line-of-sight check (throttled for blazing performance)
	var to_player: Vector3 = player_pos - global_position
	var flat_to := Vector3(to_player.x, 0.0, to_player.z)
	var dist: float = flat_to.length()
	var dir_to: Vector3 = flat_to / dist if dist > 0.001 else Vector3.FORWARD

	_los_timer -= delta
	if _los_timer <= 0.0:
		_los_timer = 0.18
		if dist < 34.0:
			_los_cache = _check_los(player_pos)
			if _los_cache and dist < (26.0 if is_boss else 21.0):
				alerted = true
		else:
			_los_cache = false

	# Proximity wake even around tight corner
	if not alerted and dist < 6.8:
		alerted = true

	var desired_vel := Vector3.ZERO
	if alerted:
		_strafe_timer -= delta
		if _strafe_timer <= 0.0:
			_strafe_timer = randf_range(1.1, 2.5)
			_strafe_dir = -_strafe_dir

		var right := Vector3(-dir_to.z, 0.0, dir_to.x)
		var arch: FpsEnemyData.Archetype = enemy_data.archetype

		if enemy_data.melee_only:
			# Aggressive rusher with slight zigzag weave
			var weave: float = sin(_wobble_t * 2.2) * 0.35 if dist > 3.5 else 0.0
			desired_vel = (dir_to + right * weave).normalized() * move_speed
		elif not _los_cache:
			# Pursue toward player's direction with gentle flank offset around pillars
			desired_vel = (dir_to + right * _strafe_dir * 0.28).normalized() * (move_speed * 0.92)
		else:
			if dist > preferred_range * 1.15:
				desired_vel = (dir_to * 0.85 + right * _strafe_dir * 0.45).normalized() * move_speed
			elif dist < preferred_range * 0.52 and arch != FpsEnemyData.Archetype.TANK:
				desired_vel = (-dir_to * 0.65 + right * _strafe_dir * 0.78).normalized() * (move_speed * 0.88)
			else:
				var strafe_spd: float = 0.92 if (arch == FpsEnemyData.Archetype.STRAFER or arch == FpsEnemyData.Archetype.DUELIST) else 0.58
				desired_vel = right * _strafe_dir * (move_speed * strafe_spd)

		# Enemy-to-enemy soft separation so squads fan out cleanly instead of stacking
		var sep := Vector3.ZERO
		var min_sep: float = 2.0 if is_boss else 1.35
		for other in all_enemies:
			if other == self or not is_instance_valid(other) or not other.alive:
				continue
			var dvec: Vector3 = global_position - other.global_position
			dvec.y = 0.0
			var d2: float = dvec.length_squared()
			if d2 > 0.0001 and d2 < min_sep * min_sep:
				var dlen: float = sqrt(d2)
				sep += (dvec / dlen) * (1.0 - dlen / min_sep)
		desired_vel += sep * 4.2

		# Handle combat attacks
		_tick_attacks(delta, player_pos, dist)

	# Decay knockback & apply CharacterBody3D physics
	_knockback_vel = _knockback_vel.lerp(Vector3.ZERO, minf(1.0, delta * 9.0))
	velocity.x = lerpf(velocity.x, desired_vel.x, minf(1.0, delta * 8.0)) + _knockback_vel.x
	velocity.z = lerpf(velocity.z, desired_vel.z, minf(1.0, delta * 8.0)) + _knockback_vel.z
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = 0.0
	move_and_slide()

	# Crisp arcade hover / walk bounce animation on billboard quad
	var horiz_spd: float = Vector2(velocity.x, velocity.z).length()
	_wobble_t += delta * (3.6 if enemy_data.hovering else (2.2 + horiz_spd * 1.45))
	var bob_y: float = 0.0
	if enemy_data.hovering:
		bob_y = 0.22 + sin(_wobble_t) * 0.16
	elif horiz_spd > 0.4:
		bob_y = absf(sin(_wobble_t)) * 0.11
	var hit_squash: float = 1.0 - _hit_flash * 0.08
	_billboard.position.y = effective_height * 0.5 + bob_y
	_billboard.scale = Vector3(1.0 + _hit_flash * 0.09, hit_squash, 1.0)

	if _aura_ring != null and is_boss:
		var p: float = 1.0 + 0.12 * sin(_wobble_t * 1.8)
		_aura_ring.scale = Vector3(p, 1.0, p)


func _tick_attacks(delta: float, player_pos: Vector3, dist: float) -> void:
	var arch: FpsEnemyData.Archetype = enemy_data.archetype
	var eye_pos: Vector3 = global_position + Vector3(0.0, effective_height * 0.58, 0.0)
	var target_pos: Vector3 = player_pos + Vector3(0.0, 1.05, 0.0)
	var aim_dir: Vector3 = (target_pos - eye_pos).normalized()

	# Multi-shot burst follow-ups (Duelist / Neon Phantom / Boss)
	if _burst_left > 0:
		_burst_cd -= delta
		if _burst_cd <= 0.0:
			_burst_left -= 1
			_burst_cd = 0.14
			if _los_cache:
				_emit_shot(eye_pos, _spread_dir(aim_dir, 2.2), projectile_speed, attack_damage * 0.78, enemy_data.projectile_color, 0.0, arch == FpsEnemyData.Archetype.CRYO, 1.0)
				SfxPlayer.play_enemy_shot(dist)
		return

	# Boss special radial ring barrage!
	if is_boss and _los_cache and dist < 26.0:
		_boss_special_cd -= delta
		if _boss_special_cd <= 0.0:
			var enraged: bool = (hp / maxf(1.0, max_hp)) < 0.50
			_boss_special_cd = 3.2 if enraged else 4.6
			var count: int = 10 if (enraged or arch == FpsEnemyData.Archetype.OVERLORD) else 7
			_boss_phase_spin += 0.38
			for i in range(count):
				var ang: float = _boss_phase_spin + float(i) * TAU / float(count)
				var rdir := Vector3(cos(ang), aim_dir.y * 0.45, sin(ang)).normalized()
				_emit_shot(eye_pos, rdir, projectile_speed * 0.76, attack_damage * 0.85, enemy_data.projectile_color, 0.0, arch == FpsEnemyData.Archetype.CRYO, 1.35)
			SfxPlayer.play_enemy_shot(dist * 0.6)
			return

	_fire_cd -= delta
	if _fire_cd > 0.0:
		return

	if enemy_data.melee_only:
		if dist <= (2.45 if is_boss else 2.05):
			_fire_cd = fire_interval
			melee_attack.emit(attack_damage, global_position)
		return

	if not _los_cache or dist > 28.0:
		_fire_cd = 0.35
		return

	_fire_cd = fire_interval * randf_range(0.86, 1.16)
	match arch:
		FpsEnemyData.Archetype.TANK:
			# 3-way toxic fan spread
			for ang_deg in [-11.0, 0.0, 11.0]:
				var d: Vector3 = aim_dir.rotated(Vector3.UP, deg_to_rad(ang_deg))
				_emit_shot(eye_pos, d, projectile_speed, attack_damage, enemy_data.projectile_color, 0.0, false, 1.25)
		FpsEnemyData.Archetype.BOMBER:
			# Explosive magma fireball with splash radius!
			_emit_shot(eye_pos, aim_dir, projectile_speed, attack_damage, enemy_data.projectile_color, 2.35, false, 1.45)
		FpsEnemyData.Archetype.DUELIST:
			# Crisp 3-round crimson burst
			_emit_shot(eye_pos, aim_dir, projectile_speed, attack_damage * 0.78, enemy_data.projectile_color, 0.0, false, 0.95)
			_burst_left = 2
			_burst_cd = 0.14
		FpsEnemyData.Archetype.CRYO:
			# Fast chilling frost shard
			_emit_shot(eye_pos, aim_dir, projectile_speed, attack_damage, enemy_data.projectile_color, 0.0, true, 1.15)
		FpsEnemyData.Archetype.OVERLORD:
			# Aimed 3-bolt void lance + fiery center orb
			_emit_shot(eye_pos, aim_dir, projectile_speed * 1.15, attack_damage * 1.1, Color("#FFD24A"), 2.1, false, 1.45)
			_emit_shot(eye_pos, aim_dir.rotated(Vector3.UP, deg_to_rad(-10.0)), projectile_speed, attack_damage * 0.85, enemy_data.projectile_color, 0.0, false, 1.15)
			_emit_shot(eye_pos, aim_dir.rotated(Vector3.UP, deg_to_rad(10.0)), projectile_speed, attack_damage * 0.85, enemy_data.projectile_color, 0.0, false, 1.15)
		_:
			_emit_shot(eye_pos, _spread_dir(aim_dir, 1.6), projectile_speed, attack_damage, enemy_data.projectile_color, 0.0, false, 1.15 if is_boss else 1.0)
	SfxPlayer.play_enemy_shot(dist)


func _emit_shot(pos: Vector3, dir: Vector3, spd: float, dmg: float, col: Color, splash: float, chill: bool, sc: float) -> void:
	fired_projectile.emit(pos, dir, spd, dmg, col, splash, chill, sc)


func _spread_dir(base_dir: Vector3, deg: float) -> Vector3:
	var rad: float = deg_to_rad(deg)
	var d: Vector3 = base_dir.rotated(Vector3.UP, randf_range(-rad, rad))
	return d.normalized()


func _check_los(player_pos: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var from_p: Vector3 = global_position + Vector3(0.0, effective_height * 0.55, 0.0)
	var to_p: Vector3 = player_pos + Vector3(0.0, 1.15, 0.0)
	var q := PhysicsRayQueryParameters3D.create(from_p, to_p, 1) # World walls/crates only
	return space.intersect_ray(q).is_empty()
