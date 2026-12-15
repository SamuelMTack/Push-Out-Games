extends Node

signal state_changed

const SAVE_PATH := "user://tech_assembler_save.json"

var credits: int = 0
var device_records: Dictionary = {} # device_id -> { "completed": bool, "stars": int, "best_time": float }
var trace_lab_solved: int = 0
var owned_upgrades: Array[String] = []
var active_mat_theme: String = "esd_teal"
var selected_device_id: String = "brick_3310"
var trace_lab_mode: bool = false
var trace_lab_difficulty: String = "medium"

# Settings
var sfx_volume: float = 0.85
var muted: bool = false
var default_xray_hints: bool = false
var show_pin_labels: bool = true

const MAT_THEMES := {
	"esd_teal": {
		"name": "Classic ESD Teal",
		"cost": 0,
		"base": Color(0.055, 0.135, 0.145, 1.0),
		"minor": Color(0.11, 0.26, 0.28, 0.35),
		"major": Color(0.18, 0.44, 0.46, 0.55),
		"lamp": Color(0.95, 0.88, 0.72, 0.11),
		"accent": Color(0.22, 0.86, 0.78, 1.0),
	},
	"midnight_carbon": {
		"name": "Midnight Carbon",
		"cost": 180,
		"base": Color(0.065, 0.072, 0.095, 1.0),
		"minor": Color(0.16, 0.18, 0.24, 0.34),
		"major": Color(0.32, 0.38, 0.52, 0.52),
		"lamp": Color(0.74, 0.84, 1.0, 0.10),
		"accent": Color(0.45, 0.72, 1.0, 1.0),
	},
	"retro_amber": {
		"name": "Retro Lab Amber",
		"cost": 260,
		"base": Color(0.115, 0.088, 0.052, 1.0),
		"minor": Color(0.28, 0.21, 0.11, 0.34),
		"major": Color(0.55, 0.39, 0.18, 0.50),
		"lamp": Color(1.0, 0.85, 0.55, 0.12),
		"accent": Color(1.0, 0.72, 0.24, 1.0),
	},
	"blueprint_cobalt": {
		"name": "Blueprint Cobalt",
		"cost": 340,
		"base": Color(0.052, 0.102, 0.205, 1.0),
		"minor": Color(0.14, 0.28, 0.52, 0.36),
		"major": Color(0.28, 0.54, 0.88, 0.56),
		"lamp": Color(0.75, 0.90, 1.0, 0.10),
		"accent": Color(0.35, 0.82, 1.0, 1.0),
	},
}

const UPGRADES := {
	"magnetic_calipers": {
		"name": "Magnetic Calipers",
		"desc": "Widens part snap tolerance by +35% on the workbench.",
		"cost": 160,
	},
	"thermal_scanner": {
		"name": "Thermal Trace Scanner",
		"desc": "Unlocks unlimited free PCB Schematic Hints without star penalty.",
		"cost": 240,
	},
	"gold_solder_tip": {
		"name": "Gold-Plated Solder Tip",
		"desc": "Earn +35% bonus Workshop Credits from every completed build and Trace Lab board.",
		"cost": 320,
	},
	"auto_orient_jig": {
		"name": "Precision Orientation Jig",
		"desc": "Displays a subtle rotation alignment arrow when hovering over the right chassis bay.",
		"cost": 220,
	},
}


func _ready() -> void:
	load_save()


func has_upgrade(upgrade_id: String) -> bool:
	return upgrade_id in owned_upgrades


func has_mat_theme(theme_id: String) -> bool:
	if theme_id == "esd_teal":
		return true
	return ("theme_" + theme_id) in owned_upgrades


func buy_upgrade(upgrade_id: String) -> bool:
	if has_upgrade(upgrade_id) or not UPGRADES.has(upgrade_id):
		return false
	var cost: int = int(UPGRADES[upgrade_id]["cost"])
	if credits < cost:
		return false
	credits -= cost
	owned_upgrades.append(upgrade_id)
	save_game()
	state_changed.emit()
	return true


func buy_or_equip_theme(theme_id: String) -> bool:
	if not MAT_THEMES.has(theme_id):
		return false
	if has_mat_theme(theme_id):
		active_mat_theme = theme_id
		save_game()
		state_changed.emit()
		return true
	var cost: int = int(MAT_THEMES[theme_id]["cost"])
	if credits < cost:
		return false
	credits -= cost
	owned_upgrades.append("theme_" + theme_id)
	active_mat_theme = theme_id
	save_game()
	state_changed.emit()
	return true


