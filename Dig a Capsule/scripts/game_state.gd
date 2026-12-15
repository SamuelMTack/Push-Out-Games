extends Node
## Global Autoload managing economy, 8 Shovel Tiers, 6 Shovel Upgrades,
## 6 Coin Levels, 10 Buried Capsule Gallery Unlocks, settings, and persistent auto-saves.

signal points_changed(current_points: float, lifetime_points: float)
signal shovel_changed()
signal capsule_unlocked(capsule_index: int, first_time: bool, bounty: float)
signal capsule_viewed(capsule_index: int)
signal settings_changed()
signal stats_changed()

const DEFAULT_PACK_PATH := "res://config/capsule_pack.tres"
const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"
const GAME_SCENE := "res://scenes/dig_game.tscn"

const BUY_MODES := [1, 5, -1] # x1, x5, MAX

## 6 Coin Levels found at escalating strata depths
const COIN_TIERS: Array[Dictionary] = [
	{
		"name": "Copper Penny",
		"short": "Lv.1 Copper",
		"value": 5.0,
		"min_depth": 0.0,
		"radius": 8.5,
		"color": Color("#DD8044"),
		"rim": Color("#8E461C"),
		"shine": Color("#FFD6B2"),
	},
	{
		"name": "Silver Shilling",
		"short": "Lv.2 Silver",
		"value": 20.0,
		"min_depth": 12.0,
		"radius": 9.5,
		"color": Color("#DCE7F5"),
		"rim": Color("#758BA6"),
		"shine": Color("#FFFFFF"),
	},
	{
		"name": "Gold Sovereign",
		"short": "Lv.3 Gold",
		"value": 75.0,
		"min_depth": 32.0,
		"radius": 10.5,
		"color": Color("#FFD147"),
		"rim": Color("#B07612"),
		"shine": Color("#FFF8C4"),
	},
	{
		"name": "Emerald Florin",
		"short": "Lv.4 Emerald",
		"value": 260.0,
		"min_depth": 58.0,
		"radius": 11.5,
		"color": Color("#3CE698"),
		"rim": Color("#14784B"),
		"shine": Color("#C9FFE7"),
	},
	{
		"name": "Sapphire Crown",
		"short": "Lv.5 Sapphire",
		"value": 900.0,
		"min_depth": 90.0,
		"radius": 12.5,
		"color": Color("#4FA8FF"),
		"rim": Color("#1A4F9E"),
		"shine": Color("#D9EEFF"),
	},
	{
		"name": "Mythril Sun",
		"short": "Lv.6 Mythril",
		"value": 3200.0,
		"min_depth": 126.0,
		"radius": 13.8,
		"color": Color("#FFE56B"),
		"rim": Color("#9F5CFF"),
		"shine": Color("#FFFFFF"),
	},
]

