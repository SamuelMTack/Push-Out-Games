extends Node
## Persistent GameState autoload for Micro War Mayhem.
## Tracks Difficulty, Map Biome preference, Command Stars, 6 Army Doctrine Upgrades,
## Career Battle Records, Settings, and auto-saves.

signal stars_changed(stars: int)
signal settings_changed()
signal upgrades_changed()
signal stats_changed()

const SAVE_PATH := "user://micro_war_mayhem_save.cfg"
const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"
const GAME_SCENE := "res://scenes/battle_game.tscn"

const DIFFICULTIES: Array[Dictionary] = [
	{
		"name": "RECRUIT",
		"subtitle": "Relaxed AI pacing • Great for learning cover, MGs & grenades",
		"ai_income_mult": 0.78,
		"ai_think_interval": 2.4,
		"tickets": 180.0,
		"star_reward": 2,
		"accent": Color("#3CE389"),
	},
	{
		"name": "VETERAN",
		"subtitle": "Balanced Company of Heroes skirmish • Smart flanking & garrisons",
		"ai_income_mult": 1.00,
		"ai_think_interval": 1.75,
		"tickets": 200.0,
		"star_reward": 3,
		"accent": Color("#45A8FF"),
	},
	{
		"name": "COMMANDER",
		"subtitle": "Relentless tactical pressure • Aggressive MG traps & grenade breaches",
		"ai_income_mult": 1.24,
		"ai_think_interval": 1.25,
		"tickets": 220.0,
		"star_reward": 5,
		"accent": Color("#FF5757"),
	},
]

const UPGRADES: Array[Dictionary] = [
	{
		"id": &"rifle_drill",
		"name": "Rifleman Marksmanship",
		"desc": "Improves cheap Riflemen fire cadence (+8%) & tightens bolt-action accuracy per level.",
		"max_level": 4,
		"base_cost": 2,
		"cost_step": 2,
		"accent": Color("#8BC9FF"),
	},
	{
		"id": &"quick_tripod",
		"name": "Quick-Tripod MG Crew",
		"desc": "Machine Gunners deploy 14% faster and cover a wider suppression cone per level.",
		"max_level": 4,
		"base_cost": 3,
		"cost_step": 2,
		"accent": Color("#FFD24C"),
	},
	{
		"id": &"he_shells",
		"name": "Heavy Frag Munitions",
		"desc": "Grenadiers gain +6px AOE blast radius, +10% explosive damage & stronger building breach.",
		"max_level": 4,
		"base_cost": 3,
		"cost_step": 2,
		"accent": Color("#FF7940"),
	},
	{
		"id": &"fortify_cover",
		"name": "Fortified Cover Training",
		"desc": "Friendly troops behind Tank Traps, Tank Wrecks & inside Buildings take -6% less extra damage.",
		"max_level": 4,
		"base_cost": 2,
		"cost_step": 2,
		"accent": Color("#3CE389"),
	},
	{
		"id": &"supply_convoy",
		"name": "Supply Convoy Logistics",
		"desc": "Start every battle with +$30 Requisition and +1.2/s extra base supply income per level.",
		"max_level": 4,
		"base_cost": 3,
		"cost_step": 2,
		"accent": Color("#E8C153"),
	},
	{
		"id": &"field_medkits",
		"name": "Field Medkits & Armor",
		"desc": "All Allied troops gain +10% max HP and Field Medics heal +18% faster per level.",
		"max_level": 4,
		"base_cost": 2,
		"cost_step": 2,
		"accent": Color("#42F0B5"),
	},
]

const RANKS: Array[Dictionary] = [
	{"wins": 0, "title": "CORPORAL"},
	{"wins": 1, "title": "SERGEANT"},
	{"wins": 3, "title": "LIEUTENANT"},
	{"wins": 6, "title": "CAPTAIN"},
	{"wins": 10, "title": "MAJOR"},
	{"wins": 16, "title": "COLONEL"},
	{"wins": 25, "title": "FIELD MARSHAL"},
]

# Persistent progression
var command_stars: int = 0
var battles_won: int = 0
var battles_played: int = 0
var total_enemies_ko: int = 0
var total_buildings_occupied: int = 0
var total_grenade_hits: int = 0
var upgrade_levels: Dictionary = {}

# Settings
var difficulty: int = 1
var biome_choice: int = -1 # -1 = Random every match, 0..2 = specific biome
var sound_enabled: bool = true
var sfx_volume: float = 0.80
var particles_enabled: bool = true
var screen_shake_enabled: bool = true
var show_cover_hints: bool = true
var show_mg_arcs: bool = true


func _ready() -> void:
	_init_defaults()
	load_progress()


func _init_defaults() -> void:
	upgrade_levels.clear()
	for u in UPGRADES:
		upgrade_levels[u["id"]] = 0


func get_difficulty_cfg() -> Dictionary:
	return DIFFICULTIES[clampi(difficulty, 0, DIFFICULTIES.size() - 1)]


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
	return int(u["base_cost"]) + lv * int(u["cost_step"])


