extends Node
## Global autoload managing pack config, Points & Total Points economy,
## Damage / Cooldown / Arsenal upgrades, 6 unlockable Bullet Types,
## 10 Total-Point-unlocked Gallery Images, persistent saves, and scene navigation.

signal points_changed(current_points: float, total_points: float)
signal upgrade_purchased(upgrade_id: StringName, new_level: int, levels_added: int)
signal bullet_unlocked(bullet_id: StringName)
signal bullet_equipped(bullet_id: StringName)
signal gallery_unlocked(image_index: int)
signal gallery_viewed(image_index: int)
signal wave_changed(current_wave: int, highest_wave: int)
signal settings_changed()

const DEFAULT_PACK_PATH := "res://config/shooter_pack.tres"
const SCENE_MAIN_MENU := "res://scenes/main_menu.tscn"
const SCENE_GAME := "res://scenes/shooter_game.tscn"

const UPGRADE_ORDER: Array[StringName] = [
	&"damage",
	&"cooldown",
	&"multishot",
	&"overdrive_cd",
	&"crit",
	&"bounty",
	&"drones",
]

const UPGRADE_DEFS: Dictionary = {
	&"damage": {
		"title": "Weapon Damage",
		"short": "DMG",
		"tag": "+DMG",
		"desc": "Increases base damage of every bullet fired by your ship and drones.",
		"base_cost": 18.0,
		"growth": 1.58,
		"max_level": 50,
		"accent": Color("#FF6B6B"),
	},
	&"cooldown": {
		"title": "Fire Cooldown",
		"short": "RATE",
		"tag": "-CD",
		"desc": "Shortens cooldown between shots so your cannon fires much faster.",
		"base_cost": 22.0,
		"growth": 1.64,
		"max_level": 32,
		"accent": Color("#45E3FF"),
	},
	&"multishot": {
		"title": "Volley / Multi-Shot",
		"short": "VOLLEY",
		"tag": "xN",
		"desc": "Adds extra bullets, pierce depth, blast radius, missiles, or chain jumps.",
		"base_cost": 120.0,
		"growth": 2.45,
		"max_level": 8,
		"accent": Color("#3EE6A0"),
	},
	&"overdrive_cd": {
		"title": "Overdrive Cooldown",
		"short": "OVERDRIVE",
		"tag": "OD",
		"desc": "Cuts Overdrive Hyper-Barrage recharge cooldown & boosts its duration.",
		"base_cost": 48.0,
		"growth": 1.72,
		"max_level": 22,
		"accent": Color("#FFD15C"),
	},
	&"crit": {
		"title": "Crit Overcharge",
		"short": "CRIT",
		"tag": "CRIT",
		"desc": "Raises critical hit chance and critical damage multiplier.",
		"base_cost": 38.0,
		"growth": 1.68,
		"max_level": 25,
		"accent": Color("#FF9F4A"),
	},
	&"bounty": {
		"title": "Bounty Multiplier",
		"short": "POINTS",
		"tag": "$$",
		"desc": "Multiplies Points earned from alien kills, bosses, and wave bonuses.",
		"base_cost": 35.0,
		"growth": 1.78,
		"max_level": 35,
		"accent": Color("#FF68A8"),
	},
	&"drones": {
		"title": "Wingman Drones",
		"short": "DRONES",
		"tag": "DRN",
		"desc": "Deploys up to 4 auto-firing escort drones inheriting your bullet type.",
		"base_cost": 160.0,
		"growth": 2.25,
		"max_level": 16,
		"accent": Color("#A98AFF"),
	},
}

const BULLET_ORDER: Array[StringName] = [
	&"pulse",
	&"spread",
	&"railgun",
	&"nova",
	&"missile",
	&"tesla",
]

