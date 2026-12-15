extends Node
## Global Autoload managing Cash economy, 6 Cubicle/Gamer Upgrades, 3 Difficulty modes,
## Career Rank progression, Lifetime Stats, Settings, and persistent ConfigFile saves.

signal cash_changed(current_cash: int, lifetime_cash: int)
signal upgrades_changed()
signal settings_changed()
signal stats_changed()

const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"
const GAME_SCENE := "res://scenes/office_game.tscn"
const SAVE_PATH := "user://excel_spreadsheet_champion_save.cfg"

const DIFFICULTIES: Array[Dictionary] = [
	{
		"id": 0,
		"name": "Intern",
		"subtitle": "Chill Boss patrols • Longer warnings • Forgiving suspicion",
		"boss_min_wait": 7.5,
		"boss_max_wait": 13.5,
		"approach_sec": 2.35,
		"fakeout_chance": 0.10,
		"suspicion_mult": 0.75,
		"score_mult": 0.85,
		"accent": Color("#3FE08D"),
	},
	{
		"id": 1,
		"name": "Pro Analyst",
		"subtitle": "Classic stealth-typing tension • Random fake-outs • 1.0x Score",
		"boss_min_wait": 4.8,
		"boss_max_wait": 10.5,
		"approach_sec": 1.85,
		"fakeout_chance": 0.22,
		"suspicion_mult": 1.0,
		"score_mult": 1.0,
		"accent": Color("#38E8FF"),
	},
	{
		"id": 2,
		"name": "VP of Chaos",
		"subtitle": "Rapid surprise audits • Frequent fake-outs • 1.5x Score & Cash",
		"boss_min_wait": 3.2,
		"boss_max_wait": 7.4,
		"approach_sec": 1.42,
		"fakeout_chance": 0.34,
		"suspicion_mult": 1.32,
		"score_mult": 1.50,
		"accent": Color("#FF46B8"),
	},
]

const CAREER_RANKS: Array[Dictionary] = [
	{"title": "Unpaid Intern", "min_score": 0, "color": Color("#8B9BB0")},
	{"title": "Junior Analyst", "min_score": 2500, "color": Color("#3FE08D")},
	{"title": "Pivot Table Pro", "min_score": 7000, "color": Color("#38E8FF")},
	{"title": "Senior Macro Wizard", "min_score": 15000, "color": Color("#7AA2FF")},
	{"title": "Director of Trash Talk", "min_score": 28000, "color": Color("#B889FF")},
	{"title": "VP of Alt-Tab", "min_score": 48000, "color": Color("#FF46B8")},
	{"title": "EXCEL SPREADSHEET CHAMPION", "min_score": 75000, "color": Color("#FFD452")},
]

const UPGRADE_DEFS: Array[Dictionary] = [
	{
		"id": &"rgb_switches",
		"name": "Cherry-RGB Switches",
		"desc": "+18% Roast Damage & Score per letter while holding SPACE",
		"base_cost": 120,
		"growth": 1.55,
		"max_level": 8,
		"accent": Color("#38E8FF"),
	},
	{
		"id": &"rearview_mirror",
		"name": "Cubicle Rearview Mirror",
		"desc": "+0.22s extra Boss Approach warning & clearer radar pulses",
		"base_cost": 140,
		"growth": 1.60,
		"max_level": 6,
		"accent": Color("#FFAE42"),
	},
	{
		"id": &"privacy_filter",
		"name": "Privacy Screen Filter",
		"desc": "+0.09s Alt-Tab grace window & -10% Boss Suspicion gain",
		"base_cost": 160,
		"growth": 1.62,
		"max_level": 6,
		"accent": Color("#FF46B8"),
	},
	{
		"id": &"excel_macros",
		"name": "Excel Macro Shortcuts",
		"desc": "+22% Corporate Cash & stronger Suspicion relief per Excel entry",
		"base_cost": 130,
		"growth": 1.52,
		"max_level": 8,
		"accent": Color("#3FE08D"),
	},
	{
		"id": &"triple_espresso",
		"name": "Triple-Shot Espresso",
		"desc": "Higher Combo Multiplier cap (+0.5x) & +4s Match Time bonus",
		"base_cost": 180,
		"growth": 1.65,
		"max_level": 6,
		"accent": Color("#FFD452"),
	},
	{
		"id": &"headset_shield",
		"name": "Noise-Canceling Headset",
		"desc": "Absorbs typos per match without losing combo & boosts Clutch bonus",
		"base_cost": 150,
		"growth": 1.58,
		"max_level": 6,
		"accent": Color("#9A6BFF"),
	},
]

