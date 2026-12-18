extends Node
## Autoload GameState singleton for D-Ark Knight Chronicles 3.
## Drives all 12 disciplines (Lv 1-100), Proficiency Ranks (I-X), 6 Monster Realms,
## 4 Multi-Wave Gauntlet Dungeons, Treasure Chests, 10 Collectible Companions, 20 Achievements,
## D-Ark Ascension prestige blessings, Active Clicker + [D] Keystrike engine, live XP/hr & DPS,
## offline idle progression, JSON auto-save, music/audio settings, and 4K UHD display scaling.

const SAVE_PATH := "user://dark_knight_chronicles_3_save.json"
const BASE_VIEWPORT_SIZE := Vector2i(1280, 720)
const MIN_WINDOW_SIZE := Vector2i(960, 540)
const MAX_SUPPORTED_RESOLUTION := Vector2i(3840, 2160)
const MIN_UI_SCALE := 0.75
const MAX_UI_SCALE := 1.15
const MAX_OFFLINE_SECONDS := 43200.0  # 12 hours
const AUTOSAVE_INTERVAL := 20.0
const ASCENSION_MIN_TOTAL_LEVEL := 60

enum DisplayMode {
	WINDOWED = 0,
	BORDERLESS_FULLSCREEN = 1,
	EXCLUSIVE_FULLSCREEN = 2,
}

const RESOLUTION_PRESETS := [
	{"label": "1280 × 720  (HD 720p)", "size": Vector2i(1280, 720)},
	{"label": "1600 × 900  (HD+ 900p)", "size": Vector2i(1600, 900)},
	{"label": "1920 × 1080  (Full HD 1080p)", "size": Vector2i(1920, 1080)},
	{"label": "2560 × 1440  (QHD 1440p)", "size": Vector2i(2560, 1440)},
	{"label": "3440 × 1440  (UWQHD 21:9)", "size": Vector2i(3440, 1440)},
	{"label": "3840 × 2160  (4K UHD)", "size": Vector2i(3840, 2160)},
]

signal state_changed()
signal bank_changed()
signal equipment_changed()
signal skill_level_up(skill_id: String, new_level: int)
signal action_completed(skill_id: String, action_id: String, payload: Dictionary)
signal click_pulse(payload: Dictionary)
signal combat_tick(payload: Dictionary)
signal combat_log_entry(text: String, color: Color)
signal toast_requested(text: String, color: Color)
signal rare_drop_banner(text: String, color: Color)
signal display_changed()
signal settings_changed()

# Core Knight State
var hero_name: String = "D-Ark Knight"
var gold: int = 100
var skills_xp: Dictionary = {}
var proficiency_xp: Dictionary = {}
var bank: Dictionary = {}
var equipment: Dictionary = {}
var equipped_food_id: String = "ration_minnow"
var active_potion_id: String = ""
var active_potion_charges: int = 0
var upgrades: Dictionary = {}
var combat_style: String = "knightly"  # focused, fierce, guarded, knightly

# Active Non-Combat Skill State
var active_skill_id: String = ""
var active_action_id: String = ""
var skill_progress: float = 0.0
var skill_duration: float = 2.3

# Active Combat & Multi-Wave Dungeon State
var in_combat: bool = false
var in_dungeon: bool = false
var active_dungeon_id: String = ""
var dungeon_wave_index: int = 0
var combat_zone_id: String = "outskirts"
var combat_monster_id: String = "bog_ooze"
var player_hp: int = 100
var monster_hp: int = 55
var monster_max_hp: int = 55
var player_attack_timer: float = 0.0
var monster_attack_timer: float = 0.0
var monster_respawn_timer: float = 0.0
var combat_log: Array[Dictionary] = []

# Active Clicker & Infamous [D] Key Engine
var d_chain: int = 0
var best_d_chain: int = 0
var d_chain_timer: float = 0.0
var overdrive_charge: float = 0.0
var _click_timestamps_ms: Array[int] = []
var _phantom_d_accum: float = 0.0

# Meta-Progression (Persists Across D-Ark Ascensions!)
var unlocked_companions: Dictionary = {}
var active_companion_id: String = ""
var unlocked_achievements: Dictionary = {}
var claimed_achievements: Dictionary = {}
var ascension_count: int = 0
var astral_crowns: int = 0
var ascension_blessings: Dictionary = {}

# Lifetime Chronicle Stats
var total_clicks: int = 0
var total_d_presses: int = 0
var monsters_slain: int = 0
var dungeons_cleared: int = 0
var chests_opened: int = 0
var actions_completed: int = 0
var total_gold_earned: int = 0
var overdrives_triggered: int = 0

# Live Rolling 60s Analytics
var _xp_events: Array[Dictionary] = []
var _dmg_events: Array[Dictionary] = []

# Runtime & Save State
var is_in_game_world: bool = false
var has_existing_save: bool = false
var pending_offline_report: Dictionary = {}
var _autosave_timer: float = 0.0

# Display & Audio Settings
var display_mode: int = DisplayMode.WINDOWED
var resolution_size: Vector2i = BASE_VIEWPORT_SIZE
var ui_scale: float = 1.0
var sound_enabled: bool = true
var sfx_volume: float = 0.85
var music_enabled: bool = true
var music_volume: float = 0.65
var music_mode: String = "auto"
var reduce_shake: bool = false
var _has_saved_display_settings: bool = false


func _ready() -> void:
	randomize()
	_init_fresh_character(true)
	has_existing_save = FileAccess.file_exists(SAVE_PATH)
	if has_existing_save:
		load_save()
	call_deferred("apply_display_settings", _has_saved_display_settings)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if is_in_game_world or has_existing_save:
			save_game()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var is_f11: bool = event.keycode == KEY_F11
		var is_alt_enter: bool = (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER) and event.alt_pressed
		if is_f11 or is_alt_enter:
			toggle_fullscreen()
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()


func _init_fresh_character(clear_meta: bool = true) -> void:
	if clear_meta:
		unlocked_companions.clear()
		active_companion_id = ""
		unlocked_achievements.clear()
		claimed_achievements.clear()
		ascension_count = 0
		astral_crowns = 0
		ascension_blessings.clear()
		for b in GameData.ASCENSION_BLESSINGS:
			ascension_blessings[String(b["id"])] = 0
		total_clicks = 0
		total_d_presses = 0
		best_d_chain = 0
		monsters_slain = 0
		dungeons_cleared = 0
		chests_opened = 0
		actions_completed = 0
		total_gold_earned = 0
		overdrives_triggered = 0

	var inherit_rank: int = get_blessing_level("asc_starter")
	gold = 100 + inherit_rank * 1500
	skills_xp.clear()
	for sid in GameData.SKILLS.keys():
		skills_xp[sid] = 0.0
	proficiency_xp.clear()

	bank = {
		"ration_minnow": 8 + inherit_rank * 12,
	}
	equipment.clear()
	for slot in GameData.EQUIP_SLOTS:
		equipment[slot] = ""
	if inherit_rank >= 1:
		equipment["blade"] = "bronze_blade"
		equipment["cuirass"] = "bronze_cuirass"
	if inherit_rank >= 2:
		bank["tonic_quicksilver"] = 3
		bank["tonic_berserker"] = 3
	if inherit_rank >= 3:
		equipment["glyph"] = "glyph_spark"
		bank["chest_ashen"] = 1

	equipped_food_id = "ration_minnow"
	active_potion_id = ""
	active_potion_charges = 0
	upgrades.clear()
	for u in GameData.SHOP_UPGRADES:
		upgrades[String(u["id"])] = 0
	combat_style = "knightly"

	active_skill_id = ""
	active_action_id = ""
	skill_progress = 0.0
	skill_duration = 2.3

	in_combat = false
	in_dungeon = false
	active_dungeon_id = ""
	dungeon_wave_index = 0
	combat_zone_id = "outskirts"
	combat_monster_id = "bog_ooze"
	player_hp = get_max_hp()
	monster_hp = 55
	monster_max_hp = 55
	player_attack_timer = 0.0
	monster_attack_timer = 0.0
	monster_respawn_timer = 0.0
	combat_log.clear()

	d_chain = 0
	d_chain_timer = 0.0
	overdrive_charge = 0.0
	_click_timestamps_ms.clear()
	_xp_events.clear()
	_dmg_events.clear()
	_phantom_d_accum = 0.0
	pending_offline_report.clear()


func start_new_character() -> void:
	_init_fresh_character(true)
	has_existing_save = true
	save_game()
	state_changed.emit()
	bank_changed.emit()
	equipment_changed.emit()


# ==============================================================================
# MAIN IDLE SIMULATION TICK
# ==============================================================================

func _process(delta: float) -> void:
	if not is_in_game_world:
		return

	_autosave_timer += delta
	if _autosave_timer >= AUTOSAVE_INTERVAL:
		_autosave_timer = 0.0
		save_game()

	if d_chain > 0:
		d_chain_timer -= delta
		if d_chain_timer <= 0.0:
			d_chain = maxi(0, d_chain - 2)
			d_chain_timer = 0.25 if d_chain > 0 else 0.0

	var squire_rank: int = get_upgrade_level("phantom_d_tapper")
	if squire_rank > 0 and (in_combat or not active_skill_id.is_empty()):
		_phantom_d_accum += delta * (float(squire_rank) * 0.6)
		if _phantom_d_accum >= 1.0:
			_phantom_d_accum -= 1.0
			trigger_active_click(true, true)

	if not active_skill_id.is_empty() and not active_action_id.is_empty():
		_tick_active_skill(delta)

	if in_combat:
		_tick_combat(delta)
	else:
		var max_hp: int = get_max_hp()
		if player_hp < max_hp:
			var regen: float = maxf(2.0, float(max_hp) * 0.08) * delta
			player_hp = mini(max_hp, player_hp + int(ceil(regen)))


