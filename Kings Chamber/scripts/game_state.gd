extends Node
## Persistent progression, Royal Token wallet, Permanent Vault Buffs, lifetime stats, and settings.

const SAVE_PATH := "user://kings_chamber_save.json"

signal tokens_changed(new_amount: int)
signal upgrades_changed()
signal settings_changed()

var tokens: int = 0
var total_tokens_earned: int = 0
var best_doorway: int = 0
var total_runs: int = 0
var total_unlocks: int = 0
var total_snaps: int = 0
var total_resonances: int = 0

var upgrades: Dictionary = {}

# Settings
var sound_enabled: bool = true
var sfx_volume: float = 0.85
var reduce_shake: bool = false
var fast_rolls: bool = false


func _ready() -> void:
	_init_default_upgrades()
	load_save()


func _init_default_upgrades() -> void:
	for d in GameData.PERMANENT_UPGRADES:
		var uid := String(d["id"])
		if not upgrades.has(uid):
			upgrades[uid] = 0


func get_upgrade_level(upg_id: String) -> int:
	return int(upgrades.get(upg_id, 0))


func can_buy_upgrade(upg_id: String) -> bool:
	var def := GameData.get_upgrade_def(upg_id)
	var lv := get_upgrade_level(upg_id)
	if lv >= int(def["max_level"]):
		return false
	return tokens >= GameData.get_upgrade_cost(upg_id, lv)


func buy_upgrade(upg_id: String) -> bool:
	if not can_buy_upgrade(upg_id):
		return false
	var lv := get_upgrade_level(upg_id)
	var cost := GameData.get_upgrade_cost(upg_id, lv)
	tokens -= cost
	upgrades[upg_id] = lv + 1
	save_game()
	tokens_changed.emit(tokens)
	upgrades_changed.emit()
	return true


func add_tokens(amount: int) -> void:
	if amount <= 0:
		return
	tokens += amount
	total_tokens_earned += amount
	save_game()
	tokens_changed.emit(tokens)


func record_run_result(doorway_reached: int, locks_opened: int, keys_snapped: int, resonances: int) -> void:
	total_runs += 1
	total_unlocks += locks_opened
	total_snaps += keys_snapped
	total_resonances += resonances
	if doorway_reached > best_doorway:
		best_doorway = doorway_reached
	save_game()


# --- Permanent Buff Convenience Getters ---

func get_luck_bonus() -> int:
	return get_upgrade_level("gilded_luck") * 3


func get_starting_keys() -> int:
	return 4 + get_upgrade_level("expanded_keyring")


func get_max_keyring() -> int:
	return 6 + get_upgrade_level("expanded_keyring")


func get_locksmith_tier() -> int:
	return get_upgrade_level("master_locksmith")


func get_starting_cards() -> int:
	return 2 + get_upgrade_level("arcane_hand")


func get_max_hand() -> int:
	return 5 + get_upgrade_level("arcane_hand")


func get_steel_save_chance() -> int:
	return get_upgrade_level("tempered_steel") * 8


func get_token_multiplier() -> float:
	return 1.0 + float(get_upgrade_level("royal_tribute")) * 0.20


func get_auto_reveal_chance() -> int:
	return get_upgrade_level("sovereign_intuition") * 18


func get_retain_chance() -> int:
	return get_upgrade_level("kings_retention") * 12


func get_extra_draft_keys() -> int:
	return get_upgrade_level("vault_spoils")


func get_second_chance_charges() -> int:
	return get_upgrade_level("second_chance")


func get_total_upgrade_ranks() -> int:
	var sum := 0
	for k in upgrades.keys():
		sum += int(upgrades[k])
	return sum


# --- Persistence ---

func save_game() -> void:
	var payload := {
		"version": 1,
		"tokens": tokens,
		"total_tokens_earned": total_tokens_earned,
		"best_doorway": best_doorway,
		"total_runs": total_runs,
		"total_unlocks": total_unlocks,
		"total_snaps": total_snaps,
		"total_resonances": total_resonances,
		"upgrades": upgrades,
		"settings": {
			"sound_enabled": sound_enabled,
			"sfx_volume": sfx_volume,
			"reduce_shake": reduce_shake,
			"fast_rolls": fast_rolls,
		},
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()


func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var txt := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	tokens = int(data.get("tokens", 0))
	total_tokens_earned = int(data.get("total_tokens_earned", 0))
	best_doorway = int(data.get("best_doorway", 0))
	total_runs = int(data.get("total_runs", 0))
	total_unlocks = int(data.get("total_unlocks", 0))
	total_snaps = int(data.get("total_snaps", 0))
	total_resonances = int(data.get("total_resonances", 0))

	if data.has("upgrades") and typeof(data["upgrades"]) == TYPE_DICTIONARY:
		for k in data["upgrades"].keys():
			upgrades[String(k)] = int(data["upgrades"][k])
	_init_default_upgrades()

	if data.has("settings") and typeof(data["settings"]) == TYPE_DICTIONARY:
		var s: Dictionary = data["settings"]
		sound_enabled = bool(s.get("sound_enabled", true))
		sfx_volume = clampf(float(s.get("sfx_volume", 0.85)), 0.0, 1.0)
		reduce_shake = bool(s.get("reduce_shake", false))
		fast_rolls = bool(s.get("fast_rolls", false))


func reset_progress() -> void:
	tokens = 0
	total_tokens_earned = 0
	best_doorway = 0
	total_runs = 0
	total_unlocks = 0
	total_snaps = 0
	total_resonances = 0
	upgrades.clear()
	_init_default_upgrades()
	save_game()
	tokens_changed.emit(tokens)
	upgrades_changed.emit()


func notify_settings_changed() -> void:
	save_game()
	settings_changed.emit()