const BULLET_DEFS: Dictionary = {
	&"pulse": {
		"tier": 1,
		"title": "Pulse Laser",
		"short": "PULSE",
		"cost": 0.0,
		"dmg_mult": 1.00,
		"cd_mult": 1.00,
		"speed": 940.0,
		"color": Color("#45E3FF"),
		"core": Color("#EBFBFF"),
		"summary": "Fast, focused twin-core cyan energy bolts.",
		"mechanic": "Multi-Shot fires tight parallel laser streams straight into targets.",
	},
	&"spread": {
		"tier": 2,
		"title": "Plasma Scatter",
		"short": "SPREAD",
		"cost": 260.0,
		"dmg_mult": 0.72,
		"cd_mult": 1.12,
		"speed": 810.0,
		"color": Color("#3EE6A0"),
		"core": Color("#E8FFF5"),
		"summary": "3-way fan volley of emerald plasma darts.",
		"mechanic": "Multi-Shot widens the fan with extra darts to sweep alien swarms.",
	},
	&"railgun": {
		"tier": 3,
		"title": "Railgun Lance",
		"short": "RAIL",
		"cost": 2600.0,
		"dmg_mult": 2.25,
		"cd_mult": 1.28,
		"speed": 1520.0,
		"color": Color("#FFD15C"),
		"core": Color("#FFFDF0"),
		"summary": "Hyper-velocity lance slug that pierces 3+ aliens.",
		"mechanic": "Multi-Shot increases pierce depth and adds twin parallel rails at high rank.",
	},
	&"nova": {
		"tier": 4,
		"title": "Nova Mortar",
		"short": "NOVA",
		"cost": 20000.0,
		"dmg_mult": 2.75,
		"cd_mult": 1.34,
		"speed": 630.0,
		"color": Color("#FF7A59"),
		"core": Color("#FFF1DF"),
		"summary": "Unstable plasma shells with 75% AoE blast rings.",
		"mechanic": "Multi-Shot expands splash radius and launches bonus shells.",
	},
	&"missile": {
		"tier": 5,
		"title": "Seeker Missiles",
		"short": "SEEKER",
		"cost": 140000.0,
		"dmg_mult": 2.45,
		"cd_mult": 1.18,
		"speed": 690.0,
		"color": Color("#D46BFF"),
		"core": Color("#FDF0FF"),
		"summary": "Twin homing micro-torpedoes that lock onto aliens.",
		"mechanic": "Multi-Shot launches larger curving missile salvos with plasma trails.",
	},
	&"tesla": {
		"tier": 6,
		"title": "Arc Tesla",
		"short": "TESLA",
		"cost": 820000.0,
		"dmg_mult": 4.10,
		"cd_mult": 0.94,
		"speed": 0.0,
		"color": Color("#7AE9FF"),
		"core": Color("#FFFFFF"),
		"summary": "Instant lightning strike chaining across 3+ aliens.",
		"mechanic": "Multi-Shot adds extra high-voltage chain jumps at 78% arc damage.",
	},
}

const MASTERY_BONUS_PER_BULLET := 0.20

var pack: ShooterPackConfig
var pending_menu_tab: StringName = &"home"

# Economy & lifetime statistics
var points: float = 0.0
var lifetime_points: float = 0.0
var total_aliens_destroyed: int = 0
var total_bosses_defeated: int = 0
var total_shots_fired: int = 0
var current_wave: int = 1
var highest_wave: int = 1
var boss_farm_hold_wave: int = 0

# Upgrade levels & weapon arsenal
var upgrade_levels: Dictionary = {}
var unlocked_bullets: Dictionary = {}
var active_bullet: StringName = &"pulse"

# Gallery unlock & unseen notification tracking (10 images)
var gallery_unlocked_flags: Array[bool] = []
var gallery_unseen_flags: Array[bool] = []

# Settings
var sound_enabled: bool = true
var particles_enabled: bool = true
var show_damage_numbers: bool = true
var screen_shake_enabled: bool = true
var auto_overdrive: bool = true
var auto_advance_waves: bool = true
var crop_to_fill_gallery: bool = false
var buy_mode: int = 1 # 1, 5, or -1 (MAX)

var _save_dirty: bool = false
var _autosave_timer: float = 0.0


func _ready() -> void:
	load_pack(DEFAULT_PACK_PATH)


func _process(delta: float) -> void:
	if _save_dirty:
		_autosave_timer += delta
		if _autosave_timer >= 4.0:
			save_progress()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		save_progress()


func load_pack(path: String) -> void:
	var loaded: Resource = ResourceLoader.load(path)
	if loaded is ShooterPackConfig:
		pack = loaded as ShooterPackConfig
	else:
		pack = _create_fallback_pack()
	_reset_runtime_defaults()
	load_progress()


func apply_custom_pack(custom: ShooterPackConfig) -> void:
	if custom == null or custom == pack:
		return
	save_progress()
	pack = custom
	_reset_runtime_defaults()
	load_progress()