func _tick_active_skill(delta: float) -> void:
	var action: Dictionary = GameData.get_action(active_skill_id, active_action_id)
	if action.is_empty():
		stop_skill()
		return
	if not has_inputs_for_action(action):
		var out_name: String = String(action["name"])
		stop_skill()
		toast_requested.emit("Out of materials for %s!" % out_name, Color("#F59842"))
		return

	skill_duration = get_action_duration(active_skill_id, action)
	skill_progress += delta
	while skill_progress >= skill_duration:
		skill_progress -= skill_duration
		_complete_skill_action(active_skill_id, action, false)
		if active_skill_id.is_empty():
			break
		if not has_inputs_for_action(action):
			stop_skill()
			toast_requested.emit("Out of materials for %s!" % String(action["name"]), Color("#F59842"))
			break
		skill_duration = get_action_duration(active_skill_id, action)


func _tick_combat(delta: float) -> void:
	var mon: Dictionary = get_active_monster_def()
	if mon.is_empty():
		stop_combat()
		return

	if monster_respawn_timer > 0.0:
		monster_respawn_timer -= delta
		if monster_respawn_timer <= 0.0:
			monster_respawn_timer = 0.0
			mon = get_active_monster_def()
			monster_max_hp = int(mon.get("hp", 55))
			monster_hp = monster_max_hp
			monster_attack_timer = 0.0
			combat_tick.emit({"type": "respawn", "monster_id": String(mon.get("id", ""))})
		return

	var p_interval: float = get_player_attack_interval()
	player_attack_timer += delta
	if player_attack_timer >= p_interval:
		player_attack_timer -= p_interval
		_perform_player_auto_attack(mon)
		if monster_hp <= 0:
			return

	var m_interval: float = float(mon["interval"])
	monster_attack_timer += delta
	if monster_attack_timer >= m_interval:
		monster_attack_timer -= m_interval
		_perform_monster_attack(mon)


# ==============================================================================
# ACTIVE CLICKER & INFAMOUS [D] KEYSTRIKE ENGINE
# ==============================================================================

func get_d_chain_max_bonus() -> float:
	return 0.50 + float(get_upgrade_level("d_overclock")) * 0.15


func get_d_chain_multiplier() -> float:
	var bonus: float = minf(float(d_chain) * 0.02, get_d_chain_max_bonus())
	return 1.0 + bonus


func get_click_skill_surge_fraction() -> float:
	var base: float = 0.22 + float(get_upgrade_level("heavy_finger")) * 0.06
	base *= (1.0 + float(get_blessing_level("asc_dkey")) * 0.35)
	if active_potion_id == "tonic_dsurge" and active_potion_charges > 0:
		base *= (1.0 + float(GameData.get_item(active_potion_id).get("potency", 0.55)))
	return clampf(base * get_d_chain_multiplier(), 0.15, 3.0)


func get_click_combat_damage() -> int:
	var might_lvl: int = get_skill_level("might")
	var eq_stats: Dictionary = get_equipment_stats()
	var base: float = 4.0 + float(might_lvl) * 1.25 + float(eq_stats["click_bonus"]) * 0.60 + float(eq_stats["str"]) * 0.25
	var mult: float = 1.0 + float(get_upgrade_level("heavy_finger")) * 0.20 + float(get_blessing_level("asc_dkey")) * 0.35
	if has_companion("pet_miniknight"):
		mult += 0.25
	if active_potion_id == "tonic_dsurge" and active_potion_charges > 0:
		mult += float(GameData.get_item(active_potion_id).get("potency", 0.55))
	if active_potion_id == "tonic_berserker" and active_potion_charges > 0:
		mult += float(GameData.get_item(active_potion_id).get("potency", 0.25))
	return maxi(2, int(round(base * mult * get_d_chain_multiplier())))


func get_recent_cps() -> float:
	var now: int = Time.get_ticks_msec()
	while not _click_timestamps_ms.is_empty() and (now - _click_timestamps_ms[0]) > 2000:
		_click_timestamps_ms.remove_at(0)
	return float(_click_timestamps_ms.size()) * 0.5


func get_live_xp_per_hour() -> float:
	var now: int = Time.get_ticks_msec()
	while not _xp_events.is_empty() and (now - int(_xp_events[0]["t"])) > 60000:
		_xp_events.remove_at(0)
	if _xp_events.is_empty():
		return 0.0
	var sum_xp: float = 0.0
	for e in _xp_events:
		sum_xp += float(e["v"])
	var span_s: float = clampf(float(now - int(_xp_events[0]["t"])) * 0.001, 5.0, 60.0)
	return (sum_xp / span_s) * 3600.0


func get_live_dps() -> float:
	var now: int = Time.get_ticks_msec()
	while not _dmg_events.is_empty() and (now - int(_dmg_events[0]["t"])) > 15000:
		_dmg_events.remove_at(0)
	if _dmg_events.is_empty():
		return 0.0
	var sum_d: float = 0.0
	for e in _dmg_events:
		sum_d += float(e["v"])
	var span_s: float = clampf(float(now - int(_dmg_events[0]["t"])) * 0.001, 2.0, 15.0)
	return sum_d / span_s


func _record_dmg(amount: float) -> void:
	_dmg_events.append({"t": Time.get_ticks_msec(), "v": amount})
	while _dmg_events.size() > 120:
		_dmg_events.remove_at(0)


func trigger_active_click(from_d_key: bool = false, is_phantom: bool = false) -> Dictionary:
	var now_ms: int = Time.get_ticks_msec()
	_click_timestamps_ms.append(now_ms)
	while _click_timestamps_ms.size() > 80:
		_click_timestamps_ms.remove_at(0)

	total_clicks += 1
	if from_d_key:
		total_d_presses += 1

	var decay_window: float = 2.4 + float(get_upgrade_level("d_overclock")) * 0.28
	d_chain = mini(d_chain + 1, 999)
	if d_chain > best_d_chain:
		best_d_chain = d_chain
	d_chain_timer = decay_window

	var eq: Dictionary = get_equipment_stats()
	var charge_mult: float = 1.0 + float(get_upgrade_level("d_overdrive_core")) * 0.20 + float(eq["overdrive_mult"]) + (0.25 if has_companion("pet_miniknight") else 0.0)
	if active_potion_id == "tonic_ark_overdrive" and active_potion_charges > 0:
		charge_mult *= 1.75
	overdrive_charge = minf(100.0, overdrive_charge + 5.5 * charge_mult)
	var is_overdrive: bool = overdrive_charge >= 100.0

	var result: Dictionary = {
		"from_d_key": from_d_key,
		"is_phantom": is_phantom,
		"is_overdrive": is_overdrive,
		"chain": d_chain,
		"mode": "idle",
		"value": 0,
		"label": "",
	}

	if not is_phantom and active_potion_id == "tonic_dsurge" and active_potion_charges > 0:
		_consume_potion_charge()

	if in_combat:
		var mon: Dictionary = get_active_monster_def()
		if not mon.is_empty() and monster_respawn_timer <= 0.0 and monster_hp > 0:
			var dmg: int = get_click_combat_damage()
			if is_overdrive:
				overdrive_charge = 0.0
				overdrives_triggered += 1
				var od_mult: float = 3.5 + float(get_upgrade_level("d_overdrive_core")) * 0.5 + float(get_blessing_level("asc_dkey")) * 0.35
				dmg = int(round(float(dmg) * od_mult))
				result["label"] = "D-ARK OVERDRIVE %d!" % dmg
				_append_combat_log("⚡ D-ARK OVERDRIVE smites %s for %d damage!" % [String(mon["name"]), dmg], Color("#FFD652"))
				SfxPlayer.play_overdrive()
				# Sanguine / Eclipse Overdrive Lifesteal!
				if float(eq["od_heal"]) > 0.0:
					var h_amt: int = maxi(5, int(round(float(get_max_hp()) * float(eq["od_heal"]))))
					player_hp = mini(get_max_hp(), player_hp + h_amt)
					combat_tick.emit({"type": "heal", "amount": h_amt})
				_try_roll_companion("clicker", 0.04)
			else:
				var crit_chance: float = 0.12 + float(eq["crit_bonus"]) + (0.20 if active_potion_id == "tonic_ark_overdrive" and active_potion_charges > 0 else 0.0)
				if randf() < crit_chance:
					dmg = int(round(float(dmg) * 1.65))
					result["is_crit"] = true
					result["label"] = "CRIT %d!" % dmg
				else:
					result["label"] = "%d" % dmg
				if not is_phantom:
					SfxPlayer.play_d_click(from_d_key, true)

			player_attack_timer = minf(get_player_attack_interval() * 0.98, player_attack_timer + 0.10)
			monster_hp = maxi(0, monster_hp - dmg)
			_record_dmg(float(dmg))
			result["mode"] = "combat"
			result["value"] = dmg

			var click_xp: float = maxf(1.0, float(dmg) * 0.34)
			_add_skill_xp("might", click_xp * 0.75)
			_add_skill_xp("vitality", click_xp * 0.25)

			combat_tick.emit({
				"type": "player_click_hit",
				"damage": dmg,
				"is_overdrive": is_overdrive,
				"is_crit": bool(result.get("is_crit", false)),
				"from_d_key": from_d_key,
			})
			if monster_hp <= 0:
				_handle_monster_defeated(mon)
		else:
			if not is_phantom:
				SfxPlayer.play_d_click(from_d_key, false)
			result["mode"] = "respawn_wait"
			result["label"] = "READY!"

	elif not active_skill_id.is_empty() and not active_action_id.is_empty():
		var action: Dictionary = GameData.get_action(active_skill_id, active_action_id)
		if not action.is_empty() and has_inputs_for_action(action):
			result["mode"] = "skill"
			if is_overdrive:
				overdrive_charge = 0.0
				overdrives_triggered += 1
				var completed_burst: int = 0
				for _k in range(3):
					if has_inputs_for_action(action):
						_complete_skill_action(active_skill_id, action, true)
						completed_burst += 1
				result["value"] = completed_burst
				result["label"] = "D-ARK OVERDRIVE ×%d!" % completed_burst
				SfxPlayer.play_overdrive()
				_try_roll_companion("clicker", 0.04)
			else:
				var dur: float = get_action_duration(active_skill_id, action)
				var surge: float = dur * get_click_skill_surge_fraction()
				skill_progress += surge
				var pct: int = int(round((surge / maxf(0.05, dur)) * 100.0))
				result["value"] = pct
				result["label"] = "+%d%% SURGE" % pct
				if not is_phantom:
					SfxPlayer.play_d_click(from_d_key, false)
				while skill_progress >= dur:
					skill_progress -= dur
					_complete_skill_action(active_skill_id, action, false)
					if active_skill_id.is_empty() or not has_inputs_for_action(action):
						break
					dur = get_action_duration(active_skill_id, action)
		else:
			if not is_phantom:
				SfxPlayer.play_error()
	else:
		var tap_gold: int = maxi(1, int(round((1.0 + float(get_total_level()) * 0.09) * (1.0 + float(get_upgrade_level("heavy_finger")) * 0.25) * _get_gold_multiplier() * get_d_chain_multiplier())))
		if is_overdrive:
			overdrive_charge = 0.0
			overdrives_triggered += 1
			tap_gold *= 8
			result["label"] = "D-ARK COIN BURST +%dc!" % tap_gold
			SfxPlayer.play_overdrive()
			_try_roll_companion("clicker", 0.03)
		else:
			result["label"] = "+%dc" % tap_gold
			if not is_phantom:
				SfxPlayer.play_d_click(from_d_key, false)
		add_gold(tap_gold)
		result["mode"] = "gold_tap"
		result["value"] = tap_gold

	if total_clicks % 10 == 0 or is_overdrive:
		_check_achievements()
	click_pulse.emit(result)
	return result


