extends Node3D
## Active 3D Procedural FPS Gameplay Controller for Shatter Sector.
## Manages level generation, dynamic GL-Compat nearest-light pooling, enemies & boss AI,
## projectiles, tracers, explosions, shatter bursts, pickups, tactical HUD, minimap,
## live mid-level Enemy Image hot-swapping, Pause, Level Clear, Campaign Victory & Game Over.

const VIGNETTE_SHADER := preload("res://shaders/hud_vignette.gdshader")
const LIGHT_POOL_SIZE := 6

var _level_index: int = 0
var _level_data: FpsLevelData
var _seed_value: int = 0
var _gen: LevelGenerator.GeneratedLevel

var _world_env: WorldEnvironment
var _hemi_light: DirectionalLight3D
var _light_pool: Array[OmniLight3D] = []
var _fx_light: OmniLight3D
var _fx_light_t: float = 0.0

var _entities_root: Node3D
var _fx_root: Node3D
var _player: PlayerController
var _enemies: Array[EnemyEntity] = []
var _pickups: Array[PickupEntity] = []
var _boss_ref: EnemyEntity = null

# Active lightweight 3D FX lists
var _tracers: Array[Dictionary] = []    # {node, mat, timer, max_t}
var _particles: Array[Dictionary] = []  # {node, vel, timer, max_t}
var _blasts: Array[Dictionary] = []     # {node, mat, timer, max_t, max_r}

# Match State
var _elapsed: float = 0.0
var _score: int = 0
var _kills: int = 0
var _total_enemies: int = 0
var _streak: int = 0
var _best_streak: int = 0
var _streak_timer: float = 0.0
var _portal_unlocked: bool = false
var _paused: bool = false
var _ended: bool = false
var _boss_announced: bool = false
var _last_attacker_name: String = "Enemy Fire"
var _map_expanded: bool = false

# HUD Flash State
var _dmg_flash: float = 0.0
var _heal_flash: float = 0.0
var _banner_timer: float = 0.0
var _map_update_t: float = 0.0

# HUD Nodes
var _ui_layer: CanvasLayer
var _vignette_rect: ColorRect
var _vignette_mat: ShaderMaterial
var _crosshair: CrosshairHud
var _dmg_num_layer: Control
var _dmg_numbers: Array[Dictionary] = [] # {lbl, world_pos, vel_y, timer, max_t}

var _sector_lbl: Label
var _seed_lbl: Label
var _objective_lbl: Label
var _score_lbl: Label
var _timer_lbl: Label
var _streak_lbl: Label

var _boss_box: PanelContainer
var _boss_name_lbl: Label
var _boss_bar: ProgressBar
var _boss_hp_lbl: Label

var _banner_panel: PanelContainer
var _banner_title: Label
var _banner_sub: Label

var _minimap: MinimapHud
var _minimap_panel: PanelContainer
var _kill_feed_box: VBoxContainer
var _kill_feed_items: Array[Dictionary] = []

var _hp_bar: ProgressBar
var _hp_lbl: Label
var _shield_bar: ProgressBar
var _shield_lbl: Label
var _buffs_box: VBoxContainer
var _buff_rows: Dictionary = {} # bid -> {panel, bar, lbl}

var _hotbar_slots: Dictionary = {} # wid -> {panel, num, name}
var _ammo_mag_lbl: Label
var _ammo_res_lbl: Label
var _gun_name_lbl: Label
var _dash_bar: ProgressBar

var _lock_hint_panel: PanelContainer
var _pause_overlay: Control
var _result_overlay: Control
var _enemy_modal: EnemyCustomizerModal
var _settings_modal: SettingsModal

# Shared reusable explosion / spark meshes
var _spark_mesh: BoxMesh
var _tracer_mesh: CylinderMesh
var _blast_mesh: SphereMesh