func can_buy_upgrade(id: StringName) -> bool:
	var u: Dictionary = get_upgrade_def(id)
	if u.is_empty():
		return false
	if get_upgrade_level(id) >= int(u["max_level"]):
		return false
	return command_stars >= get_upgrade_cost(id)


func buy_upgrade(id: StringName) -> bool:
	if not can_buy_upgrade(id):
		return false
	command_stars -= get_upgrade_cost(id)
	upgrade_levels[id] = get_upgrade_level(id) + 1
	save_progress()
	stars_changed.emit(command_stars)
	upgrades_changed.emit()
	return true


func get_rank_title() -> String:
	var title: String = str(RANKS[0]["title"])
	for r in RANKS:
		if battles_won >= int(r["wins"]):
			title = str(r["title"])
	return title


func record_battle_result(victory: bool, enemies_ko: int, buildings_used: int, grenade_hits: int) -> int:
	battles_played += 1
	total_enemies_ko += enemies_ko
	total_buildings_occupied += buildings_used
	total_grenade_hits += grenade_hits

	var diff: Dictionary = get_difficulty_cfg()
	var award: int = int(diff["star_reward"]) if victory else 1
	if victory:
		battles_won += 1
	command_stars += award
	save_progress()
	stars_changed.emit(command_stars)
	stats_changed.emit()
	return award


func set_difficulty(idx: int) -> void:
	difficulty = clampi(idx, 0, DIFFICULTIES.size() - 1)
	save_progress()
	settings_changed.emit()


func set_biome_choice(idx: int) -> void:
	biome_choice = clampi(idx, -1, UnitCatalog.BIOMES.size() - 1)
	save_progress()
	settings_changed.emit()


func toggle_setting(key: StringName) -> void:
	match key:
		&"sound":
			sound_enabled = not sound_enabled
		&"particles":
			particles_enabled = not particles_enabled
		&"screen_shake":
			screen_shake_enabled = not screen_shake_enabled
		&"cover_hints":
			show_cover_hints = not show_cover_hints
		&"mg_arcs":
			show_mg_arcs = not show_mg_arcs
	save_progress()
	settings_changed.emit()


func go_to_battle() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


func go_to_menu() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func reset_all_progress() -> void:
	command_stars = 0
	battles_won = 0
	battles_played = 0
	total_enemies_ko = 0
	total_buildings_occupied = 0
	total_grenade_hits = 0
	_init_defaults()
	save_progress()
	stars_changed.emit(command_stars)
	upgrades_changed.emit()
	stats_changed.emit()
	settings_changed.emit()


func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("career", "command_stars", command_stars)
	cfg.set_value("career", "battles_won", battles_won)
	cfg.set_value("career", "battles_played", battles_played)
	cfg.set_value("career", "total_enemies_ko", total_enemies_ko)
	cfg.set_value("career", "total_buildings_occupied", total_buildings_occupied)
	cfg.set_value("career", "total_grenade_hits", total_grenade_hits)

	for u in UPGRADES:
		var uid: StringName = u["id"]
		cfg.set_value("upgrades", str(uid), get_upgrade_level(uid))

	cfg.set_value("settings", "difficulty", difficulty)
	cfg.set_value("settings", "biome_choice", biome_choice)
	cfg.set_value("settings", "sound_enabled", sound_enabled)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "particles_enabled", particles_enabled)
	cfg.set_value("settings", "screen_shake_enabled", screen_shake_enabled)
	cfg.set_value("settings", "show_cover_hints", show_cover_hints)
	cfg.set_value("settings", "show_mg_arcs", show_mg_arcs)
	cfg.save(SAVE_PATH)


func load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	command_stars = int(cfg.get_value("career", "command_stars", 0))
	battles_won = int(cfg.get_value("career", "battles_won", 0))
	battles_played = int(cfg.get_value("career", "battles_played", 0))
	total_enemies_ko = int(cfg.get_value("career", "total_enemies_ko", 0))
	total_buildings_occupied = int(cfg.get_value("career", "total_buildings_occupied", 0))
	total_grenade_hits = int(cfg.get_value("career", "total_grenade_hits", 0))

	for u in UPGRADES:
		var uid: StringName = u["id"]
		upgrade_levels[uid] = clampi(int(cfg.get_value("upgrades", str(uid), 0)), 0, int(u["max_level"]))

	difficulty = clampi(int(cfg.get_value("settings", "difficulty", 1)), 0, DIFFICULTIES.size() - 1)
	biome_choice = clampi(int(cfg.get_value("settings", "biome_choice", -1)), -1, UnitCatalog.BIOMES.size() - 1)
	sound_enabled = bool(cfg.get_value("settings", "sound_enabled", true))
	sfx_volume = clampf(float(cfg.get_value("settings", "sfx_volume", 0.80)), 0.0, 1.0)
	particles_enabled = bool(cfg.get_value("settings", "particles_enabled", true))
	screen_shake_enabled = bool(cfg.get_value("settings", "screen_shake_enabled", true))
	show_cover_hints = bool(cfg.get_value("settings", "show_cover_hints", true))
	show_mg_arcs = bool(cfg.get_value("settings", "show_mg_arcs", true))