# ==============================================================================
# SKILLING & PROFICIENCY SYSTEM
# ==============================================================================

func start_skill(skill_id: String, action_id: String) -> bool:
	var action: Dictionary = GameData.get_action(skill_id, action_id)
	if action.is_empty():
		return false
	if get_skill_level(skill_id) < int(action["level"]):
		toast_requested.emit("Requires %s Level %d!" % [String(GameData.SKILLS[skill_id]["name"]), int(action["level"])], Color("#F2685C"))
		SfxPlayer.play_error()
		return false
	if not has_inputs_for_action(action):
		toast_requested.emit("Missing required materials for %s!" % String(action["name"]), Color("#F59842"))
		SfxPlayer.play_error()
		return false

	if in_combat:
		in_combat = false
		in_dungeon = false
		monster_respawn_timer = 0.0

	if active_skill_id == skill_id and active_action_id == action_id:
		stop_skill()
		return true

	active_skill_id = skill_id
	active_action_id = action_id
	skill_progress = 0.0
	skill_duration = get_action_duration(skill_id, action)
	state_changed.emit()
	return true


func stop_skill() -> void:
	active_skill_id = ""
	active_action_id = ""
	skill_progress = 0.0
	state_changed.emit()


func has_inputs_for_action(action: Dictionary) -> bool:
	if not action.has("inputs"):
		return true
	var inputs: Dictionary = action["inputs"]
	for item_id in inputs.keys():
		if get_item_count(String(item_id)) < int(inputs[item_id]):
			return false
	return true


func get_action_duration(skill_id: String, action: Dictionary) -> float:
	var base_time: float = float(action.get("time", 2.4))
	var speed_reduction: float = float(get_blessing_level("asc_speed")) * 0.08

	match skill_id:
		"forestry":
			speed_reduction += float(get_upgrade_level("axe_upgrade")) * 0.10
			if has_companion("pet_mossling"):
				speed_reduction += 0.12
		"quarrying":
			speed_reduction += float(get_upgrade_level("pickaxe_upgrade")) * 0.10
		"angling":
			speed_reduction += float(get_upgrade_level("rod_upgrade")) * 0.10
		"provisioning":
			speed_reduction += float(get_upgrade_level("hearth_upgrade")) * 0.10
		"forging", "artificing", "enchanting":
			speed_reduction += float(get_upgrade_level("anvil_upgrade")) * 0.10

	var eq: Dictionary = get_equipment_stats()
	speed_reduction += float(eq["skill_speed"])

	if active_potion_id == "tonic_quicksilver" and active_potion_charges > 0:
		speed_reduction += float(GameData.get_item(active_potion_id).get("potency", 0.22))

	var prof_rank: int = get_proficiency_rank(String(action["id"]))
	speed_reduction += float(prof_rank - 1) * 0.03

	var mult: float = maxf(0.24, 1.0 - minf(0.76, speed_reduction))
	return maxf(0.32, base_time * mult)


func _complete_skill_action(skill_id: String, action: Dictionary, from_overdrive: bool) -> void:
	var action_id: String = String(action["id"])
	var prof_rank: int = get_proficiency_rank(action_id)

	var preserve_chance: float = float(prof_rank - 1) * 0.025
	if skill_id in ["forging", "artificing", "enchanting"]:
		preserve_chance += float(get_upgrade_level("anvil_upgrade")) * 0.10
		if has_companion("pet_sparkimp"):
			preserve_chance += 0.12

	var preserved: bool = false
	if action.has("inputs"):
		if randf() < preserve_chance:
			preserved = true
		else:
			var inputs: Dictionary = action["inputs"]
			for item_id in inputs.keys():
				remove_item(String(item_id), int(inputs[item_id]))

	var out_id: String = String(action["output"])
	var out_qty: int = int(action.get("qty", 1))
	var double_chance: float = float(prof_rank - 1) * 0.03
	if skill_id == "forestry":
		double_chance += float(get_upgrade_level("axe_upgrade")) * 0.08
		if get_upgrade_level("twin_felling") > 0:
			double_chance += 0.50
		if has_companion("pet_mossling"):
			double_chance += 0.12
	elif skill_id == "angling":
		double_chance += float(get_upgrade_level("rod_upgrade")) * 0.08
		if has_companion("pet_otter"):
			double_chance += 0.15
	elif skill_id == "provisioning":
		double_chance += float(get_upgrade_level("hearth_upgrade")) * 0.10

	if randf() < double_chance:
		out_qty *= 2

	add_item(out_id, out_qty)

	var xp_gain: float = float(action["xp"]) * get_d_chain_multiplier()
	if skill_id == "forestry" and get_upgrade_level("twin_felling") > 0:
		xp_gain *= 1.5
	if skill_id in ["artificing", "enchanting"] and has_companion("pet_beetle"):
		xp_gain *= 1.15
	if from_overdrive:
		xp_gain *= 1.25
	_add_skill_xp(skill_id, xp_gain)
	_add_proficiency_xp(action_id, maxf(12.0, float(action["xp"]) * 0.60))

	actions_completed += 1

	var bonus_text: String = ""
	var luck_mult: float = 1.0 + float(get_upgrade_level("spoils_magnet")) * 0.10
	if skill_id == "quarrying":
		var crystal_chance: float = (0.08 + float(get_upgrade_level("pickaxe_upgrade")) * 0.05 + (0.15 if has_companion("pet_pebble") else 0.0)) * luck_mult
		if randf() < crystal_chance:
			var cid: String = _roll_quarry_crystal(int(action["level"]))
			add_item(cid, 1)
			bonus_text = "+1 %s!" % String(GameData.get_item(cid)["name"])
	elif skill_id == "forestry":
		if randf() < 0.06 * luck_mult:
			var sap_coin: int = int(round((20.0 + float(action["level"]) * 3.8) * _get_gold_multiplier()))
			add_gold(sap_coin)
			bonus_text = "Golden Amber Sap +%dc!" % sap_coin
	elif skill_id == "angling":
		if randf() < 0.06 * luck_mult:
			var coffer_coin: int = int(round((26.0 + float(action["level"]) * 4.8) * _get_gold_multiplier()))
			add_gold(coffer_coin)
			bonus_text = "Sunken Coffer +%dc!" % coffer_coin

	# Organic Companion discovery roll!
	var pet_source: String = "artificing" if skill_id == "enchanting" else skill_id
	_try_roll_companion(pet_source, 0.015)

	if active_potion_id == "tonic_quicksilver" and active_potion_charges > 0:
		_consume_potion_charge()

	if not from_overdrive:
		SfxPlayer.play_skill_tick(skill_id)

	_check_achievements()
	action_completed.emit(skill_id, action_id, {
		"output": out_id,
		"qty": out_qty,
		"xp": xp_gain,
		"preserved": preserved,
		"bonus": bonus_text,
		"overdrive": from_overdrive,
	})
	state_changed.emit()


func _roll_quarry_crystal(vein_level: int) -> String:
	var roll: float = randf()
	if vein_level >= 68 and roll < 0.25:
		return "starprism_crystal"
	if vein_level >= 52 and roll < 0.35:
		return "verdantite_crystal"
	if vein_level >= 38 and roll < 0.45:
		return "bloodstone_crystal"
	if vein_level >= 12 and roll < 0.55:
		return "tideglass_crystal"
	return "sunstone_crystal"


# ==============================================================================
# IDLE KNIGHT COMBAT & MULTI-WAVE DUNGEONS
# ==============================================================================

