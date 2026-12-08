class_name SpaceArena
extends Control
## Real-time custom-drawn Space Ship Idle Shooter combat engine.
## Handles parallax starfield, nebula tinting, auto-piloting & click-steerable spaceship,
## wingman drones, 6 distinct bullet types, 5 alien archetypes + Boss Dreadnoughts,
## Golden Comet treasure UFOs, overdrive hyper-barrage, particles, orbs, and damage popups.

signal status_updated(snapshot: Dictionary)
signal banner_requested(title: String, subtitle: String, accent: Color, duration: float)

const NEBULA_SHADER := preload("res://shaders/space_nebula.gdshader")

const SECTOR_PALETTES: Array = [
	[Color("#114B8C"), Color("#3D1E70")], # 01 Orbital Dawn
	[Color("#0F6B5D"), Color("#184E77")], # 02 Emerald Nebula Reef
	[Color("#8A381C"), Color("#5C1B45")], # 03 Crimson Dyson Ring
	[Color("#24528A"), Color("#4B3F8A")], # 04 Saturnine Ice Gardens
	[Color("#4F2682"), Color("#82256E")], # 05 Amethyst Spire Citadel
	[Color("#8A2E66"), Color("#1B4F80")], # 06 Solar Sail Regatta
	[Color("#0C5B85"), Color("#127A74")], # 07 Bioluminescent Exo-Ocean
	[Color("#7D2E1C"), Color("#1D5166")], # 08 Obsidian Asteroid Foundry
	[Color("#3A2485"), Color("#87267D")], # 09 Chronos Wormhole Gate
	[Color("#8C6214"), Color("#6E2478")], # 10 Supernova Crown
]

const BOSS_NAMES: Array[String] = [
	"VANGUARD MANTIS",
	"VIRIDIAN MATRIARCH",
	"SOLIS DREADNOUGHT",
	"GLACIAL LEVIATHAN",
	"AMETHYST OVERLORD",
	"HELIO SERAPH",
	"ABYSSAL KRAKEN",
	"VULCAN COLOSSUS",
	"CHRONOS SOVEREIGN",
	"ASTRAL EMPEROR",
]

const BOSS_TIME_LIMIT := 42.0
const SHIELD_LINE_OFFSET := 42.0

var demo_mode: bool = false
var _nebula_rect: ColorRect
var _nebula_mat: ShaderMaterial

var _time: float = 0.0
var _nebula_time: float = 0.0
var _nebula_cur_a: Color = Color("#114B8C")
var _nebula_cur_b: Color = Color("#3D1E70")

# Parallax star layers
var _stars: Array[Dictionary] = []
var _last_size: Vector2 = Vector2.ZERO

# Ship state
var _ship_pos: Vector2 = Vector2(400.0, 520.0)
var _ship_vel_x: float = 0.0
var _ship_bank: float = 0.0
var _ship_recoil: float = 0.0
var _ship_muzzle_flash: float = 0.0
var _ship_aim_angle: float = -PI * 0.5
var _fire_timer: float = 0.12
var _current_cd_total: float = 0.62
var _shield_pulse: float = 0.0

# Overdrive Hyper-Barrage ability
var _overdrive_active: bool = false
var _overdrive_timer: float = 0.0
var _overdrive_duration_total: float = 6.0
var _overdrive_cd_remaining: float = 10.0
var _overdrive_cd_total: float = 24.0
var _overdrive_blend: float = 0.0

# Manual steering / click assist (optional; pure idle works hands-free!)
var _pointer_inside: bool = false
var _pointer_held: bool = false
var _pointer_pos: Vector2 = Vector2.ZERO
var _manual_idle_timer: float = 99.0
var _assist_fire_timer: float = 0.0
var _locked_enemy_id: int = -1

# Wingman drones
var _drones: Array[Dictionary] = []

# Combat entities
var _next_enemy_id: int = 1
var _enemies: Array[Dictionary] = []
var _bullets: Array[Dictionary] = []
var _beams: Array[Dictionary] = []     # Railgun traces & Tesla chain arcs
var _rings: Array[Dictionary] = []     # Expanding explosion / nova / shield rings
var _particles: Array[Dictionary] = [] # Crisp glowing sparks & debris
var _orbs: Array[Dictionary] = []      # Magnetic visual point orbs curving to ship
var _popups: Array[Dictionary] = []    # Floating damage & +points text

# Wave & Treasure UFO tracking
var _wave_spawn_queue: Array[Dictionary] = []
var _spawn_timer: float = 0.0
var _wave_total_enemies: int = 7
var _wave_killed_enemies: int = 0
var _wave_transition_timer: float = 0.0
var _is_boss_active: bool = false
var _boss_time_remaining: float = BOSS_TIME_LIMIT
var _boss_name: String = ""
var _treasure_timer: float = 22.0