## 8 Evolvable Shovel Tiers — each upgrades blade visuals, power, scoop width & rock penetration
const SHOVEL_TIERS: Array[Dictionary] = [
	{
		"name": "Garden Spade",
		"subtitle": "Penetration Lv.1 • Topsoil",
		"cost": 0.0,
		"penetration": 1,
		"power_mult": 1.0,
		"radius_bonus": 0.0,
		"handle_color": Color("#A96E3D"),
		"blade_color": Color("#C89B6E"),
		"accent_color": Color("#F2D2A9"),
	},
	{
		"name": "Forged Iron Spade",
		"subtitle": "Penetration Lv.2 • Ochre Clay",
		"cost": 110.0,
		"penetration": 2,
		"power_mult": 2.15,
		"radius_bonus": 2.5,
		"handle_color": Color("#8B5A32"),
		"blade_color": Color("#98A4B3"),
		"accent_color": Color("#DDE6F0"),
	},
	{
		"name": "Steel Trencher",
		"subtitle": "Penetration Lv.3 • Slate Shale",
		"cost": 620.0,
		"penetration": 3,
		"power_mult": 4.5,
		"radius_bonus": 5.0,
		"handle_color": Color("#614334"),
		"blade_color": Color("#CFDCEB"),
		"accent_color": Color("#5EC2FF"),
	},
	{
		"name": "Brass Miner's Scoop",
		"subtitle": "Penetration Lv.4 • Basalt Cavern",
		"cost": 2600.0,
		"penetration": 4,
		"power_mult": 9.2,
		"radius_bonus": 7.5,
		"handle_color": Color("#5B3A29"),
		"blade_color": Color("#E9B449"),
		"accent_color": Color("#FFF1AC"),
	},
	{
		"name": "Titanium Auger Spade",
		"subtitle": "Penetration Lv.4+ • High Torque",
		"cost": 9800.0,
		"penetration": 4,
		"power_mult": 17.5,
		"radius_bonus": 10.0,
		"handle_color": Color("#38475C"),
		"blade_color": Color("#82D6FF"),
		"accent_color": Color("#EEFAFF"),
	},
	{
		"name": "Emerald Excavator",
		"subtitle": "Penetration Lv.5 • Crystal Geode",
		"cost": 34000.0,
		"penetration": 5,
		"power_mult": 34.0,
		"radius_bonus": 12.5,
		"handle_color": Color("#284B3C"),
		"blade_color": Color("#3EE699"),
		"accent_color": Color("#D0FFEA"),
	},
	{
		"name": "Obsidian Plasma Blade",
		"subtitle": "Penetration Lv.6 • Molten Core",
		"cost": 115000.0,
		"penetration": 6,
		"power_mult": 68.0,
		"radius_bonus": 15.0,
		"handle_color": Color("#2E213C"),
		"blade_color": Color("#8B63FF"),
		"accent_color": Color("#FF7D5C"),
	},
	{
		"name": "Solar Mythril Shovel",
		"subtitle": "Penetration MAX • Legendary Core",
		"cost": 380000.0,
		"penetration": 7,
		"power_mult": 145.0,
		"radius_bonus": 18.0,
		"handle_color": Color("#8C591A"),
		"blade_color": Color("#FFE162"),
		"accent_color": Color("#FFFFFF"),
	},
]

## 6 Continuous Shovel Upgrades
const UPGRADE_DEFS: Array[Dictionary] = [
	{
		"id": &"dig_power",
		"name": "Dig Power",
		"hotkey": "1",
		"desc": "Carve tougher rock & shatter boulders faster",
		"base_cost": 20.0,
		"growth": 1.44,
		"max_level": 30,
		"accent": Color("#E88B52"),
	},
	{
		"id": &"scoop_radius",
		"name": "Scoop Width",
		"hotkey": "2",
		"desc": "Wider shovel blade & bigger tunnel scoops",
		"base_cost": 32.0,
		"growth": 1.54,
		"max_level": 18,
		"accent": Color("#4CE3F5"),
	},
	{
		"id": &"swing_speed",
		"name": "Swing Torque",
		"hotkey": "3",
		"desc": "Faster dig ticks & snappier shovel physics",
		"base_cost": 28.0,
		"growth": 1.48,
		"max_level": 20,
		"accent": Color("#5CA8FF"),
	},
	{
		"id": &"coin_value",
		"name": "Coin Appraisal",
		"hotkey": "4",
		"desc": "Multiplies coin points & boosts rare coin luck",
		"base_cost": 40.0,
		"growth": 1.50,
		"max_level": 25,
		"accent": Color("#FFD15C"),
	},
	{
		"id": &"magnet_reach",
		"name": "Magnet Reach",
		"hotkey": "5",
		"desc": "Pulls freed bouncing coins toward your shovel",
		"base_cost": 36.0,
		"growth": 1.46,
		"max_level": 16,
		"accent": Color("#45E59D"),
	},
	{
		"id": &"seismic_radar",
		"name": "Capsule Radar",
		"hotkey": "6",
		"desc": "Extends buried Capsule sonar & Shockwave charge",
		"base_cost": 50.0,
		"growth": 1.55,
		"max_level": 12,
		"accent": Color("#B889FF"),
	},
]

var pack: CapsulePackConfig
var pending_menu_tab: StringName = &"home"