func get_active_monster_def() -> Dictionary:
	if in_dungeon:
		var dung: Dictionary = GameData.get_dungeon(active_dungeon_id)
		if dung.is_empty():
			return {}
		var waves: Array = dung["waves"]
		if dungeon_wave_index >= waves.size():
			return dung["boss"]
		var w: Dictionary = waves[dungeon_wave_index]
		return GameData.get_monster(String(w["zone"]), String(w["monster"]))
	return GameData.get_monster(combat_zone_id, combat_monster_id)


func get_dungeon_wave_label() -> String:
	if not in_dungeon:
		return ""
	var dung: Dictionary = GameData.get_dungeon(active_dungeon_id)
	if dung.is_empty():
		return ""
	var total: int = (dung["waves"] as Array).size() + 1
	if dungeon_wave_index >= total - 1:
		return "%s — BOSS WAVE (%d/%d)!" % [String(dung["name"]), total, total]
	return "%s — Wave %d / %d" % [String(dung["name"]), dungeon_wave_index + 1, total]


func start_combat(zone_id: String, monster_id: String) -> void:
	var mon: Dictionary = GameData.get_monster(zone_id, monster_id)
	if mon.is_empty():
		return
	active_skill_id = ""
	active_action_id = ""
	skill_progress = 0.0
	in_dungeon = false
	active_dungeon_id = ""
	dungeon_wave_index = 0
	combat_zone_id = zone_id
	combat_monster_id = monster_id
	in_combat = true
	monster_max_hp = int(mon["hp"])
	monster_hp = monster_max_hp
	player_attack_timer = 0.0
	monster_attack_timer = 0.0
	monster_respawn_timer = 0.0
	player_hp = mini(player_hp, get_max_hp())
	if player_hp <= 0:
		player_hp = get_max_hp()
	_append_combat_log("⚔ Engaged %s (Threat %d)!" % [String(mon["name"]), int(mon["cb"])], Color("#61E6F7"))
	combat_tick.emit({"type": "start", "monster_id": monster_id})
	state_changed.emit()


func start_dungeon(dungeon_id: String) -> void:
	var dung: Dictionary = GameData.get_dungeon(dungeon_id)
	if dung.is_empty():
		return
	active_skill_id = ""
	active_action_id = ""
	skill_progress = 0.0
	in_combat = true
	in_dungeon = true
	active_dungeon_id = dungeon_id
	dungeon_wave_index = 0
	var mon: Dictionary = get_active_monster_def()
	monster_max_hp = int(mon["hp"])
	monster_hp = monster_max_hp
	player_attack_timer = 0.0
	monster_attack_timer = 0.0
	monster_respawn_timer = 0.0
	player_hp = mini(player_hp, get_max_hp())
	if player_hp <= 0:
		player_hp = get_max_hp()
	SfxPlayer.play_boss_horn()
	_append_combat_log("🏰 Entered %s! (Wave 1 / %d)" % [String(dung["name"]), (dung["waves"] as Array).size() + 1], Color("#FFD55E"))
	combat_tick.emit({"type": "start", "monster_id": String(mon["id"])})
	state_changed.emit()


func stop_combat() -> void:
	if not in_combat:
		return
	in_combat = false
	in_dungeon = false
	active_dungeon_id = ""
	dungeon_wave_index = 0
	monster_respawn_timer = 0.0
	_append_combat_log("Disengaged from battle.", Color("#9AA8B8"))
	combat_tick.emit({"type": "stop"})
	state_changed.emit()


func set_combat_style(style: String) -> void:
	if style in ["focused", "fierce", "guarded", "knightly"]:
		combat_style = style
		state_changed.emit()


func get_max_hp() -> int:
	var vit_lvl: int = get_skill_level("vitality")
	var eq: Dictionary = get_equipment_stats()
	var base: float = 100.0 + float(vit_lvl - 1) * 15.0 + float(eq["hp_bonus"])
	base *= (1.0 + float(get_blessing_level("asc_vital")) * 0.20)
	return maxi(100, int(round(base)))


func get_player_attack_interval() -> float:
	var b_id: String = String(equipment.get("blade", ""))
	if not b_id.is_empty():
		var item: Dictionary = GameData.get_item(b_id)
		return float(item.get("speed", 2.25))
	return 2.15


func get_player_max_hit() -> int:
	var might_lvl: int = get_skill_level("might")
	var eq: Dictionary = get_equipment_stats()
	var stance_bonus: float = 3.0 if combat_style == "fierce" else 0.0
	var raw: float = 8.0 + (float(might_lvl) + stance_bonus) * 1.48 + float(eq["str"]) * 0.72
	raw *= (1.0 + float(get_blessing_level("asc_vital")) * 0.12 + (0.12 if has_companion("pet_hound") else 0.0))
	if active_potion_id == "tonic_berserker" and active_potion_charges > 0:
		raw *= (1.0 + float(GameData.get_item(active_potion_id).get("potency", 0.25)))
	return maxi(6, int(round(raw)))


func get_player_accuracy() -> int:
	var prc_lvl: int = get_skill_level("precision")
	var eq: Dictionary = get_equipment_stats()
	var stance_bonus: int = 4 if combat_style == "focused" else 0
	return (prc_lvl + stance_bonus + 8) * 4 + int(eq["atk"]) * 3


func get_player_evasion() -> int:
	var ftd_lvl: int = get_skill_level("fortitude")
	var eq: Dictionary = get_equipment_stats()
	var stance_bonus: int = 4 if combat_style == "guarded" else 0
	return (ftd_lvl + stance_bonus + 8) * 4 + int(eq["def"]) * 3


func get_player_dr() -> float:
	var eq: Dictionary = get_equipment_stats()
	var dr: float = float(eq["dr"]) + float(get_skill_level("fortitude")) * 0.0015
	if active_potion_id == "tonic_ironhide" and active_potion_charges > 0:
		dr += float(GameData.get_item(active_potion_id).get("potency", 0.12))
	return clampf(dr, 0.0, 0.78)


func get_hit_chance(acc: float, eva: float) -> float:
	if acc <= 0.0:
		return 0.10
	if eva <= 0.0:
		return 0.96
	if acc >= eva:
		return clampf(1.0 - (eva / (2.0 * acc)), 0.15, 0.96)
	return clampf(acc / (2.0 * eva), 0.12, 0.96)


func _perform_player_auto_attack(mon: Dictionary) -> void:
	var hit_chance: float = get_hit_chance(float(get_player_accuracy()), float(mon["eva"]))
	if randf() > hit_chance:
		combat_tick.emit({"type": "player_miss"})
		SfxPlayer.play_miss()
		return

	var max_hit: int = get_player_max_hit()
	var dmg: int = randi_range(maxi(1, int(float(max_hit) * 0.35)), max_hit)
	var eq: Dictionary = get_equipment_stats()
	var is_crit: bool = randf() < (0.08 + float(eq["crit_bonus"]) * 0.5)
	if is_crit:
		dmg = int(round(float(dmg) * 1.48))

	monster_hp = maxi(0, monster_hp - dmg)
	_record_dmg(float(dmg))
	if active_potion_id == "tonic_berserker" and active_potion_charges > 0:
		_consume_potion_charge()

	var xp_mult: float = 1.0 + float(get_upgrade_level("vanguard_crest")) * 0.12
	_grant_combat_xp(float(dmg) * 0.56 * xp_mult)

	SfxPlayer.play_sword_hit(is_crit)
	combat_tick.emit({"type": "player_hit", "damage": dmg, "is_crit": is_crit})

	if monster_hp <= 0:
		_handle_monster_defeated(mon)


func _perform_monster_attack(mon: Dictionary) -> void:
	var hit_chance: float = get_hit_chance(float(mon["acc"]), float(get_player_evasion()))
	if randf() > hit_chance:
		SfxPlayer.play_parry()
		combat_tick.emit({"type": "monster_miss"})
		return

	var raw_max: int = int(mon["max_hit"])
	var dmg: int = randi_range(maxi(1, int(float(raw_max) * 0.35)), raw_max)
	dmg = maxi(1, int(round(float(dmg) * (1.0 - get_player_dr()))))

	if active_potion_id == "tonic_ironhide" and active_potion_charges > 0:
		_consume_potion_charge()

	player_hp = maxi(0, player_hp - dmg)
	SfxPlayer.play_player_hurt()
	combat_tick.emit({"type": "monster_hit", "damage": dmg})

	_check_auto_ration()

	if player_hp <= 0:
		in_combat = false
		in_dungeon = false
		player_hp = maxi(15, int(float(get_max_hp()) * 0.5))
		_append_combat_log("💀 Overwhelmed by %s! Retreated safely to the Citadel." % String(mon["name"]), Color("#F2685C"))
		toast_requested.emit("Retreated safely! Pack Battle Rations or forge stronger armor.", Color("#F2685C"))
		SfxPlayer.play_error()
		combat_tick.emit({"type": "player_defeated"})
		state_changed.emit()