func get_active_theme() -> Dictionary:
	return MAT_THEMES.get(active_mat_theme, MAT_THEMES["esd_teal"])


func record_device_completion(device_id: String, stars: int, elapsed: float, base_reward: int) -> int:
	var prev: Dictionary = device_records.get(device_id, {})
	var first_clear: bool = not bool(prev.get("completed", false))
	var prev_stars: int = int(prev.get("stars", 0))
	var prev_best: float = float(prev.get("best_time", 99999.0))

	device_records[device_id] = {
		"completed": true,
		"stars": maxi(prev_stars, stars),
		"best_time": minf(prev_best, elapsed),
	}

	var reward: int = base_reward if first_clear else int(round(base_reward * 0.45))
	reward += stars * 20
	if has_upgrade("gold_solder_tip"):
		reward = int(round(reward * 1.35))
	credits += reward
	save_game()
	state_changed.emit()
	return reward


func record_trace_lab_win(difficulty: String) -> int:
	trace_lab_solved += 1
	var base := 45
	match difficulty:
		"easy":
			base = 35
		"medium":
			base = 55
		"hard":
			base = 85
		"expert":
			base = 120
	if has_upgrade("gold_solder_tip"):
		base = int(round(base * 1.35))
	credits += base
	save_game()
	state_changed.emit()
	return base


func get_total_stars() -> int:
	var total := 0
	for rec in device_records.values():
		total += int(rec.get("stars", 0))
	return total


func get_completed_count() -> int:
	var total := 0
	for rec in device_records.values():
		if bool(rec.get("completed", false)):
			total += 1
	return total


func get_device_record(device_id: String) -> Dictionary:
	return device_records.get(device_id, {"completed": false, "stars": 0, "best_time": 0.0})


func is_device_unlocked(index: int, all_ids: Array[String]) -> bool:
	if index <= 1:
		return true
	# Unlock linearly after previous device, OR if player has cleared at least (index - 1) devices
	var prev_id: String = all_ids[index - 1]
	if bool(get_device_record(prev_id).get("completed", false)):
		return true
	return get_completed_count() >= index - 1


func get_technician_rank() -> String:
	var stars := get_total_stars() + int(trace_lab_solved / 2)
	if stars >= 18:
		return "Master Micro-Architect"
	elif stars >= 13:
		return "Lead PCB Engineer"
	elif stars >= 8:
		return "Senior Bench Tech"
	elif stars >= 4:
		return "Circuit Specialist"
	elif stars >= 1:
		return "Junior Assembler"
	return "Apprentice Tinkerer"


func reset_progress() -> void:
	credits = 0
	device_records.clear()
	trace_lab_solved = 0
	owned_upgrades.clear()
	active_mat_theme = "esd_teal"
	save_game()
	state_changed.emit()


func save_game() -> void:
	var data := {
		"credits": credits,
		"device_records": device_records,
		"trace_lab_solved": trace_lab_solved,
		"owned_upgrades": owned_upgrades,
		"active_mat_theme": active_mat_theme,
		"sfx_volume": sfx_volume,
		"muted": muted,
		"default_xray_hints": default_xray_hints,
		"show_pin_labels": show_pin_labels,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))
		file.close()


func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	credits = int(data.get("credits", 0))
	if typeof(data.get("device_records")) == TYPE_DICTIONARY:
		device_records = data["device_records"]
	trace_lab_solved = int(data.get("trace_lab_solved", 0))
	owned_upgrades.clear()
	if typeof(data.get("owned_upgrades")) == TYPE_ARRAY:
		for item in data["owned_upgrades"]:
			owned_upgrades.append(str(item))
	active_mat_theme = str(data.get("active_mat_theme", "esd_teal"))
	if not MAT_THEMES.has(active_mat_theme):
		active_mat_theme = "esd_teal"
	sfx_volume = clampf(float(data.get("sfx_volume", 0.85)), 0.0, 1.0)
	muted = bool(data.get("muted", false))
	default_xray_hints = bool(data.get("default_xray_hints", false))
	show_pin_labels = bool(data.get("show_pin_labels", true))
