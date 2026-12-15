extends Node
## Persistent GameState autoload for Manga Exchange.
## Manages Difficulty presets, Career Vault Cash, 6 Trading Desk Upgrades,
## Collector Cover Discovery records, Active Run state, Settings, and auto-saves.

signal vault_changed(vault_cash: int, lifetime_profit: int)
signal settings_changed()
signal stats_changed()
signal upgrades_changed()

const SAVE_PATH := "user://manga_exchange_save.cfg"
const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"
const GAME_SCENE := "res://scenes/exchange_game.tscn"

const DIFFICULTIES: Array[Dictionary] = [
	{
		"name": "COLLECTOR",
		"subtitle": "95s bell • Calmer ticks • Longer advance briefs",
		"day_seconds": 95.0,
		"tick_interval": 0.90,
		"brief_lead_bonus": 5.0,
		"quota_mult": 1.30,
		"commission": 0.015,
		"accent": Color("#2CE897"),
	},
	{
		"name": "AKIBA PRO",
		"subtitle": "75s bell • Snappy swings • Classic exchange thrill",
		"day_seconds": 75.0,
		"tick_interval": 0.72,
		"brief_lead_bonus": 0.0,
		"quota_mult": 1.45,
		"commission": 0.025,
		"accent": Color("#39E5FF"),
	},
	{
		"name": "BLITZ FLOOR",
		"subtitle": "55s bell • Hyper volatility • High-stakes chaos",
		"day_seconds": 55.0,
		"tick_interval": 0.56,
		"brief_lead_bonus": -3.0,
		"quota_mult": 1.60,
		"commission": 0.030,
		"accent": Color("#FF3D8A"),
	},
]

const UPGRADES: Array[Dictionary] = [
	{
		"id": &"wire_tap",
		"name": "Insider Wire Tap",
		"desc": "Advance Hype Briefs arrive +4s earlier per level so you catch bargains first.",
		"max_level": 5,
		"base_cost": 400,
		"cost_mult": 1.75,
		"accent": Color("#39E5FF"),
	},
	{
		"id": &"zero_fee",
		"name": "Zero-Fee Brokerage",
		"desc": "Slashes broker trading fees and unlocks instant buyer rebates.",
		"max_level": 4,
		"base_cost": 450,
		"cost_mult": 1.80,
		"accent": Color("#2CE897"),
	},
	{
		"id": &"rumor_ai",
		"name": "Hype Fact-Checker AI",
		"desc": "Boosts brief reliability, reveals exact projected % wave, and cuts fakeouts.",
		"max_level": 4,
		"base_cost": 550,
		"cost_mult": 1.85,
		"accent": Color("#B86BFF"),
	},
	{
		"id": &"grail_pass",
		"name": "Grail Auction Pass",
		"desc": "Spawns more Rare, 1st-Print Foil, and Mythic Grail issues on the exchange floor.",
		"max_level": 5,
		"base_cost": 600,
		"cost_mult": 1.85,
		"accent": Color("#FFD24C"),
	},
	{
		"id": &"margin_fund",
		"name": "Starting Capital Fund",
		"desc": "Start every new run with +$350 extra trading capital per level.",
		"max_level": 5,
		"base_cost": 500,
		"cost_mult": 1.78,
		"accent": Color("#FF9E44"),
	},
	{
		"id": &"bell_extend",
		"name": "After-Hours Bell",
		"desc": "Extends every trading session timer by +6 seconds per level.",
		"max_level": 4,
		"base_cost": 650,
		"cost_mult": 1.90,
		"accent": Color("#FF3D8A"),
	},
]

const RANKS: Array[Dictionary] = [
	{"min_profit": 0, "title": "MANGA BROWSER"},
	{"min_profit": 1000, "title": "STALL FLIPPER"},
	{"min_profit": 3500, "title": "AKIBA SCALPER"},
	{"min_profit": 9000, "title": "FOIL SPECULATOR"},
	{"min_profit": 20000, "title": "FLOOR SHOGUN"},
	{"min_profit": 45000, "title": "GRAIL WHALE"},
	{"min_profit": 100000, "title": "TMX EMPEROR"},
]

# Persistent Economy & Upgrades
var vault_cash: int = 0
var lifetime_profit: int = 0
var best_day_net_worth: int = 0
var best_single_flip: int = 0
var best_single_flip_title: String = "—"
var best_day_reached: int = 1
var total_trades: int = 0
var total_briefs_caught: int = 0
var upgrade_levels: Dictionary = {}

# Per-series collector discovery stats: series_id String -> Dictionary
var collection_records: Dictionary = {}

# Settings
var difficulty: int = 1
var sound_enabled: bool = true
var sfx_volume: float = 0.80
var screen_shake_enabled: bool = true
var show_floating_text: bool = true
var show_holo_shaders: bool = true

# Active multi-day run state (not persisted across app restarts)
var run_day: int = 1
var run_cash: float = 1000.0


func _ready() -> void:
	_init_defaults()
	load_progress()