func _handle_monster_defeated(mon: Dictionary) -> void:
	monsters_slain += 1
	monster_respawn_timer = 1.05

	var xp_mult: float = (1.0 + float(get_upgrade_level("vanguard_crest")) * 0.12) * get_d_chain_multiplier()
	var kill_xp: float = float(mon["xp"]) * xp_mult
	_grant_combat_xp(kill_xp)

	var coin_raw: int = randi_range(int(mon["gold_min"]), int(mon["gold_max"]))
	var coin_gain: int = int(round(float(coin_raw) * _get_gold_multiplier()))
	add_gold(coin_gain)

	if active_potion_id == "tonic_gilded" and active_potion_charges > 0:
		_consume_potion_charge()

	var drop_mult: float = 1.0 + float(get_upgrade_level("spoils_magnet")) * 0.18
	var loot_names: Array[String] = []
	for d in mon["drops"]:
		var chance: float = minf(1.0, float(d["chance"]) * drop_mult)
		if randf() <= chance:
			var qty: int = randi_range(int(d["min"]), int(d["max"]))
			var iid: String = String(d["item"])
			add_item(iid, qty)
			var item_def: Dictionary = GameData.get_item(iid)
			loot_names.append("%dx %s" % [qty, String(item_def.get("name", iid))])
			if String(item_def.get("cat", "")) in ["equipment", "chest"]:
				rare_drop_banner.emit("★ RARE SPOIL: %s!" % String(item_def["name"]), item_def.get("color", Color("#FFD55E")))

	var log_msg: String = "🏆 Vanquished %s! +%dc, +%d XP" % [String(mon["name"]), coin_gain, int(round(kill_xp))]
	if not loot_names.is_empty():
		log_msg += "  •  Spoils: %s" % ", ".join(loot_names)
	_append_combat_log(log_msg, Color("#54E08A"))

	_try_roll_companion("combat", 0.02)

	# Advance Multi-Wave Dungeon progression!
	if in_dungeon:
		var dung: Dictionary = GameData.get_dungeon(active_dungeon_id)
		var wave_cnt: int = (dung["waves"] as Array).size()
		if dungeon_wave_index >= wave_cnt:
			# Dungeon Boss defeated!
			dungeons_cleared += 1
			dungeon_wave_index = 0
			SfxPlayer.play_chest_open()
			_append_combat_log("👑 DUNGEON CLEARED: %s! Restarting Wave 1..." % String(dung["name"]), Color("#FFD55E"))
			toast_requested.emit("👑 Cleared %s! Check your Vault for the Treasure Chest!" % String(dung["name"]), Color("#FFD55E"))
			_try_roll_companion("dungeon", 0.14)
		else:
			dungeon_wave_index += 1
			if dungeon_wave_index == wave_cnt:
				SfxPlayer.play_boss_horn()
				_append_combat_log("🔥 BOSS APPROACHING: %s!" % String(dung["boss"]["name"]), Color("#F2685C"))
			else:
				SfxPlayer.play_monster_slain()
	else:
		SfxPlayer.play_monster_slain()

	_check_achievements()
	combat_tick.emit({
		"type": "monster_slain",
		"gold": coin_gain,
		"xp": kill_xp,
		"loot": loot_names,
	})
	state_changed.emit()


func _grant_combat_xp(total_xp: float) -> void:
	match combat_style:
		"focused":
			_add_skill_xp("precision", total_xp * 0.78)
			_add_skill_xp("vitality", total_xp * 0.22)
		"fierce":
			_add_skill_xp("might", total_xp * 0.78)
			_add_skill_xp("vitality", total_xp * 0.22)
		"guarded":
			_add_skill_xp("fortitude", total_xp * 0.78)
			_add_skill_xp("vitality", total_xp * 0.22)
		_:
			_add_skill_xp("precision", total_xp * 0.26)
			_add_skill_xp("might", total_xp * 0.26)
			_add_skill_xp("fortitude", total_xp * 0.26)
			_add_skill_xp("vitality", total_xp * 0.22)


func _check_auto_ration() -> void:
	var ar_lvl: int = get_upgrade_level("auto_ration")
	if ar_lvl <= 0 or player_hp <= 0:
		return
	var threshold: float = 0.35 if ar_lvl == 1 else (0.50 if ar_lvl == 2 else 0.65)
	var max_hp: int = get_max_hp()
	while float(player_hp) < float(max_hp) * threshold:
		if not eat_equipped_food(true):
			break


func eat_equipped_food(is_auto: bool = false) -> bool:
	if equipped_food_id.is_empty() or get_item_count(equipped_food_id) <= 0:
		return false
	var item: Dictionary = GameData.get_item(equipped_food_id)
	if item.is_empty() or not item.has("heal"):
		return false
	var max_hp: int = get_max_hp()
	if player_hp >= max_hp:
		return false

	var heal_mult: float = 1.0 + (0.15 if get_upgrade_level("auto_ration") >= 3 else 0.0) + (0.15 if has_companion("pet_emberfox") else 0.0)
	var heal_amt: int = int(round(float(item["heal"]) * heal_mult))
	remove_item(equipped_food_id, 1)
	player_hp = mini(max_hp, player_hp + heal_amt)
	SfxPlayer.play_eat_food()
	if is_auto:
		_append_combat_log("🍖 Auto-Ration %s (+%d HP)" % [String(item["name"]), heal_amt], Color("#54E08A"))
	combat_tick.emit({"type": "heal", "amount": heal_amt})
	state_changed.emit()
	return true


func open_chest(chest_id: String) -> Dictionary:
	if get_item_count(chest_id) <= 0 or not GameData.CHEST_LOOT_TABLES.has(chest_id):
		return {}
	remove_item(chest_id, 1)
	chests_opened += 1
	var tbl: Dictionary = GameData.CHEST_LOOT_TABLES[chest_id]
	var coin: int = int(round(float(randi_range(int(tbl["coin_min"]), int(tbl["coin_max"]))) * _get_gold_multiplier()))
	add_gold(coin)

	var gained: Array[String] = ["+%s Coin" % GameData.format_number(coin)]
	var rolls: Array = tbl["rolls"]
	var total_w: int = 0
	for r in rolls:
		total_w += int(r["weight"])

	for _k in range(2):
		var pick: int = randi_range(1, maxi(1, total_w))
		var acc: int = 0
		for r in rolls:
			acc += int(r["weight"])
			if pick <= acc:
				var iid: String = String(r["item"])
				var qty: int = randi_range(int(r["min"]), int(r["max"]))
				add_item(iid, qty)
				var idef: Dictionary = GameData.get_item(iid)
				gained.append("%dx %s" % [qty, String(idef.get("name", iid))])
				if String(idef.get("cat", "")) == "equipment":
					rare_drop_banner.emit("★ LEGENDARY RELIC: %s!" % String(idef["name"]), idef.get("color", Color("#FFD55E")))
				break

	SfxPlayer.play_chest_open()
	_try_roll_companion("dungeon", 0.08)
	_check_achievements()
	var msg: String = "📦 Opened %s: %s" % [String(GameData.get_item(chest_id)["name"]), ", ".join(gained)]
	toast_requested.emit(msg, Color("#FFD55E"))
	state_changed.emit()
	return {"coin": coin, "gained": gained}


func _append_combat_log(text: String, col: Color) -> void:
	combat_log.append({"text": text, "color": col})
	while combat_log.size() > 36:
		combat_log.remove_at(0)
	combat_log_entry.emit(text, col)


# ==============================================================================
# COMPANIONS, ACHIEVEMENTS & D-ARK ASCENSION
# ==============================================================================

func has_companion(pet_id: String) -> bool:
	return bool(unlocked_companions.get(pet_id, false))


func equip_companion(pet_id: String) -> void:
	if not has_companion(pet_id):
		return
	active_companion_id = pet_id
	SfxPlayer.play_ui_click()
	var def: Dictionary = GameData.get_companion(pet_id)
	toast_requested.emit("Active Companion: %s!" % String(def.get("name", pet_id)), def.get("col", Color("#5EE8FA")))
	state_changed.emit()


func _try_roll_companion(source: String, base_chance: float) -> void:
	for c in GameData.COMPANIONS:
		var cid: String = String(c["id"])
		if String(c["source"]) == source and not has_companion(cid):
			if randf() < base_chance:
				unlocked_companions[cid] = true
				if active_companion_id.is_empty():
					active_companion_id = cid
				SfxPlayer.play_companion_found()
				rare_drop_banner.emit("🐾 COMPANION BEFRIENDED: %s!" % String(c["name"]), c["col"])
				toast_requested.emit("🐾 Found Companion: %s (%s)!" % [String(c["name"]), String(c["bonus_desc"])], c["col"])
				_check_achievements()
				state_changed.emit()
				return


func get_achievement_stat_value(stat_key: String) -> int:
	match stat_key:
		"total_clicks": return total_clicks
		"total_d_presses": return total_d_presses
		"best_d_chain": return best_d_chain
		"overdrives_triggered": return overdrives_triggered
		"actions_completed": return actions_completed
		"monsters_slain": return monsters_slain
		"dungeons_cleared": return dungeons_cleared
		"chests_opened": return chests_opened
		"total_level": return get_total_level()
		"total_gold_earned": return total_gold_earned
		"companions_count": return unlocked_companions.size()
		_: return 0


func _check_achievements() -> void:
	var any_new: bool = false
	for a in GameData.ACHIEVEMENTS:
		var aid: String = String(a["id"])
		if unlocked_achievements.get(aid, false):
			continue
		if get_achievement_stat_value(String(a["stat"])) >= int(a["target"]):
			unlocked_achievements[aid] = true
			any_new = true
			SfxPlayer.play_achievement()
			toast_requested.emit("🏅 Achievement Unlocked: %s! (+2%% Global XP)" % String(a["name"]), Color("#FFD55E"))
	if any_new:
		state_changed.emit()


func claim_achievement(ach_id: String) -> bool:
	if not unlocked_achievements.get(ach_id, false) or claimed_achievements.get(ach_id, false):
		return false
	for a in GameData.ACHIEVEMENTS:
		if String(a["id"]) == ach_id:
			claimed_achievements[ach_id] = true
			var reward: int = int(a["reward_coin"])
			add_gold(reward)
			SfxPlayer.play_coin()
			toast_requested.emit("Claimed +%s Coin from '%s'!" % [GameData.format_number(reward), String(a["name"])], Color("#FFD55E"))
			state_changed.emit()
			return true
	return false


