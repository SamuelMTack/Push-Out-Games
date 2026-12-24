extends Node
## Persistent Game Progression & Steam Cloud-Ready JSON Save Manager for Evil Survivor.
## Automatically migrates legacy savegame.dat saves into versioned JSON (user://evil_survivor_save.json)
## and evaluates all 15 Steam-ready Achievements via SteamManager.

const SAVE_PATH := "user://evil_survivor_save.json"
const LEGACY_SAVE_PATH := "user://savegame.dat"
const MAX_LEVELS := 10

# Game state
var current_level: int = 1
var completed_levels: Array = []
var unlocked_levels: Array = [1] # Stage 1 is unlocked by default
var coins: int = 0
var purchased_upgrades: Dictionary = {} # Format: {"upgrade_id": level}

# Lifetime stats & meta-progression
var total_enemies_defeated: int = 0
var total_experience_gained: int = 0
var total_coins_earned: int = 0
var total_bosses_defeated: int = 0
var total_evolutions: int = 0
var heroes_played: Array = []
var unlocked_achievements: Dictionary = {}

# Stage metadata for all 10 stages
var level_names: Dictionary = {
	1: "Cursed Clearing",
	2: "Moonlit Woods",
	3: "Ashen Ruins",
	4: "Blood Marsh",
	5: "Bone Catacombs",
	6: "Obsidian Keep",
	7: "Blighted Wastes",
	8: "Abyssal Sanctum",
	9: "Crimson Citadel",
	10: "Throne of Night",
}

# Character Selection
var selected_character: String = "knight"
var characters: Dictionary = {
	"knight": {
		"name": "Knight",
		"description": "Balanced stats and heavy blade sweeps. Starts with Sword.",
		"weapon": "res://weapons/Sword.tscn",
		"sprite": "res://Assets/Sprite Assets/crawl-tiles Oct-5-2010/crawl-tiles Oct-5-2010/dc-mon/angel.png",
		"stats": {"max_health": 120.0, "speed": 200.0, "might": 1.0, "cooldown_mult": 1.0}
	},
	"mage": {
		"name": "Mage",
		"description": "High arcane damage and faster casts, lower health. Starts with Wand.",
		"weapon": "res://weapons/Wand.tscn",
		"sprite": "res://Assets/Sprite Assets/crawl-tiles Oct-5-2010/crawl-tiles Oct-5-2010/dc-mon/wizard.png",
		"stats": {"max_health": 85.0, "speed": 195.0, "might": 1.3, "cooldown_mult": 0.9}
	},
	"ranger": {
		"name": "Ranger",
		"description": "Swift movement and piercing throws. Starts with Boomerang.",
		"weapon": "res://weapons/Boomerang.tscn",
		"sprite": "res://Assets/Sprite Assets/crawl-tiles Oct-5-2010/crawl-tiles Oct-5-2010/dc-mon/deep_elf_master_archer.png",
		"stats": {"max_health": 95.0, "speed": 235.0, "might": 0.95, "cooldown_mult": 0.95}
	}
}

signal coins_updated(new_amount: int)


func _ready() -> void:
	load_game()
	var sm := get_node_or_null("/root/SteamManager")
	if sm != null:
		sm.call_deferred("sync_all_to_steam")


func get_level_name(level: int) -> String:
	return String(level_names.get(level, "Stage %d" % level))


func unlock_level(level: int) -> void:
	if level >= 1 and level <= MAX_LEVELS and level not in unlocked_levels:
		unlocked_levels.append(level)
		unlocked_levels.sort()
		save_game()


func complete_level(level: int) -> void:
	if level >= 1 and level <= MAX_LEVELS and level not in completed_levels:
		completed_levels.append(level)
		completed_levels.sort()
	if level < MAX_LEVELS:
		unlock_level(level + 1)
	if level >= 1:
		_unlock_ach("ACH_STAGE_1")
	if level >= 5:
		_unlock_ach("ACH_STAGE_5")
	if level >= 10:
		_unlock_ach("ACH_STAGE_10")
	save_game()


func add_coins(amount: int) -> void:
	if amount == 0:
		return
	coins = maxi(0, coins + amount)
	if amount > 0:
		total_coins_earned += amount
		if total_coins_earned >= 1000:
			_unlock_ach("ACH_HOARDER_1000")
	coins_updated.emit(coins)


func purchase_upgrade(upgrade_id: String, cost: int, max_level: int = -1) -> bool:
	if coins >= cost:
		coins -= cost
		if upgrade_id not in purchased_upgrades:
			purchased_upgrades[upgrade_id] = 0
		purchased_upgrades[upgrade_id] = int(purchased_upgrades[upgrade_id]) + 1
		if max_level > 0 and int(purchased_upgrades[upgrade_id]) >= max_level:
			_unlock_ach("ACH_MAX_UPGRADE")
		coins_updated.emit(coins)
		save_game()
		return true
	return false


func get_upgrade_level(upgrade_id: String) -> int:
	return int(purchased_upgrades.get(upgrade_id, 0))


# ==============================================================================
# ACHIEVEMENT & LIFETIME STAT HOOKS
# ==============================================================================

func _unlock_ach(ach_id: String) -> void:
	var sm := get_node_or_null("/root/SteamManager")
	if sm != null:
		sm.unlock_achievement(ach_id)