func _create_fallback_pack() -> ShooterPackConfig:
	var cfg := ShooterPackConfig.new()
	var defaults := [
		["Orbital Dawn", "Sector 01", 150.0, Color("#45E3FF")],
		["Emerald Nebula Reef", "Sector 02", 600.0, Color("#3EE6A0")],
		["Crimson Dyson Ring", "Sector 03", 2200.0, Color("#FFAD47")],
		["Saturnine Ice Gardens", "Sector 04", 7500.0, Color("#8FD1FF")],
		["Amethyst Spire Citadel", "Sector 05", 24000.0, Color("#B58FFF")],
		["Solar Sail Regatta", "Sector 06", 75000.0, Color("#FF7DB8")],
		["Bioluminescent Exo-Ocean", "Sector 07", 220000.0, Color("#3DC7FF")],
		["Obsidian Asteroid Foundry", "Sector 08", 650000.0, Color("#FF7357")],
		["Chronos Wormhole Gate", "Sector 09", 1850000.0, Color("#D67AFF")],
		["Supernova Crown", "Sector 10", 5000000.0, Color("#FFD961")],
	]
	for i in range(defaults.size()):
		var item := GalleryImageData.new()
		item.image_title = defaults[i][0]
		item.sector_subtitle = defaults[i][1]
		item.unlock_points = defaults[i][2]
		item.accent_color = defaults[i][3]
		item.rarity_tag = "TIER %d" % (i + 1)
		cfg.gallery_items.append(item)
	return cfg


func _reset_runtime_defaults() -> void:
	points = 0.0
	lifetime_points = 0.0
	total_aliens_destroyed = 0
	total_bosses_defeated = 0
	total_shots_fired = 0
	current_wave = 1
	highest_wave = 1
	boss_farm_hold_wave = 0
	upgrade_levels.clear()
	for uid in UPGRADE_ORDER:
		upgrade_levels[uid] = 0
	unlocked_bullets.clear()
	for bid in BULLET_ORDER:
		unlocked_bullets[bid] = (bid == &"pulse")
	active_bullet = &"pulse"
	var count: int = get_gallery_count()
	gallery_unlocked_flags.clear()
	gallery_unseen_flags.clear()
	for i in range(count):
		gallery_unlocked_flags.append(false)
		gallery_unseen_flags.append(false)
	crop_to_fill_gallery = pack.crop_to_fill_gallery if pack != null else false


func get_save_path() -> String:
	var pid: String = "starfall_arsenal_default"
	if pack != null and not pack.pack_id.strip_edges().is_empty():
		pid = pack.pack_id.strip_edges().to_snake_case()
	return "user://space_idle_save_%s.cfg" % pid


func has_any_progress() -> bool:
	return lifetime_points > 0.5 or total_aliens_destroyed > 0 or highest_wave > 1


func mark_dirty() -> void:
	_save_dirty = true


func save_progress() -> void:
	if pack == null:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("economy", "points", points)
	cfg.set_value("economy", "lifetime_points", lifetime_points)
	cfg.set_value("stats", "aliens", total_aliens_destroyed)
	cfg.set_value("stats", "bosses", total_bosses_defeated)
	cfg.set_value("stats", "shots", total_shots_fired)
	cfg.set_value("stats", "current_wave", current_wave)
	cfg.set_value("stats", "highest_wave", highest_wave)
	cfg.set_value("stats", "boss_farm_hold_wave", boss_farm_hold_wave)

	for uid in UPGRADE_ORDER:
		cfg.set_value("upgrades", String(uid), get_upgrade_level(uid))

	for bid in BULLET_ORDER:
		cfg.set_value("bullets", String(bid), is_bullet_unlocked(bid))
	cfg.set_value("bullets", "active", String(active_bullet))

	for i in range(get_gallery_count()):
		cfg.set_value("gallery", "unlocked_%d" % i, gallery_unlocked_flags[i])
		cfg.set_value("gallery", "unseen_%d" % i, gallery_unseen_flags[i])

	cfg.set_value("settings", "sound_enabled", sound_enabled)
	cfg.set_value("settings", "particles_enabled", particles_enabled)
	cfg.set_value("settings", "show_damage_numbers", show_damage_numbers)
	cfg.set_value("settings", "screen_shake_enabled", screen_shake_enabled)
	cfg.set_value("settings", "auto_overdrive", auto_overdrive)
	cfg.set_value("settings", "auto_advance_waves", auto_advance_waves)
	cfg.set_value("settings", "crop_to_fill_gallery", crop_to_fill_gallery)
	cfg.set_value("settings", "buy_mode", buy_mode)

	cfg.save(get_save_path())
	_save_dirty = false
	_autosave_timer = 0.0