func get_unclaimed_achievements_count() -> int:
	var c: int = 0
	for a in GameData.ACHIEVEMENTS:
		var aid: String = String(a["id"])
		if unlocked_achievements.get(aid, false) and not claimed_achievements.get(aid, false):
			c += 1
	return c


func get_blessing_level(bid: String) -> int:
	return int(ascension_blessings.get(bid, 0))


func get_pending_ascension_crowns() -> int:
	var tot_lv: int = get_total_level()
	if tot_lv < ASCENSION_MIN_TOTAL_LEVEL and dungeons_cleared <= 0:
		return 0
	var from_lv: int = maxi(1, int(floor(float(maxi(0, tot_lv - 40)) / 18.0)))
	var from_dung: int = dungeons_cleared * 2
	var from_gold: int = int(floor(sqrt(float(maxi(0, gold)) / 1500.0)))
	return maxi(1, from_lv + from_dung + from_gold)


func perform_ascension() -> bool:
	var gain: int = get_pending_ascension_crowns()
	if gain <= 0:
		SfxPlayer.play_error()
		return false
	astral_crowns += gain
	ascension_count += 1
	_init_fresh_character(false)
	SfxPlayer.play_ascension()
	rare_drop_banner.emit("👑 D-ARK ASCENSION #%d — +%d ASTRAL CROWNS!" % [ascension_count, gain], Color("#DE6BFF"))
	toast_requested.emit("Ascended! Earned +%d Astral Crowns. Spend them on permanent Blessings!" % gain, Color("#DE6BFF"))
	save_game()
	state_changed.emit()
	bank_changed.emit()
	equipment_changed.emit()
	return true


func buy_blessing(bid: String) -> bool:
	var def: Dictionary = GameData.get_blessing(bid)
	if def.is_empty():
		return false
	var cur: int = get_blessing_level(bid)
	if cur >= int(def["max_level"]):
		return false
	var cost: int = GameData.get_blessing_cost(bid, cur)
	if astral_crowns < cost:
		SfxPlayer.play_error()
		return false
	astral_crowns -= cost
	ascension_blessings[bid] = cur + 1
	player_hp = mini(get_max_hp(), player_hp + 20)
	SfxPlayer.play_shop_buy()
	toast_requested.emit("Blessed with %s (Rank %d)!" % [String(def["name"]), cur + 1], def["accent"])
	save_game()
	state_changed.emit()
	return true


# ==============================================================================
# SKILLS, VAULT, EQUIPMENT, TONICS & MARKET HELPERS
# ==============================================================================

func get_global_xp_multiplier() -> float:
	var ach_bonus: float = float(unlocked_achievements.size()) * 0.02
	var asc_bonus: float = float(get_blessing_level("asc_xp")) * 0.25
	return 1.0 + ach_bonus + asc_bonus


func get_skill_xp(skill_id: String) -> float:
	return float(skills_xp.get(skill_id, 0.0))


func get_skill_level(skill_id: String) -> int:
	return GameData.level_for_xp(get_skill_xp(skill_id))


func get_proficiency_rank(action_id: String) -> int:
	return GameData.proficiency_rank_for_xp(float(proficiency_xp.get(action_id, 0.0)))


func get_total_level() -> int:
	var total: int = 0
	for sid in GameData.SKILLS.keys():
		total += get_skill_level(String(sid))
	return total


func get_combat_level() -> int:
	var prc: float = float(get_skill_level("precision"))
	var mgt: float = float(get_skill_level("might"))
	var ftd: float = float(get_skill_level("fortitude"))
	var vit: float = float(get_skill_level("vitality"))
	return maxi(1, int(round((prc + mgt + ftd + vit) * 0.25)))


func _add_skill_xp(skill_id: String, amount: float) -> void:
	if amount <= 0.0:
		return
	var scaled: float = amount * get_global_xp_multiplier()
	_xp_events.append({"t": Time.get_ticks_msec(), "v": scaled})
	while _xp_events.size() > 160:
		_xp_events.remove_at(0)

	var prev_lvl: int = get_skill_level(skill_id)
	skills_xp[skill_id] = get_skill_xp(skill_id) + scaled
	var new_lvl: int = get_skill_level(skill_id)
	if new_lvl > prev_lvl:
		if skill_id == "vitality":
			player_hp = mini(get_max_hp(), player_hp + (new_lvl - prev_lvl) * 15)
		SfxPlayer.play_level_up()
		var sname: String = String(GameData.SKILLS[skill_id]["name"])
		toast_requested.emit("★ %s reached Level %d!" % [sname, new_lvl], GameData.SKILLS[skill_id]["color"])
		skill_level_up.emit(skill_id, new_lvl)
		_check_achievements()


func _add_proficiency_xp(action_id: String, amount: float) -> void:
	proficiency_xp[action_id] = float(proficiency_xp.get(action_id, 0.0)) + amount


func _get_gold_multiplier() -> float:
	var mult: float = 1.0 + float(get_upgrade_level("vanguard_crest")) * 0.12 + float(get_blessing_level("asc_coin")) * 0.30
	if has_companion("pet_mimic"):
		mult += 0.25
	var eq: Dictionary = get_equipment_stats()
	mult += float(eq["gold_mult"])
	if active_potion_id == "tonic_gilded" and active_potion_charges > 0:
		mult += float(GameData.get_item(active_potion_id).get("potency", 0.40))
	return mult


func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	total_gold_earned += amount


func get_item_count(item_id: String) -> int:
	return int(bank.get(item_id, 0))


func add_item(item_id: String, qty: int = 1) -> void:
	if qty <= 0 or item_id.is_empty():
		return
	bank[item_id] = get_item_count(item_id) + qty
	var item: Dictionary = GameData.get_item(item_id)
	if String(item.get("cat", "")) == "food" and (equipped_food_id.is_empty() or get_item_count(equipped_food_id) <= 0):
		equipped_food_id = item_id
	bank_changed.emit()


func remove_item(item_id: String, qty: int = 1) -> bool:
	var cur: int = get_item_count(item_id)
	if qty <= 0 or cur < qty:
		return false
	var next_qty: int = cur - qty
	if next_qty <= 0:
		bank.erase(item_id)
	else:
		bank[item_id] = next_qty
	bank_changed.emit()
	return true


func sell_item(item_id: String, qty: int) -> int:
	var cur: int = get_item_count(item_id)
	var sell_qty: int = mini(cur, qty)
	if sell_qty <= 0:
		return 0
	var item: Dictionary = GameData.get_item(item_id)
	var earned: int = int(round(float(int(item.get("value", 1)) * sell_qty) * (1.0 + float(get_blessing_level("asc_coin")) * 0.30)))
	remove_item(item_id, sell_qty)
	add_gold(earned)
	SfxPlayer.play_coin()
	_check_achievements()
	state_changed.emit()
	return earned


func equip_item(item_id: String) -> bool:
	var item: Dictionary = GameData.get_item(item_id)
	if item.is_empty() or get_item_count(item_id) <= 0:
		return false
	var cat: String = String(item.get("cat", ""))

	if cat == "chest":
		open_chest(item_id)
		return true

	if cat == "food":
		equipped_food_id = item_id
		SfxPlayer.play_ui_click()
		toast_requested.emit("Slotted %s as Battle Ration." % String(item["name"]), Color("#54E08A"))
		equipment_changed.emit()
		state_changed.emit()
		return true

	if cat == "potion":
		remove_item(item_id, 1)
		var base_ch: int = int(item.get("charges", 25))
		if has_companion("pet_owl"):
			base_ch = int(round(float(base_ch) * 1.25))
		if active_potion_id == item_id:
			active_potion_charges += base_ch
		else:
			active_potion_id = item_id
			active_potion_charges = base_ch
		SfxPlayer.play_potion()
		toast_requested.emit("Quaffed %s (%d charges)!" % [String(item["name"]), active_potion_charges], Color("#BA6EFF"))
		equipment_changed.emit()
		state_changed.emit()
		return true

	if cat != "equipment":
		return false

	var req_prc: int = int(item.get("req_precision", 1))
	var req_ftd: int = int(item.get("req_fortitude", 1))
	if get_skill_level("precision") < req_prc:
		toast_requested.emit("Requires Precision Level %d!" % req_prc, Color("#F2685C"))
		SfxPlayer.play_error()
		return false
	if get_skill_level("fortitude") < req_ftd:
		toast_requested.emit("Requires Fortitude Level %d!" % req_ftd, Color("#F2685C"))
		SfxPlayer.play_error()
		return false

	var slot: String = String(item["slot"])
	var prev_id: String = String(equipment.get(slot, ""))
	remove_item(item_id, 1)
	if not prev_id.is_empty():
		add_item(prev_id, 1)
	equipment[slot] = item_id
	player_hp = mini(player_hp, get_max_hp())
	SfxPlayer.play_equip()
	toast_requested.emit("Equipped %s!" % String(item["name"]), Color("#FFD652"))
	equipment_changed.emit()
	state_changed.emit()
	return true


func unequip_slot(slot: String) -> void:
	var cur: String = String(equipment.get(slot, ""))
	if cur.is_empty():
		return
	equipment[slot] = ""
	add_item(cur, 1)
	player_hp = mini(player_hp, get_max_hp())
	SfxPlayer.play_ui_click()
	equipment_changed.emit()
	state_changed.emit()


func _consume_potion_charge() -> void:
	if active_potion_charges <= 0:
		return
	active_potion_charges -= 1
	if active_potion_charges <= 0:
		var prev_id: String = active_potion_id
		if get_item_count(prev_id) > 0:
			remove_item(prev_id, 1)
			var base_ch: int = int(GameData.get_item(prev_id).get("charges", 25))
			if has_companion("pet_owl"):
				base_ch = int(round(float(base_ch) * 1.25))
			active_potion_charges = base_ch
		else:
			active_potion_id = ""
			active_potion_charges = 0
			toast_requested.emit("Active Tonic expired!", Color("#BA6EFF"))