# Economy & upgrades
var cash: int = 0
var lifetime_cash: int = 0
var upgrade_levels: Dictionary = {}

# Career Records & Telemetry
var best_score: int = 0
var best_match_won: int = 0
var best_wpm: int = 0
var best_combo: int = 0
var championships_won: int = 0
var total_insults_sent: int = 0
var total_excel_completed: int = 0
var total_bosses_fooled: int = 0
var total_clutch_switches: int = 0
var total_shifts_played: int = 0

# Settings
var difficulty: int = 1
var endless_no_clock: bool = false
var sound_enabled: bool = true
var sfx_volume: float = 0.85
var particles_enabled: bool = true
var screen_shake_enabled: bool = true
var show_floating_text: bool = true
var toggle_space_mode: bool = false # Default FALSE = Hold SPACE Bar (classic prompt experience)


func _ready() -> void:
	_init_upgrades()
	load_progress()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_progress()


func _init_upgrades() -> void:
	upgrade_levels.clear()
	for def in UPGRADE_DEFS:
		var uid: StringName = def["id"]
		upgrade_levels[uid] = 0


# ===========================================================================
# Difficulty & Career Rank Helpers
# ===========================================================================

func get_difficulty_data(idx: int = -1) -> Dictionary:
	var i: int = difficulty if idx < 0 else clampi(idx, 0, DIFFICULTIES.size() - 1)
	return DIFFICULTIES[i]


func set_difficulty(idx: int) -> void:
	difficulty = clampi(idx, 0, DIFFICULTIES.size() - 1)
	save_progress()
	settings_changed.emit()


func get_career_rank(score_override: int = -1) -> Dictionary:
	var s: int = best_score if score_override < 0 else score_override
	var chosen: Dictionary = CAREER_RANKS[0]
	for r in CAREER_RANKS:
		if s >= int(r["min_score"]):
			chosen = r
	if championships_won > 0 and score_override < 0:
		return CAREER_RANKS[CAREER_RANKS.size() - 1]
	return chosen


# ===========================================================================
# Upgrade Calculations
# ===========================================================================

func get_upgrade_level(uid: StringName) -> int:
	return int(upgrade_levels.get(uid, 0))


func get_upgrade_def(uid: StringName) -> Dictionary:
	for def in UPGRADE_DEFS:
		if def["id"] == uid:
			return def
	return {}


func get_upgrade_cost(uid: StringName) -> int:
	var def: Dictionary = get_upgrade_def(uid)
	if def.is_empty():
		return 0
	var lvl: int = get_upgrade_level(uid)
	var base_cost: float = float(def["base_cost"])
	var growth: float = float(def["growth"])
	return int(round(base_cost * pow(growth, float(lvl))))


func is_upgrade_maxed(uid: StringName) -> bool:
	var def: Dictionary = get_upgrade_def(uid)
	if def.is_empty():
		return true
	return get_upgrade_level(uid) >= int(def["max_level"])


func can_afford_upgrade(uid: StringName) -> bool:
	return not is_upgrade_maxed(uid) and cash >= get_upgrade_cost(uid)