func _ready() -> void:
	_spark_mesh = BoxMesh.new()
	_spark_mesh.size = Vector3(0.14, 0.14, 0.14)
	_tracer_mesh = CylinderMesh.new()
	_tracer_mesh.top_radius = 1.0
	_tracer_mesh.bottom_radius = 1.0
	_tracer_mesh.height = 1.0
	_tracer_mesh.radial_segments = 6
	_blast_mesh = SphereMesh.new()
	_blast_mesh.radius = 1.0
	_blast_mesh.height = 2.0
	_blast_mesh.radial_segments = 14
	_blast_mesh.rings = 8

	_setup_lighting_rig()
	_entities_root = Node3D.new()
	_entities_root.name = "Entities"
	add_child(_entities_root)
	_fx_root = Node3D.new()
	_fx_root.name = "FX"
	add_child(_fx_root)

	_player = PlayerController.new()
	_player.name = "Player"
	add_child(_player)
	_connect_player_signals()

	_build_hud()
	GameState.enemy_customized.connect(_on_enemy_slot_customized)
	GameState.all_enemies_customized.connect(_on_all_enemies_customized)
	GameState.settings_changed.connect(_on_settings_changed)

	var start_seed: int = GameState.current_seed if GameState.current_seed > 0 else GameState.generate_fresh_seed()
	_start_level(GameState.current_level_index, start_seed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if not _paused and not _ended:
			_set_paused(true)


func _setup_lighting_rig() -> void:
	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_world_env.environment = env
	add_child(_world_env)

	_hemi_light = DirectionalLight3D.new()
	_hemi_light.rotation_degrees = Vector3(-58.0, 32.0, 0.0)
	_hemi_light.light_energy = 0.42
	_hemi_light.shadow_enabled = false
	add_child(_hemi_light)

	for i in range(LIGHT_POOL_SIZE):
		var ol := OmniLight3D.new()
		ol.name = "PoolLight_%d" % i
		ol.omni_range = 15.5
		ol.omni_attenuation = 1.35
		ol.shadow_enabled = false
		ol.visible = false
		add_child(ol)
		_light_pool.append(ol)

	_fx_light = OmniLight3D.new()
	_fx_light.omni_range = 14.0
	_fx_light.light_energy = 0.0
	_fx_light.visible = false
	add_child(_fx_light)


func _connect_player_signals() -> void:
	_player.weapon_changed.connect(_on_player_weapon_changed)
	_player.ammo_changed.connect(_on_player_ammo_changed)
	_player.stats_changed.connect(_on_player_stats_changed)
	_player.player_damaged.connect(_on_player_damaged)
	_player.player_healed.connect(func(_amt: float) -> void: _heal_flash = 0.85)
	_player.player_died.connect(_on_player_died)
	_player.hit_confirmed.connect(func(crit: bool, killed: bool) -> void: _crosshair.trigger_hitmarker(crit, killed))
	_player.tracer_requested.connect(_spawn_tracer)
	_player.impact_requested.connect(_spawn_impact_sparks)
	_player.projectile_requested.connect(_spawn_player_projectile)
	_player.buff_picked_up.connect(func(_pid: String, lbl: String, col: Color) -> void:
		_push_feed("★ " + lbl, col)
		_heal_flash = maxf(_heal_flash, 0.45)
	)


# ==============================================================================
# LEVEL LIFECYCLE & GENERATION
# ==============================================================================
func _clear_current_level() -> void:
	if _gen != null and _gen.root != null and is_instance_valid(_gen.root):
		_gen.root.queue_free()
	_gen = null
	for c in _entities_root.get_children():
		c.queue_free()
	for c in _fx_root.get_children():
		c.queue_free()
	_enemies.clear()
	_pickups.clear()
	_tracers.clear()
	_particles.clear()
	_blasts.clear()
	_boss_ref = null
	for dn in _dmg_numbers:
		var lbl: Label = dn["lbl"] as Label
		if is_instance_valid(lbl):
			lbl.queue_free()
	_dmg_numbers.clear()
	for kf in _kill_feed_items:
		var l: Label = kf["lbl"] as Label
		if is_instance_valid(l):
			l.queue_free()
	_kill_feed_items.clear()


func _start_level(level_idx: int, seed_val: int) -> void:
	_clear_current_level()

	_level_index = clampi(level_idx, 0, GameState.get_level_count() - 1)
	GameState.current_level_index = _level_index
	_seed_value = seed_val
	GameState.current_seed = seed_val
	_level_data = GameState.get_level_data(_level_index)

	_elapsed = 0.0
	_score = 0
	_kills = 0
	_streak = 0
	_best_streak = 0
	_streak_timer = 0.0
	_portal_unlocked = false
	_boss_announced = false
	_paused = false
	_ended = false
	_dmg_flash = 0.0
	_heal_flash = 0.0
	_map_expanded = false
	_apply_minimap_size()

	# Apply biome environment & lighting
	var env: Environment = _world_env.environment
	env.background_color = _level_data.fog_color
	env.ambient_light_color = _level_data.ambient_color
	env.ambient_light_energy = _level_data.ambient_energy
	env.fog_light_color = _level_data.fog_color
	env.fog_density = _level_data.fog_density
	_hemi_light.light_color = _level_data.light_color
	for ol in _light_pool:
		ol.light_color = _level_data.light_color
		ol.light_energy = _level_data.light_energy

	# Build procedural 3D dungeon
	var lv_textures: Dictionary = {
		"wall": GameState.get_level_texture(_level_index, "wall"),
		"accent": GameState.get_level_texture(_level_index, "accent"),
		"floor": GameState.get_level_texture(_level_index, "floor"),
		"ceiling": GameState.get_level_texture(_level_index, "ceiling"),
		"crate": GameState.get_level_texture(_level_index, "crate"),
	}
	_gen = LevelGenerator.generate(_level_index, _level_data, _seed_value, lv_textures)
	add_child(_gen.root)

	# Initialize player at Start Safe Room facing open corridor
	var start_guns: Array[String] = GameState.get_starting_weapons_for_level(_level_index)
	_player.init_loadout(_gen.player_spawn, _gen.player_spawn_yaw, start_guns)
	_player.input_enabled = true

	# Spawn Weapon Crates
	for ws in _gen.weapon_spawns:
		var pk := PickupEntity.new()
		_entities_root.add_child(pk)
		pk.setup_weapon(ws["pos"] as Vector3, String(ws["weapon_id"]))
		_pickups.append(pk)

	# Spawn Power-Ups
	for ps in _gen.powerup_spawns:
		var pk := PickupEntity.new()
		_entities_root.add_child(pk)
		pk.setup_powerup(ps["pos"] as Vector3, String(ps["powerup_id"]))
		_pickups.append(pk)

	# Spawn Enemies & Boss
	for es in _gen.enemy_spawns:
		var en := EnemyEntity.new()
		_entities_root.add_child(en)
		var is_b: bool = bool(es["is_boss"])
		en.setup(
			int(es["slot"]),
			es["pos"] as Vector3,
			is_b,
			String(es["boss_title"]),
			_level_index,
			_level_data.fog_color,
			_level_data.fog_density
		)
		en.died.connect(_on_enemy_died)
		en.damaged.connect(_on_enemy_damaged)
		en.fired_projectile.connect(_spawn_enemy_projectile)
		en.melee_attack.connect(func(dmg: float, src: Vector3) -> void:
			_last_attacker_name = en.display_name
			_player.apply_damage(dmg, src, false)
		)
		_enemies.append(en)
		if is_b:
			_boss_ref = en

	_total_enemies = _enemies.size()
	_minimap.bind_data(_gen, _player, _level_data.accent_color)
	_minimap.update_refs(_enemies, _pickups, _portal_unlocked)

	# Update HUD header
	_sector_lbl.text = "LV %02d/10  •  %s" % [_level_index + 1, _level_data.level_title.to_upper()]
	_sector_lbl.add_theme_color_override("font_color", _level_data.accent_color.lightened(0.18))
	_seed_lbl.text = "%s  •  SEED #%d  •  %s" % [_level_data.theme_tag, _seed_value, GameState.get_difficulty_label()]
	_refresh_objective_hud()
	_refresh_hotbar()
	_boss_box.visible = false
	_pause_overlay.visible = false
	_result_overlay.visible = false

	_show_banner(
		"SECTOR %02d — %s" % [_level_index + 1, _level_data.level_title.to_upper()],
		_level_data.briefing,
		_level_data.accent_color,
		3.0
	)
	SfxPlayer.start_level_music(_level_data.music_bpm, _level_data.music_root_hz, _level_index + 1)
	_capture_mouse()


func _capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_lock_hint()


func _release_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_update_lock_hint()


func _update_lock_hint() -> void:
	if _lock_hint_panel == null:
		return
	var show_hint: bool = (not _paused and not _ended and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED)
	_lock_hint_panel.visible = show_hint


func _set_paused(p: bool) -> void:
	if _ended:
		return
	_paused = p
	_player.input_enabled = not p
	_pause_overlay.visible = p
	if p:
		_release_mouse()
	else:
		_enemy_modal.visible = false
		_settings_modal.visible = false
		_capture_mouse()


func _unhandled_input(event: InputEvent) -> void:
	if _ended:
		return
	if _enemy_modal.visible or _settings_modal.visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			if k.keycode == KEY_ESCAPE or k.keycode == KEY_P:
				SfxPlayer.play_ui_click()
				_set_paused(not _paused)
				get_viewport().set_input_as_handled()
				return
			if not _paused:
				if k.keycode == KEY_TAB or k.keycode == KEY_M:
					_map_expanded = not _map_expanded
					_apply_minimap_size()
					get_viewport().set_input_as_handled()
					return
				if k.keycode == KEY_G:
					# Quick reroll random seed mid-run
					SfxPlayer.play_ui_click()
					_start_level(_level_index, GameState.generate_fresh_seed())
					return
	elif event is InputEventMouseButton and not _paused:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			_capture_mouse()
			get_viewport().set_input_as_handled()


# ==============================================================================
# LIVE ENEMY IMAGE HOT-SWAP HANDLERS
# ==============================================================================
func _on_enemy_slot_customized(slot: int) -> void:
	for en in _enemies:
		if is_instance_valid(en) and en.alive and en.slot_index == slot:
			en.refresh_custom_visual()
	if _boss_ref != null and is_instance_valid(_boss_ref) and _boss_ref.alive and _boss_ref.slot_index == slot:
		_boss_name_lbl.text = "★ " + _boss_ref.display_name


func _on_all_enemies_customized() -> void:
	for en in _enemies:
		if is_instance_valid(en) and en.alive:
			en.refresh_custom_visual()
	if _boss_ref != null and is_instance_valid(_boss_ref) and _boss_ref.alive:
		_boss_name_lbl.text = "★ " + _boss_ref.display_name


func _on_settings_changed() -> void:
	_minimap_panel.visible = GameState.show_minimap


# ==============================================================================
# MAIN LOOP
# ==============================================================================
func _physics_process(delta: float) -> void:
	if _paused or _ended or _gen == null:
		return

	_elapsed += delta
	_gen.mark_explored_around(_player.global_position, 4)

	# Hazard floor check
	if _level_data.has_hazard_tiles:
		_player.apply_hazard_tick(delta, _gen.is_on_hazard(_player.global_position), _level_data.hazard_dps)
		if _gen.hazard_material != null:
			_gen.hazard_material.emission_energy_multiplier = 1.45 + 0.45 * sin(_elapsed * 4.5)

	# Update enemies AI
	var alive_enemies: Array[EnemyEntity] = []
	for en in _enemies:
		if is_instance_valid(en) and en.alive:
			en.tick_ai(delta, _player.global_position, _enemies)
			alive_enemies.append(en)
	_enemies = alive_enemies

	# Boss HUD visibility & dramatic first-sight warning
	if _boss_ref != null and is_instance_valid(_boss_ref) and _boss_ref.alive:
		var bdist: float = _boss_ref.global_position.distance_to(_player.global_position)
		if _boss_ref.alerted or bdist < 18.0:
			_boss_box.visible = true
			_boss_name_lbl.text = "★ " + _boss_ref.display_name
			_boss_bar.max_value = _boss_ref.max_hp
			_boss_bar.value = _boss_ref.hp
			_boss_hp_lbl.text = "%d / %d" % [int(ceil(_boss_ref.hp)), int(_boss_ref.max_hp)]
			if not _boss_announced:
				_boss_announced = true
				SfxPlayer.play_boss_warn()
				_show_banner("⚠ BOSS ENCOUNTER", _boss_ref.display_name, Color("#FF3B5C"), 2.4)
	else:
		_boss_box.visible = false

	# Update floating 3D pickups + magnet pull
	var magnet: bool = _player.is_buff_active("radar")
	var keep_pk: Array[PickupEntity] = []
	for pk in _pickups:
		if not is_instance_valid(pk):
			continue
		if pk.tick_pickup(delta, _player.global_position, magnet):
			var consumed: bool = false
			if pk.kind == "weapon":
				var is_new: bool = _player.unlock_or_refill_weapon(pk.item_id)
				var wd: Dictionary = WeaponDatabase.get_weapon(pk.item_id)
				if is_new:
					_score += 250
					_show_banner("NEW GUN: %s" % String(wd["name"]).to_upper(), String(wd["desc"]), wd["color"] as Color, 2.2)
					_push_feed("⚡ UNLOCKED %s [%d]" % [String(wd["name"]), int(wd["slot"])], wd["color"] as Color)
				else:
					_score += 120
					_push_feed("+ %s AMMO BONUS (+120)" % String(wd["short"]), wd["color"] as Color)
				_refresh_hotbar()
				consumed = true
			else:
				consumed = _player.try_collect_powerup(pk.item_id)
				if consumed:
					_score += 60 if pk.is_timed_powerup else 25
			if consumed:
				pk.consume()
				continue
		keep_pk.append(pk)
	_pickups = keep_pk

	# Animate Exit Portal & check level completion
	if _gen.portal_ring_outer != null:
		var spd: float = 2.6 if _portal_unlocked else 0.7
		_gen.portal_ring_outer.rotate_y(delta * spd)
		_gen.portal_ring_inner.rotate_z(-delta * spd * 1.4)
		var cp: float = 0.92 + 0.14 * sin(_elapsed * (5.5 if _portal_unlocked else 2.2))
		_gen.portal_core.scale = Vector3(cp, cp, cp)
	if _portal_unlocked:
		var d_portal: float = Vector2(_player.global_position.x - _gen.portal_pos.x, _player.global_position.z - _gen.portal_pos.z).length()
		if d_portal < 2.05:
			_on_level_cleared()
			return

	# Check kill-streak decay
	if _streak > 0:
		_streak_timer -= delta
		if _streak_timer <= 0.0:
			_streak = 0
			_streak_lbl.visible = false

	# Update nearest 6 OmniLight3Ds (GL Compatibility safe!)
	_update_light_pool()


func _process(delta: float) -> void:
	_update_lock_hint()
	if _paused or _ended or _gen == null:
		return

	_tick_fx(delta)
	_tick_hud(delta)


func _update_light_pool() -> void:
	var pp: Vector3 = _player.global_position
	var ranked: Array[Dictionary] = []
	for lp in _gen.light_positions:
		ranked.append({"pos": lp, "d2": pp.distance_squared_to(lp)})
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d2"]) < float(b["d2"]))
	for i in range(LIGHT_POOL_SIZE):
		var ol: OmniLight3D = _light_pool[i]
		if i < ranked.size():
			ol.visible = true
			ol.global_position = ranked[i]["pos"] as Vector3
		else:
			ol.visible = false


# ==============================================================================
# COMBAT, PROJECTILES & EXPLOSIONS
# ==============================================================================
func _spawn_player_projectile(start_pos: Vector3, dir: Vector3, speed: float, dmg: float, color: Color, splash: float, kb: float, is_rocket: bool) -> void:
	var pr := ProjectileEntity.new()
	_entities_root.add_child(pr)
	pr.setup(start_pos, dir, speed, dmg, true, color, splash, kb, is_rocket, false, 1.0)
	pr.hit_enemy.connect(func(enemy: Node, amount: float, is_crit: bool, hit_pos: Vector3, kdir: Vector3, kforce: float) -> void:
		if is_instance_valid(enemy) and enemy.has_method("take_damage"):
			_player.shots_hit_count += 1
			var was_alive: bool = (enemy is EnemyEntity) and (enemy as EnemyEntity).alive
			enemy.call("take_damage", roundf(amount), is_crit, hit_pos, kdir, kforce)
			var killed: bool = was_alive and (not is_instance_valid(enemy) or not (enemy as EnemyEntity).alive)
			if not killed:
				SfxPlayer.play_hit(is_crit)
			_crosshair.trigger_hitmarker(is_crit, killed)
			_spawn_impact_sparks(hit_pos, -kdir, color)
	)
	pr.exploded.connect(_handle_explosion)
	pr.hit_wall.connect(_spawn_impact_sparks)


func _spawn_enemy_projectile(start_pos: Vector3, dir: Vector3, speed: float, dmg: float, color: Color, splash: float, chill: bool, sc: float) -> void:
	var pr := ProjectileEntity.new()
	_entities_root.add_child(pr)
	pr.setup(start_pos, dir, speed, dmg, false, color, splash, 4.5, false, chill, sc)
	pr.hit_player.connect(func(amount: float, src: Vector3, do_chill: bool) -> void:
		_last_attacker_name = _find_nearest_enemy_name(src)
		_player.apply_damage(amount, src, do_chill)
	)
	pr.exploded.connect(_handle_explosion)
	pr.hit_wall.connect(_spawn_impact_sparks)


func _find_nearest_enemy_name(pos: Vector3) -> String:
	var best_n: String = "Enemy Fire"
	var best_d: float = 1e9
	for en in _enemies:
		if is_instance_valid(en) and en.alive:
			var d: float = en.global_position.distance_squared_to(pos)
			if d < best_d:
				best_d = d
				best_n = en.display_name
	return best_n


func _handle_explosion(pos: Vector3, radius: float, dmg: float, from_player: bool, col: Color, kb: float) -> void:
	var pdist: float = pos.distance_to(_player.global_position)
	SfxPlayer.play_explosion(pdist)
	if pdist < radius * 2.6:
		_player.add_screen_shake(clampf((1.0 - pdist / (radius * 2.6)) * 0.22, 0.04, 0.22))

	# Expanding additive blast sphere + flash light + flying debris sparks
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bmat.albedo_color = Color(col.r, col.g, col.b, 0.85)
	var bm := MeshInstance3D.new()
	bm.mesh = _blast_mesh
	bm.material_override = bmat
	bm.position = pos
	bm.scale = Vector3.ONE * 0.25
	_fx_root.add_child(bm)
	_blasts.append({"node": bm, "mat": bmat, "timer": 0.30, "max_t": 0.30, "max_r": maxf(0.9, radius * 0.72)})

	_fx_light.visible = true
	_fx_light.global_position = pos
	_fx_light.light_color = col.lightened(0.3)
	_fx_light.light_energy = 7.5
	_fx_light_t = 0.22

	_spawn_burst(pos, col.lightened(0.25), 14 if radius > 2.5 else 6, 9.5)

	if from_player:
		var hit_any: bool = false
		var killed_any: bool = false
		for en in _enemies.duplicate():
			if not is_instance_valid(en) or not en.alive:
				continue
			var ec: Vector3 = en.global_position + Vector3(0.0, en.effective_height * 0.5, 0.0)
			var d: float = pos.distance_to(ec)
			if d <= radius:
				hit_any = true
				var fall: float = clampf(1.0 - (d / radius) * 0.65, 0.35, 1.0)
				var kdir: Vector3 = (ec - pos).normalized()
				en.take_damage(roundf(dmg * fall), false, ec, kdir, kb * fall)
				if not is_instance_valid(en) or not en.alive:
					killed_any = true
		if hit_any:
			_player.shots_hit_count += 1
			_crosshair.trigger_hitmarker(false, killed_any)
			if not killed_any:
				SfxPlayer.play_hit(false)
		# Mild capped self-splash so point-blank rockets feel weighty without cheap insta-death
		var self_d: float = pos.distance_to(_player.global_position + Vector3(0, 1.0, 0))
		if radius > 2.5 and self_d < radius * 0.72:
			_last_attacker_name = "Nova Rocket Blast"
			var self_dmg: float = minf(22.0, dmg * 0.20 * (1.0 - self_d / (radius * 0.72)))
			_player.apply_damage(self_dmg, pos, false, true)
	else:
		var pd: float = pos.distance_to(_player.global_position + Vector3(0, 1.0, 0))
		if pd <= radius:
			_last_attacker_name = _find_nearest_enemy_name(pos)
			var fall: float = clampf(1.0 - (pd / radius) * 0.6, 0.4, 1.0)
			_player.apply_damage(dmg * fall, pos, false)


func _on_enemy_damaged(enemy: EnemyEntity, amount: float, is_crit: bool, hit_pos: Vector3) -> void:
	if not GameState.show_damage_numbers:
		return
	var lbl := Label.new()
	lbl.text = ("%d!" % int(round(amount))) if is_crit else str(int(round(amount)))
	lbl.add_theme_font_size_override("font_size", 21 if is_crit else 15)
	lbl.add_theme_color_override("font_color", Color("#FFD24A") if is_crit else Color("#FFFFFF"))
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.90))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dmg_num_layer.add_child(lbl)
	var jitter := Vector3(randf_range(-0.35, 0.35), randf_range(0.1, 0.35), randf_range(-0.35, 0.35))
	_dmg_numbers.append({
		"lbl": lbl,
		"world_pos": hit_pos + jitter,
		"vel_y": 2.2 if is_crit else 1.5,
		"timer": 0.62,
		"max_t": 0.62,
	})
	if enemy == _boss_ref:
		_boss_bar.value = enemy.hp