func _init_defaults() -> void:
	upgrade_levels.clear()
	for u in UPGRADES:
		upgrade_levels[u["id"]] = 0
	collection_records.clear()
	for s in MangaCatalog.SERIES:
		var key: String = str(s["id"])
		collection_records[key] = {
			"traded": false,
			"copies_bought": 0,
			"best_rarity": -1,
			"best_profit": 0,
		}


func get_difficulty_cfg() -> Dictionary:
	return DIFFICULTIES[clampi(difficulty, 0, DIFFICULTIES.size() - 1)]


func get_starting_run_cash() -> float:
	return 1000.0 + float(get_upgrade_level(&"margin_fund")) * 350.0


func get_day_duration() -> float:
	var cfg: Dictionary = get_difficulty_cfg()
	return float(cfg["day_seconds"]) + float(get_upgrade_level(&"bell_extend")) * 6.0


func get_commission_rate() -> float:
	var cfg: Dictionary = get_difficulty_cfg()
	var base: float = float(cfg["commission"])
	var lv: int = get_upgrade_level(&"zero_fee")
	return maxf(0.0, base - float(lv) * 0.008)


func get_buy_rebate_rate() -> float:
	var lv: int = get_upgrade_level(&"zero_fee")
	if lv >= 4:
		return 0.025
	if lv == 3:
		return 0.010
	return 0.0


func get_brief_lead_bonus() -> float:
	var cfg: Dictionary = get_difficulty_cfg()
	return float(cfg["brief_lead_bonus"]) + float(get_upgrade_level(&"wire_tap")) * 4.0


func get_rumor_reliability_bonus() -> float:
	return float(get_upgrade_level(&"rumor_ai")) * 0.08


func shows_exact_hype_pct() -> bool:
	return get_upgrade_level(&"rumor_ai") >= 1


func get_upgrade_level(id: StringName) -> int:
	return int(upgrade_levels.get(id, 0))


func get_upgrade_def(id: StringName) -> Dictionary:
	for u in UPGRADES:
		if u["id"] == id:
			return u
	return {}


func get_upgrade_cost(id: StringName) -> int:
	var u: Dictionary = get_upgrade_def(id)
	if u.is_empty():
		return 0
	var lv: int = get_upgrade_level(id)
	if lv >= int(u["max_level"]):
		return 0
	return int(round(float(u["base_cost"]) * pow(float(u["cost_mult"]), float(lv))))


func can_buy_upgrade(id: StringName) -> bool:
	var u: Dictionary = get_upgrade_def(id)
	if u.is_empty():
		return false
	var lv: int = get_upgrade_level(id)
	if lv >= int(u["max_level"]):
		return false
	return vault_cash >= get_upgrade_cost(id)


func buy_upgrade(id: StringName) -> bool:
	if not can_buy_upgrade(id):
		return false
	var cost: int = get_upgrade_cost(id)
	vault_cash -= cost
	upgrade_levels[id] = get_upgrade_level(id) + 1
	save_progress()
	vault_changed.emit(vault_cash, lifetime_profit)
	upgrades_changed.emit()
	return true


func get_rank_title() -> String:
	var title: String = str(RANKS[0]["title"])
	for r in RANKS:
		if lifetime_profit >= int(r["min_profit"]):
			title = str(r["title"])
	return title


func get_discovered_series_count() -> int:
	var c: int = 0
	for k in collection_records.keys():
		var rec: Dictionary = collection_records[k]
		if bool(rec.get("traded", false)):
			c += 1
	return c


func record_purchase(series_id: StringName, copies: int, rarity_id: int) -> void:
	var key: String = str(series_id)
	if not collection_records.has(key):
		collection_records[key] = {"traded": false, "copies_bought": 0, "best_rarity": -1, "best_profit": 0}
	var rec: Dictionary = collection_records[key]
	rec["traded"] = true
	rec["copies_bought"] = int(rec.get("copies_bought", 0)) + copies
	rec["best_rarity"] = maxi(int(rec.get("best_rarity", -1)), rarity_id)
	collection_records[key] = rec
	total_trades += 1


func record_sale_profit(series_id: StringName, series_title: String, profit_amount: float) -> void:
	total_trades += 1
	var p_int: int = int(round(profit_amount))
	var key: String = str(series_id)
	if collection_records.has(key):
		var rec: Dictionary = collection_records[key]
		if p_int > int(rec.get("best_profit", 0)):
			rec["best_profit"] = p_int
			collection_records[key] = rec
	if p_int > best_single_flip:
		best_single_flip = p_int
		best_single_flip_title = series_title


func record_day_settlement(day_num: int, net_worth: float, day_profit: float, briefs_hit: int) -> int:
	var worth_int: int = int(round(net_worth))
	var profit_int: int = maxi(0, int(round(day_profit)))
	# Vault payout: 100% of positive profit + participation bonus so players always progress!
	var vault_award: int = profit_int + 120 + day_num * 45
	vault_cash += vault_award
	lifetime_profit += profit_int
	best_day_net_worth = maxi(best_day_net_worth, worth_int)
	best_day_reached = maxi(best_day_reached, day_num)
	total_briefs_caught += briefs_hit
	save_progress()
	vault_changed.emit(vault_cash, lifetime_profit)
	stats_changed.emit()
	return vault_award