func buy_upgrade(uid: StringName) -> bool:
	if not can_afford_upgrade(uid):
		return false
	var cost: int = get_upgrade_cost(uid)
	cash = maxi(0, cash - cost)
	upgrade_levels[uid] = get_upgrade_level(uid) + 1
	save_progress()
	cash_changed.emit(cash, lifetime_cash)
	upgrades_changed.emit()
	return true


func get_roast_damage_mult() -> float:
	return 1.0 + float(get_upgrade_level(&"rgb_switches")) * 0.18


func get_boss_warning_bonus_sec() -> float:
	return float(get_upgrade_level(&"rearview_mirror")) * 0.22


func get_alt_tab_grace_sec() -> float:
	return 0.24 + float(get_upgrade_level(&"privacy_filter")) * 0.09


func get_suspicion_resistance_mult() -> float:
	return maxf(0.42, 1.0 - float(get_upgrade_level(&"privacy_filter")) * 0.10)


func get_excel_bonus_mult() -> float:
	return 1.0 + float(get_upgrade_level(&"excel_macros")) * 0.22


func get_excel_relief_amount() -> float:
	return 11.0 + float(get_upgrade_level(&"excel_macros")) * 2.2


func get_max_combo_mult() -> float:
	return 4.0 + float(get_upgrade_level(&"triple_espresso")) * 0.5


func get_match_time_bonus_sec() -> float:
	return float(get_upgrade_level(&"triple_espresso")) * 4.0


func get_typo_shields_per_match() -> int:
	return get_upgrade_level(&"headset_shield")


func get_clutch_bonus_mult() -> float:
	return 1.0 + float(get_upgrade_level(&"headset_shield")) * 0.25


# ===========================================================================
# Rewards & Run Recording
# ===========================================================================

func add_cash(amount: int) -> void:
	if amount <= 0:
		return
	cash += amount
	lifetime_cash += amount
	cash_changed.emit(cash, lifetime_cash)


func record_shift_summary(
	run_score: int,
	matches_won: int,
	peak_wpm: int,
	peak_combo: int,
	insults_sent: int,
	excel_done: int,
	bosses_fooled: int,
	clutch_switches: int,
	won_grand_finals: bool
) -> void:
	total_shifts_played += 1
	best_score = maxi(best_score, run_score)
	best_match_won = maxi(best_match_won, matches_won)
	best_wpm = maxi(best_wpm, peak_wpm)
	best_combo = maxi(best_combo, peak_combo)
	total_insults_sent += maxi(0, insults_sent)
	total_excel_completed += maxi(0, excel_done)
	total_bosses_fooled += maxi(0, bosses_fooled)
	total_clutch_switches += maxi(0, clutch_switches)
	if won_grand_finals:
		championships_won += 1
	save_progress()
	stats_changed.emit()


# ===========================================================================
# Settings & Navigation
# ===========================================================================

func toggle_setting(key: StringName) -> void:
	match key:
		&"sound":
			sound_enabled = not sound_enabled
		&"particles":
			particles_enabled = not particles_enabled
		&"screen_shake":
			screen_shake_enabled = not screen_shake_enabled
		&"floating_text":
			show_floating_text = not show_floating_text
		&"endless_no_clock":
			endless_no_clock = not endless_no_clock
		&"toggle_space_mode":
			toggle_space_mode = not toggle_space_mode
	save_progress()
	settings_changed.emit()


func go_to_game() -> void:
	save_progress()
	get_tree().change_scene_to_file(GAME_SCENE)


func go_to_menu() -> void:
	save_progress()
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


# ===========================================================================
# Persistence
# ===========================================================================