func load_progress() -> void:
	var cfg := ConfigFile.new()
	var err: Error = cfg.load(get_save_path())
	if err != OK:
		_check_gallery_unlocks(false)
		return

	points = maxf(0.0, float(cfg.get_value("economy", "points", 0.0)))
	lifetime_points = maxf(points, float(cfg.get_value("economy", "lifetime_points", 0.0)))
	total_aliens_destroyed = maxi(0, int(cfg.get_value("stats", "aliens", 0)))
	total_bosses_defeated = maxi(0, int(cfg.get_value("stats", "bosses", 0)))
	total_shots_fired = maxi(0, int(cfg.get_value("stats", "shots", 0)))
	current_wave = maxi(1, int(cfg.get_value("stats", "current_wave", 1)))
	highest_wave = maxi(current_wave, int(cfg.get_value("stats", "highest_wave", current_wave)))
	boss_farm_hold_wave = maxi(0, int(cfg.get_value("stats", "boss_farm_hold_wave", 0)))

	for uid in UPGRADE_ORDER:
		var max_lv: int = int(UPGRADE_DEFS[uid]["max_level"])
		upgrade_levels[uid] = clampi(int(cfg.get_value("upgrades", String(uid), 0)), 0, max_lv)

	for bid in BULLET_ORDER:
		var default_open: bool = (bid == &"pulse")
		unlocked_bullets[bid] = bool(cfg.get_value("bullets", String(bid), default_open))
	unlocked_bullets[&"pulse"] = true
	var saved_active := StringName(str(cfg.get_value("bullets", "active", "pulse")))
	if BULLET_DEFS.has(saved_active) and is_bullet_unlocked(saved_active):
		active_bullet = saved_active
	else:
		active_bullet = &"pulse"

	for i in range(get_gallery_count()):
		gallery_unlocked_flags[i] = bool(cfg.get_value("gallery", "unlocked_%d" % i, false))
		gallery_unseen_flags[i] = bool(cfg.get_value("gallery", "unseen_%d" % i, false))

	sound_enabled = bool(cfg.get_value("settings", "sound_enabled", true))
	particles_enabled = bool(cfg.get_value("settings", "particles_enabled", true))
	show_damage_numbers = bool(cfg.get_value("settings", "show_damage_numbers", true))
	screen_shake_enabled = bool(cfg.get_value("settings", "screen_shake_enabled", true))
	auto_overdrive = bool(cfg.get_value("settings", "auto_overdrive", true))
	auto_advance_waves = bool(cfg.get_value("settings", "auto_advance_waves", true))
	var default_crop: bool = pack.crop_to_fill_gallery if pack != null else false
	crop_to_fill_gallery = bool(cfg.get_value("settings", "crop_to_fill_gallery", default_crop))
	var loaded_buy: int = int(cfg.get_value("settings", "buy_mode", 1))
	buy_mode = loaded_buy if loaded_buy in [1, 5, -1] else 1

	_check_gallery_unlocks(false)
	_save_dirty = false


func reset_all_progress() -> void:
	var keep_sound := sound_enabled
	var keep_particles := particles_enabled
	var keep_dmg := show_damage_numbers
	var keep_shake := screen_shake_enabled
	var keep_auto_od := auto_overdrive
	var keep_auto_adv := auto_advance_waves
	var keep_crop := crop_to_fill_gallery
	_reset_runtime_defaults()
	sound_enabled = keep_sound
	particles_enabled = keep_particles
	show_damage_numbers = keep_dmg
	screen_shake_enabled = keep_shake
	auto_overdrive = keep_auto_od
	auto_advance_waves = keep_auto_adv
	crop_to_fill_gallery = keep_crop
	save_progress()
	points_changed.emit(points, lifetime_points)
	bullet_equipped.emit(active_bullet)
	wave_changed.emit(current_wave, highest_wave)
	settings_changed.emit()


# ---------------------------------------------------------------------------
# Economy & Points (Total Points unlock the 10 Gallery Images!)
# ---------------------------------------------------------------------------

func add_points(amount: float) -> void:
	if amount <= 0.0:
		return
	points += amount
	lifetime_points += amount
	_save_dirty = true
	points_changed.emit(points, lifetime_points)
	_check_gallery_unlocks(true)


func spend_points(cost: float) -> bool:
	if cost < 0.0 or points + 0.001 < cost:
		return false
	points = maxf(0.0, points - cost)
	_save_dirty = true
	points_changed.emit(points, lifetime_points)
	return true


func set_wave(new_wave: int) -> void:
	current_wave = maxi(1, new_wave)
	if current_wave > highest_wave:
		highest_wave = current_wave
	if boss_farm_hold_wave > 0 and current_wave >= boss_farm_hold_wave:
		boss_farm_hold_wave = 0
	_save_dirty = true
	wave_changed.emit(current_wave, highest_wave)


func record_boss_retreat(boss_wave: int) -> void:
	boss_farm_hold_wave = boss_wave
	current_wave = maxi(1, boss_wave - 1)
	_save_dirty = true
	wave_changed.emit(current_wave, highest_wave)