# Economy & progression
var points: float = 0.0
var lifetime_points: float = 0.0
var shovel_tier: int = 0
var upgrade_levels: Dictionary = {}
var buy_mode_index: int = 0

# Telemetry & Excavation Stats
var total_coins_collected: int = 0
var coins_by_tier: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0, 0])
var deepest_depth_m: float = 0.0
var shaft_count: int = 1
var total_cells_dug: int = 0
var boulders_shattered: int = 0

# Gallery state (10 Buried Capsules)
var unlocked_capsules: PackedByteArray = PackedByteArray()
var viewed_capsules: PackedByteArray = PackedByteArray()
var capsule_found_depths: PackedFloat32Array = PackedFloat32Array()

# Settings
var sound_enabled: bool = true
var sfx_volume: float = 0.85
var show_floating_numbers: bool = true
var particles_enabled: bool = true
var screen_shake_enabled: bool = true
var auto_dig_on_hover: bool = false
var crop_to_fill_gallery: bool = false

var _save_dirty: bool = false
var _save_timer: float = 0.0


func _ready() -> void:
	_init_upgrade_dict()
	_load_default_pack()
	_ensure_gallery_arrays()
	load_progress()


func _process(delta: float) -> void:
	if _save_dirty:
		_save_timer += delta
		if _save_timer >= 3.0:
			save_progress()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_progress()


func _init_upgrade_dict() -> void:
	upgrade_levels.clear()
	for def in UPGRADE_DEFS:
		var uid: StringName = def["id"]
		upgrade_levels[uid] = 0


func _load_default_pack() -> void:
	if ResourceLoader.exists(DEFAULT_PACK_PATH):
		var res: Resource = ResourceLoader.load(DEFAULT_PACK_PATH)
		if res is CapsulePackConfig:
			pack = res as CapsulePackConfig
	if pack == null:
		pack = CapsulePackConfig.new()
	crop_to_fill_gallery = pack.crop_to_fill_gallery


func apply_custom_pack(custom: CapsulePackConfig) -> void:
	if custom == null:
		return
	pack = custom
	crop_to_fill_gallery = pack.crop_to_fill_gallery
	_ensure_gallery_arrays()
	load_progress()
	settings_changed.emit()


func _ensure_gallery_arrays() -> void:
	var n: int = get_gallery_count()
	if unlocked_capsules.size() != n:
		unlocked_capsules.resize(n)
		for i in range(n):
			unlocked_capsules[i] = 0
	if viewed_capsules.size() != n:
		viewed_capsules.resize(n)
		for i in range(n):
			viewed_capsules[i] = 0
	if capsule_found_depths.size() != n:
		capsule_found_depths.resize(n)
		for i in range(n):
			capsule_found_depths[i] = 0.0
	if coins_by_tier.size() != COIN_TIERS.size():
		coins_by_tier.resize(COIN_TIERS.size())
		for i in range(COIN_TIERS.size()):
			coins_by_tier[i] = 0


# ===========================================================================
# Derived Shovel & Excavation Stats
# ===========================================================================

func get_shovel_tier_data(tier_idx: int = -1) -> Dictionary:
	var idx: int = shovel_tier if tier_idx < 0 else clampi(tier_idx, 0, SHOVEL_TIERS.size() - 1)
	return SHOVEL_TIERS[idx]


func has_next_shovel_tier() -> bool:
	return shovel_tier + 1 < SHOVEL_TIERS.size()


func get_next_shovel_tier_cost() -> float:
	if not has_next_shovel_tier():
		return 0.0
	return float(SHOVEL_TIERS[shovel_tier + 1]["cost"])


func can_afford_next_shovel_tier() -> bool:
	return has_next_shovel_tier() and points + 0.001 >= get_next_shovel_tier_cost()


func buy_next_shovel_tier() -> bool:
	if not can_afford_next_shovel_tier():
		return false
	var cost: float = get_next_shovel_tier_cost()
	points = maxf(0.0, points - cost)
	shovel_tier += 1
	_save_dirty = true
	save_progress()
	points_changed.emit(points, lifetime_points)
	shovel_changed.emit()
	return true