func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("economy", "cash", cash)
	cfg.set_value("economy", "lifetime_cash", lifetime_cash)

	for def in UPGRADE_DEFS:
		var uid: StringName = def["id"]
		cfg.set_value("upgrades", String(uid), get_upgrade_level(uid))

	cfg.set_value("stats", "best_score", best_score)
	cfg.set_value("stats", "best_match_won", best_match_won)
	cfg.set_value("stats", "best_wpm", best_wpm)
	cfg.set_value("stats", "best_combo", best_combo)
	cfg.set_value("stats", "championships_won", championships_won)
	cfg.set_value("stats", "total_insults_sent", total_insults_sent)
	cfg.set_value("stats", "total_excel_completed", total_excel_completed)
	cfg.set_value("stats", "total_bosses_fooled", total_bosses_fooled)
	cfg.set_value("stats", "total_clutch_switches", total_clutch_switches)
	cfg.set_value("stats", "total_shifts_played", total_shifts_played)

	cfg.set_value("settings", "difficulty", difficulty)
	cfg.set_value("settings", "endless_no_clock", endless_no_clock)
	cfg.set_value("settings", "sound_enabled", sound_enabled)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "particles_enabled", particles_enabled)
	cfg.set_value("settings", "screen_shake_enabled", screen_shake_enabled)
	cfg.set_value("settings", "show_floating_text", show_floating_text)
	cfg.set_value("settings", "toggle_space_mode", toggle_space_mode)

	cfg.save(SAVE_PATH)


func load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return

	cash = maxi(0, int(cfg.get_value("economy", "cash", 0)))
	lifetime_cash = maxi(cash, int(cfg.get_value("economy", "lifetime_cash", 0)))

	for def in UPGRADE_DEFS:
		var uid: StringName = def["id"]
		var max_l: int = int(def["max_level"])
		upgrade_levels[uid] = clampi(int(cfg.get_value("upgrades", String(uid), 0)), 0, max_l)

	best_score = maxi(0, int(cfg.get_value("stats", "best_score", 0)))
	best_match_won = maxi(0, int(cfg.get_value("stats", "best_match_won", 0)))
	best_wpm = maxi(0, int(cfg.get_value("stats", "best_wpm", 0)))
	best_combo = maxi(0, int(cfg.get_value("stats", "best_combo", 0)))
	championships_won = maxi(0, int(cfg.get_value("stats", "championships_won", 0)))
	total_insults_sent = maxi(0, int(cfg.get_value("stats", "total_insults_sent", 0)))
	total_excel_completed = maxi(0, int(cfg.get_value("stats", "total_excel_completed", 0)))
	total_bosses_fooled = maxi(0, int(cfg.get_value("stats", "total_bosses_fooled", 0)))
	total_clutch_switches = maxi(0, int(cfg.get_value("stats", "total_clutch_switches", 0)))
	total_shifts_played = maxi(0, int(cfg.get_value("stats", "total_shifts_played", 0)))

	difficulty = clampi(int(cfg.get_value("settings", "difficulty", 1)), 0, DIFFICULTIES.size() - 1)
	endless_no_clock = bool(cfg.get_value("settings", "endless_no_clock", false))
	sound_enabled = bool(cfg.get_value("settings", "sound_enabled", true))
	sfx_volume = clampf(float(cfg.get_value("settings", "sfx_volume", 0.85)), 0.0, 1.0)
	particles_enabled = bool(cfg.get_value("settings", "particles_enabled", true))
	screen_shake_enabled = bool(cfg.get_value("settings", "screen_shake_enabled", true))
	show_floating_text = bool(cfg.get_value("settings", "show_floating_text", true))
	toggle_space_mode = bool(cfg.get_value("settings", "toggle_space_mode", false))


func reset_all_progress() -> void:
	cash = 0
	lifetime_cash = 0
	_init_upgrades()
	best_score = 0
	best_match_won = 0
	best_wpm = 0
	best_combo = 0
	championships_won = 0
	total_insults_sent = 0
	total_excel_completed = 0
	total_bosses_fooled = 0
	total_clutch_switches = 0
	total_shifts_played = 0
	save_progress()
	cash_changed.emit(cash, lifetime_cash)
	upgrades_changed.emit()
	stats_changed.emit()
	settings_changed.emit()