func record_alien_kill(is_boss: bool = false) -> void:
	total_aliens_destroyed += 1
	if is_boss:
		total_bosses_defeated += 1
	_save_dirty = true


# ---------------------------------------------------------------------------
# Upgrades (Damage, Fire Cooldown, Volley, Overdrive Cooldown, Crit, Bounty, Drones)
# ---------------------------------------------------------------------------

func get_upgrade_level(uid: StringName) -> int:
	return int(upgrade_levels.get(uid, 0))


func get_upgrade_max_level(uid: StringName) -> int:
	return int(UPGRADE_DEFS[uid]["max_level"])


func is_upgrade_maxed(uid: StringName) -> bool:
	return get_upgrade_level(uid) >= get_upgrade_max_level(uid)


func get_single_upgrade_cost(uid: StringName, level_override: int = -1) -> float:
	var def: Dictionary = UPGRADE_DEFS[uid]
	var lv: int = get_upgrade_level(uid) if level_override < 0 else level_override
	var base_cost: float = float(def["base_cost"])
	var growth: float = float(def["growth"])
	return round(base_cost * pow(growth, float(lv)))


func get_bulk_purchase_quote(uid: StringName, mode: int = 0) -> Dictionary:
	var use_mode: int = buy_mode if mode == 0 else mode
	var lv: int = get_upgrade_level(uid)
	var max_lv: int = get_upgrade_max_level(uid)
	if lv >= max_lv:
		return {"count": 0, "cost": 0.0, "affordable": false, "maxed": true}

	var remaining: int = max_lv - lv
	if use_mode < 0:
		var total_cost: float = 0.0
		var count: int = 0
		for step in range(remaining):
			var c: float = get_single_upgrade_cost(uid, lv + step)
			if total_cost + c <= points + 0.001:
				total_cost += c
				count += 1
			else:
				break
		if count == 0:
			var first_cost: float = get_single_upgrade_cost(uid, lv)
			return {"count": 1, "cost": first_cost, "affordable": false, "maxed": false}
		return {"count": count, "cost": total_cost, "affordable": true, "maxed": false}

	var want: int = mini(use_mode, remaining)
	var cost_sum: float = 0.0
	for step in range(want):
		cost_sum += get_single_upgrade_cost(uid, lv + step)
	return {
		"count": want,
		"cost": cost_sum,
		"affordable": points + 0.001 >= cost_sum,
		"maxed": false,
	}


func purchase_upgrade(uid: StringName, mode: int = 0) -> int:
	var quote: Dictionary = get_bulk_purchase_quote(uid, mode)
	if bool(quote["maxed"]) or not bool(quote["affordable"]):
		return 0
	var count: int = int(quote["count"])
	var cost: float = float(quote["cost"])
	if count <= 0 or not spend_points(cost):
		return 0
	var new_lv: int = get_upgrade_level(uid) + count
	upgrade_levels[uid] = new_lv
	upgrade_purchased.emit(uid, new_lv, count)
	save_progress()
	return count


func cycle_buy_mode() -> int:
	match buy_mode:
		1:
			buy_mode = 5
		5:
			buy_mode = -1
		_:
			buy_mode = 1
	_save_dirty = true
	settings_changed.emit()
	return buy_mode


func get_buy_mode_label() -> String:
	match buy_mode:
		5:
			return "x5"
		-1:
			return "MAX"
		_:
			return "x1"


# ---------------------------------------------------------------------------
# Bullet Types (Unlockable & Swappable Arsenal)
# ---------------------------------------------------------------------------

func is_bullet_unlocked(bid: StringName) -> bool:
	return bool(unlocked_bullets.get(bid, bid == &"pulse"))


func get_unlocked_bullet_count() -> int:
	var n: int = 0
	for bid in BULLET_ORDER:
		if is_bullet_unlocked(bid):
			n += 1
	return maxi(1, n)


func get_arsenal_mastery_multiplier() -> float:
	return 1.0 + float(get_unlocked_bullet_count() - 1) * MASTERY_BONUS_PER_BULLET


func get_bullet_def(bid: StringName = &"") -> Dictionary:
	var key: StringName = active_bullet if bid == &"" else bid
	if BULLET_DEFS.has(key):
		return BULLET_DEFS[key]
	return BULLET_DEFS[&"pulse"]


func can_afford_any_bullet() -> bool:
	for bid in BULLET_ORDER:
		if not is_bullet_unlocked(bid):
			var cost: float = float(BULLET_DEFS[bid]["cost"])
			if points + 0.001 >= cost:
				return true
	return false