func record_hero_played(char_id: String) -> void:
	if not characters.has(char_id):
		return
	if char_id not in heroes_played:
		heroes_played.append(char_id)
		save_game()
	if heroes_played.size() >= characters.size():
		_unlock_ach("ACH_ALL_HEROES")


func record_enemy_kill(run_kills: int) -> void:
	var est_total: int = total_enemies_defeated + run_kills
	if est_total >= 1:
		_unlock_ach("ACH_FIRST_BLOOD")
	if est_total >= 100:
		_unlock_ach("ACH_SLAY_100")
	if est_total >= 1000:
		_unlock_ach("ACH_SLAY_1000")
	if est_total >= 5000:
		_unlock_ach("ACH_SLAY_5000")


func record_boss_defeat() -> void:
	total_bosses_defeated += 1
	_unlock_ach("ACH_BOSS_SLAYER")
	save_game()


func record_evolution() -> void:
	total_evolutions += 1
	_unlock_ach("ACH_EVOLVE_1")
	save_game()


func record_run_level(lvl: int) -> void:
	if lvl >= 20:
		_unlock_ach("ACH_LEVEL_20")


func record_run_time(sec: float) -> void:
	if sec >= 600.0:
		_unlock_ach("ACH_SURVIVOR_10M")


func record_weapon_count(cnt: int) -> void:
	if cnt >= 4:
		_unlock_ach("ACH_FULL_ARSENAL")


# ==============================================================================
# STEAM CLOUD-READY VERSIONED JSON SAVE & LEGACY MIGRATION
# ==============================================================================

func save_game() -> void:
	var payload := {
		"version": 2,
		"completed_levels": completed_levels,
		"unlocked_levels": unlocked_levels,
		"total_enemies_defeated": total_enemies_defeated,
		"total_experience_gained": total_experience_gained,
		"total_coins_earned": total_coins_earned,
		"total_bosses_defeated": total_bosses_defeated,
		"total_evolutions": total_evolutions,
		"heroes_played": heroes_played,
		"coins": coins,
		"purchased_upgrades": purchased_upgrades,
		"selected_character": selected_character,
		"unlocked_achievements": unlocked_achievements,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()


func load_game() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f != null:
			var txt := f.get_as_text()
			f.close()
			var parsed: Variant = JSON.parse_string(txt)
			if typeof(parsed) == TYPE_DICTIONARY:
				_apply_save_dict(parsed)
				return

	# Automatic one-time migration from legacy binary savegame.dat
	if FileAccess.file_exists(LEGACY_SAVE_PATH):
		var lf := FileAccess.open(LEGACY_SAVE_PATH, FileAccess.READ)
		if lf != null:
			var legacy_data: Variant = lf.get_var(false)
			lf.close()
			if typeof(legacy_data) == TYPE_DICTIONARY:
				_apply_save_dict(legacy_data)
				save_game()


func _apply_save_dict(d: Dictionary) -> void:
	completed_levels = []
	for lvl in Array(d.get("completed_levels", [])):
		var n := int(lvl)
		if n >= 1 and n <= MAX_LEVELS and n not in completed_levels:
			completed_levels.append(n)
	completed_levels.sort()

	unlocked_levels = [1]
	for lvl in Array(d.get("unlocked_levels", [1])):
		var n := int(lvl)
		if n >= 1 and n <= MAX_LEVELS and n not in unlocked_levels:
			unlocked_levels.append(n)
	unlocked_levels.sort()

	total_enemies_defeated = maxi(0, int(d.get("total_enemies_defeated", 0)))
	total_experience_gained = maxi(0, int(d.get("total_experience_gained", 0)))
	coins = maxi(0, int(d.get("coins", 0)))
	total_coins_earned = maxi(coins, int(d.get("total_coins_earned", coins)))
	total_bosses_defeated = maxi(0, int(d.get("total_bosses_defeated", 0)))
	total_evolutions = maxi(0, int(d.get("total_evolutions", 0)))

	heroes_played = []
	for h in Array(d.get("heroes_played", [])):
		var hid := String(h)
		if characters.has(hid) and hid not in heroes_played:
			heroes_played.append(hid)

	purchased_upgrades = {}
	var upg: Variant = d.get("purchased_upgrades", {})
	if typeof(upg) == TYPE_DICTIONARY:
		for k in (upg as Dictionary).keys():
			purchased_upgrades[String(k)] = maxi(0, int((upg as Dictionary)[k]))

	unlocked_achievements = {}
	var achs: Variant = d.get("unlocked_achievements", {})
	if typeof(achs) == TYPE_DICTIONARY:
		for k in (achs as Dictionary).keys():
			if bool((achs as Dictionary)[k]):
				unlocked_achievements[String(k)] = true

	var saved_char := String(d.get("selected_character", "knight"))
	if characters.has(saved_char):
		selected_character = saved_char


func reset_progress() -> void:
	current_level = 1
	completed_levels = []
	unlocked_levels = [1]
	total_enemies_defeated = 0
	total_experience_gained = 0
	total_coins_earned = 0
	total_bosses_defeated = 0
	total_evolutions = 0
	heroes_played = []
	coins = 0
	purchased_upgrades = {}
	selected_character = "knight"
	unlocked_achievements = {}
	coins_updated.emit(coins)
	save_game()