func _on_enemy_died(enemy: EnemyEntity, killer_crit: bool) -> void:
	_kills += 1
	_streak += 1
	_streak_timer = 4.2
	_best_streak = maxi(_best_streak, _streak)

	var streak_mult: float = 1.0 + minf(2.0, float(_streak - 1) * 0.15)
	var crit_bonus: float = 1.25 if killer_crit else 1.0
	var pts: int = int(round(float(enemy.score_value) * streak_mult * crit_bonus * GameState.get_difficulty_score_mult()))
	_score += pts
	SfxPlayer.play_kill(_streak)

	# Colorful 3D shatter particle explosion tinted with enemy's accent color!
	var death_pos: Vector3 = enemy.global_position + Vector3(0.0, enemy.effective_height * 0.52, 0.0)
	_spawn_burst(death_pos, enemy.enemy_data.accent_color, 26 if enemy.is_boss else 12, 11.5 if enemy.is_boss else 7.8)
	if enemy.is_boss:
		SfxPlayer.play_explosion(0.0)
		_player.add_screen_shake(0.26)
		_show_banner("BOSS SHATTERED!", "%s DEFEATED (+%d)" % [enemy.display_name, pts], UiThemeFactory.ACCENT_GOLD, 2.6)

	var tag: String = " [CRIT]" if killer_crit else ""
	_push_feed("✕ %s%s  +%d" % [enemy.display_name, tag, pts], UiThemeFactory.ACCENT_GOLD if enemy.is_boss else enemy.enemy_data.accent_color.lightened(0.2))

	# Multi-kill arcade callouts
	if _streak == 2:
		_streak_lbl.text = "2× DOUBLE KILL"
	elif _streak == 3:
		_streak_lbl.text = "3× TRIPLE KILL!"
	elif _streak == 5:
		_streak_lbl.text = "5× KILLING SPREE!"
	elif _streak >= 8:
		_streak_lbl.text = "%d× UNSTOPPABLE!" % _streak
	else:
		_streak_lbl.text = "%d× STREAK" % _streak
	_streak_lbl.visible = _streak >= 2

	# Chance to drop juicy loot (medkit / armor / ammo / bonus timed power-up!)
	var roll: float = randf()
	if enemy.is_boss:
		_spawn_loot(enemy.global_position + Vector3(0.6, 0, 0), "medkit")
		_spawn_loot(enemy.global_position + Vector3(-0.6, 0, 0), "ammo")
	elif roll < 0.08:
		var sid: String = PowerupDatabase.TIMED_IDS[randi() % PowerupDatabase.TIMED_IDS.size()]
		_spawn_loot(enemy.global_position, sid)
	elif roll < 0.34:
		var pick: String = "medkit" if _player.hp < 55.0 else (["ammo", "armor", "medkit"][randi() % 3])
		_spawn_loot(enemy.global_position, pick)

	# Check if all enemies eliminated -> UNLOCK EXIT PORTAL!
	var left: int = 0
	for e in _enemies:
		if is_instance_valid(e) and e.alive and e != enemy:
			left += 1
	if left == 0 and not _portal_unlocked:
		_portal_unlocked = true
		_gen.set_portal_unlocked(true)
		SfxPlayer.play_portal_open()
		_show_banner("EXIT PORTAL UNLOCKED!", "Follow the emerald diamond on your radar to advance!", UiThemeFactory.ACCENT_LIME, 3.4)
		_push_feed("◆ SECTOR CLEARED — EXIT PORTAL OPEN!", UiThemeFactory.ACCENT_LIME)

	_refresh_objective_hud(left)