# Combo & rolling DPS tracker
var _combo_count: int = 0
var _combo_timer: float = 0.0
var _dmg_history: Array[Dictionary] = []
var _status_emit_timer: float = 0.0
var _shake_intensity: float = 0.0


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP if not demo_mode else Control.MOUSE_FILTER_IGNORE

	_nebula_rect = ColorRect.new()
	_nebula_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_nebula_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nebula_mat = ShaderMaterial.new()
	_nebula_mat.shader = NEBULA_SHADER
	_nebula_rect.material = _nebula_mat
	add_child(_nebula_rect)

	# Keep custom _draw() painted ON TOP of the nebula shader ColorRect.
	_nebula_rect.show_behind_parent = true

	_init_stars(Vector2(maxf(size.x, 820.0), maxf(size.y, 600.0)))
	_sync_drones()

	if demo_mode:
		_start_demo_wave()
	else:
		_overdrive_cd_total = GameState.get_overdrive_cooldown()
		_overdrive_cd_remaining = _overdrive_cd_total * 0.45
		start_wave(GameState.current_wave, false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and size.x > 20.0 and size.y > 20.0:
		if _last_size.length_squared() < 1.0:
			_ship_pos = Vector2(size.x * 0.5, size.y - 78.0)
			_init_stars(size)
		else:
			var rx: float = size.x / maxf(1.0, _last_size.x)
			var ry: float = size.y / maxf(1.0, _last_size.y)
			_ship_pos = Vector2(clampf(_ship_pos.x * rx, 48.0, size.x - 48.0), size.y - 78.0)
			for s in _stars:
				s["pos"] = Vector2(fposmod(float(s["pos"].x) * rx, size.x), fposmod(float(s["pos"].y) * ry, size.y))
			for e in _enemies:
				e["pos"] = Vector2(clampf(float(e["pos"].x) * rx, 36.0, size.x - 36.0), clampf(float(e["pos"].y) * ry, 40.0, size.y - 120.0))
				e["anchor_x"] = clampf(float(e["anchor_x"]) * rx, 48.0, size.x - 48.0)
		_last_size = size


func _gui_input(event: InputEvent) -> void:
	if demo_mode:
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		_pointer_pos = mm.position
		_pointer_inside = true
		if _pointer_held:
			_manual_idle_timer = 0.0
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_pointer_pos = mb.position
			_pointer_inside = true
			_pointer_held = mb.pressed
			if mb.pressed:
				_manual_idle_timer = 0.0
				_handle_click_assist(mb.position)
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		_pointer_pos = st.position
		_pointer_inside = st.pressed
		_pointer_held = st.pressed
		if st.pressed:
			_manual_idle_timer = 0.0
			_handle_click_assist(st.position)
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_pointer_pos = sd.position
		_pointer_inside = true
		_pointer_held = true
		_manual_idle_timer = 0.0


func _handle_click_assist(click_pos: Vector2) -> void:
	# Lock onto clicked alien (if near one) and fire a crisp manual ion pulse + charge Overdrive!
	var clicked_id: int = -1
	var best_d: float = 56.0
	for e in _enemies:
		var d: float = click_pos.distance_to(e["pos"])
		var hit_r: float = float(e["radius"]) + 24.0
		if d <= maxf(best_d, hit_r):
			best_d = d
			clicked_id = int(e["id"])
	if clicked_id != -1:
		_locked_enemy_id = clicked_id
		_spawn_ring(click_pos, 10.0, 34.0, Color("#45E3FF"), 0.24, 2.0)
	else:
		_spawn_ring(click_pos, 6.0, 22.0, Color("#88E5FF"), 0.20, 1.5)

	if not _overdrive_active and _overdrive_cd_remaining > 0.0:
		_overdrive_cd_remaining = maxf(0.0, _overdrive_cd_remaining - 0.55)

	_fire_assist_bolt(click_pos)


func trigger_overdrive() -> bool:
	if demo_mode or _overdrive_active or _overdrive_cd_remaining > 0.01:
		return false
	_overdrive_active = true
	_overdrive_duration_total = GameState.get_overdrive_duration()
	_overdrive_timer = _overdrive_duration_total
	_overdrive_cd_total = GameState.get_overdrive_cooldown()
	_add_shake(7.0)
	_spawn_ring(_ship_pos, 18.0, 145.0, Color("#FFD15C"), 0.45, 4.0)
	_spawn_ring(_ship_pos, 12.0, 95.0, Color("#45E3FF"), 0.34, 2.5)
	_spawn_burst(_ship_pos, Color("#FFD15C"), 24, 260.0)
	SfxPlayer.play_overdrive()
	banner_requested.emit("OVERDRIVE ENGAGED", "2.0x Fire Rate  •  +45% Damage  •  Bonus Streams", Color("#FFD15C"), 1.9)
	return true


func challenge_boss_wave() -> void:
	if demo_mode:
		return
	var target: int = GameState.boss_farm_hold_wave
	if target <= 0:
		target = GameState.current_wave + 1
	GameState.boss_farm_hold_wave = 0
	GameState.set_wave(target)
	start_wave(target, true)


func step_wave(delta_wave: int) -> void:
	if demo_mode:
		return
	var target: int = clampi(GameState.current_wave + delta_wave, 1, maxi(1, GameState.highest_wave))
	if target == GameState.current_wave:
		return
	GameState.set_wave(target)
	start_wave(target, true)


func on_weapon_changed() -> void:
	var def: Dictionary = GameState.get_bullet_def()
	var col: Color = def["color"]
	_spawn_ring(_ship_pos, 14.0, 72.0, col, 0.30, 3.0)
	_spawn_burst(_ship_pos, col, 14, 150.0)


func on_upgrade_bought(uid: StringName) -> void:
	_sync_drones()
	var accent: Color = GameState.UPGRADE_DEFS[uid]["accent"]
	_spawn_ring(_ship_pos, 12.0, 56.0, accent, 0.25, 2.2)
	if uid == &"overdrive_cd":
		var new_total: float = GameState.get_overdrive_cooldown()
		if _overdrive_cd_total > 0.0:
			var ratio: float = clampf(_overdrive_cd_remaining / _overdrive_cd_total, 0.0, 1.0)
			_overdrive_cd_remaining = minf(_overdrive_cd_remaining, new_total * ratio)
		_overdrive_cd_total = new_total


func start_wave(wave_num: int, announce: bool = true) -> void:
	_enemies.clear()
	_wave_spawn_queue.clear()
	_locked_enemy_id = -1
	_wave_transition_timer = 0.0
	_wave_killed_enemies = 0
	_is_boss_active = GameState.is_boss_wave(wave_num)

	if _is_boss_active:
		_wave_total_enemies = 1
		_boss_time_remaining = BOSS_TIME_LIMIT
		var boss_idx: int = int(floor(float(wave_num) / 5.0) - 1.0) % BOSS_NAMES.size()
		_boss_name = BOSS_NAMES[maxi(0, boss_idx)]
		_wave_spawn_queue.append({
			"kind": &"boss",
			"delay": 0.35,
			"slot_x": 0.5,
			"slot_y": 0.25,
			"boss_tier": int(floor(float(wave_num) / 5.0)),
		})
		if announce:
			SfxPlayer.play_boss_warn()
			banner_requested.emit("BOSS WAVE %d" % wave_num, "%s — Defeat before retreat!" % _boss_name, Color("#FF6B6B"), 2.5)
	else:
		_boss_name = ""
		var count: int = GameState.get_wave_enemy_count(wave_num)
		_wave_total_enemies = count
		var cols: int = clampi(int(ceil(sqrt(float(count) * 1.45))), 4, 7)
		for i in range(count):
			var row: int = int(floor(float(i) / float(cols)))
			var col: int = i % cols
			var row_count: int = mini(cols, count - row * cols)
			var tx: float = (float(col) + 1.0) / float(row_count + 1)
			tx = lerpf(0.11, 0.89, tx) + randf_range(-0.025, 0.025)
			var ty: float = 0.14 + float(row) * 0.125 + randf_range(-0.015, 0.015)
			var kind: StringName = _pick_enemy_kind(wave_num, i)
			_wave_spawn_queue.append({
				"kind": kind,
				"delay": 0.11 if i > 0 else 0.05,
				"slot_x": clampf(tx, 0.10, 0.90),
				"slot_y": clampf(ty, 0.12, 0.56),
			})
		if announce and wave_num > 1:
			var sector: int = GameState.get_sector_index(wave_num) + 1
			banner_requested.emit("WAVE %d" % wave_num, "Sector %02d  •  %d Hostiles Incoming" % [sector, count], Color("#45E3FF"), 1.35)
	_spawn_timer = 0.05


func _start_demo_wave() -> void:
	_enemies.clear()
	_wave_spawn_queue.clear()
	var demo_kinds: Array[StringName] = [&"scout", &"saucer", &"beetle", &"wisp"]
	for i in range(7):
		_wave_spawn_queue.append({
			"kind": demo_kinds[i % demo_kinds.size()],
			"delay": 0.18 if i > 0 else 0.05,
			"slot_x": lerpf(0.16, 0.84, float(i) / 6.0),
			"slot_y": 0.19 + float(i % 2) * 0.14,
		})
	_spawn_timer = 0.05


func _pick_enemy_kind(wave: int, idx: int) -> StringName:
	var roll: float = randf()
	if wave == 1:
		return &"scout"
	if wave == 2:
		return &"saucer" if (idx % 3 == 0) else &"scout"
	if wave <= 4:
		if roll < 0.52:
			return &"scout"
		if roll < 0.84:
			return &"saucer"
		return &"beetle"
	if roll < 0.34:
		return &"scout"
	if roll < 0.62:
		return &"saucer"
	if roll < 0.84:
		return &"beetle"
	return &"wisp"


func _init_stars(bounds: Vector2) -> void:
	_stars.clear()
	var star_count: int = 80 if demo_mode else 125
	var palette: Array[Color] = [
		Color("#FFFFFF"),
		Color("#CFEAFF"),
		Color("#FFE9C8"),
		Color("#D9CCFF"),
		Color("#B8FFF0"),
	]
	for i in range(star_count):
		var layer: int = i % 3
		var speed: float = 22.0 if layer == 0 else (56.0 if layer == 1 else 118.0)
		var rad: float = 0.9 if layer == 0 else (1.45 if layer == 1 else 2.2)
		var alpha: float = 0.35 if layer == 0 else (0.62 if layer == 1 else 0.90)
		_stars.append({
			"pos": Vector2(randf() * bounds.x, randf() * bounds.y),
			"speed": speed * randf_range(0.82, 1.25),
			"radius": rad * randf_range(0.85, 1.2),
			"color": palette[i % palette.size()],
			"alpha": alpha,
			"phase": randf() * TAU,
			"layer": layer,
		})


func _sync_drones() -> void:
	var want: int = 2 if demo_mode else GameState.get_drone_count()
	while _drones.size() < want:
		var idx: int = _drones.size()
		_drones.append({
			"pos": _ship_pos + Vector2((idx - 1) * 54.0, 12.0),
			"fire_timer": 0.25 + float(idx) * 0.22,
			"angle": -PI * 0.5,
			"flash": 0.0,
		})
	while _drones.size() > want:
		_drones.pop_back()


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	if size.x < 20.0 or size.y < 20.0:
		return
	if _last_size.length_squared() < 1.0:
		_last_size = size
		_ship_pos = Vector2(size.x * 0.5, size.y - 78.0)
		_init_stars(size)

	_time += dt
	var speed_scale: float = 1.85 if _overdrive_active else 1.0
	_nebula_time += dt * speed_scale
	_overdrive_blend = move_toward(_overdrive_blend, 1.0 if _overdrive_active else 0.0, dt * 3.5)

	# Smoothly blend nebula colors to match the current Sector!
	var pal_idx: int = 0 if demo_mode else GameState.get_sector_index() % SECTOR_PALETTES.size()
	var target_a: Color = SECTOR_PALETTES[pal_idx][0]
	var target_b: Color = SECTOR_PALETTES[pal_idx][1]
	_nebula_cur_a = _nebula_cur_a.lerp(target_a, dt * 1.4)
	_nebula_cur_b = _nebula_cur_b.lerp(target_b, dt * 1.4)
	if _nebula_mat != null:
		_nebula_mat.set_shader_parameter("time_offset", _nebula_time)
		_nebula_mat.set_shader_parameter("nebula_primary", _nebula_cur_a)
		_nebula_mat.set_shader_parameter("nebula_secondary", _nebula_cur_b)
		_nebula_mat.set_shader_parameter("overdrive_amount", _overdrive_blend)

	_update_stars(dt, speed_scale)
	_update_overdrive(dt)
	_update_spawning(dt)
	_update_enemies(dt)
	_update_ship(dt)
	_update_drones(dt)
	_update_bullets(dt)
	_update_effects(dt)

	if not demo_mode:
		_update_combo_and_dps(dt)
		_status_emit_timer += dt
		if _status_emit_timer >= 0.08:
			_status_emit_timer = 0.0
			_emit_status()

	_shake_intensity = maxf(0.0, _shake_intensity - dt * 24.0)
	_shield_pulse = maxf(0.0, _shield_pulse - dt * 2.2)
	queue_redraw()


func _update_stars(dt: float, speed_scale: float) -> void:
	for s in _stars:
		var p: Vector2 = s["pos"]
		p.y += float(s["speed"]) * speed_scale * dt
		if p.y > size.y + 8.0:
			p.y = -6.0
			p.x = randf() * size.x
		s["pos"] = p


func _update_overdrive(dt: float) -> void:
	if demo_mode:
		return
	if _overdrive_active:
		_overdrive_timer -= dt
		if _overdrive_timer <= 0.0:
			_overdrive_active = false
			_overdrive_timer = 0.0
			_overdrive_cd_total = GameState.get_overdrive_cooldown()
			_overdrive_cd_remaining = _overdrive_cd_total
	else:
		_overdrive_cd_remaining = maxf(0.0, _overdrive_cd_remaining - dt)
		if _overdrive_cd_remaining <= 0.0 and GameState.auto_overdrive and _enemies.size() > 0:
			trigger_overdrive()


func _update_spawning(dt: float) -> void:
	if _wave_spawn_queue.size() > 0:
		_spawn_timer -= dt
		while _wave_spawn_queue.size() > 0 and _spawn_timer <= 0.0:
			var next_entry: Dictionary = _wave_spawn_queue.pop_front()
			_spawn_enemy(next_entry)
			if _wave_spawn_queue.size() > 0:
				_spawn_timer += float(_wave_spawn_queue[0]["delay"])
	elif _enemies.is_empty():
		if demo_mode:
			_wave_transition_timer += dt
			if _wave_transition_timer >= 0.55:
				_wave_transition_timer = 0.0
				_start_demo_wave()
		else:
			if _wave_transition_timer <= 0.0:
				_on_wave_cleared()
			_wave_transition_timer += dt
			if _wave_transition_timer >= 0.65:
				_wave_transition_timer = 0.0
				var cur: int = GameState.current_wave
				var next_w: int = cur
				if GameState.auto_advance_waves:
					if GameState.boss_farm_hold_wave > 0 and cur + 1 == GameState.boss_farm_hold_wave:
						next_w = cur
					else:
						next_w = cur + 1
				GameState.set_wave(next_w)
				start_wave(next_w, next_w != cur)

	# Rare Golden Comet Treasure UFO!
	if not demo_mode:
		_treasure_timer -= dt
		if _treasure_timer <= 0.0:
			_treasure_timer = randf_range(26.0, 42.0)
			if not _has_enemy_kind(&"treasure") and _enemies.size() > 0:
				_spawn_treasure_ufo()


func _on_wave_cleared() -> void:
	var w: int = GameState.current_wave
	var bonus: float = GameState.get_wave_clear_bonus(w)
	GameState.add_points(bonus)
	_spawn_popup(Vector2(size.x * 0.5, size.y * 0.38), "WAVE CLEAR +%s" % NumberFormatter.compact(bonus), Color("#3EE6A0"), 19, 1.35)
	if not _is_boss_active:
		SfxPlayer.play_wave_clear()


func _has_enemy_kind(kind: StringName) -> bool:
	for e in _enemies:
		if e["kind"] == kind:
			return true
	return false


func _spawn_enemy(entry: Dictionary) -> void:
	var kind: StringName = entry["kind"]
	var wave: int = 1 if demo_mode else GameState.current_wave
	var base_hp: float = 36.0 if demo_mode else GameState.get_wave_base_enemy_hp(wave)
	var base_pts: float = 0.0 if demo_mode else GameState.get_wave_base_enemy_points(wave)
	var ax: float = float(entry["slot_x"]) * size.x
	var ay: float = float(entry["slot_y"]) * size.y

	var hp_mult: float = 1.0
	var pts_mult: float = 1.0
	var radius: float = 20.0
	var descent: float = 22.0
	var sway_amp: float = 34.0
	var sway_freq: float = 1.5
	var col: Color = Color("#3EE6A0")
	var accent: Color = Color("#B8FFF0")

	match kind:
		&"scout":
			hp_mult = 0.90
			pts_mult = 0.95
			radius = 18.0
			descent = 27.0
			sway_amp = 42.0
			sway_freq = 1.85
			col = Color("#2DE3A7")
			accent = Color("#C4FFF0")
		&"saucer":
			hp_mult = 1.32
			pts_mult = 1.35
			radius = 22.0
			descent = 20.0
			sway_amp = 68.0
			sway_freq = 1.35
			col = Color("#FF6495")
			accent = Color("#FFD4E3")
		&"beetle":
			hp_mult = 2.35
			pts_mult = 2.15
			radius = 26.0
			descent = 13.5
			sway_amp = 22.0
			sway_freq = 0.85
			col = Color("#FF9E44")
			accent = Color("#FFE3B8")
		&"wisp":
			hp_mult = 1.55
			pts_mult = 1.95
			radius = 20.0
			descent = 21.0
			sway_amp = 84.0
			sway_freq = 2.30
			col = Color("#B57CFF")
			accent = Color("#EEDBFF")
		&"boss":
			hp_mult = 17.0 + float(entry.get("boss_tier", 1)) * 1.4
			pts_mult = 14.0
			radius = 60.0
			descent = 0.0
			sway_amp = maxf(95.0, size.x * 0.24)
			sway_freq = 0.58
			col = Color("#FF4D6D")
			accent = Color("#FFD15C")

	var e_hp: float = maxf(6.0, round(base_hp * hp_mult))
	var e := {
		"id": _next_enemy_id,
		"kind": kind,
		"pos": Vector2(ax, -radius - randf_range(12.0, 56.0)),
		"anchor_x": ax,
		"target_y": ay,
		"entered": false,
		"hp": e_hp,
		"max_hp": e_hp,
		"points": maxf(1.0, base_pts * pts_mult),
		"radius": radius,
		"descent": descent,
		"sway_amp": sway_amp,
		"sway_freq": sway_freq,
		"phase": randf() * TAU,
		"spin": 0.0,
		"flash": 0.0,
		"hit_kick": 0.0,
		"color": col,
		"accent": accent,
		"counts_for_wave": true,
		"boss_tier": int(entry.get("boss_tier", 1)),
	}
	_next_enemy_id += 1
	_enemies.append(e)


func _spawn_treasure_ufo() -> void:
	var wave: int = GameState.current_wave
	var from_left: bool = randf() < 0.5
	var start_x: float = -36.0 if from_left else size.x + 36.0
	var hp: float = maxf(25.0, GameState.get_wave_base_enemy_hp(wave) * 3.1)
	var pts: float = maxf(35.0, GameState.get_wave_base_enemy_points(wave) * 7.5)
	_enemies.append({
		"id": _next_enemy_id,
		"kind": &"treasure",
		"pos": Vector2(start_x, size.y * randf_range(0.13, 0.28)),
		"anchor_x": start_x,
		"target_y": size.y * 0.18,
		"entered": true,
		"vx": (92.0 if from_left else -92.0),
		"hp": hp,
		"max_hp": hp,
		"points": pts,
		"radius": 23.0,
		"descent": 0.0,
		"sway_amp": 18.0,
		"sway_freq": 3.4,
		"phase": randf() * TAU,
		"spin": 0.0,
		"flash": 0.0,
		"hit_kick": 0.0,
		"color": Color("#FFD15C"),
		"accent": Color("#FFFFFF"),
		"counts_for_wave": false,
		"boss_tier": 0,
	})
	_next_enemy_id += 1
	banner_requested.emit("GOLDEN COMET UFO!", "Bonus Point Jackpot Detected", Color("#FFD15C"), 1.6)


func _update_enemies(dt: float) -> void:
	var shield_y: float = size.y - SHIELD_LINE_OFFSET - 68.0
	var i: int = _enemies.size() - 1
	while i >= 0:
		var e: Dictionary = _enemies[i]
		e["phase"] = float(e["phase"]) + dt * float(e["sway_freq"])
		e["spin"] = float(e["spin"]) + dt * 2.2
		e["flash"] = maxf(0.0, float(e["flash"]) - dt * 7.5)
		e["hit_kick"] = maxf(0.0, float(e["hit_kick"]) - dt * 28.0)

		var p: Vector2 = e["pos"]
		var kind: StringName = e["kind"]
		if kind == &"treasure":
			p.x += float(e["vx"]) * dt
			p.y = float(e["target_y"]) + sin(float(e["phase"])) * float(e["sway_amp"])
			e["pos"] = p
			if p.x < -72.0 or p.x > size.x + 72.0:
				_enemies.remove_at(i)
			i -= 1
			continue

		if not bool(e["entered"]):
			var ty: float = float(e["target_y"])
			p.y = lerpf(p.y, ty, minf(1.0, dt * 3.8))
			p.x = float(e["anchor_x"]) + sin(float(e["phase"])) * float(e["sway_amp"]) * 0.45
			if absf(p.y - ty) < 8.0:
				e["entered"] = true
		else:
			if kind == &"boss":
				p.x = size.x * 0.5 + sin(float(e["phase"])) * minf(float(e["sway_amp"]), size.x * 0.30)
				p.y = float(e["target_y"]) + cos(float(e["phase"]) * 1.7) * 18.0
			else:
				p.x = float(e["anchor_x"]) + sin(float(e["phase"])) * float(e["sway_amp"])
				p.y += float(e["descent"]) * dt
				if p.y > shield_y:
					# Idle-friendly shield barrier warp: harmlessly teleports alien back to top lane!
					_shield_pulse = 0.85
					_spawn_ring(Vector2(p.x, shield_y + 16.0), 8.0, 38.0, Color("#45E3FF"), 0.28, 2.0)
					p.y = -float(e["radius"]) - 10.0
					e["entered"] = false

		var margin: float = float(e["radius"]) + 16.0
		p.x = clampf(p.x, margin, maxf(margin, size.x - margin))
		e["pos"] = p
		i -= 1

	# Boss retreat timer (no punishing game over; drops back 1 wave to farm smoothly!)
	if not demo_mode and _is_boss_active and _enemies.size() > 0:
		_boss_time_remaining -= dt
		if _boss_time_remaining <= 0.0:
			var failed_boss_wave: int = GameState.current_wave
			_is_boss_active = false
			GameState.record_boss_retreat(failed_boss_wave)
			banner_requested.emit(
				"BOSS RETREATED",
				"Farming Wave %d — Upgrade & click RETRY BOSS when ready!" % GameState.current_wave,
				Color("#FF9F4A"),
				2.8
			)
			start_wave(GameState.current_wave, false)


func _update_ship(dt: float) -> void:
	_manual_idle_timer += dt
	_ship_recoil = maxf(0.0, _ship_recoil - dt * 36.0)
	_ship_muzzle_flash = maxf(0.0, _ship_muzzle_flash - dt * 11.0)

	var target_enemy: Dictionary = _pick_target_enemy()
	var desired_x: float = size.x * 0.5 + sin(_time * 0.85) * (size.x * 0.22)

	if not demo_mode and _manual_idle_timer < 1.65 and _pointer_inside:
		desired_x = _pointer_pos.x
	elif not target_enemy.is_empty():
		desired_x = float(target_enemy["pos"].x) + sin(_time * 1.4) * 26.0

	desired_x = clampf(desired_x, 46.0, maxf(46.0, size.x - 46.0))
	var prev_x: float = _ship_pos.x
	_ship_pos.x = lerpf(_ship_pos.x, desired_x, minf(1.0, dt * 4.8))
	_ship_pos.y = size.y - 76.0
	_ship_vel_x = (_ship_pos.x - prev_x) / maxf(0.001, dt)
	_ship_bank = lerpf(_ship_bank, clampf(_ship_vel_x / 340.0, -1.0, 1.0), minf(1.0, dt * 10.0))

	# Smooth aiming angle toward target (or straight up)
	var aim_dir := Vector2.UP
	if not target_enemy.is_empty():
		var to_t: Vector2 = target_enemy["pos"] - _ship_pos
		if to_t.length_squared() > 16.0:
			aim_dir = to_t.normalized()
			# Keep cannon oriented cleanly upward inside a natural cone
			var a: float = clampf(aim_dir.angle(), -PI * 0.82, -PI * 0.18)
			aim_dir = Vector2.from_angle(a)
	_ship_aim_angle = lerp_angle(_ship_aim_angle, aim_dir.angle(), minf(1.0, dt * 12.0))

	# Auto-fire weapon on cooldown!
	var active_bid: StringName = _get_demo_bullet() if demo_mode else GameState.active_bullet
	_current_cd_total = 0.28 if demo_mode else GameState.get_effective_fire_cooldown(active_bid, _overdrive_active)
	_fire_timer -= dt
	if _fire_timer <= 0.0 and not target_enemy.is_empty():
		_fire_timer = _current_cd_total
		_fire_ship_weapon(active_bid, target_enemy)
	elif _fire_timer < 0.0:
		_fire_timer = 0.0

	# Hold-to-assist rapid micro-bolts when player holds mouse inside arena
	if not demo_mode and _pointer_held and _pointer_inside:
		_assist_fire_timer -= dt
		if _assist_fire_timer <= 0.0:
			_assist_fire_timer = 0.17
			_fire_assist_bolt(_pointer_pos)
			if not _overdrive_active:
				_overdrive_cd_remaining = maxf(0.0, _overdrive_cd_remaining - 0.14)


func _get_demo_bullet() -> StringName:
	var cycle: Array[StringName] = [&"pulse", &"spread", &"railgun", &"nova", &"missile", &"tesla"]
	var idx: int = int(floor(_time / 4.5)) % cycle.size()
	return cycle[idx]


func _update_drones(dt: float) -> void:
	var count: int = _drones.size()
	if count == 0:
		return
	var active_bid: StringName = _get_demo_bullet() if demo_mode else GameState.active_bullet
	var drone_cd: float = 0.65 if demo_mode else GameState.get_drone_fire_cooldown()
	var offsets: Array[Vector2] = _compute_drone_offsets(count)

	for i in range(count):
		var d: Dictionary = _drones[i]
		var bob := Vector2(sin(_time * 2.4 + float(i) * 1.7) * 5.0, cos(_time * 3.1 + float(i) * 2.1) * 6.0)
		var goal: Vector2 = _ship_pos + offsets[i] + bob
		goal.x = clampf(goal.x, 22.0, maxf(22.0, size.x - 22.0))
		d["pos"] = Vector2(d["pos"]).lerp(goal, minf(1.0, dt * 6.5))
		d["flash"] = maxf(0.0, float(d["flash"]) - dt * 10.0)

		var target: Dictionary = _pick_target_enemy(i)
		if not target.is_empty():
			var dir: Vector2 = (Vector2(target["pos"]) - Vector2(d["pos"])).normalized()
			d["angle"] = lerp_angle(float(d["angle"]), dir.angle(), minf(1.0, dt * 10.0))
			d["fire_timer"] = float(d["fire_timer"]) - dt
			if float(d["fire_timer"]) <= 0.0:
				d["fire_timer"] = drone_cd * randf_range(0.92, 1.08)
				d["flash"] = 1.0
				_fire_drone_weapon(d, active_bid, target)
		else:
			d["angle"] = lerp_angle(float(d["angle"]), -PI * 0.5, minf(1.0, dt * 6.0))


func _compute_drone_offsets(count: int) -> Array[Vector2]:
	match count:
		1:
			return [Vector2(62.0, 10.0)]
		2:
			return [Vector2(-64.0, 10.0), Vector2(64.0, 10.0)]
		3:
			return [Vector2(-68.0, 14.0), Vector2(68.0, 14.0), Vector2(0.0, -54.0)]
		_:
			return [Vector2(-62.0, 10.0), Vector2(62.0, 10.0), Vector2(-112.0, 26.0), Vector2(112.0, 26.0)]


func _pick_target_enemy(offset_seed: int = 0) -> Dictionary:
	if _enemies.is_empty():
		return {}
	# Respect player's manual target lock for main ship
	if offset_seed == 0 and _locked_enemy_id != -1:
		for e in _enemies:
			if int(e["id"]) == _locked_enemy_id:
				return e
		_locked_enemy_id = -1

	# Prioritize Treasure UFO or lowest/closest threatening alien
	var best: Dictionary = {}
	var best_score: float = -INF
	for idx in range(_enemies.size()):
		var e: Dictionary = _enemies[idx]
		var p: Vector2 = e["pos"]
		if p.y < -22.0:
			continue
		var score: float = p.y - absf(p.x - _ship_pos.x) * 0.25
		if e["kind"] == &"treasure":
			score += 360.0
		elif e["kind"] == &"boss":
			score += 220.0
		if offset_seed > 0 and (idx % maxi(1, _enemies.size())) == (offset_seed % maxi(1, _enemies.size())):
			score += 180.0
		if score > best_score:
			best_score = score
			best = e
	return best if not best.is_empty() else _enemies[0]


func _fire_assist_bolt(target_pos: Vector2) -> void:
	var muzzle: Vector2 = _ship_pos + Vector2(0.0, -24.0)
	var dir: Vector2 = (target_pos - muzzle)
	if dir.length_squared() < 16.0:
		dir = Vector2.UP
	else:
		dir = dir.normalized()
	var dmg: float = GameState.get_effective_bullet_damage(&"pulse", _overdrive_active) * 0.45
	_bullets.append({
		"kind": &"pulse",
		"pos": muzzle,
		"vel": dir * 1120.0,
		"damage": dmg,
		"radius": 5.5,
		"color": Color("#88F4FF"),
		"core": Color("#FFFFFF"),
		"pierce": 1,
		"hit_ids": [],
		"splash": 0.0,
		"homing": 0.0,
		"target_id": _locked_enemy_id,
		"trail": [muzzle],
		"life": 1.6,
		"is_mini": true,
	})
	_ship_muzzle_flash = maxf(_ship_muzzle_flash, 0.55)
	SfxPlayer.play_shot(&"pulse", _overdrive_active, true)


func _fire_ship_weapon(bid: StringName, target: Dictionary) -> void:
	var def: Dictionary = GameState.get_bullet_def(bid)
	var col: Color = def["color"]
	var core: Color = def["core"]
	var speed: float = float(def["speed"])
	var ms: int = 1 if demo_mode else GameState.get_multishot_bonus()
	if _overdrive_active:
		ms += 2
	var base_dmg: float = 14.0 if demo_mode else GameState.get_effective_bullet_damage(bid, _overdrive_active)
	var muzzle: Vector2 = _ship_pos + Vector2.from_angle(_ship_aim_angle) * 28.0
	var aim_dir: Vector2 = Vector2.from_angle(_ship_aim_angle)
	var side := Vector2(-aim_dir.y, aim_dir.x)

	_ship_recoil = 7.5 if bid in [&"railgun", &"nova"] else 4.2
	_ship_muzzle_flash = 1.0
	if not demo_mode:
		GameState.total_shots_fired += 1
		SfxPlayer.play_shot(bid, _overdrive_active, false)

	match bid:
		&"pulse":
			var count: int = 1 + ms
			var spacing: float = minf(12.0, 48.0 / float(maxi(1, count)))
			for i in range(count):
				var off: float = (float(i) - float(count - 1) * 0.5) * spacing
				var angle_tweak: float = (float(i) - float(count - 1) * 0.5) * 0.015
				var p0: Vector2 = muzzle + side * off
				_spawn_bullet(&"pulse", p0, aim_dir.rotated(angle_tweak) * speed, base_dmg, 6.5, col, core, 1, 0.0, 0.0, -1)

		&"spread":
			var count: int = 3 + ms
			var total_arc: float = minf(0.88, 0.34 + float(count - 3) * 0.07)
			for i in range(count):
				var t: float = float(i) / float(maxi(1, count - 1)) - 0.5
				var ang: float = t * total_arc
				_spawn_bullet(&"spread", muzzle, aim_dir.rotated(ang) * speed, base_dmg, 6.0, col, core, 1, 0.0, 0.0, -1)

		&"railgun":
			var streams: int = 1 + int(floor(float(ms) / 3.0))
			var pierce: int = 3 + ms
			for i in range(streams):
				var off: float = (float(i) - float(streams - 1) * 0.5) * 16.0
				var p0: Vector2 = muzzle + side * off
				_spawn_bullet(&"railgun", p0, aim_dir * speed, base_dmg, 8.5, col, core, pierce, 0.0, 0.0, -1)
			_spawn_ring(muzzle, 4.0, 26.0, col, 0.16, 2.5)
			if not demo_mode:
				_add_shake(1.8)

		&"nova":
			var shells: int = 1 + int(floor(float(ms) / 2.0))
			var splash_r: float = 82.0 + float(ms) * 14.0
			for i in range(shells):
				var ang: float = (float(i) - float(shells - 1) * 0.5) * 0.11
				_spawn_bullet(&"nova", muzzle, aim_dir.rotated(ang) * speed, base_dmg, 11.5, col, core, 1, splash_r, 0.0, -1)

		&"missile":
			var count: int = 2 + ms
			for i in range(count):
				var spread_ang: float = (float(i) - float(count - 1) * 0.5) * 0.24
				var launch_side: float = (float(i) - float(count - 1) * 0.5) * 10.0
				var p0: Vector2 = _ship_pos + Vector2(launch_side, -12.0)
				var chosen: Dictionary = _pick_target_enemy(i)
				var tid: int = int(chosen["id"]) if not chosen.is_empty() else -1
				_spawn_bullet(&"missile", p0, Vector2.UP.rotated(spread_ang) * (speed * 0.85), base_dmg, 7.5, col, core, 1, 28.0, 7.8, tid)

		&"tesla":
			var chains: int = 3 + ms
			_fire_tesla_chain(muzzle, target, base_dmg, chains, col, core, false)


func _fire_drone_weapon(drone: Dictionary, bid: StringName, target: Dictionary) -> void:
	var def: Dictionary = GameState.get_bullet_def(bid)
	var col: Color = def["color"]
	var core: Color = def["core"]
	var ratio: float = 0.35 if demo_mode else GameState.get_drone_damage_ratio()
	var dmg: float = (12.0 if demo_mode else GameState.get_effective_bullet_damage(bid, _overdrive_active)) * ratio
	var origin: Vector2 = drone["pos"]
	var dir: Vector2 = Vector2.from_angle(float(drone["angle"]))

	if not demo_mode:
		SfxPlayer.play_shot(bid, _overdrive_active, true)

	match bid:
		&"tesla":
			_fire_tesla_chain(origin, target, dmg, 2, col, core, true)
		&"spread":
			for a in [-0.14, 0.14]:
				_spawn_bullet(&"spread", origin, dir.rotated(a) * 790.0, dmg * 0.75, 4.5, col, core, 1, 0.0, 0.0, -1, true)
		&"railgun":
			_spawn_bullet(&"railgun", origin, dir * 1380.0, dmg, 5.5, col, core, 2, 0.0, 0.0, -1, true)
		&"nova":
			_spawn_bullet(&"nova", origin, dir * 640.0, dmg, 7.5, col, core, 1, 56.0, 0.0, -1, true)
		&"missile":
			_spawn_bullet(&"missile", origin, dir * 660.0, dmg, 5.5, col, core, 1, 0.0, 7.2, int(target["id"]), true)
		_:
			_spawn_bullet(&"pulse", origin, dir * 920.0, dmg, 4.8, col, core, 1, 0.0, 0.0, -1, true)


func _spawn_bullet(
	kind: StringName,
	pos: Vector2,
	vel: Vector2,
	damage: float,
	radius: float,
	col: Color,
	core: Color,
	pierce: int,
	splash: float,
	homing: float,
	target_id: int,
	is_mini: bool = false
) -> void:
	_bullets.append({
		"kind": kind,
		"pos": pos,
		"vel": vel,
		"damage": damage,
		"radius": radius,
		"color": col,
		"core": core,
		"pierce": pierce,
		"hit_ids": [],
		"splash": splash,
		"homing": homing,
		"target_id": target_id,
		"trail": [pos],
		"life": 2.6,
		"is_mini": is_mini,
	})


func _fire_tesla_chain(origin: Vector2, first_target: Dictionary, base_dmg: float, extra_jumps: int, col: Color, core: Color, is_mini: bool) -> void:
	if first_target.is_empty():
		return
	var visited: Array[int] = []
	var prev_pos: Vector2 = origin
	var cur_target: Dictionary = first_target
	var dmg: float = base_dmg

	for hop in range(1 + extra_jumps):
		if cur_target.is_empty():
			break
		var tid: int = int(cur_target["id"])
		var tpos: Vector2 = cur_target["pos"]
		visited.append(tid)
		_spawn_lightning_arc(prev_pos, tpos, col, core, 3.4 if (hop == 0 and not is_mini) else 2.2)
		_apply_damage_to_enemy_by_id(tid, dmg, col, tpos)
		prev_pos = tpos
		dmg *= 0.78

		# Find nearest unvisited enemy within chain range
		var next_t: Dictionary = {}
		var best_d: float = 240.0
		for e in _enemies:
			var eid: int = int(e["id"])
			if eid in visited:
				continue
			var d: float = prev_pos.distance_to(e["pos"])
			if d < best_d:
				best_d = d
				next_t = e
		cur_target = next_t


func _spawn_lightning_arc(a: Vector2, b: Vector2, col: Color, core: Color, width: float) -> void:
	var pts := PackedVector2Array()
	var segs: int = clampi(int(a.distance_to(b) / 26.0), 4, 12)
	var delta: Vector2 = b - a
	var perp := Vector2(-delta.y, delta.x).normalized()
	pts.append(a)
	for i in range(1, segs):
		var t: float = float(i) / float(segs)
		var jitter: float = randf_range(-16.0, 16.0) * sin(t * PI)
		pts.append(a.lerp(b, t) + perp * jitter)
	pts.append(b)
	_beams.append({
		"points": pts,
		"color": col,
		"core": core,
		"width": width,
		"life": 0.19,
		"max_life": 0.19,
	})


func _update_bullets(dt: float) -> void:
	var i: int = _bullets.size() - 1
	while i >= 0:
		var b: Dictionary = _bullets[i]
		b["life"] = float(b["life"]) - dt
		if float(b["life"]) <= 0.0:
			_bullets.remove_at(i)
			i -= 1
			continue

		var pos: Vector2 = b["pos"]
		var vel: Vector2 = b["vel"]
		var prev_pos: Vector2 = pos

		# Homing steering for Seeker Missiles
		var homing: float = float(b["homing"])
		if homing > 0.0 and _enemies.size() > 0:
			var target: Dictionary = _find_enemy_by_id(int(b["target_id"]))
			if target.is_empty():
				target = _find_nearest_enemy(pos)
				b["target_id"] = int(target["id"]) if not target.is_empty() else -1
			if not target.is_empty():
				var desired: Vector2 = (Vector2(target["pos"]) - pos).normalized()
				var spd: float = minf(840.0, vel.length() + dt * 260.0)
				var new_ang: float = lerp_angle(vel.angle(), desired.angle(), minf(1.0, dt * homing))
				vel = Vector2.from_angle(new_ang) * spd
				b["vel"] = vel

		pos += vel * dt
		b["pos"] = pos

		var trail: Array = b["trail"]
		trail.append(pos)
		var max_trail: int = 9 if b["kind"] == &"missile" else (7 if b["kind"] == &"railgun" else 4)
		while trail.size() > max_trail:
			trail.pop_front()

		if pos.x < -60.0 or pos.x > size.x + 60.0 or pos.y < -80.0 or pos.y > size.y + 80.0:
			_bullets.remove_at(i)
			i -= 1
			continue

		# Check swept segment collision against enemies
		var destroyed: bool = false
		var b_rad: float = float(b["radius"])
		var hit_ids: Array = b["hit_ids"]
		for e_idx in range(_enemies.size() - 1, -1, -1):
			if e_idx >= _enemies.size():
				continue
			var e: Dictionary = _enemies[e_idx]
			var eid: int = int(e["id"])
			if eid in hit_ids:
				continue
			var epos: Vector2 = e["pos"]
			var closest: Vector2 = Geometry2D.get_closest_point_to_segment(epos, prev_pos, pos)
			var combined_r: float = float(e["radius"]) + b_rad
			if closest.distance_squared_to(epos) <= combined_r * combined_r:
				hit_ids.append(eid)
				var col: Color = b["color"]
				var dmg: float = float(b["damage"])
				if b["kind"] == &"railgun":
					_beams.append({
						"points": PackedVector2Array([prev_pos, closest]),
						"color": col,
						"core": b["core"],
						"width": 5.0 if not bool(b["is_mini"]) else 2.8,
						"life": 0.22,
						"max_life": 0.22,
					})
					_spawn_ring(closest, 4.0, 24.0, col, 0.18, 2.2)
				_apply_damage_to_enemy_by_id(eid, dmg, col, closest)

				var splash_r: float = float(b["splash"])
				if splash_r > 1.0:
					_trigger_splash(closest, splash_r, dmg * 0.75, col, eid)

				b["pierce"] = int(b["pierce"]) - 1
				if int(b["pierce"]) <= 0:
					destroyed = true
					break

		if destroyed:
			_bullets.remove_at(i)
		i -= 1


func _trigger_splash(center: Vector2, radius: float, splash_dmg: float, col: Color, exclude_id: int) -> void:
	_spawn_ring(center, 8.0, radius, col, 0.30, 3.6)
	_spawn_ring(center, 4.0, radius * 0.62, Color("#FFF3D6"), 0.22, 2.0)
	_spawn_burst(center, col, 12, radius * 2.2)
	if not demo_mode:
		_add_shake(2.4)
	var victims: Array[int] = []
	for e in _enemies:
		var eid: int = int(e["id"])
		if eid == exclude_id:
			continue
		if center.distance_to(e["pos"]) <= radius + float(e["radius"]):
			victims.append(eid)
	for vid in victims:
		_apply_damage_to_enemy_by_id(vid, splash_dmg, col, center, true)


func _apply_damage_to_enemy_by_id(eid: int, raw_dmg: float, col: Color, hit_pos: Vector2, is_splash: bool = false) -> void:
	var idx: int = -1
	for i in range(_enemies.size()):
		if int(_enemies[i]["id"]) == eid:
			idx = i
			break
	if idx == -1:
		return

	var e: Dictionary = _enemies[idx]
	var is_crit: bool = false
	var dmg: float = raw_dmg
	if not demo_mode and randf() < GameState.get_crit_chance():
		is_crit = true
		dmg *= GameState.get_crit_multiplier()

	e["hp"] = float(e["hp"]) - dmg
	e["flash"] = 1.0
	e["hit_kick"] = 5.5 if e["kind"] != &"boss" else 2.2

	if not demo_mode:
		_dmg_history.append({"t": _time, "d": dmg})
		if not is_splash:
			SfxPlayer.play_hit(is_crit)
		if GameState.show_damage_numbers and _popups.size() < 42:
			var label_txt: String = NumberFormatter.compact(dmg) + ("!" if is_crit else "")
			var pop_col: Color = Color("#FFD15C") if is_crit else (col.lightened(0.45) if not is_splash else Color("#FFB499"))
			var fsize: int = 16 if is_crit else (11 if is_splash else 12)
			var jitter := Vector2(randf_range(-14.0, 14.0), randf_range(-12.0, 4.0))
			_spawn_popup(hit_pos + jitter, label_txt, pop_col, fsize, 0.56 if is_crit else 0.42)

	if GameState.particles_enabled or demo_mode:
		_spawn_burst(hit_pos, Color("#FFD15C") if is_crit else col, 4 if is_crit else 2, 110.0)

	if float(e["hp"]) <= 0.0:
		_kill_enemy(idx)


func _kill_enemy(idx: int) -> void:
	var e: Dictionary = _enemies[idx]
	var pos: Vector2 = e["pos"]
	var col: Color = e["color"]
	var kind: StringName = e["kind"]
	var is_boss: bool = (kind == &"boss")
	var is_treasure: bool = (kind == &"treasure")
	var counts: bool = bool(e["counts_for_wave"])
	var pts_base: float = float(e["points"])
	_enemies.remove_at(idx)

	if int(e["id"]) == _locked_enemy_id:
		_locked_enemy_id = -1

	if is_boss:
		_spawn_ring(pos, 16.0, 165.0, Color("#FFD15C"), 0.55, 5.5)
		_spawn_ring(pos, 10.0, 115.0, col, 0.42, 4.0)
		_spawn_burst(pos, col, 36, 310.0)
		_spawn_burst(pos, Color("#FFD15C"), 24, 240.0)
		_add_shake(12.0)
	else:
		_spawn_ring(pos, 6.0, float(e["radius"]) * 2.15, col, 0.28, 2.8)
		_spawn_burst(pos, col, 14 if is_treasure else 9, 195.0)
		if is_treasure:
			_add_shake(5.0)

	if demo_mode:
		return

	if counts:
		_wave_killed_enemies += 1

	# Combo bonus up to +50% on rapid kill streaks!
	_combo_count += 1
	_combo_timer = 3.2
	var combo_mult: float = 1.0 + minf(0.50, float(_combo_count - 1) * 0.025)
	var earned: float = maxf(1.0, round(pts_base * combo_mult))

	GameState.record_alien_kill(is_boss)
	GameState.add_points(earned)

	if is_boss:
		SfxPlayer.play_boss_kill()
		_spawn_popup(pos + Vector2(0.0, -18.0), "BOSS +%s PTS!" % NumberFormatter.compact(earned), Color("#FFD15C"), 22, 1.5)
	elif is_treasure:
		SfxPlayer.play_enemy_pop(true)
		_spawn_popup(pos + Vector2(0.0, -14.0), "JACKPOT +%s!" % NumberFormatter.compact(earned), Color("#FFD15C"), 18, 1.25)
	else:
		SfxPlayer.play_enemy_pop(false)
		_spawn_popup(pos + Vector2(0.0, -10.0), "+%s" % NumberFormatter.compact(earned), Color("#3EE6A0"), 13, 0.68)

	# Visual magnetic star point orbs soaring into the ship
	if GameState.particles_enabled:
		var orb_count: int = 12 if is_boss else (7 if is_treasure else 2)
		for k in range(orb_count):
			if _orbs.size() >= 60:
				break
			var ang: float = randf() * TAU
			var spd: float = randf_range(75.0, 190.0)
			_orbs.append({
				"pos": pos,
				"vel": Vector2.from_angle(ang) * spd,
				"color": Color("#FFD15C") if (is_boss or is_treasure) else Color("#45FFB8"),
				"radius": 4.2 if (is_boss or is_treasure) else 3.0,
				"age": 0.0,
			})


func _find_enemy_by_id(eid: int) -> Dictionary:
	if eid == -1:
		return {}
	for e in _enemies:
		if int(e["id"]) == eid:
			return e
	return {}


func _find_nearest_enemy(from: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_d2: float = INF
	for e in _enemies:
		var d2: float = from.distance_squared_to(e["pos"])
		if d2 < best_d2:
			best_d2 = d2
			best = e
	return best


func _spawn_ring(pos: Vector2, r0: float, r1: float, col: Color, dur: float, width: float) -> void:
	if not demo_mode and not GameState.particles_enabled and width < 3.0:
		return
	_rings.append({
		"pos": pos,
		"r0": r0,
		"r1": r1,
		"color": col,
		"life": dur,
		"max_life": dur,
		"width": width,
	})


func _spawn_burst(pos: Vector2, col: Color, count: int, max_speed: float) -> void:
	if not demo_mode and not GameState.particles_enabled:
		return
	for i in range(count):
		if _particles.size() >= 220:
			break
		var ang: float = randf() * TAU
		var spd: float = randf_range(max_speed * 0.25, max_speed)
		var dur: float = randf_range(0.18, 0.46)
		_particles.append({
			"pos": pos,
			"vel": Vector2.from_angle(ang) * spd,
			"color": col.lightened(randf_range(0.0, 0.45)),
			"radius": randf_range(1.6, 3.8),
			"life": dur,
			"max_life": dur,
		})


func _spawn_popup(pos: Vector2, text: String, col: Color, font_size: int, dur: float) -> void:
	_popups.append({
		"pos": pos,
		"text": text,
		"color": col,
		"size": font_size,
		"life": dur,
		"max_life": dur,
	})


func _add_shake(amount: float) -> void:
	if demo_mode or not GameState.screen_shake_enabled:
		return
	_shake_intensity = minf(13.0, maxf(_shake_intensity, amount))


func _update_effects(dt: float) -> void:
	for i in range(_beams.size() - 1, -1, -1):
		_beams[i]["life"] = float(_beams[i]["life"]) - dt
		if float(_beams[i]["life"]) <= 0.0:
			_beams.remove_at(i)

	for i in range(_rings.size() - 1, -1, -1):
		_rings[i]["life"] = float(_rings[i]["life"]) - dt
		if float(_rings[i]["life"]) <= 0.0:
			_rings.remove_at(i)

	for i in range(_particles.size() - 1, -1, -1):
		var pt: Dictionary = _particles[i]
		pt["life"] = float(pt["life"]) - dt
		if float(pt["life"]) <= 0.0:
			_particles.remove_at(i)
			continue
		pt["pos"] = Vector2(pt["pos"]) + Vector2(pt["vel"]) * dt
		pt["vel"] = Vector2(pt["vel"]) * pow(0.18, dt)

	for i in range(_orbs.size() - 1, -1, -1):
		var o: Dictionary = _orbs[i]
		o["age"] = float(o["age"]) + dt
		var op: Vector2 = o["pos"]
		var to_ship: Vector2 = _ship_pos - op
		var dist: float = to_ship.length()
		if dist < 18.0 or float(o["age"]) > 2.2:
			_orbs.remove_at(i)
			continue
		var pull: float = 520.0 + float(o["age"]) * 980.0
		var v: Vector2 = Vector2(o["vel"]).lerp(to_ship.normalized() * pull, minf(1.0, dt * (3.5 + float(o["age"]) * 6.0)))
		o["vel"] = v
		o["pos"] = op + v * dt

	for i in range(_popups.size() - 1, -1, -1):
		var pop: Dictionary = _popups[i]
		pop["life"] = float(pop["life"]) - dt
		if float(pop["life"]) <= 0.0:
			_popups.remove_at(i)
			continue
		pop["pos"] = Vector2(pop["pos"]) + Vector2(0.0, -34.0 * dt)


func _update_combo_and_dps(dt: float) -> void:
	if _combo_timer > 0.0:
		_combo_timer -= dt
		if _combo_timer <= 0.0:
			_combo_count = 0
	var cutoff: float = _time - 3.0
	while _dmg_history.size() > 0 and float(_dmg_history[0]["t"]) < cutoff:
		_dmg_history.pop_front()


func _get_rolling_dps() -> float:
	if _dmg_history.is_empty():
		return GameState.get_theoretical_dps(_overdrive_active)
	var sum: float = 0.0
	for item in _dmg_history:
		sum += float(item["d"])
	return maxf(sum / 3.0, GameState.get_theoretical_dps(_overdrive_active) * 0.15)


func _emit_status() -> void:
	var boss_hp: float = 0.0
	var boss_max: float = 1.0
	if _is_boss_active:
		for e in _enemies:
			if e["kind"] == &"boss":
				boss_hp = maxf(0.0, float(e["hp"]))
				boss_max = maxf(1.0, float(e["max_hp"]))
				break
	status_updated.emit({
		"wave": GameState.current_wave,
		"highest_wave": GameState.highest_wave,
		"wave_killed": _wave_killed_enemies,
		"wave_total": _wave_total_enemies,
		"is_boss": _is_boss_active,
		"boss_name": _boss_name,
		"boss_hp": boss_hp,
		"boss_max_hp": boss_max,
		"boss_time": maxf(0.0, _boss_time_remaining),
		"boss_time_max": BOSS_TIME_LIMIT,
		"boss_retry_wave": GameState.boss_farm_hold_wave,
		"overdrive_active": _overdrive_active,
		"overdrive_timer": _overdrive_timer,
		"overdrive_duration": _overdrive_duration_total,
		"overdrive_cd": _overdrive_cd_remaining,
		"overdrive_cd_total": _overdrive_cd_total,
		"fire_cd_ratio": 1.0 - clampf(_fire_timer / maxf(0.01, _current_cd_total), 0.0, 1.0),
		"fire_cd_sec": _current_cd_total,
		"combo": _combo_count,
		"combo_mult": 1.0 + minf(0.50, float(maxi(0, _combo_count - 1)) * 0.025),
		"rolling_dps": _get_rolling_dps(),
		"theoretical_dps": GameState.get_theoretical_dps(_overdrive_active),
		"manual_control": _manual_idle_timer < 1.65,
	})


# ===========================================================================
# Custom Layered Deep-Space Vector Rendering
# ===========================================================================

func _draw() -> void:
	var shake := Vector2.ZERO
	if _shake_intensity > 0.1:
		shake = Vector2(randf_range(-_shake_intensity, _shake_intensity), randf_range(-_shake_intensity, _shake_intensity))
	draw_set_transform(shake, 0.0, Vector2.ONE)

	_draw_stars()
	if not demo_mode:
		_draw_shield_barrier()
	_draw_rings()
	_draw_beams()
	_draw_orbs()
	_draw_bullets()
	_draw_enemies()
	_draw_drones()
	_draw_player_ship()
	_draw_particles()
	if not demo_mode:
		_draw_popups()

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_stars() -> void:
	for s in _stars:
		var tw: float = 0.72 + 0.28 * sin(_time * 2.6 + float(s["phase"]))
		var col: Color = s["color"]
		col.a = float(s["alpha"]) * tw
		var p: Vector2 = s["pos"]
		var r: float = float(s["radius"])
		if _overdrive_active and int(s["layer"]) == 2:
			draw_line(p, p - Vector2(0.0, 14.0 * _overdrive_blend), Color(col.r, col.g, col.b, col.a * 0.55), r * 0.9, true)
		draw_circle(p, r, col)


func _draw_shield_barrier() -> void:
	var y: float = size.y - SHIELD_LINE_OFFSET - 52.0
	var base_a: float = 0.08 + _shield_pulse * 0.42
	var col := Color(0.27, 0.89, 1.0, base_a)
	draw_line(Vector2(18.0, y), Vector2(size.x - 18.0, y), col, 1.5 + _shield_pulse * 2.5, true)
	if _shield_pulse > 0.02:
		draw_line(Vector2(18.0, y), Vector2(size.x - 18.0, y), Color(1.0, 1.0, 1.0, _shield_pulse * 0.45), 1.0, true)


func _draw_rings() -> void:
	for rg in _rings:
		var t: float = 1.0 - clampf(float(rg["life"]) / maxf(0.001, float(rg["max_life"])), 0.0, 1.0)
		var ease_t: float = 1.0 - pow(1.0 - t, 2.2)
		var r: float = lerpf(float(rg["r0"]), float(rg["r1"]), ease_t)
		var col: Color = rg["color"]
		col.a = (1.0 - t) * 0.85
		draw_arc(rg["pos"], r, 0.0, TAU, 36, col, maxf(1.0, float(rg["width"]) * (1.0 - t * 0.6)), true)


func _draw_beams() -> void:
	for bm in _beams:
		var pts: PackedVector2Array = bm["points"]
		if pts.size() < 2:
			continue
		var frac: float = clampf(float(bm["life"]) / maxf(0.001, float(bm["max_life"])), 0.0, 1.0)
		var outer: Color = bm["color"]
		outer.a = frac * 0.42
		var mid: Color = bm["color"]
		mid.a = frac * 0.90
		var core: Color = bm["core"]
		core.a = frac
		var w: float = float(bm["width"])
		draw_polyline(pts, outer, w * 2.9, true)
		draw_polyline(pts, mid, w * 1.4, true)
		draw_polyline(pts, core, maxf(1.0, w * 0.55), true)


func _draw_orbs() -> void:
	for o in _orbs:
		var p: Vector2 = o["pos"]
		var col: Color = o["color"]
		var r: float = float(o["radius"])
		draw_circle(p, r * 2.2, Color(col.r, col.g, col.b, 0.22))
		draw_circle(p, r, col)
		draw_circle(p, r * 0.45, Color("#FFFFFF"))


func _draw_bullets() -> void:
	for b in _bullets:
		var kind: StringName = b["kind"]
		var pos: Vector2 = b["pos"]
		var vel: Vector2 = b["vel"]
		var col: Color = b["color"]
		var core: Color = b["core"]
		var r: float = float(b["radius"])
		var trail: Array = b["trail"]
		var ang: float = vel.angle()

		# Glowing trail ribbon
		if trail.size() >= 2:
			for k in range(trail.size() - 1):
				var frac: float = float(k + 1) / float(trail.size())
				var tc: Color = col
				tc.a = frac * (0.55 if kind == &"missile" else 0.45)
				var tw: float = r * frac * (1.1 if kind == &"railgun" else 0.85)
				draw_line(trail[k], trail[k + 1], tc, maxf(1.0, tw), true)

		var fwd := Vector2.from_angle(ang)
		var side := Vector2(-fwd.y, fwd.x)

		match kind:
			&"pulse":
				draw_circle(pos, r * 1.75, Color(col.r, col.g, col.b, 0.25))
				draw_line(pos - fwd * (r * 1.9), pos + fwd * (r * 1.7), col, r * 0.95, true)
				draw_line(pos - fwd * (r * 1.2), pos + fwd * (r * 1.4), core, r * 0.44, true)
			&"spread":
				var diamond := PackedVector2Array([
					pos + fwd * (r * 1.7),
					pos + side * (r * 0.85),
					pos - fwd * (r * 1.3),
					pos - side * (r * 0.85),
				])
				draw_circle(pos, r * 1.5, Color(col.r, col.g, col.b, 0.22))
				draw_colored_polygon(diamond, col)
				draw_circle(pos + fwd * (r * 0.25), r * 0.42, core)
			&"railgun":
				draw_line(pos - fwd * 26.0, pos + fwd * 18.0, Color(col.r, col.g, col.b, 0.30), r * 2.1, true)
				draw_line(pos - fwd * 22.0, pos + fwd * 16.0, col, r * 1.05, true)
				draw_line(pos - fwd * 18.0, pos + fwd * 14.0, core, r * 0.48, true)
			&"nova":
				var pulse_r: float = r * (1.0 + 0.14 * sin(_time * 18.0))
				draw_circle(pos, pulse_r * 1.85, Color(col.r, col.g, col.b, 0.24))
				draw_circle(pos, pulse_r, col)
				draw_circle(pos, pulse_r * 0.54, core)
				draw_arc(pos, pulse_r * 1.32, _time * 6.0, _time * 6.0 + PI * 1.2, 16, Color(core.r, core.g, core.b, 0.65), 1.4, true)
			&"missile":
				var body := PackedVector2Array([
					pos + fwd * (r * 1.95),
					pos + side * (r * 0.65) - fwd * (r * 0.4),
					pos + side * (r * 1.05) - fwd * (r * 1.2),
					pos - fwd * (r * 0.85),
					pos - side * (r * 1.05) - fwd * (r * 1.2),
					pos - side * (r * 0.65) - fwd * (r * 0.4),
				])
				draw_circle(pos - fwd * (r * 1.1), r * 0.85, Color(1.0, 0.85, 0.45, 0.65))
				draw_colored_polygon(body, col)
				draw_circle(pos + fwd * (r * 0.6), r * 0.36, core)


func _draw_enemies() -> void:
	for e in _enemies:
		var pos: Vector2 = Vector2(e["pos"]) - Vector2(0.0, float(e["hit_kick"]))
		var r: float = float(e["radius"])
		var flash: float = float(e["flash"])
		var col: Color = Color(e["color"]).lerp(Color("#FFFFFF"), flash * 0.78)
		var accent: Color = Color(e["accent"]).lerp(Color("#FFFFFF"), flash * 0.85)
		var kind: StringName = e["kind"]
		var spin: float = float(e["spin"])
		var locked: bool = (not demo_mode and int(e["id"]) == _locked_enemy_id)

		# Soft ambient glow halo
		draw_circle(pos, r * 1.42, Color(col.r, col.g, col.b, 0.14 + flash * 0.22))

		match kind:
			&"scout":
				var hull := PackedVector2Array([
					pos + Vector2(0.0, r * 1.12),
					pos + Vector2(r * 1.08, -r * 0.22),
					pos + Vector2(r * 0.44, -r * 0.88),
					pos + Vector2(0.0, -r * 0.48),
					pos + Vector2(-r * 0.44, -r * 0.88),
					pos + Vector2(-r * 1.08, -r * 0.22),
				])
				draw_colored_polygon(hull, col)
				draw_polyline(_close_poly(hull), accent, 1.5, true)
				draw_circle(pos + Vector2(0.0, r * 0.1), r * 0.34, Color("#0A1626"))
				draw_circle(pos + Vector2(0.0, r * 0.14), r * 0.20, accent)

			&"saucer":
				var rim_pts := PackedVector2Array()
				for k in range(12):
					var a: float = float(k) / 12.0 * TAU + spin * 0.45
					rim_pts.append(pos + Vector2(cos(a) * r * 1.15, sin(a) * r * 0.62))
				draw_colored_polygon(rim_pts, col.darkened(0.22))
				draw_polyline(_close_poly(rim_pts), col, 2.2, true)
				draw_circle(pos + Vector2(0.0, -r * 0.1), r * 0.46, accent)
				draw_circle(pos + Vector2(0.0, -r * 0.1), r * 0.26, col)
				for k in range(4):
					var la: float = spin * 1.6 + float(k) * PI * 0.5
					var lp := pos + Vector2(cos(la) * r * 0.82, sin(la) * r * 0.36)
					draw_circle(lp, 2.8, Color("#FFFFFF"))

			&"beetle":
				var shell := PackedVector2Array([
					pos + Vector2(0.0, r * 1.05),
					pos + Vector2(r * 0.85, r * 0.45),
					pos + Vector2(r * 1.02, -r * 0.35),
					pos + Vector2(r * 0.52, -r * 0.96),
					pos + Vector2(-r * 0.52, -r * 0.96),
					pos + Vector2(-r * 1.02, -r * 0.35),
					pos + Vector2(-r * 0.85, r * 0.45),
				])
				draw_colored_polygon(shell, col.darkened(0.28))
				var inner := PackedVector2Array()
				for pt in shell:
					inner.append(pos.lerp(pt, 0.72))
				draw_colored_polygon(inner, col)
				draw_polyline(_close_poly(shell), accent, 2.0, true)
				draw_line(pos + Vector2(-r * 0.58, 0.0), pos + Vector2(r * 0.58, 0.0), Color("#261204"), 2.6, true)
				draw_circle(pos + Vector2(-r * 0.28, r * 0.35), 3.6, accent)
				draw_circle(pos + Vector2(r * 0.28, r * 0.35), 3.6, accent)

			&"wisp":
				var crystal := PackedVector2Array()
				for k in range(6):
					var a: float = float(k) / 6.0 * TAU + sin(spin) * 0.35
					var rad: float = r * (1.12 if k % 2 == 0 else 0.58)
					crystal.append(pos + Vector2.from_angle(a) * rad)
				draw_colored_polygon(crystal, col)
				draw_polyline(_close_poly(crystal), accent, 1.8, true)
				draw_arc(pos, r * 0.95, spin * 1.5, spin * 1.5 + PI * 0.8, 12, Color(accent.r, accent.g, accent.b, 0.7), 1.5, true)
				draw_circle(pos, r * 0.28, Color("#FFFFFF"))

			&"treasure":
				var glow_r: float = r * (1.55 + 0.16 * sin(_time * 9.0))
				draw_circle(pos, glow_r, Color(1.0, 0.84, 0.28, 0.24))
				var star := PackedVector2Array()
				for k in range(10):
					var a: float = float(k) / 10.0 * TAU + spin
					var rad: float = r * (1.16 if k % 2 == 0 else 0.62)
					star.append(pos + Vector2.from_angle(a) * rad)
				draw_colored_polygon(star, col)
				draw_polyline(_close_poly(star), Color("#FFFFFF"), 2.0, true)
				draw_circle(pos, r * 0.38, Color("#FFFDF0"))

			&"boss":
				_draw_boss_ship(pos, r, col, accent, spin, flash)

		# Target lock reticle
		if locked:
			var lr: float = r + 10.0 + sin(_time * 8.0) * 2.5
			for k in range(4):
				var a0: float = _time * 1.4 + float(k) * PI * 0.5 + 0.18
				draw_arc(pos, lr, a0, a0 + 0.85, 10, Color("#45E3FF"), 2.2, true)

		# Crisp enemy HP bar (non-boss; bosses use the large top arena HUD bar!)
		if kind != &"boss" and not demo_mode:
			var frac: float = clampf(float(e["hp"]) / maxf(1.0, float(e["max_hp"])), 0.0, 1.0)
			if frac < 0.999 or kind == &"treasure":
				var bw: float = r * 2.05
				var bh: float = 4.5
				var bx: float = pos.x - bw * 0.5
				var by: float = pos.y - r - 11.0
				draw_rect(Rect2(bx - 1.0, by - 1.0, bw + 2.0, bh + 2.0), Color(0.03, 0.05, 0.11, 0.88))
				var fill_c: Color = Color("#FFD15C") if kind == &"treasure" else Color("#3EE6A0").lerp(Color("#FF5C77"), 1.0 - frac)
				draw_rect(Rect2(bx, by, bw * frac, bh), fill_c)


func _draw_boss_ship(pos: Vector2, r: float, col: Color, accent: Color, spin: float, flash: float) -> void:
	# Rotating outer shield arcs
	for k in range(3):
		var a0: float = spin * 0.65 + float(k) * TAU / 3.0
		draw_arc(pos, r * 1.18, a0, a0 + 1.15, 20, Color(accent.r, accent.g, accent.b, 0.55), 3.0, true)

	# Heavy swept dreadnought wings
	var wings := PackedVector2Array([
		pos + Vector2(0.0, r * 0.98),
		pos + Vector2(r * 0.55, r * 0.62),
		pos + Vector2(r * 1.28, r * 0.08),
		pos + Vector2(r * 1.04, -r * 0.66),
		pos + Vector2(r * 0.45, -r * 0.88),
		pos + Vector2(0.0, -r * 0.58),
		pos + Vector2(-r * 0.45, -r * 0.88),
		pos + Vector2(-r * 1.04, -r * 0.66),
		pos + Vector2(-r * 1.28, r * 0.08),
		pos + Vector2(-r * 0.55, r * 0.62),
	])
	draw_colored_polygon(wings, col.darkened(0.42))
	draw_polyline(_close_poly(wings), col, 2.8, true)

	# Armored inner carapace
	var core_hull := PackedVector2Array([
		pos + Vector2(0.0, r * 0.78),
		pos + Vector2(r * 0.66, r * 0.16),
		pos + Vector2(r * 0.50, -r * 0.56),
		pos + Vector2(-r * 0.50, -r * 0.56),
		pos + Vector2(-r * 0.66, r * 0.16),
	])
	draw_colored_polygon(core_hull, col)
	draw_polyline(_close_poly(core_hull), accent, 2.2, true)

	# Flanking engine/turret pods
	for sx in [-1.0, 1.0]:
		var pod: Vector2 = pos + Vector2(sx * r * 0.78, -r * 0.08)
		draw_circle(pod, r * 0.17, Color("#12172A"))
		draw_circle(pod, r * 0.10, accent)

	# Pulsing glowing reactor weak-point core
	var pulse: float = 1.0 + 0.16 * sin(_time * 7.5)
	draw_circle(pos + Vector2(0.0, r * 0.05), r * 0.30 * pulse, Color(accent.r, accent.g, accent.b, 0.35 + flash * 0.3))
	draw_circle(pos + Vector2(0.0, r * 0.05), r * 0.21, accent)
	draw_circle(pos + Vector2(0.0, r * 0.05), r * 0.11, Color("#FFFFFF"))


func _draw_drones() -> void:
	if _drones.is_empty():
		return
	var active_bid: StringName = _get_demo_bullet() if demo_mode else GameState.active_bullet
	var wcol: Color = GameState.get_bullet_def(active_bid)["color"]
	for d in _drones:
		var p: Vector2 = d["pos"]
		var ang: float = float(d["angle"])
		var flash: float = float(d["flash"])
		var fwd := Vector2.from_angle(ang)
		var side := Vector2(-fwd.y, fwd.x)

		# Subtle tether pulse line to main ship
		draw_line(p, _ship_pos, Color(wcol.r, wcol.g, wcol.b, 0.11), 1.0, true)
		draw_circle(p, 14.0, Color(wcol.r, wcol.g, wcol.b, 0.18))

		var hex := PackedVector2Array([
			p + fwd * 12.0,
			p + fwd * 3.0 + side * 8.5,
			p - fwd * 8.5 + side * 6.0,
			p - fwd * 10.5,
			p - fwd * 8.5 - side * 6.0,
			p + fwd * 3.0 - side * 8.5,
		])
		draw_colored_polygon(hex, Color("#DCE8FF"))
		draw_polyline(_close_poly(hex), wcol, 1.8, true)
		draw_circle(p, 4.0, wcol.lerp(Color("#FFFFFF"), flash))
		if flash > 0.05:
			draw_circle(p + fwd * 14.0, 5.5 * flash, Color(wcol.r, wcol.g, wcol.b, flash * 0.85))


func _draw_player_ship() -> void:
	var active_bid: StringName = _get_demo_bullet() if demo_mode else GameState.active_bullet
	var def: Dictionary = GameState.get_bullet_def(active_bid)
	var wcol: Color = def["color"]
	var tier: int = int(def["tier"])
	var ms: int = 1 if demo_mode else GameState.get_multishot_bonus()

	var pos: Vector2 = _ship_pos + Vector2(0.0, _ship_recoil)
	var tilt: float = _ship_bank * 0.16
	var rot: float = (_ship_aim_angle + PI * 0.5) * 0.42 + tilt
	var fwd := Vector2(sin(rot), -cos(rot))
	var side := Vector2(cos(rot), sin(rot))

	# Diegetic radial fire-cooldown & Overdrive rings around the spaceship
	if not demo_mode:
		var ring_r: float = 38.0
		draw_arc(_ship_pos, ring_r, 0.0, TAU, 36, Color(0.25, 0.38, 0.65, 0.22), 2.2, true)
		var cd_fill: float = 1.0 - clampf(_fire_timer / maxf(0.01, _current_cd_total), 0.0, 1.0)
		draw_arc(_ship_pos, ring_r, -PI * 0.5, -PI * 0.5 + TAU * cd_fill, 32, Color(wcol.r, wcol.g, wcol.b, 0.62), 2.5, true)

		var od_r: float = 44.0
		if _overdrive_active:
			var od_frac: float = clampf(_overdrive_timer / maxf(0.1, _overdrive_duration_total), 0.0, 1.0)
			draw_arc(_ship_pos, od_r, -PI * 0.5, -PI * 0.5 + TAU * od_frac, 40, Color("#FFD15C"), 3.2, true)
			draw_circle(_ship_pos, 48.0, Color(1.0, 0.82, 0.34, 0.10 + 0.05 * sin(_time * 16.0)))
		else:
			var charge: float = 1.0 - clampf(_overdrive_cd_remaining / maxf(0.1, _overdrive_cd_total), 0.0, 1.0)
			draw_arc(_ship_pos, od_r, PI * 0.5 - PI * charge, PI * 0.5 + PI * charge, 32, Color(1.0, 0.82, 0.36, 0.34 if charge < 0.99 else 0.85), 1.8, true)

	# Dual animated ion thruster plumes
	var flame_len: float = (20.0 + sin(_time * 38.0) * 5.0) * (1.45 if _overdrive_active else 1.0)
	var flame_col: Color = Color("#FFD15C") if _overdrive_active else wcol
	for sx in [-10.0, 10.0]:
		var eng: Vector2 = pos - fwd * 18.0 + side * sx
		var plume := PackedVector2Array([
			eng - side * 4.5,
			eng + side * 4.5,
			eng - fwd * flame_len,
		])
		draw_colored_polygon(plume, Color(flame_col.r, flame_col.g, flame_col.b, 0.72))
		var inner_plume := PackedVector2Array([
			eng - side * 2.2,
			eng + side * 2.2,
			eng - fwd * (flame_len * 0.58),
		])
		draw_colored_polygon(inner_plume, Color("#FFFFFF"))

	# Evolved outer wing pods unlocked by higher weapon tiers & Multi-Shot!
	if tier >= 2 or ms >= 1:
		for sx in [-1.0, 1.0]:
			var pod := PackedVector2Array([
				pos + side * (sx * 24.0) + fwd * 8.0,
				pos + side * (sx * 31.0) - fwd * 6.0,
				pos + side * (sx * 28.0) - fwd * 18.0,
				pos + side * (sx * 19.0) - fwd * 12.0,
			])
			draw_colored_polygon(pod, Color("#24365E"))
			draw_polyline(_close_poly(pod), wcol, 1.6, true)

	if tier >= 4 or ms >= 3:
		for sx in [-1.0, 1.0]:
			var barrel_base: Vector2 = pos + side * (sx * 26.0) + fwd * 6.0
			draw_line(barrel_base, barrel_base + fwd * 14.0, wcol, 3.0, true)

	# Main sleek titanium fighter wings
	var wings := PackedVector2Array([
		pos + fwd * 14.0,
		pos + side * 28.0 - fwd * 10.0,
		pos + side * 24.0 - fwd * 20.0,
		pos + side * 11.0 - fwd * 15.0,
		pos - fwd * 21.0,
		pos - side * 11.0 - fwd * 15.0,
		pos - side * 24.0 - fwd * 20.0,
		pos - side * 28.0 - fwd * 10.0,
	])
	draw_colored_polygon(wings, Color("#334B7D"))
	draw_polyline(_close_poly(wings), Color("#8BB4FF"), 1.6, true)

	# Bright weapon accent stripes
	for sx in [-1.0, 1.0]:
		draw_line(pos + side * (sx * 10.0) + fwd * 6.0, pos + side * (sx * 22.0) - fwd * 14.0, wcol, 2.4, true)

	# Primary fuselage
	var fuselage := PackedVector2Array([
		pos + fwd * 30.0,
		pos + side * 10.5 + fwd * 2.0,
		pos + side * 12.5 - fwd * 16.0,
		pos - fwd * 21.0,
		pos - side * 12.5 - fwd * 16.0,
		pos - side * 10.5 + fwd * 2.0,
	])
	draw_colored_polygon(fuselage, Color("#EBF3FF"))
	draw_polyline(_close_poly(fuselage), Color("#FFFFFF"), 1.5, true)

	# Glowing cockpit canopy
	var canopy := PackedVector2Array([
		pos + fwd * 16.0,
		pos + side * 5.2 + fwd * 3.0,
		pos + side * 4.2 - fwd * 7.0,
		pos - side * 4.2 - fwd * 7.0,
		pos - side * 5.2 + fwd * 3.0,
	])
	draw_colored_polygon(canopy, Color("#0C1E3A"))
	draw_colored_polygon(PackedVector2Array([
		pos + fwd * 13.0,
		pos + side * 3.2 + fwd * 3.5,
		pos - side * 1.2 - fwd * 3.5,
		pos - side * 3.2 + fwd * 3.5,
	]), wcol.lightened(0.28))

	# Crisp muzzle flash
	if _ship_muzzle_flash > 0.04:
		var mp: Vector2 = pos + fwd * 31.0
		var mr: float = 12.0 * _ship_muzzle_flash * (1.25 if _overdrive_active else 1.0)
		draw_circle(mp, mr * 1.5, Color(wcol.r, wcol.g, wcol.b, _ship_muzzle_flash * 0.45))
		draw_circle(mp, mr * 0.72, Color(1.0, 1.0, 1.0, _ship_muzzle_flash * 0.95))


func _draw_particles() -> void:
	for pt in _particles:
		var frac: float = clampf(float(pt["life"]) / maxf(0.001, float(pt["max_life"])), 0.0, 1.0)
		var col: Color = pt["color"]
		col.a = frac
		draw_circle(pt["pos"], maxf(0.8, float(pt["radius"]) * frac), col)


func _draw_popups() -> void:
	var font: Font = ThemeDB.fallback_font
	for pop in _popups:
		var frac: float = clampf(float(pop["life"]) / maxf(0.001, float(pop["max_life"])), 0.0, 1.0)
		var fsize: int = int(pop["size"])
		var txt: String = pop["text"]
		var p: Vector2 = pop["pos"]
		var col: Color = pop["color"]
		col.a = minf(1.0, frac * 1.8)
		var shadow := Color(0.0, 0.0, 0.05, col.a * 0.8)
		var sz: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
		var draw_p := Vector2(p.x - sz.x * 0.5, p.y)
		draw_string(font, draw_p + Vector2(1.2, 1.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, shadow)
		draw_string(font, draw_p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, col)


func _close_poly(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array(pts)
	if out.size() > 0:
		out.append(out[0])
	return out