func get_equipment_stats() -> Dictionary:
	var out: Dictionary = {
		"atk": 0,
		"str": 0,
		"def": 0,
		"dr": 0.0,
		"hp_bonus": 0,
		"click_bonus": 0,
		"skill_speed": 0.0,
		"gold_mult": 0.0,
		"crit_bonus": 0.0,
		"overdrive_mult": 0.0,
		"od_heal": 0.0,
	}
	for slot in GameData.EQUIP_SLOTS:
		var iid: String = String(equipment.get(slot, ""))
		if iid.is_empty():
			continue
		var item: Dictionary = GameData.get_item(iid)
		if item.is_empty():
			continue
		out["atk"] = int(out["atk"]) + int(item.get("atk", 0))
		out["str"] = int(out["str"]) + int(item.get("str", 0))
		out["def"] = int(out["def"]) + int(item.get("def", 0))
		out["dr"] = float(out["dr"]) + float(item.get("dr", 0.0))
		out["hp_bonus"] = int(out["hp_bonus"]) + int(item.get("hp_bonus", 0))
		out["click_bonus"] = int(out["click_bonus"]) + int(item.get("click_bonus", 0))
		out["skill_speed"] = float(out["skill_speed"]) + float(item.get("skill_speed", 0.0))
		out["gold_mult"] = float(out["gold_mult"]) + float(item.get("gold_mult", 0.0))
		out["crit_bonus"] = float(out["crit_bonus"]) + float(item.get("crit_bonus", 0.0))
		out["overdrive_mult"] = float(out["overdrive_mult"]) + float(item.get("overdrive_mult", 0.0))
		out["od_heal"] = float(out["od_heal"]) + float(item.get("od_heal", 0.0))
	return out


func get_upgrade_level(upg_id: String) -> int:
	return int(upgrades.get(upg_id, 0))


func buy_upgrade(upg_id: String) -> bool:
	var def: Dictionary = GameData.get_upgrade_def(upg_id)
	if def.is_empty():
		return false
	var cur: int = get_upgrade_level(upg_id)
	if cur >= int(def["max_level"]):
		return false
	var cost: int = GameData.get_upgrade_cost(upg_id, cur)
	if gold < cost:
		SfxPlayer.play_error()
		return false
	gold -= cost
	upgrades[upg_id] = cur + 1
	SfxPlayer.play_shop_buy()
	toast_requested.emit("Purchased %s (Rank %d)!" % [String(def["name"]), cur + 1], def["accent"])
	save_game()
	state_changed.emit()
	return true


# ==============================================================================
# SAVE, LOAD & OFFLINE IDLE CHRONICLE
# ==============================================================================