func _spawn_loot(pos: Vector3, pid: String) -> void:
	var pk := PickupEntity.new()
	_entities_root.add_child(pk)
	pk.setup_powerup(pos, pid)
	_pickups.append(pk)


# ==============================================================================
# 3D FX (Tracers, Sparks, Blasts)
# ==============================================================================
func _spawn_tracer(from_pos: Vector3, to_pos: Vector3, col: Color, width: float, life: float) -> void:
	var delta_v: Vector3 = to_pos - from_pos
	var dist: float = delta_v.length()
	if dist < 0.15:
		return
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(col.r, col.g, col.b, 0.88)

	var mi := MeshInstance3D.new()
	mi.mesh = _tracer_mesh
	mi.material_override = mat
	_fx_root.add_child(mi)
	var mid: Vector3 = (from_pos + to_pos) * 0.5
	var dir: Vector3 = delta_v / dist
	var up_ref: Vector3 = Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
	var x_axis: Vector3 = up_ref.cross(dir).normalized()
	var z_axis: Vector3 = dir.cross(x_axis).normalized()
	mi.global_transform = Transform3D(Basis(x_axis * width, dir * dist, z_axis * width), mid)
	_tracers.append({"node": mi, "mat": mat, "timer": life, "max_t": life})


func _spawn_impact_sparks(pos: Vector3, normal: Vector3, col: Color) -> void:
	_spawn_burst(pos + normal * 0.06, col, 4, 5.2, normal)


func _spawn_burst(pos: Vector3, col: Color, count: int, speed: float, bias: Vector3 = Vector3.UP) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col.lightened(0.25)
	for _i in range(count):
		var mi := MeshInstance3D.new()
		mi.mesh = _spark_mesh
		mi.material_override = mat
		var s: float = randf_range(0.55, 1.35)
		mi.scale = Vector3(s, s, s)
		mi.position = pos
		_fx_root.add_child(mi)
		var rdir := Vector3(randf_range(-1.0, 1.0), randf_range(-0.2, 1.15), randf_range(-1.0, 1.0)) + bias * 0.45
		if rdir.length_squared() < 0.01:
			rdir = Vector3.UP
		var vel: Vector3 = rdir.normalized() * randf_range(speed * 0.45, speed)
		var life: float = randf_range(0.22, 0.52)
		_particles.append({"node": mi, "vel": vel, "timer": life, "max_t": life})


func _tick_fx(delta: float) -> void:
	if _fx_light_t > 0.0:
		_fx_light_t = maxf(0.0, _fx_light_t - delta)
		if _fx_light_t <= 0.0:
			_fx_light.visible = false
		else:
			_fx_light.light_energy = 7.5 * (_fx_light_t / 0.22)

	var keep_t: Array[Dictionary] = []
	for t in _tracers:
		var rem: float = float(t["timer"]) - delta
		var mi: MeshInstance3D = t["node"] as MeshInstance3D
		if rem <= 0.0 or not is_instance_valid(mi):
			if is_instance_valid(mi):
				mi.queue_free()
			continue
		t["timer"] = rem
		var mat: StandardMaterial3D = t["mat"] as StandardMaterial3D
		mat.albedo_color.a = (rem / float(t["max_t"])) * 0.88
		keep_t.append(t)
	_tracers = keep_t

	var keep_p: Array[Dictionary] = []
	for p in _particles:
		var rem: float = float(p["timer"]) - delta
		var mi: MeshInstance3D = p["node"] as MeshInstance3D
		if rem <= 0.0 or not is_instance_valid(mi):
			if is_instance_valid(mi):
				mi.queue_free()
			continue
		p["timer"] = rem
		var vel: Vector3 = p["vel"] as Vector3
		vel.y -= 16.0 * delta
		p["vel"] = vel
		mi.position += vel * delta
		if mi.position.y < 0.06:
			mi.position.y = 0.06
			vel.y = absf(vel.y) * 0.45
			p["vel"] = vel
		mi.rotate_x(delta * 8.0)
		mi.rotate_y(delta * 6.0)
		var frac: float = rem / float(p["max_t"])
		mi.scale = Vector3.ONE * frac
		keep_p.append(p)
	_particles = keep_p

	var keep_b: Array[Dictionary] = []
	for b in _blasts:
		var rem: float = float(b["timer"]) - delta
		var mi: MeshInstance3D = b["node"] as MeshInstance3D
		if rem <= 0.0 or not is_instance_valid(mi):
			if is_instance_valid(mi):
				mi.queue_free()
			continue
		b["timer"] = rem
		var prog: float = 1.0 - rem / float(b["max_t"])
		var r: float = lerpf(0.3, float(b["max_r"]), pow(prog, 0.45))
		mi.scale = Vector3(r, r, r)
		var mat: StandardMaterial3D = b["mat"] as StandardMaterial3D
		mat.albedo_color.a = (1.0 - prog) * 0.82
		keep_b.append(b)
	_blasts = keep_b