func unlock_or_equip_bullet(bid: StringName) -> StringName:
	if not BULLET_DEFS.has(bid):
		return &"invalid"
	if is_bullet_unlocked(bid):
		if active_bullet == bid:
			return &"already_equipped"
		active_bullet = bid
		bullet_equipped.emit(bid)
		save_progress()
		return &"equipped"
	var cost: float = float(BULLET_DEFS[bid]["cost"])
	if not spend_points(cost):
		return &"cant_afford"
	unlocked_bullets[bid] = true
	active_bullet = bid
	bullet_unlocked.emit(bid)
	bullet_equipped.emit(bid)
	save_progress()
	return &"unlocked"


# ---------------------------------------------------------------------------
# Derived Combat Stats
# ---------------------------------------------------------------------------

func get_base_damage(level_override: int = -1) -> float:
	var lv: int = get_upgrade_level(&"damage") if level_override < 0 else level_override
	return 10.0 * (1.0 + float(lv) * 0.34) * pow(1.08, float(lv))


func get_effective_bullet_damage(bid: StringName = &"", overdrive: bool = false) -> float:
	var def: Dictionary = get_bullet_def(bid)
	var dmg: float = get_base_damage() * float(def["dmg_mult"]) * get_arsenal_mastery_multiplier()
	if overdrive:
		dmg *= 1.45
	return dmg


func get_base_fire_cooldown(level_override: int = -1) -> float:
	var lv: int = get_upgrade_level(&"cooldown") if level_override < 0 else level_override
	return maxf(0.085, 0.62 * pow(0.922, float(lv)))


func get_effective_fire_cooldown(bid: StringName = &"", overdrive: bool = false) -> float:
	var def: Dictionary = get_bullet_def(bid)
	var cd: float = get_base_fire_cooldown() * float(def["cd_mult"])
	if overdrive:
		cd *= 0.50
	return maxf(0.055, cd)


func get_multishot_bonus(level_override: int = -1) -> int:
	return get_upgrade_level(&"multishot") if level_override < 0 else level_override


func get_overdrive_cooldown(level_override: int = -1) -> float:
	var lv: int = get_upgrade_level(&"overdrive_cd") if level_override < 0 else level_override
	return maxf(5.5, 24.0 * pow(0.928, float(lv)))


func get_overdrive_duration(level_override: int = -1) -> float:
	var lv: int = get_upgrade_level(&"overdrive_cd") if level_override < 0 else level_override
	return 6.0 + float(lv) * 0.20


func get_crit_chance(level_override: int = -1) -> float:
	var lv: int = get_upgrade_level(&"crit") if level_override < 0 else level_override
	return minf(0.75, 0.06 + float(lv) * 0.025)


func get_crit_multiplier(level_override: int = -1) -> float:
	var lv: int = get_upgrade_level(&"crit") if level_override < 0 else level_override
	return 1.80 + float(lv) * 0.14


func get_bounty_multiplier(level_override: int = -1) -> float:
	var lv: int = get_upgrade_level(&"bounty") if level_override < 0 else level_override
	return (1.0 + float(lv) * 0.22) * pow(1.075, float(lv))


func get_drone_count(level_override: int = -1) -> int:
	var lv: int = get_upgrade_level(&"drones") if level_override < 0 else level_override
	if lv <= 0:
		return 0
	if lv == 1:
		return 1
	if lv <= 3:
		return 2
	if lv <= 6:
		return 3
	return 4


func get_drone_damage_ratio(level_override: int = -1) -> float:
	var lv: int = get_upgrade_level(&"drones") if level_override < 0 else level_override
	if lv <= 0:
		return 0.0
	return 0.32 + float(lv - 1) * 0.075


func get_drone_fire_cooldown(level_override: int = -1) -> float:
	var lv: int = get_upgrade_level(&"drones") if level_override < 0 else level_override
	return maxf(0.24, get_effective_fire_cooldown() * 1.68 * pow(0.955, float(maxi(0, lv - 1))))


func get_expected_crit_factor() -> float:
	var cc: float = get_crit_chance()
	var cm: float = get_crit_multiplier()
	return 1.0 + cc * (cm - 1.0)


func get_bullet_effective_hits_per_shot(bid: StringName = &"") -> float:
	var key: StringName = active_bullet if bid == &"" else bid
	var ms: int = get_multishot_bonus()
	match key:
		&"pulse":
			return float(1 + ms)
		&"spread":
			return float(3 + ms) * 0.85
		&"railgun":
			var streams: int = 1 + int(floor(float(ms) / 3.0))
			var pierce: int = 3 + ms
			return float(streams) * (1.0 + float(pierce - 1) * 0.55)
		&"nova":
			var shells: int = 1 + int(floor(float(ms) / 2.0))
			var splash_targets: float = 1.6 + float(ms) * 0.35
			return float(shells) * (1.0 + splash_targets * 0.75)
		&"missile":
			return float(2 + ms)
		&"tesla":
			var chains: int = 3 + ms
			return 1.0 + float(chains) * 0.78
		_:
			return 1.0