func get_shovel_penetration() -> int:
	return int(SHOVEL_TIERS[shovel_tier]["penetration"])


func get_dig_power() -> float:
	var tier_mult: float = float(SHOVEL_TIERS[shovel_tier]["power_mult"])
	var lvl: int = get_upgrade_level(&"dig_power")
	return (1.25 + float(lvl) * 0.44 + float(lvl * lvl) * 0.012) * tier_mult


func get_scoop_radius_px() -> float:
	var tier_bonus: float = float(SHOVEL_TIERS[shovel_tier]["radius_bonus"])
	var lvl: int = get_upgrade_level(&"scoop_radius")
	return 21.0 + tier_bonus + float(lvl) * 1.45


func get_dig_interval_sec() -> float:
	var lvl: int = get_upgrade_level(&"swing_speed")
	return maxf(0.048, 0.135 * pow(0.945, float(lvl)))


func get_shovel_spring_stiffness() -> float:
	var lvl: int = get_upgrade_level(&"swing_speed")
	return 240.0 + float(lvl) * 14.0


func get_coin_value_multiplier() -> float:
	var lvl: int = get_upgrade_level(&"coin_value")
	return 1.0 + float(lvl) * 0.36 + float(lvl * lvl) * 0.025


func get_rare_coin_luck() -> float:
	var lvl: int = get_upgrade_level(&"coin_value")
	return minf(0.45, float(lvl) * 0.018)


func get_magnet_radius_px() -> float:
	var lvl: int = get_upgrade_level(&"magnet_reach")
	return 48.0 + float(lvl) * 10.5


func get_radar_range_px() -> float:
	var lvl: int = get_upgrade_level(&"seismic_radar")
	return 175.0 + float(lvl) * 58.0


func get_shockwave_charge_mult() -> float:
	var lvl: int = get_upgrade_level(&"seismic_radar")
	return 1.0 + float(lvl) * 0.14


func get_upgrade_level(uid: StringName) -> int:
	return int(upgrade_levels.get(uid, 0))


func get_upgrade_def(uid: StringName) -> Dictionary:
	for def in UPGRADE_DEFS:
		if def["id"] == uid:
			return def
	return {}


func get_upgrade_single_cost(uid: StringName, level_override: int = -1) -> float:
	var def: Dictionary = get_upgrade_def(uid)
	if def.is_empty():
		return 0.0
	var lvl: int = get_upgrade_level(uid) if level_override < 0 else level_override
	var base_cost: float = float(def["base_cost"])
	var growth: float = float(def["growth"])
	return round(base_cost * pow(growth, float(lvl)))


func get_bulk_purchase_preview(uid: StringName) -> Dictionary:
	var def: Dictionary = get_upgrade_def(uid)
	if def.is_empty():
		return {"count": 0, "cost": 0.0, "maxed": true}
	var cur: int = get_upgrade_level(uid)
	var max_lvl: int = int(def["max_level"])
	if cur >= max_lvl:
		return {"count": 0, "cost": 0.0, "maxed": true}

	var mode: int = BUY_MODES[buy_mode_index]
	var total_cost: float = 0.0
	var count: int = 0
	if mode == -1:
		while cur + count < max_lvl:
			var next_c: float = get_upgrade_single_cost(uid, cur + count)
			if total_cost + next_c <= points + 0.001:
				total_cost += next_c
				count += 1
			else:
				break
		if count == 0:
			return {"count": 1, "cost": get_upgrade_single_cost(uid, cur), "maxed": false, "affordable": false}
		return {"count": count, "cost": total_cost, "maxed": false, "affordable": true}
	else:
		var target: int = mini(mode, max_lvl - cur)
		for k in range(target):
			total_cost += get_upgrade_single_cost(uid, cur + k)
		return {
			"count": target,
			"cost": total_cost,
			"maxed": false,
			"affordable": points + 0.001 >= total_cost,
		}