# ==============================================================================
# HUD CONSTRUCTION & UPDATES
# ==============================================================================
func _build_hud() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 10
	add_child(_ui_layer)

	# Full-screen GL-Compat damage / low-HP / power-up / scope vignette
	_vignette_mat = ShaderMaterial.new()
	_vignette_mat.shader = VIGNETTE_SHADER
	_vignette_rect = ColorRect.new()
	_vignette_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette_rect.material = _vignette_mat
	_ui_layer.add_child(_vignette_rect)

	# Floating 2D Damage Numbers Layer
	_dmg_num_layer = Control.new()
	_dmg_num_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dmg_num_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_dmg_num_layer)

	# Dynamic Reticle & Damage Arcs
	_crosshair = CrosshairHud.new()
	_ui_layer.add_child(_crosshair)

	# TOP-LEFT: Sector + Objective + Score
	var tl := PanelContainer.new()
	tl.position = Vector2(18, 16)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.032, 0.044, 0.088, 0.78), UiThemeFactory.BORDER_SUBTLE, 11, 1, 8, 14, 9))
	_ui_layer.add_child(tl)
	var tlv := VBoxContainer.new()
	tlv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tlv.add_theme_constant_override("separation", 2)
	tl.add_child(tlv)
	_sector_lbl = UiThemeFactory.make_label("LV 01/10 • INDUSTRIAL HANGAR", 14, UiThemeFactory.ACCENT_ORANGE, true)
	_seed_lbl = UiThemeFactory.make_label("RUST & STEEL • SEED #000000", 10, UiThemeFactory.TEXT_MUTED)
	_objective_lbl = UiThemeFactory.make_label("ENEMIES LEFT: 10 / 10", 13, UiThemeFactory.TEXT_PRIMARY, true)
	var st_row := HBoxContainer.new()
	st_row.add_theme_constant_override("separation", 14)
	_score_lbl = UiThemeFactory.make_label("SCORE 0", 12, UiThemeFactory.ACCENT_CYAN, true)
	_timer_lbl = UiThemeFactory.make_label("00:00", 12, UiThemeFactory.TEXT_SECONDARY)
	_streak_lbl = UiThemeFactory.make_label("", 12, UiThemeFactory.ACCENT_GOLD, true)
	_streak_lbl.visible = false
	st_row.add_child(_score_lbl)
	st_row.add_child(_timer_lbl)
	st_row.add_child(_streak_lbl)
	tlv.add_child(_sector_lbl)
	tlv.add_child(_seed_lbl)
	tlv.add_child(_objective_lbl)
	tlv.add_child(st_row)

	# TOP-CENTER: Boss Health Bar
	var tc_wrap := CenterContainer.new()
	tc_wrap.anchor_left = 0.0; tc_wrap.anchor_right = 1.0
	tc_wrap.anchor_top = 0.0; tc_wrap.anchor_bottom = 0.0
	tc_wrap.offset_top = 16; tc_wrap.offset_bottom = 78
	tc_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(tc_wrap)

	_boss_box = PanelContainer.new()
	_boss_box.custom_minimum_size = Vector2(440, 0)
	_boss_box.visible = false
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.08, 0.02, 0.04, 0.88), UiThemeFactory.ACCENT_CRIMSON, 11, 2, 12, 14, 8))
	tc_wrap.add_child(_boss_box)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 4)
	_boss_box.add_child(bv)
	var bh := HBoxContainer.new()
	bv.add_child(bh)
	_boss_name_lbl = UiThemeFactory.make_label("★ BOSS", 13, UiThemeFactory.ACCENT_GOLD, true)
	_boss_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_hp_lbl = UiThemeFactory.make_label("500 / 500", 11, UiThemeFactory.TEXT_PRIMARY)
	bh.add_child(_boss_name_lbl)
	bh.add_child(_boss_hp_lbl)
	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(0, 12)
	_boss_bar.show_percentage = false
	UiThemeFactory.style_progress_bar(_boss_bar, UiThemeFactory.ACCENT_CRIMSON, Color(0.18, 0.04, 0.06, 0.92), 6, UiThemeFactory.ACCENT_GOLD.darkened(0.2))
	bv.add_child(_boss_bar)

	# Transient Center Callout Banner (upper-third so it NEVER blocks crosshair!)
	var bn_wrap := CenterContainer.new()
	bn_wrap.anchor_left = 0.0; bn_wrap.anchor_right = 1.0
	bn_wrap.anchor_top = 0.0; bn_wrap.anchor_bottom = 0.0
	bn_wrap.offset_top = 92; bn_wrap.offset_bottom = 178
	bn_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(bn_wrap)

	_banner_panel = PanelContainer.new()
	_banner_panel.visible = false
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.03, 0.045, 0.095, 0.86), UiThemeFactory.ACCENT_CYAN, 12, 2, 16, 26, 10))
	bn_wrap.add_child(_banner_panel)
	var bnv := VBoxContainer.new()
	bnv.add_theme_constant_override("separation", 2)
	_banner_panel.add_child(bnv)
	_banner_title = UiThemeFactory.make_label("", 20, Color.WHITE, true)
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub = UiThemeFactory.make_label("", 12, UiThemeFactory.TEXT_SECONDARY)
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bnv.add_child(_banner_title)
	bnv.add_child(_banner_sub)

	# TOP-RIGHT: Radar Minimap
	_minimap_panel = PanelContainer.new()
	_minimap_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_panel.visible = GameState.show_minimap
	_minimap_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.02, 0.03, 0.06, 0.82), UiThemeFactory.BORDER_SUBTLE, 10, 1, 10, 4, 4))
	_ui_layer.add_child(_minimap_panel)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 2)
	mv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_panel.add_child(mv)
	_minimap = MinimapHud.new()
	_minimap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_minimap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mv.add_child(_minimap)
	var mhint := UiThemeFactory.make_label("TAB MAP  •  G REROLL  •  ESC PAUSE", 9, UiThemeFactory.TEXT_MUTED)
	mhint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mv.add_child(mhint)
	_apply_minimap_size()

	# Right Kill Feed under Minimap
	_kill_feed_box = VBoxContainer.new()
	_kill_feed_box.anchor_left = 1.0; _kill_feed_box.anchor_right = 1.0
	_kill_feed_box.anchor_top = 0.0; _kill_feed_box.anchor_bottom = 0.0
	_kill_feed_box.offset_left = -310; _kill_feed_box.offset_right = -18
	_kill_feed_box.offset_top = 212; _kill_feed_box.offset_bottom = 350
	_kill_feed_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kill_feed_box.add_theme_constant_override("separation", 3)
	_ui_layer.add_child(_kill_feed_box)

	# BOTTOM-LEFT: Active Timed Power-Ups + HP & Shield Bars
	var bl_v := VBoxContainer.new()
	bl_v.anchor_left = 0.0; bl_v.anchor_right = 0.0
	bl_v.anchor_top = 1.0; bl_v.anchor_bottom = 1.0
	bl_v.offset_left = 18; bl_v.offset_right = 278
	bl_v.offset_top = -270; bl_v.offset_bottom = -16
	bl_v.alignment = BoxContainer.ALIGNMENT_END
	bl_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bl_v.add_theme_constant_override("separation", 8)
	_ui_layer.add_child(bl_v)

	_buffs_box = VBoxContainer.new()
	_buffs_box.add_theme_constant_override("separation", 4)
	_buffs_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bl_v.add_child(_buffs_box)
	for bid in PowerupDatabase.TIMED_IDS:
		var pd: Dictionary = PowerupDatabase.get_powerup(bid)
		var bc: Color = pd["color"] as Color
		var bp := PanelContainer.new()
		bp.visible = false
		bp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bp.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.03, 0.045, 0.09, 0.85), bc, 8, 1, 6, 10, 4))
		_buffs_box.add_child(bp)
		var bhv := VBoxContainer.new()
		bhv.add_theme_constant_override("separation", 2)
		bp.add_child(bhv)
		var blbl := UiThemeFactory.make_label("", 11, bc, true)
		var bbar := ProgressBar.new()
		bbar.custom_minimum_size = Vector2(0, 5)
		bbar.show_percentage = false
		bbar.max_value = float(pd["duration"])
		UiThemeFactory.style_progress_bar(bbar, bc, Color(0.04, 0.05, 0.09, 0.9), 4, bc.darkened(0.4))
		bhv.add_child(blbl)
		bhv.add_child(bbar)
		_buff_rows[bid] = {"panel": bp, "bar": bbar, "lbl": blbl, "data": pd}

	var vitals := PanelContainer.new()
	vitals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vitals.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.032, 0.044, 0.088, 0.82), UiThemeFactory.BORDER_SUBTLE, 12, 1, 10, 14, 10))
	bl_v.add_child(vitals)
	var vv := VBoxContainer.new()
	vv.add_theme_constant_override("separation", 6)
	vitals.add_child(vv)

	var sr := HBoxContainer.new()
	vv.add_child(sr)
	var st := UiThemeFactory.make_label("◈ SHIELD", 11, UiThemeFactory.ACCENT_CYAN, true)
	st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shield_lbl = UiThemeFactory.make_label("25", 13, UiThemeFactory.ACCENT_CYAN, true)
	sr.add_child(st); sr.add_child(_shield_lbl)
	_shield_bar = ProgressBar.new()
	_shield_bar.custom_minimum_size = Vector2(0, 9)
	_shield_bar.show_percentage = false
	UiThemeFactory.style_progress_bar(_shield_bar, UiThemeFactory.ACCENT_CYAN, Color(0.04, 0.06, 0.12, 0.95), 5)
	vv.add_child(_shield_bar)

	var hr := HBoxContainer.new()
	vv.add_child(hr)
	var ht := UiThemeFactory.make_label("+ HEALTH", 12, UiThemeFactory.ACCENT_LIME, true)
	ht.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hp_lbl = UiThemeFactory.make_label("100", 17, UiThemeFactory.TEXT_PRIMARY, true)
	hr.add_child(ht); hr.add_child(_hp_lbl)
	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(0, 13)
	_hp_bar.show_percentage = false
	UiThemeFactory.style_progress_bar(_hp_bar, UiThemeFactory.ACCENT_LIME, Color(0.04, 0.07, 0.08, 0.95), 6)
	vv.add_child(_hp_bar)

	# BOTTOM-CENTER: 7-Gun Hotbar
	var bc_wrap := CenterContainer.new()
	bc_wrap.anchor_left = 0.0; bc_wrap.anchor_right = 1.0
	bc_wrap.anchor_top = 1.0; bc_wrap.anchor_bottom = 1.0
	bc_wrap.offset_top = -56; bc_wrap.offset_bottom = -16
	bc_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(bc_wrap)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 5)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bc_wrap.add_child(hb)
	for wid in WeaponDatabase.ORDER:
		var wd: Dictionary = WeaponDatabase.get_weapon(wid)
		var sp := PanelContainer.new()
		sp.custom_minimum_size = Vector2(68, 36)
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(sp)
		var sv := VBoxContainer.new()
		sv.alignment = BoxContainer.ALIGNMENT_CENTER
		sv.add_theme_constant_override("separation", 0)
		sv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sp.add_child(sv)
		var nl := UiThemeFactory.make_label("[%d]" % int(wd["slot"]), 9, UiThemeFactory.TEXT_MUTED, true)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var wl := UiThemeFactory.make_label(String(wd["short"]), 9, UiThemeFactory.TEXT_PRIMARY, true)
		wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(nl); sv.add_child(wl)
		_hotbar_slots[wid] = {"panel": sp, "num": nl, "name": wl, "color": wd["color"]}

	# BOTTOM-RIGHT: Ammo & Gun Readout + Dash micro-bar
	var br := PanelContainer.new()
	br.anchor_left = 1.0; br.anchor_right = 1.0
	br.anchor_top = 1.0; br.anchor_bottom = 1.0
	br.offset_left = -224; br.offset_right = -18
	br.offset_top = -104; br.offset_bottom = -16
	br.mouse_filter = Control.MOUSE_FILTER_IGNORE
	br.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.032, 0.044, 0.088, 0.82), UiThemeFactory.BORDER_SUBTLE, 12, 1, 10, 14, 9))
	_ui_layer.add_child(br)
	var brv := VBoxContainer.new()
	brv.add_theme_constant_override("separation", 2)
	br.add_child(brv)
	_gun_name_lbl = UiThemeFactory.make_label("PULSE PISTOL", 11, UiThemeFactory.ACCENT_CYAN, true)
	_gun_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	brv.add_child(_gun_name_lbl)
	var ah := HBoxContainer.new()
	ah.alignment = BoxContainer.ALIGNMENT_END
	ah.add_theme_constant_override("separation", 6)
	brv.add_child(ah)
	_ammo_mag_lbl = UiThemeFactory.make_label("12", 30, Color.WHITE, true)
	_ammo_res_lbl = UiThemeFactory.make_label("/ ∞", 16, UiThemeFactory.TEXT_MUTED, true)
	ah.add_child(_ammo_mag_lbl)
	ah.add_child(_ammo_res_lbl)
	var dr := HBoxContainer.new()
	dr.add_theme_constant_override("separation", 6)
	brv.add_child(dr)
	dr.add_child(UiThemeFactory.make_label("DASH [C]", 9, UiThemeFactory.ACCENT_GOLD, true))
	_dash_bar = ProgressBar.new()
	_dash_bar.custom_minimum_size = Vector2(0, 6)
	_dash_bar.max_value = 1.0
	_dash_bar.value = 1.0
	_dash_bar.show_percentage = false
	_dash_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dash_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiThemeFactory.style_progress_bar(_dash_bar, UiThemeFactory.ACCENT_GOLD, Color(0.06, 0.06, 0.10, 0.9), 3)
	dr.add_child(_dash_bar)

	# Click-to-lock Aim Hint Pill (only appears if mouse released while unpaused)
	var lh_c := CenterContainer.new()
	lh_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	lh_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(lh_c)
	_lock_hint_panel = PanelContainer.new()
	_lock_hint_panel.visible = false
	_lock_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lock_hint_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.03, 0.05, 0.11, 0.90), UiThemeFactory.ACCENT_CYAN, 999, 2, 16, 22, 10))
	lh_c.add_child(_lock_hint_panel)
	_lock_hint_panel.add_child(UiThemeFactory.make_label("CLICK ANYWHERE TO LOCK AIM  •  ESC TO PAUSE", 13, Color.WHITE, true))

	# Overlays & Modals
	_pause_overlay = _build_pause_overlay()
	_ui_layer.add_child(_pause_overlay)

	_result_overlay = Control.new()
	_result_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_result_overlay.visible = false
	_ui_layer.add_child(_result_overlay)

	_enemy_modal = EnemyCustomizerModal.new()
	_ui_layer.add_child(_enemy_modal)

	_settings_modal = SettingsModal.new()
	_settings_modal.sandbox_guns_enabled.connect(func() -> void:
		_player.unlock_all_sandbox_weapons()
		_refresh_hotbar()
	)
	_ui_layer.add_child(_settings_modal)