func set_difficulty(idx: int) -> void:
	difficulty = clampi(idx, 0, DIFFICULTIES.size() - 1)
	save_progress()
	settings_changed.emit()


func toggle_setting(key: StringName) -> void:
	match key:
		&"sound":
			sound_enabled = not sound_enabled
		&"screen_shake":
			screen_shake_enabled = not screen_shake_enabled
		&"floating_text":
			show_floating_text = not show_floating_text
		&"holo_shaders":
			show_holo_shaders = not show_holo_shaders
	save_progress()
	settings_changed.emit()


func start_new_run() -> void:
	run_day = 1
	run_cash = get_starting_run_cash()
	get_tree().change_scene_to_file(GAME_SCENE)


func advance_to_next_day(carry_cash: float) -> void:
	run_day += 1
	run_cash = maxf(get_starting_run_cash(), carry_cash)


func go_to_menu() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func reset_all_progress() -> void:
	vault_cash = 0
	lifetime_profit = 0
	best_day_net_worth = 0
	best_single_flip = 0
	best_single_flip_title = "—"
	best_day_reached = 1
	total_trades = 0
	total_briefs_caught = 0
	_init_defaults()
	save_progress()
	vault_changed.emit(vault_cash, lifetime_profit)
	upgrades_changed.emit()
	stats_changed.emit()
	settings_changed.emit()


func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("career", "vault_cash", vault_cash)
	cfg.set_value("career", "lifetime_profit", lifetime_profit)
	cfg.set_value("career", "best_day_net_worth", best_day_net_worth)
	cfg.set_value("career", "best_single_flip", best_single_flip)
	cfg.set_value("career", "best_single_flip_title", best_single_flip_title)
	cfg.set_value("career", "best_day_reached", best_day_reached)
	cfg.set_value("career", "total_trades", total_trades)
	cfg.set_value("career", "total_briefs_caught", total_briefs_caught)

	for u in UPGRADES:
		var uid: StringName = u["id"]
		cfg.set_value("upgrades", str(uid), get_upgrade_level(uid))

	for k in collection_records.keys():
		var rec: Dictionary = collection_records[k]
		cfg.set_value("collection", "%s_traded" % k, bool(rec.get("traded", false)))
		cfg.set_value("collection", "%s_copies" % k, int(rec.get("copies_bought", 0)))
		cfg.set_value("collection", "%s_rarity" % k, int(rec.get("best_rarity", -1)))
		cfg.set_value("collection", "%s_profit" % k, int(rec.get("best_profit", 0)))

	cfg.set_value("settings", "difficulty", difficulty)
	cfg.set_value("settings", "sound_enabled", sound_enabled)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "screen_shake_enabled", screen_shake_enabled)
	cfg.set_value("settings", "show_floating_text", show_floating_text)
	cfg.set_value("settings", "show_holo_shaders", show_holo_shaders)
	cfg.save(SAVE_PATH)


func load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	vault_cash = int(cfg.get_value("career", "vault_cash", 0))
	lifetime_profit = int(cfg.get_value("career", "lifetime_profit", 0))
	best_day_net_worth = int(cfg.get_value("career", "best_day_net_worth", 0))
	best_single_flip = int(cfg.get_value("career", "best_single_flip", 0))
	best_single_flip_title = str(cfg.get_value("career", "best_single_flip_title", "—"))
	best_day_reached = maxi(1, int(cfg.get_value("career", "best_day_reached", 1)))
	total_trades = int(cfg.get_value("career", "total_trades", 0))
	total_briefs_caught = int(cfg.get_value("career", "total_briefs_caught", 0))

	for u in UPGRADES:
		var uid: StringName = u["id"]
		upgrade_levels[uid] = clampi(int(cfg.get_value("upgrades", str(uid), 0)), 0, int(u["max_level"]))

	for s in MangaCatalog.SERIES:
		var k: String = str(s["id"])
		collection_records[k] = {
			"traded": bool(cfg.get_value("collection", "%s_traded" % k, false)),
			"copies_bought": int(cfg.get_value("collection", "%s_copies" % k, 0)),
			"best_rarity": int(cfg.get_value("collection", "%s_rarity" % k, -1)),
			"best_profit": int(cfg.get_value("collection", "%s_profit" % k, 0)),
		}

	difficulty = clampi(int(cfg.get_value("settings", "difficulty", 1)), 0, DIFFICULTIES.size() - 1)
	sound_enabled = bool(cfg.get_value("settings", "sound_enabled", true))
	sfx_volume = clampf(float(cfg.get_value("settings", "sfx_volume", 0.80)), 0.0, 1.0)
	screen_shake_enabled = bool(cfg.get_value("settings", "screen_shake_enabled", true))
	show_floating_text = bool(cfg.get_value("settings", "show_floating_text", true))
	show_holo_shaders = bool(cfg.get_value("settings", "show_holo_shaders", true))