func buy_upgrade(uid: StringName) -> int:
	var prev: Dictionary = get_bulk_purchase_preview(uid)
	if bool(prev.get("maxed", false)) or not bool(prev.get("affordable", false)):
		return 0
	var cnt: int = int(prev["count"])
	var cost: float = float(prev["cost"])
	if cnt <= 0 or points + 0.001 < cost:
		return 0
	points = maxf(0.0, points - cost)
	upgrade_levels[uid] = get_upgrade_level(uid) + cnt
	_save_dirty = true
	save_progress()
	points_changed.emit(points, lifetime_points)
	shovel_changed.emit()
	return cnt


func cycle_buy_mode() -> void:
	buy_mode_index = (buy_mode_index + 1) % BUY_MODES.size()
	shovel_changed.emit()


func get_buy_mode_label() -> String:
	var m: int = BUY_MODES[buy_mode_index]
	return "MAX" if m == -1 else "x%d" % m


# ===========================================================================
# Coins, Depth & Capsule Rewards
# ===========================================================================

func add_points(amount: float) -> void:
	if amount <= 0.0:
		return
	var gained: float = maxf(1.0, round(amount))
	points += gained
	lifetime_points += gained
	_save_dirty = true
	points_changed.emit(points, lifetime_points)


func record_coin_collected(tier_idx: int, awarded_points: float) -> void:
	var t: int = clampi(tier_idx, 0, COIN_TIERS.size() - 1)
	total_coins_collected += 1
	coins_by_tier[t] = coins_by_tier[t] + 1
	add_points(awarded_points)
	stats_changed.emit()


func record_depth(depth_m: float) -> void:
	if depth_m > deepest_depth_m:
		deepest_depth_m = depth_m
		_save_dirty = true
		stats_changed.emit()


func record_cells_dug(count: int) -> void:
	if count <= 0:
		return
	total_cells_dug += count
	_save_dirty = true


func record_boulder_shattered() -> void:
	boulders_shattered += 1
	_save_dirty = true
	stats_changed.emit()


func start_new_shaft() -> void:
	shaft_count += 1
	_save_dirty = true
	save_progress()
	stats_changed.emit()


# ===========================================================================
# Gallery / Capsule Collection Helpers
# ===========================================================================

func get_gallery_count() -> int:
	return pack.get_gallery_count() if pack != null else 10


func get_gallery_data(index: int) -> GalleryImageData:
	if pack != null:
		return pack.get_gallery_data(index)
	return GalleryImageData.new()


func get_gallery_texture(index: int) -> Texture2D:
	if pack != null:
		return pack.get_gallery_texture(index)
	return GalleryImageData.new().get_resolved_texture()


func is_capsule_unlocked(index: int) -> bool:
	if pack != null and pack.debug_unlock_all_gallery:
		return true
	if index < 0 or index >= unlocked_capsules.size():
		return false
	return unlocked_capsules[index] == 1


func is_capsule_unseen(index: int) -> bool:
	if index < 0 or index >= viewed_capsules.size():
		return false
	return is_capsule_unlocked(index) and viewed_capsules[index] == 0


func get_unlocked_capsule_count() -> int:
	var c: int = 0
	for i in range(get_gallery_count()):
		if is_capsule_unlocked(i):
			c += 1
	return c


func get_unseen_capsule_count() -> int:
	var c: int = 0
	for i in range(get_gallery_count()):
		if is_capsule_unseen(i):
			c += 1
	return c


func get_capsule_found_depth(index: int) -> float:
	if index < 0 or index >= capsule_found_depths.size():
		return 0.0
	return capsule_found_depths[index]


func collect_capsule(index: int, actual_depth_m: float) -> Dictionary:
	_ensure_gallery_arrays()
	var idx: int = clampi(index, 0, get_gallery_count() - 1)
	var data: GalleryImageData = get_gallery_data(idx)
	var first_time: bool = (unlocked_capsules[idx] == 0)
	var base_bounty: float = data.discovery_bounty
	var mult: float = 1.0 if first_time else 1.5
	var bounty: float = round(base_bounty * mult * (0.65 + 0.35 * get_coin_value_multiplier()))

	if first_time:
		unlocked_capsules[idx] = 1
		viewed_capsules[idx] = 0
		capsule_found_depths[idx] = actual_depth_m
	elif capsule_found_depths[idx] <= 0.01:
		capsule_found_depths[idx] = actual_depth_m

	add_points(bounty)
	save_progress()
	capsule_unlocked.emit(idx, first_time, bounty)
	return {"first_time": first_time, "bounty": bounty}


