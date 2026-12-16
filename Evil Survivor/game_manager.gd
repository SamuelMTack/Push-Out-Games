extends Node

const SAVE_PATH := "user://savegame.dat"
const MAX_LEVELS := 10

# Game state
var current_level: int = 1
var completed_levels: Array = []
var unlocked_levels: Array = [1] # Level 1 is unlocked by default
var coins: int = 0
var purchased_upgrades: Dictionary = {} # Format: {"upgrade_id": level}

# Lifetime stats tracking
var total_enemies_defeated: int = 0
var total_experience_gained: int = 0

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
	save_game()


func add_coins(amount: int) -> void:
	if amount == 0:
		return
	coins = maxi(0, coins + amount)
	coins_updated.emit(coins)


func purchase_upgrade(upgrade_id: String, cost: int) -> bool:
	if coins >= cost:
		coins -= cost
		if upgrade_id not in purchased_upgrades:
			purchased_upgrades[upgrade_id] = 0
		purchased_upgrades[upgrade_id] += 1
		coins_updated.emit(coins)
		save_game()
		return true
	return false


func get_upgrade_level(upgrade_id: String) -> int:
	return int(purchased_upgrades.get(upgrade_id, 0))


func save_game() -> void:
	var save_file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if save_file:
		var save_data := {
			"completed_levels": completed_levels,
			"unlocked_levels": unlocked_levels,
			"total_enemies_defeated": total_enemies_defeated,
			"total_experience_gained": total_experience_gained,
			"coins": coins,
			"purchased_upgrades": purchased_upgrades,
			"selected_character": selected_character,
		}
		save_file.store_var(save_data)
		save_file.close()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var save_file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if save_file == null:
		return
	var save_data: Variant = save_file.get_var()
	save_file.close()
	if typeof(save_data) != TYPE_DICTIONARY:
		return

	var d: Dictionary = save_data
	completed_levels = Array(d.get("completed_levels", []))
	unlocked_levels = Array(d.get("unlocked_levels", [1]))
	if 1 not in unlocked_levels:
		unlocked_levels.append(1)
	total_enemies_defeated = int(d.get("total_enemies_defeated", 0))
	total_experience_gained = int(d.get("total_experience_gained", 0))
	coins = maxi(0, int(d.get("coins", 0)))
	var upg: Variant = d.get("purchased_upgrades", {})
	purchased_upgrades = upg if typeof(upg) == TYPE_DICTIONARY else {}
	var saved_char := String(d.get("selected_character", "knight"))
	if characters.has(saved_char):
		selected_character = saved_char


func reset_progress() -> void:
	current_level = 1
	completed_levels = []
	unlocked_levels = [1]
	total_enemies_defeated = 0
	total_experience_gained = 0
	coins = 0
	purchased_upgrades = {}
	selected_character = "knight"
	coins_updated.emit(coins)
	save_game()