func _build_pause_overlay() -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.visible = false

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.015, 0.020, 0.048, 0.74)
	root.add_child(bg)

	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(c)

	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(390, 0)
	p.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.BORDER_STRONG, 18, 2, 28, 26, 22))
	c.add_child(p)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)

	var t := UiThemeFactory.make_label("PAUSED", 26, Color.WHITE, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)

	var sub := UiThemeFactory.make_label("Upload custom enemy images & they update LIVE in this level!", 11, UiThemeFactory.TEXT_MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)

	var resume_b := Button.new(); resume_b.text = "RESUME GAME"
	UiThemeFactory.style_primary_button(resume_b, 10, 18, 11, 14, UiThemeFactory.ACCENT_LIME, true)
	resume_b.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_set_paused(false)
	)
	v.add_child(resume_b)

	var swap_b := Button.new(); swap_b.text = "SWAP ENEMY IMAGES (LIVE!)"
	UiThemeFactory.style_primary_button(swap_b, 10, 18, 10, 13, UiThemeFactory.ACCENT_VIOLET)
	swap_b.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_enemy_modal.open_modal(_level_data.flagship_enemy_slot)
	)
	v.add_child(swap_b)

	var reroll_b := Button.new(); reroll_b.text = "🎲 NEW RANDOM LEVEL LAYOUT"
	UiThemeFactory.style_secondary_button(reroll_b, 9, 14, 9, 12, UiThemeFactory.ACCENT_CYAN)
	reroll_b.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_start_level(_level_index, GameState.generate_fresh_seed())
	)
	v.add_child(reroll_b)

	var restart_b := Button.new(); restart_b.text = "RESTART SAME SEED"
	UiThemeFactory.style_secondary_button(restart_b, 9, 14, 9, 12)
	restart_b.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_start_level(_level_index, _seed_value)
	)
	v.add_child(restart_b)

	var set_b := Button.new(); set_b.text = "SETTINGS"
	UiThemeFactory.style_secondary_button(set_b, 9, 14, 9, 12)
	set_b.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_settings_modal.open_modal()
	)
	v.add_child(set_b)

	var row_exit := HBoxContainer.new()
	row_exit.add_theme_constant_override("separation", 8)
	v.add_child(row_exit)

	var lvls_b := Button.new(); lvls_b.text = "10 LEVELS"
	lvls_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(lvls_b, 9, 10, 8, 12)
	lvls_b.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.pending_menu_tab = GameState.MenuTab.LEVELS
		_go_main_menu()
	)
	row_exit.add_child(lvls_b)

	var menu_b := Button.new(); menu_b.text = "MAIN MENU"
	menu_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(menu_b, 9, 10, 8, 12, UiThemeFactory.ACCENT_CRIMSON.darkened(0.2))
	menu_b.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.pending_menu_tab = GameState.MenuTab.HOME
		_go_main_menu()
	)
	row_exit.add_child(menu_b)

	return root