func get_theoretical_dps(overdrive: bool = false, bid: StringName = &"") -> float:
	var key: StringName = active_bullet if bid == &"" else bid
	var cd: float = get_effective_fire_cooldown(key, overdrive)
	var per_shot: float = get_effective_bullet_damage(key, overdrive) * get_bullet_effective_hits_per_shot(key)
	var ship_dps: float = (per_shot / maxf(0.05, cd)) * get_expected_crit_factor()
	var d_count: int = get_drone_count()
	var drone_dps: float = 0.0
	if d_count > 0:
		var d_cd: float = get_drone_fire_cooldown()
		var d_dmg: float = get_effective_bullet_damage(key, overdrive) * get_drone_damage_ratio()
		var d_hits: float = 1.5 if key in [&"spread", &"nova", &"tesla", &"railgun"] else 1.0
		drone_dps = float(d_count) * (d_dmg * d_hits / maxf(0.15, d_cd)) * get_expected_crit_factor()
	return ship_dps + drone_dps


func get_upgrade_stat_preview(uid: StringName, add_levels: int = 1) -> String:
	var lv: int = get_upgrade_level(uid)
	var max_lv: int = get_upgrade_max_level(uid)
	var next_lv: int = mini(max_lv, lv + maxi(1, add_levels))
	var maxed: bool = lv >= max_lv
	match uid:
		&"damage":
			var cur := NumberFormatter.compact(get_base_damage(lv))
			return "%s base" % cur if maxed else "%s -> %s" % [cur, NumberFormatter.compact(get_base_damage(next_lv))]
		&"cooldown":
			var cur_cd := get_base_fire_cooldown(lv)
			var next_cd := get_base_fire_cooldown(next_lv)
			if maxed:
				return "%.2fs (%.1f/s)" % [cur_cd, 1.0 / cur_cd]
			return "%.2fs -> %.2fs" % [cur_cd, next_cd]
		&"multishot":
			return "+%d volley" % lv if maxed else "+%d -> +%d" % [lv, next_lv]
		&"overdrive_cd":
			var cur_od := get_overdrive_cooldown(lv)
			var next_od := get_overdrive_cooldown(next_lv)
			return "%.1fs CD (%.1fs)" % [cur_od, get_overdrive_duration(lv)] if maxed else "%.1fs -> %.1fs CD" % [cur_od, next_od]
		&"crit":
			var c0 := int(round(get_crit_chance(lv) * 100.0))
			var m0 := get_crit_multiplier(lv)
			if maxed:
				return "%d%% (%.1fx)" % [c0, m0]
			var c1 := int(round(get_crit_chance(next_lv) * 100.0))
			var m1 := get_crit_multiplier(next_lv)
			return "%d%% %.1fx -> %d%% %.1fx" % [c0, m0, c1, m1]
		&"bounty":
			var b0 := get_bounty_multiplier(lv)
			if maxed:
				return "%.2fx pts" % b0
			var b1 := get_bounty_multiplier(next_lv)
			return "%.2fx -> %.2fx" % [b0, b1]
		&"drones":
			var n0 := get_drone_count(lv)
			var r0 := int(round(get_drone_damage_ratio(lv) * 100.0))
			if maxed:
				return "%d drones (%d%%)" % [n0, r0]
			var n1 := get_drone_count(next_lv)
			var r1 := int(round(get_drone_damage_ratio(next_lv) * 100.0))
			if n0 == 0:
				return "0 -> %d drone (%d%%)" % [n1, r1]
			if n1 > n0:
				return "%d -> %d drones (%d%%)" % [n0, n1, r1]
			return "%d drones (%d%% -> %d%%)" % [n0, r0, r1]
		_:
			return ""


# ---------------------------------------------------------------------------
# Wave Scaling Helpers
# ---------------------------------------------------------------------------

func is_boss_wave(wave: int = -1) -> bool:
	var w: int = current_wave if wave < 0 else wave
	return w >= 5 and (w % 5 == 0)


func get_wave_enemy_count(wave: int = -1) -> int:
	var w: int = current_wave if wave < 0 else wave
	if is_boss_wave(w):
		return 1
	return mini(20, 7 + int(floor(float(w) / 2.0)))