func save_game() -> void:
	var payload: Dictionary = {
		"version": 2,
		"saved_unix": Time.get_unix_time_from_system(),
		"hero_name": hero_name,
		"gold": gold,
		"skills_xp": skills_xp,
		"proficiency_xp": proficiency_xp,
		"bank": bank,
		"equipment": equipment,
		"equipped_food_id": equipped_food_id,
		"active_potion_id": active_potion_id,
		"active_potion_charges": active_potion_charges,
		"upgrades": upgrades,
		"combat_style": combat_style,
		"active_skill_id": active_skill_id,
		"active_action_id": active_action_id,
		"in_combat": in_combat,
		"in_dungeon": in_dungeon,
		"active_dungeon_id": active_dungeon_id,
		"dungeon_wave_index": dungeon_wave_index,
		"combat_zone_id": combat_zone_id,
		"combat_monster_id": combat_monster_id,
		"player_hp": player_hp,
		"meta": {
			"unlocked_companions": unlocked_companions,
			"active_companion_id": active_companion_id,
			"unlocked_achievements": unlocked_achievements,
			"claimed_achievements": claimed_achievements,
			"ascension_count": ascension_count,
			"astral_crowns": astral_crowns,
			"ascension_blessings": ascension_blessings,
		},
		"stats": {
			"total_clicks": total_clicks,
			"total_d_presses": total_d_presses,
			"best_d_chain": best_d_chain,
			"monsters_slain": monsters_slain,
			"dungeons_cleared": dungeons_cleared,
			"chests_opened": chests_opened,
			"actions_completed": actions_completed,
			"total_gold_earned": total_gold_earned,
			"overdrives_triggered": overdrives_triggered,
		},
		"settings": {
			"display_mode": display_mode,
			"resolution_width": resolution_size.x,
			"resolution_height": resolution_size.y,
			"ui_scale": ui_scale,
			"sound_enabled": sound_enabled,
			"sfx_volume": sfx_volume,
			"music_enabled": music_enabled,
			"music_volume": music_volume,
			"music_mode": music_mode,
			"reduce_shake": reduce_shake,
		},
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()
		has_existing_save = true


func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var txt: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed

	hero_name = String(d.get("hero_name", "D-Ark Knight"))
	gold = maxi(0, int(d.get("gold", 100)))

	if typeof(d.get("skills_xp")) == TYPE_DICTIONARY:
		for sid in GameData.SKILLS.keys():
			skills_xp[sid] = float(d["skills_xp"].get(sid, 0.0))

	proficiency_xp.clear()
	if typeof(d.get("proficiency_xp")) == TYPE_DICTIONARY:
		for k in d["proficiency_xp"].keys():
			proficiency_xp[String(k)] = float(d["proficiency_xp"][k])

	bank.clear()
	if typeof(d.get("bank")) == TYPE_DICTIONARY:
		for k in d["bank"].keys():
			var qty: int = int(d["bank"][k])
			if qty > 0 and GameData.ITEMS.has(String(k)):
				bank[String(k)] = qty

	if typeof(d.get("equipment")) == TYPE_DICTIONARY:
		for slot in GameData.EQUIP_SLOTS:
			var eid: String = String(d["equipment"].get(slot, ""))
			equipment[slot] = eid if GameData.ITEMS.has(eid) else ""

	equipped_food_id = String(d.get("equipped_food_id", ""))
	if not GameData.ITEMS.has(equipped_food_id):
		equipped_food_id = ""
	active_potion_id = String(d.get("active_potion_id", ""))
	if not GameData.ITEMS.has(active_potion_id):
		active_potion_id = ""
		active_potion_charges = 0
	else:
		active_potion_charges = maxi(0, int(d.get("active_potion_charges", 0)))

	if typeof(d.get("upgrades")) == TYPE_DICTIONARY:
		for u in GameData.SHOP_UPGRADES:
			var uid: String = String(u["id"])
			upgrades[uid] = clampi(int(d["upgrades"].get(uid, 0)), 0, int(u["max_level"]))

	combat_style = String(d.get("combat_style", "knightly"))
	active_skill_id = String(d.get("active_skill_id", ""))
	active_action_id = String(d.get("active_action_id", ""))
	in_combat = bool(d.get("in_combat", false))
	in_dungeon = bool(d.get("in_dungeon", false))
	active_dungeon_id = String(d.get("active_dungeon_id", ""))
	dungeon_wave_index = maxi(0, int(d.get("dungeon_wave_index", 0)))
	combat_zone_id = String(d.get("combat_zone_id", "outskirts"))
	combat_monster_id = String(d.get("combat_monster_id", "bog_ooze"))

	if typeof(d.get("meta")) == TYPE_DICTIONARY:
		var m: Dictionary = d["meta"]
		unlocked_companions.clear()
		if typeof(m.get("unlocked_companions")) == TYPE_DICTIONARY:
			for k in m["unlocked_companions"].keys():
				if bool(m["unlocked_companions"][k]):
					unlocked_companions[String(k)] = true
		active_companion_id = String(m.get("active_companion_id", ""))
		unlocked_achievements.clear()
		if typeof(m.get("unlocked_achievements")) == TYPE_DICTIONARY:
			for k in m["unlocked_achievements"].keys():
				if bool(m["unlocked_achievements"][k]):
					unlocked_achievements[String(k)] = true
		claimed_achievements.clear()
		if typeof(m.get("claimed_achievements")) == TYPE_DICTIONARY:
			for k in m["claimed_achievements"].keys():
				if bool(m["claimed_achievements"][k]):
					claimed_achievements[String(k)] = true
		ascension_count = maxi(0, int(m.get("ascension_count", 0)))
		astral_crowns = maxi(0, int(m.get("astral_crowns", 0)))
		if typeof(m.get("ascension_blessings")) == TYPE_DICTIONARY:
			for b in GameData.ASCENSION_BLESSINGS:
				var bid: String = String(b["id"])
				ascension_blessings[bid] = clampi(int(m["ascension_blessings"].get(bid, 0)), 0, int(b["max_level"]))

	player_hp = clampi(int(d.get("player_hp", get_max_hp())), 1, get_max_hp())

	if typeof(d.get("stats")) == TYPE_DICTIONARY:
		var st: Dictionary = d["stats"]
		total_clicks = int(st.get("total_clicks", 0))
		total_d_presses = int(st.get("total_d_presses", 0))
		best_d_chain = int(st.get("best_d_chain", 0))
		monsters_slain = int(st.get("monsters_slain", 0))
		dungeons_cleared = int(st.get("dungeons_cleared", 0))
		chests_opened = int(st.get("chests_opened", 0))
		actions_completed = int(st.get("actions_completed", 0))
		total_gold_earned = int(st.get("total_gold_earned", 0))
		overdrives_triggered = int(st.get("overdrives_triggered", 0))

	if typeof(d.get("settings")) == TYPE_DICTIONARY:
		var s: Dictionary = d["settings"]
		sound_enabled = bool(s.get("sound_enabled", true))
		sfx_volume = clampf(float(s.get("sfx_volume", 0.85)), 0.0, 1.0)
		music_enabled = bool(s.get("music_enabled", true))
		music_volume = clampf(float(s.get("music_volume", 0.65)), 0.0, 1.0)
		music_mode = String(s.get("music_mode", "auto"))
		reduce_shake = bool(s.get("reduce_shake", false))
		if s.has("display_mode") or s.has("resolution_width") or s.has("ui_scale"):
			_has_saved_display_settings = true
			display_mode = clampi(int(s.get("display_mode", DisplayMode.WINDOWED)), DisplayMode.WINDOWED, DisplayMode.EXCLUSIVE_FULLSCREEN)
			var rw: int = clampi(int(s.get("resolution_width", BASE_VIEWPORT_SIZE.x)), MIN_WINDOW_SIZE.x, MAX_SUPPORTED_RESOLUTION.x)
			var rh: int = clampi(int(s.get("resolution_height", BASE_VIEWPORT_SIZE.y)), MIN_WINDOW_SIZE.y, MAX_SUPPORTED_RESOLUTION.y)
			resolution_size = Vector2i(rw, rh)
			ui_scale = clampf(float(s.get("ui_scale", 1.0)), MIN_UI_SCALE, MAX_UI_SCALE)

	var mon: Dictionary = get_active_monster_def()
	if not mon.is_empty():
		monster_max_hp = int(mon["hp"])
		monster_hp = monster_max_hp

	var saved_unix: float = float(d.get("saved_unix", 0.0))
	if saved_unix > 0.0:
		var elapsed: float = clampf(Time.get_unix_time_from_system() - saved_unix, 0.0, MAX_OFFLINE_SECONDS)
		if elapsed >= 30.0:
			_simulate_offline_progress(elapsed)


func _simulate_offline_progress(elapsed_sec: float) -> void:
	if not active_skill_id.is_empty() and not active_action_id.is_empty():
		var action: Dictionary = GameData.get_action(active_skill_id, active_action_id)
		if action.is_empty():
			return
		var dur: float = get_action_duration(active_skill_id, action)
		var max_cycles: int = int(floor(elapsed_sec / maxf(0.35, dur)))
		if action.has("inputs"):
			var inputs: Dictionary = action["inputs"]
			for iid in inputs.keys():
				var avail: int = get_item_count(String(iid))
				var req: int = maxi(1, int(inputs[iid]))
				max_cycles = mini(max_cycles, int(floor(float(avail) / float(req))))
		if max_cycles <= 0:
			return
		if action.has("inputs"):
			var inputs: Dictionary = action["inputs"]
			for iid in inputs.keys():
				remove_item(String(iid), int(inputs[iid]) * max_cycles)
		var out_id: String = String(action["output"])
		var out_qty: int = int(action.get("qty", 1)) * max_cycles
		add_item(out_id, out_qty)
		var xp_gain: float = float(action["xp"]) * float(max_cycles)
		_add_skill_xp(active_skill_id, xp_gain)
		_add_proficiency_xp(active_action_id, xp_gain * 0.60)
		actions_completed += max_cycles
		pending_offline_report = {
			"elapsed": elapsed_sec,
			"activity": "%s (%s)" % [String(GameData.SKILLS[active_skill_id]["name"]), String(action["name"])],
			"summary": "Completed %d cycles\nGained +%s XP\nVaulted %dx %s" % [
				max_cycles,
				GameData.format_number(xp_gain * get_global_xp_multiplier()),
				out_qty,
				String(GameData.get_item(out_id)["name"]),
			],
		}
	elif in_combat:
		var mon: Dictionary = get_active_monster_def()
		if mon.is_empty():
			return
		var avg_hit: float = float(get_player_max_hit()) * 0.65 * get_hit_chance(float(get_player_accuracy()), float(mon["eva"]))
		var dps: float = maxf(1.0, avg_hit / get_player_attack_interval())
		var sec_per_kill: float = (float(mon["hp"]) / dps) + 1.1
		var kills: int = mini(600, int(floor(elapsed_sec / maxf(1.5, sec_per_kill))))
		if kills <= 0:
			return
		var avg_coin: float = (float(mon["gold_min"]) + float(mon["gold_max"])) * 0.5 * _get_gold_multiplier()
		var coin_gain: int = int(round(avg_coin * float(kills)))
		var xp_gain: float = float(mon["xp"]) * float(kills) * (1.0 + float(get_upgrade_level("vanguard_crest")) * 0.12)
		add_gold(coin_gain)
		_grant_combat_xp(xp_gain)
		monsters_slain += kills
		pending_offline_report = {
			"elapsed": elapsed_sec,
			"activity": "Knight Patrol vs %s" % String(mon["name"]),
			"summary": "Vanquished %d foes offline\nGained +%s Combat XP\nClaimed +%s Coin" % [
				kills,
				GameData.format_number(xp_gain * get_global_xp_multiplier()),
				GameData.format_number(coin_gain),
			],
		}


# ==============================================================================
# DISPLAY & 4K RESOLUTION SCALING (720P TO 4K UHD 3840x2160+)
# ==============================================================================

func set_display_mode(mode: int) -> void:
	display_mode = clampi(mode, DisplayMode.WINDOWED, DisplayMode.EXCLUSIVE_FULLSCREEN)
	_has_saved_display_settings = true
	apply_display_settings(true)
	save_game()
	settings_changed.emit()


func set_resolution(target_size: Vector2i) -> void:
	resolution_size = Vector2i(
		clampi(target_size.x, MIN_WINDOW_SIZE.x, MAX_SUPPORTED_RESOLUTION.x),
		clampi(target_size.y, MIN_WINDOW_SIZE.y, MAX_SUPPORTED_RESOLUTION.y)
	)
	_has_saved_display_settings = true
	apply_display_settings(true)
	save_game()
	settings_changed.emit()


func set_ui_scale(scale_val: float) -> void:
	ui_scale = snappedf(clampf(scale_val, MIN_UI_SCALE, MAX_UI_SCALE), 0.05)
	_has_saved_display_settings = true
	apply_display_settings(false)
	save_game()
	settings_changed.emit()


func notify_settings_changed() -> void:
	save_game()
	settings_changed.emit()


func toggle_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cur_mode := DisplayServer.window_get_mode()
	var is_fs := (
		cur_mode == DisplayServer.WINDOW_MODE_FULLSCREEN
		or cur_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)
	if is_fs:
		set_display_mode(DisplayMode.WINDOWED)
	else:
		set_display_mode(DisplayMode.BORDERLESS_FULLSCREEN)


func get_resolution_preset_index() -> int:
	for i in range(RESOLUTION_PRESETS.size()):
		if RESOLUTION_PRESETS[i]["size"] == resolution_size:
			return i
	return -1


func apply_display_settings(apply_window_geometry: bool = true) -> void:
	var win := get_window()
	if win == null:
		return

	win.content_scale_size = BASE_VIEWPORT_SIZE
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	win.content_scale_factor = clampf(ui_scale, MIN_UI_SCALE, MAX_UI_SCALE)

	var is_headless := DisplayServer.get_name() == "headless"
	var is_web := OS.has_feature("web")
	if not is_headless and not is_web:
		win.min_size = MIN_WINDOW_SIZE
		win.max_size = Vector2i.ZERO

	if apply_window_geometry and not is_headless:
		if is_web:
			if display_mode == DisplayMode.WINDOWED:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			else:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:
			match display_mode:
				DisplayMode.BORDERLESS_FULLSCREEN:
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
				DisplayMode.EXCLUSIVE_FULLSCREEN:
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
				_:
					var leaving_fs := DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED
					if leaving_fs:
						DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
					_apply_windowed_geometry()
					if leaving_fs:
						call_deferred("_apply_windowed_geometry")

	display_changed.emit()


func _apply_windowed_geometry() -> void:
	if OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	if display_mode != DisplayMode.WINDOWED:
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return

	var screen_idx := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(screen_idx)
	var target := Vector2i(
		clampi(resolution_size.x, MIN_WINDOW_SIZE.x, MAX_SUPPORTED_RESOLUTION.x),
		clampi(resolution_size.y, MIN_WINDOW_SIZE.y, MAX_SUPPORTED_RESOLUTION.y)
	)
	if usable.size.x > 0 and usable.size.y > 0:
		target.x = mini(target.x, usable.size.x)
		target.y = mini(target.y, usable.size.y)

	DisplayServer.window_set_size(target)
	if usable.size.x > 0 and usable.size.y > 0:
		var pos := usable.position + (usable.size - target) / 2
		pos.x = maxi(usable.position.x, pos.x)
		pos.y = maxi(usable.position.y, pos.y)
		DisplayServer.window_set_position(pos)
	display_changed.emit()


func get_active_render_resolution() -> Vector2i:
	var win := get_window()
	if win != null and win.size.x > 0 and win.size.y > 0:
		return win.size
	return DisplayServer.window_get_size()


func get_logical_viewport_size() -> Vector2:
	var win := get_window()
	if win != null:
		return win.get_visible_rect().size
	return Vector2(BASE_VIEWPORT_SIZE)


func get_effective_scale() -> float:
	var phys := get_active_render_resolution()
	var logical := get_logical_viewport_size()
	if logical.x <= 1.0 or logical.y <= 1.0:
		return 1.0
	return minf(float(phys.x) / logical.x, float(phys.y) / logical.y)


func get_synced_display_mode() -> int:
	if DisplayServer.get_name() == "headless":
		return display_mode
	var cur_mode := DisplayServer.window_get_mode()
	if cur_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		return DisplayMode.EXCLUSIVE_FULLSCREEN
	if cur_mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		return DisplayMode.BORDERLESS_FULLSCREEN
	return DisplayMode.WINDOWED