func _apply_minimap_size() -> void:
	if _minimap_panel == null or _minimap == null:
		return
	_minimap.expanded = _map_expanded
	if _map_expanded:
		_minimap_panel.anchor_left = 0.5; _minimap_panel.anchor_right = 0.5
		_minimap_panel.anchor_top = 0.5; _minimap_panel.anchor_bottom = 0.5
		_minimap_panel.offset_left = -225; _minimap_panel.offset_right = 225
		_minimap_panel.offset_top = -232; _minimap_panel.offset_bottom = 232
	else:
		_minimap_panel.anchor_left = 1.0; _minimap_panel.anchor_right = 1.0
		_minimap_panel.anchor_top = 0.0; _minimap_panel.anchor_bottom = 0.0
		_minimap_panel.offset_left = -202; _minimap_panel.offset_right = -18
		_minimap_panel.offset_top = 16; _minimap_panel.offset_bottom = 204
	_minimap.queue_redraw()


func _tick_hud(delta: float) -> void:
	var mins: int = int(_elapsed) / 60
	var secs: int = int(_elapsed) % 60
	_timer_lbl.text = "%02d:%02d" % [mins, secs]
	_score_lbl.text = "SCORE %d" % _score
	_dash_bar.value = _player.get_dash_ready_ratio()

	# Vignette shader parameters
	_dmg_flash = maxf(0.0, _dmg_flash - delta * 2.8)
	_heal_flash = maxf(0.0, _heal_flash - delta * 2.6)
	var low_hp: float = clampf((32.0 - _player.hp) / 32.0, 0.0, 1.0)
	_vignette_mat.set_shader_parameter("damage_flash", _dmg_flash)
	_vignette_mat.set_shader_parameter("low_hp_pulse", low_hp)
	_vignette_mat.set_shader_parameter("heal_flash", _heal_flash)
	_vignette_mat.set_shader_parameter("speed_lines", _player.get_speed_lines_alpha())
	_vignette_mat.set_shader_parameter("scope_zoom", _player.get_scope_zoom_alpha())

	# Active timed super power-up screen tint & HUD timer bars
	var top_tint := Color(0, 0, 0, 0)
	for bid in PowerupDatabase.TIMED_IDS:
		var rem: float = _player.get_buff_time(bid)
		var row: Dictionary = _buff_rows[bid] as Dictionary
		var bp: PanelContainer = row["panel"] as PanelContainer
		if rem > 0.02:
			bp.visible = true
			var pd: Dictionary = row["data"] as Dictionary
			(row["bar"] as ProgressBar).value = rem
			(row["lbl"] as Label).text = "%s %s  %.1fs" % [String(pd["glyph"]), String(pd["short"]), rem]
			if top_tint.a < 0.01:
				var c: Color = pd["color"] as Color
				top_tint = Color(c.r, c.g, c.b, 0.22)
		else:
			bp.visible = false
	_vignette_mat.set_shader_parameter("buff_tint", top_tint)

	# Crosshair update
	var wd: Dictionary = WeaponDatabase.get_weapon(_player.current_weapon_id)
	var rcol: Color = Color("#FF3B9A") if _player.is_buff_active("quad_damage") else (wd["color"] as Color)
	_crosshair.tick(
		delta, String(wd["reticle"]), rcol,
		_player.get_bloom_ratio(), _player.is_reloading(), _player.get_reload_ratio(),
		_player.get_dash_ready_ratio(), _player.get_scope_zoom_alpha(),
		Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	)

	# Overdrive ammo readout visual pulse
	if _player.is_buff_active("overdrive"):
		_ammo_mag_lbl.text = "∞"
		_ammo_res_lbl.text = "OVERDRIVE"
		_ammo_mag_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_ORANGE)

	# Banner fade-out
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_panel.visible = false
		elif _banner_timer < 0.45:
			_banner_panel.modulate.a = _banner_timer / 0.45

	# Minimap refresh (~20 Hz for low overhead)
	_map_update_t -= delta
	if _map_update_t <= 0.0:
		_map_update_t = 0.05
		_minimap.update_refs(_enemies, _pickups, _portal_unlocked)

	# Project floating damage numbers
	var keep_dn: Array[Dictionary] = []
	for dn in _dmg_numbers:
		var lbl: Label = dn["lbl"] as Label
		var rem: float = float(dn["timer"]) - delta
		if rem <= 0.0 or not is_instance_valid(lbl):
			if is_instance_valid(lbl):
				lbl.queue_free()
			continue
		dn["timer"] = rem
		var wp: Vector3 = dn["world_pos"] as Vector3
		wp.y += float(dn["vel_y"]) * delta
		dn["world_pos"] = wp
		if _player.camera.is_position_behind(wp):
			lbl.visible = false
		else:
			lbl.visible = true
			var sp: Vector2 = _player.camera.unproject_position(wp)
			lbl.position = sp - lbl.size * 0.5
			lbl.modulate.a = clampf(rem / (float(dn["max_t"]) * 0.6), 0.0, 1.0)
		keep_dn.append(dn)
	_dmg_numbers = keep_dn

	# Kill feed fade
	var keep_kf: Array[Dictionary] = []
	for kf in _kill_feed_items:
		var l: Label = kf["lbl"] as Label
		var rem: float = float(kf["timer"]) - delta
		if rem <= 0.0 or not is_instance_valid(l):
			if is_instance_valid(l):
				l.queue_free()
			continue
		kf["timer"] = rem
		l.modulate.a = clampf(rem / 0.9, 0.0, 1.0)
		keep_kf.append(kf)
	_kill_feed_items = keep_kf


func _refresh_objective_hud(override_left: int = -1) -> void:
	var left: int = _enemies.size() if override_left < 0 else override_left
	if _portal_unlocked or left == 0:
		_objective_lbl.text = "◆ ENTER THE GREEN EXIT PORTAL!"
		_objective_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_LIME)
	else:
		_objective_lbl.text = "ENEMIES LEFT: %d / %d" % [left, _total_enemies]
		_objective_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)


func _refresh_hotbar() -> void:
	for wid in WeaponDatabase.ORDER:
		var entry: Dictionary = _hotbar_slots[wid] as Dictionary
		var sp: PanelContainer = entry["panel"] as PanelContainer
		var nl: Label = entry["num"] as Label
		var wl: Label = entry["name"] as Label
		var col: Color = entry["color"] as Color
		var owned: bool = bool(_player.owned_weapons.get(wid, false))
		var active: bool = (_player.current_weapon_id == wid)
		if active:
			sp.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(col.r * 0.25, col.g * 0.25, col.b * 0.25, 0.92), col, 8, 2, 8, 4, 2))
			nl.add_theme_color_override("font_color", col.lightened(0.3))
			wl.add_theme_color_override("font_color", Color.WHITE)
		elif owned:
			sp.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.05, 0.07, 0.13, 0.80), UiThemeFactory.BORDER_STRONG, 8, 1, 2, 4, 2))
			nl.add_theme_color_override("font_color", col)
			wl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
		else:
			sp.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.025, 0.032, 0.06, 0.45), Color(0.16, 0.20, 0.30, 0.45), 8, 1, 0, 4, 2))
			nl.add_theme_color_override("font_color", Color("#3E4A66"))
			wl.add_theme_color_override("font_color", Color("#3E4A66"))


func _on_player_weapon_changed(weapon_id: String) -> void:
	var wd: Dictionary = WeaponDatabase.get_weapon(weapon_id)
	_gun_name_lbl.text = String(wd["name"]).to_upper()
	_gun_name_lbl.add_theme_color_override("font_color", wd["color"] as Color)
	_refresh_hotbar()


func _on_player_ammo_changed(weapon_id: String, mag: int, reserve: int, infinite: bool, reloading: bool) -> void:
	if _player.is_buff_active("overdrive"):
		_ammo_mag_lbl.text = "∞"
		_ammo_res_lbl.text = "OVERDRIVE"
		_ammo_mag_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_ORANGE)
		return
	var wd: Dictionary = WeaponDatabase.get_weapon(weapon_id)
	var max_m: int = int(wd["mag_size"])
	_ammo_mag_lbl.text = "RLD" if reloading else str(mag)
	_ammo_res_lbl.text = "/ ∞" if infinite else ("/ %d" % reserve)
	var low_col: Color = UiThemeFactory.ACCENT_CRIMSON if (mag <= maxi(1, max_m / 4) and not reloading) else Color.WHITE
	_ammo_mag_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD if reloading else low_col)


func _on_player_stats_changed(hp_v: float, max_hp_v: float, sh_v: float, max_sh_v: float) -> void:
	_hp_bar.max_value = max_hp_v
	_hp_bar.value = hp_v
	_hp_lbl.text = str(int(ceil(hp_v)))
	var hcol: Color = UiThemeFactory.ACCENT_LIME if hp_v > 50.0 else (UiThemeFactory.ACCENT_GOLD if hp_v > 25.0 else UiThemeFactory.ACCENT_CRIMSON)
	UiThemeFactory.style_progress_bar(_hp_bar, hcol, Color(0.04, 0.06, 0.08, 0.95), 6)

	_shield_bar.max_value = max_sh_v
	_shield_bar.value = sh_v
	_shield_lbl.text = str(int(ceil(sh_v)))