func mark_capsule_viewed(index: int) -> void:
	if index < 0 or index >= viewed_capsules.size():
		return
	if viewed_capsules[index] == 0:
		viewed_capsules[index] = 1
		_save_dirty = true
		capsule_viewed.emit(index)


# ===========================================================================
# Settings & Scene Navigation
# ===========================================================================

func toggle_setting(key: StringName) -> void:
	match key:
		&"sound":
			sound_enabled = not sound_enabled
		&"floating_numbers":
			show_floating_numbers = not show_floating_numbers
		&"particles":
			particles_enabled = not particles_enabled
		&"screen_shake":
			screen_shake_enabled = not screen_shake_enabled
		&"auto_dig":
			auto_dig_on_hover = not auto_dig_on_hover
		&"crop_gallery":
			crop_to_fill_gallery = not crop_to_fill_gallery
	_save_dirty = true
	save_progress()
	settings_changed.emit()


func go_to_game() -> void:
	save_progress()
	get_tree().change_scene_to_file(GAME_SCENE)


func go_to_menu(open_tab: StringName = &"home") -> void:
	pending_menu_tab = open_tab
	save_progress()
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


# ===========================================================================
# Persistence (ConfigFile)
# ===========================================================================

func _get_save_path() -> String:
	var pid: String = pack.pack_id if pack != null and not pack.pack_id.is_empty() else "dig_a_capsule_default"
	return "user://dig_a_capsule_save_%s.cfg" % pid


func save_progress() -> void:
	_save_dirty = false
	_save_timer = 0.0
	var cfg := ConfigFile.new()
	cfg.set_value("economy", "points", points)
	cfg.set_value("economy", "lifetime_points", lifetime_points)
	cfg.set_value("economy", "shovel_tier", shovel_tier)
	cfg.set_value("economy", "buy_mode_index", buy_mode_index)

	for def in UPGRADE_DEFS:
		var uid: StringName = def["id"]
		cfg.set_value("upgrades", String(uid), get_upgrade_level(uid))

	cfg.set_value("stats", "total_coins_collected", total_coins_collected)
	var cbt_arr: Array[int] = []
	for v in coins_by_tier:
		cbt_arr.append(int(v))
	cfg.set_value("stats", "coins_by_tier", cbt_arr)
	cfg.set_value("stats", "deepest_depth_m", deepest_depth_m)
	cfg.set_value("stats", "shaft_count", shaft_count)
	cfg.set_value("stats", "total_cells_dug", total_cells_dug)
	cfg.set_value("stats", "boulders_shattered", boulders_shattered)

	var u_arr: Array[int] = []
	var v_arr: Array[int] = []
	var d_arr: Array[float] = []
	for i in range(get_gallery_count()):
		u_arr.append(int(unlocked_capsules[i]))
		v_arr.append(int(viewed_capsules[i]))
		d_arr.append(float(capsule_found_depths[i]))
	cfg.set_value("gallery", "unlocked", u_arr)
	cfg.set_value("gallery", "viewed", v_arr)
	cfg.set_value("gallery", "depths", d_arr)

	cfg.set_value("settings", "sound_enabled", sound_enabled)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "show_floating_numbers", show_floating_numbers)
	cfg.set_value("settings", "particles_enabled", particles_enabled)
	cfg.set_value("settings", "screen_shake_enabled", screen_shake_enabled)
	cfg.set_value("settings", "auto_dig_on_hover", auto_dig_on_hover)
	cfg.set_value("settings", "crop_to_fill_gallery", crop_to_fill_gallery)

	cfg.save(_get_save_path())