func get_wave_base_enemy_hp(wave: int = -1) -> float:
	var w: int = current_wave if wave < 0 else wave
	return 18.0 * pow(1.41, float(w - 1)) * (1.0 + float(w - 1) * 0.08)


func get_wave_base_enemy_points(wave: int = -1) -> float:
	var w: int = current_wave if wave < 0 else wave
	return 9.0 * pow(1.18, float(w - 1)) * get_bounty_multiplier()


func get_wave_clear_bonus(wave: int = -1) -> float:
	var w: int = current_wave if wave < 0 else wave
	var base: float = 36.0 * pow(1.18, float(w - 1))
	if is_boss_wave(w):
		base *= 3.8
	return round(base * get_bounty_multiplier())


func get_sector_index(wave: int = -1) -> int:
	var w: int = current_wave if wave < 0 else wave
	return clampi(int(floor(float(w - 1) / 5.0)), 0, 9)


# ---------------------------------------------------------------------------
# Gallery Progression (10 Images Unlocked by Lifetime Total Points!)
# ---------------------------------------------------------------------------

func get_gallery_count() -> int:
	return pack.get_gallery_count() if pack != null else 10


func get_gallery_data(index: int) -> GalleryImageData:
	return pack.get_gallery_data(index)


func get_gallery_unlock_points(index: int) -> float:
	return pack.get_unlock_points(index)


func get_gallery_texture(index: int) -> Texture2D:
	return pack.get_gallery_texture(index)


func is_gallery_unlocked(index: int) -> bool:
	if index < 0 or index >= get_gallery_count():
		return false
	if pack != null and pack.debug_unlock_all_gallery:
		return true
	return gallery_unlocked_flags[index]


func is_gallery_unseen(index: int) -> bool:
	if index < 0 or index >= get_gallery_count():
		return false
	return is_gallery_unlocked(index) and gallery_unseen_flags[index]


func mark_gallery_viewed(index: int) -> void:
	if index < 0 or index >= get_gallery_count():
		return
	if gallery_unseen_flags[index]:
		gallery_unseen_flags[index] = false
		_save_dirty = true
		gallery_viewed.emit(index)


func get_unlocked_gallery_count() -> int:
	var total: int = 0
	for i in range(get_gallery_count()):
		if is_gallery_unlocked(i):
			total += 1
	return total


func get_unseen_gallery_count() -> int:
	var total: int = 0
	for i in range(get_gallery_count()):
		if is_gallery_unseen(i):
			total += 1
	return total


func get_next_locked_gallery_index() -> int:
	var best_idx: int = -1
	var best_pts: float = INF
	for i in range(get_gallery_count()):
		if not is_gallery_unlocked(i):
			var req: float = get_gallery_unlock_points(i)
			if req < best_pts:
				best_pts = req
				best_idx = i
	return best_idx


func get_gallery_progress_ratio(index: int) -> float:
	if is_gallery_unlocked(index):
		return 1.0
	var req: float = maxf(1.0, get_gallery_unlock_points(index))
	return clampf(lifetime_points / req, 0.0, 1.0)


func _check_gallery_unlocks(notify: bool) -> void:
	if pack == null:
		return
	var unlocked_any: bool = false
	for i in range(get_gallery_count()):
		if not gallery_unlocked_flags[i]:
			var req: float = get_gallery_unlock_points(i)
			if lifetime_points + 0.001 >= req:
				gallery_unlocked_flags[i] = true
				gallery_unseen_flags[i] = notify
				unlocked_any = true
				if notify:
					gallery_unlocked.emit(i)
	if unlocked_any and notify:
		save_progress()


# ---------------------------------------------------------------------------
# Settings & Scene Navigation
# ---------------------------------------------------------------------------

func toggle_setting(key: StringName) -> void:
	match key:
		&"sound":
			sound_enabled = not sound_enabled
		&"particles":
			particles_enabled = not particles_enabled
		&"damage_numbers":
			show_damage_numbers = not show_damage_numbers
		&"screen_shake":
			screen_shake_enabled = not screen_shake_enabled
		&"auto_overdrive":
			auto_overdrive = not auto_overdrive
		&"auto_advance":
			auto_advance_waves = not auto_advance_waves
		&"crop_gallery":
			crop_to_fill_gallery = not crop_to_fill_gallery
	save_progress()
	settings_changed.emit()


func go_to_game() -> void:
	save_progress()
	get_tree().change_scene_to_file(SCENE_GAME)


func go_to_menu(tab: StringName = &"home") -> void:
	pending_menu_tab = tab
	save_progress()
	get_tree().change_scene_to_file(SCENE_MAIN_MENU)