func _on_player_damaged(amount: float, angle_rad: float, blocked: bool) -> void:
	_crosshair.add_damage_arc(angle_rad, blocked)
	if not blocked and amount > 0.0:
		_dmg_flash = minf(1.0, _dmg_flash + clampf(amount * 0.045, 0.30, 0.92))


func _show_banner(title: String, sub: String, col: Color, dur: float) -> void:
	_banner_title.text = title
	_banner_title.add_theme_color_override("font_color", col.lightened(0.2))
	_banner_sub.text = sub
	_banner_sub.visible = not sub.is_empty()
	_banner_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.03, 0.045, 0.095, 0.88), col, 12, 2, 16, 28, 10))
	_banner_panel.modulate.a = 1.0
	_banner_panel.visible = true
	_banner_timer = dur


func _push_feed(msg: String, col: Color) -> void:
	var l := UiThemeFactory.make_label(msg, 12, col, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kill_feed_box.add_child(l)
	_kill_feed_items.append({"lbl": l, "timer": 3.8})
	while _kill_feed_items.size() > 5:
		var old: Dictionary = _kill_feed_items.pop_front() as Dictionary
		var ol: Label = old["lbl"] as Label
		if is_instance_valid(ol):
			ol.queue_free()


# ==============================================================================
# LEVEL CLEAR / CAMPAIGN VICTORY / GAME OVER
# ==============================================================================
func _on_level_cleared() -> void:
	_ended = true
	_player.input_enabled = false
	_release_mouse()

	var is_final: bool = (_level_index >= GameState.get_level_count() - 1)
	SfxPlayer.play_level_clear(is_final)

	var acc: float = _player.get_accuracy_percent()
	var time_bonus: int = maxi(0, int(round((_level_data.par_time_sec - _elapsed) * 14.0)))
	var hp_bonus: int = int(round(_player.hp * 6.0 + _player.shield * 3.0))
	var final_score: int = _score + time_bonus + hp_bonus
	var rank_str: String = GameState.compute_rank(final_score, _elapsed, _level_data.par_time_sec, acc, _player.hp / _player.max_hp)
	var is_best: bool = GameState.record_level_clear(_level_index, final_score, _elapsed, _kills, acc, _best_streak, rank_str, _seed_value)
	if GameState.campaign_mode:
		GameState.campaign_score_total += final_score

	_show_result_modal(true, is_final, final_score, time_bonus, hp_bonus, acc, rank_str, is_best)


func _on_player_died() -> void:
	_ended = true
	_player.input_enabled = false
	_release_mouse()
	SfxPlayer.play_fail()
	_show_result_modal(false, false, _score, 0, 0, _player.get_accuracy_percent(), "—", false)


func _show_result_modal(won: bool, is_final: bool, final_score: int, time_bonus: int, hp_bonus: int, acc: float, rank_str: String, is_best: bool) -> void:
	for c in _result_overlay.get_children():
		c.queue_free()
	_result_overlay.visible = true

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.012, 0.018, 0.044, 0.82)
	_result_overlay.add_child(bg)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_result_overlay.add_child(cc)

	var accent: Color = UiThemeFactory.ACCENT_GOLD if (won and is_final) else (UiThemeFactory.ACCENT_LIME if won else UiThemeFactory.ACCENT_CRIMSON)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, accent, 20, 2, 32, 28, 24))
	cc.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	var headline: String = "ALL 10 SECTORS CONQUERED!" if (won and is_final) else ("SECTOR %02d CLEARED!" % (_level_index + 1) if won else "ELIMINATED")
	var hl := UiThemeFactory.make_label(headline, 28, accent, true)
	hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hl)

	var sub_txt: String = "%s  •  Seed #%d" % [_level_data.level_title, _seed_value]
	if not won:
		sub_txt = "Taken down by %s  •  %s (Seed #%d)" % [_last_attacker_name, _level_data.level_title, _seed_value]
	var sl := UiThemeFactory.make_label(sub_txt, 12, UiThemeFactory.TEXT_SECONDARY)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sl)

	if won:
		var r_lbl := UiThemeFactory.make_label("RANK  %s%s" % [rank_str, "   ★ NEW BEST!" if is_best else ""], 24, UiThemeFactory.ACCENT_GOLD, true)
		r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(r_lbl)

	var sg := GridContainer.new()
	sg.columns = 2
	sg.add_theme_constant_override("h_separation", 18)
	sg.add_theme_constant_override("v_separation", 6)
	v.add_child(sg)

	_add_res_row(sg, "Final Score", str(final_score), UiThemeFactory.ACCENT_CYAN)
	_add_res_row(sg, "Time (Par %ds)" % int(_level_data.par_time_sec), "%.1fs" % _elapsed, UiThemeFactory.TEXT_PRIMARY)
	_add_res_row(sg, "Enemies Slain", "%d / %d" % [_kills, _total_enemies], UiThemeFactory.ACCENT_LIME if won else UiThemeFactory.ACCENT_ORANGE)
	_add_res_row(sg, "Accuracy", "%.0f%%" % acc, UiThemeFactory.TEXT_PRIMARY)
	_add_res_row(sg, "Best Streak", "%d×" % _best_streak, UiThemeFactory.ACCENT_GOLD)
	if won:
		_add_res_row(sg, "Time + HP Bonus", "+%d" % (time_bonus + hp_bonus), UiThemeFactory.ACCENT_LIME)
	if won and GameState.campaign_mode and is_final:
		_add_res_row(sg, "Campaign Total", str(GameState.campaign_score_total), UiThemeFactory.ACCENT_GOLD)

	var sep := ColorRect.new(); sep.custom_minimum_size = Vector2(0, 1); sep.color = UiThemeFactory.BORDER_SUBTLE
	v.add_child(sep)

	var btns := VBoxContainer.new()
	btns.add_theme_constant_override("separation", 8)
	v.add_child(btns)

	if won and not is_final:
		var nxt := Button.new()
		nxt.text = "NEXT SECTOR: LV %02d — %s →" % [_level_index + 2, GameState.get_level_data(_level_index + 1).level_title.to_upper()]
		UiThemeFactory.style_primary_button(nxt, 10, 18, 12, 14, UiThemeFactory.ACCENT_LIME, true)
		nxt.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_start_level(_level_index + 1, GameState.generate_fresh_seed())
		)
		btns.add_child(nxt)
	elif won and is_final:
		var again := Button.new()
		again.text = "START NEW 10-LEVEL RANDOM RUN"
		UiThemeFactory.style_primary_button(again, 10, 18, 12, 14, UiThemeFactory.ACCENT_GOLD, true)
		again.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			GameState.campaign_mode = true
			GameState.reset_campaign_loadout()
			_start_level(0, GameState.generate_fresh_seed())
		)
		btns.add_child(again)
	else:
		var retry := Button.new()
		retry.text = "RETRY SAME SEED (#%d)" % _seed_value
		UiThemeFactory.style_primary_button(retry, 10, 18, 11, 14, UiThemeFactory.ACCENT_ORANGE, true)
		retry.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_start_level(_level_index, _seed_value)
		)
		btns.add_child(retry)

	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 8)
	btns.add_child(r2)

	var new_s := Button.new()
	new_s.text = "🎲 NEW RANDOM SEED"
	new_s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(new_s, 9, 12, 9, 12, UiThemeFactory.ACCENT_CYAN)
	new_s.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_start_level(_level_index, GameState.generate_fresh_seed())
	)
	r2.add_child(new_s)

	var cust := Button.new()
	cust.text = "UPLOAD ENEMY IMAGES"
	cust.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(cust, 9, 12, 9, 12, UiThemeFactory.ACCENT_VIOLET)
	cust.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_enemy_modal.open_modal(_level_data.flagship_enemy_slot)
	)
	r2.add_child(cust)

	var r3 := HBoxContainer.new()
	r3.add_theme_constant_override("separation", 8)
	btns.add_child(r3)
	var ls := Button.new(); ls.text = "10-LEVEL SELECT"; ls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(ls, 9, 12, 8, 12)
	ls.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.pending_menu_tab = GameState.MenuTab.LEVELS
		_go_main_menu()
	)
	r3.add_child(ls)
	var mm := Button.new(); mm.text = "MAIN MENU"; mm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(mm, 9, 12, 8, 12)
	mm.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.pending_menu_tab = GameState.MenuTab.HOME
		_go_main_menu()
	)
	r3.add_child(mm)


func _add_res_row(grid: GridContainer, label: String, val: String, col: Color) -> void:
	var l := UiThemeFactory.make_label(label, 13, UiThemeFactory.TEXT_MUTED)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vl := UiThemeFactory.make_label(val, 14, col, true)
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(l)
	grid.add_child(vl)


func _go_main_menu() -> void:
	SfxPlayer.stop_music()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(GameState.MAIN_MENU_SCENE)