func load_progress() -> void:
	_ensure_gallery_arrays()
	var cfg := ConfigFile.new()
	if cfg.load(_get_save_path()) != OK:
		return

	points = maxf(0.0, float(cfg.get_value("economy", "points", 0.0)))
	lifetime_points = maxf(points, float(cfg.get_value("economy", "lifetime_points", 0.0)))
	shovel_tier = clampi(int(cfg.get_value("economy", "shovel_tier", 0)), 0, SHOVEL_TIERS.size() - 1)
	buy_mode_index = clampi(int(cfg.get_value("economy", "buy_mode_index", 0)), 0, BUY_MODES.size() - 1)

	for def in UPGRADE_DEFS:
		var uid: StringName = def["id"]
		var max_l: int = int(def["max_level"])
		upgrade_levels[uid] = clampi(int(cfg.get_value("upgrades", String(uid), 0)), 0, max_l)

	total_coins_collected = maxi(0, int(cfg.get_value("stats", "total_coins_collected", 0)))
	var cbt_raw: Variant = cfg.get_value("stats", "coins_by_tier", [])
	if cbt_raw is Array:
		var cbt_list: Array = cbt_raw
		for i in range(mini(coins_by_tier.size(), cbt_list.size())):
			coins_by_tier[i] = maxi(0, int(cbt_list[i]))
	deepest_depth_m = maxf(0.0, float(cfg.get_value("stats", "deepest_depth_m", 0.0)))
	shaft_count = maxi(1, int(cfg.get_value("stats", "shaft_count", 1)))
	total_cells_dug = maxi(0, int(cfg.get_value("stats", "total_cells_dug", 0)))
	boulders_shattered = maxi(0, int(cfg.get_value("stats", "boulders_shattered", 0)))

	var u_raw: Variant = cfg.get_value("gallery", "unlocked", [])
	if u_raw is Array:
		var u_list: Array = u_raw
		for i in range(mini(unlocked_capsules.size(), u_list.size())):
			unlocked_capsules[i] = 1 if int(u_list[i]) != 0 else 0

	var v_raw: Variant = cfg.get_value("gallery", "viewed", [])
	if v_raw is Array:
		var v_list: Array = v_raw
		for i in range(mini(viewed_capsules.size(), v_list.size())):
			viewed_capsules[i] = 1 if int(v_list[i]) != 0 else 0

	var d_raw: Variant = cfg.get_value("gallery", "depths", [])
	if d_raw is Array:
		var d_list: Array = d_raw
		for i in range(mini(capsule_found_depths.size(), d_list.size())):
			capsule_found_depths[i] = maxf(0.0, float(d_list[i]))

	sound_enabled = bool(cfg.get_value("settings", "sound_enabled", true))
	sfx_volume = clampf(float(cfg.get_value("settings", "sfx_volume", 0.85)), 0.0, 1.0)
	show_floating_numbers = bool(cfg.get_value("settings", "show_floating_numbers", true))
	particles_enabled = bool(cfg.get_value("settings", "particles_enabled", true))
	screen_shake_enabled = bool(cfg.get_value("settings", "screen_shake_enabled", true))
	auto_dig_on_hover = bool(cfg.get_value("settings", "auto_dig_on_hover", false))
	var default_crop: bool = pack.crop_to_fill_gallery if pack != null else false
	crop_to_fill_gallery = bool(cfg.get_value("settings", "crop_to_fill_gallery", default_crop))


func reset_all_progress() -> void:
	points = 0.0
	lifetime_points = 0.0
	shovel_tier = 0
	buy_mode_index = 0
	_init_upgrade_dict()
	total_coins_collected = 0
	for i in range(coins_by_tier.size()):
		coins_by_tier[i] = 0
	deepest_depth_m = 0.0
	shaft_count = 1
	total_cells_dug = 0
	boulders_shattered = 0
	for i in range(unlocked_capsules.size()):
		unlocked_capsules[i] = 0
		viewed_capsules[i] = 0
		capsule_found_depths[i] = 0.0
	save_progress()
	points_changed.emit(points, lifetime_points)
	shovel_changed.emit()
	stats_changed.emit()
	capsule_viewed.emit(0)
