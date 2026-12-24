extends Node
## Global Settings, Save/Load Slots, Meta Unlocks & Display Manager
## for Still Worth the Morning (Godot 4.8).

signal settings_changed
signal saves_changed

const SETTINGS_PATH := "user://still_worth_settings.json"
const SAVES_PATH := "user://still_worth_saves.json"
const META_PATH := "user://still_worth_meta.json"
const SAVE_SLOT_COUNT := 6

# Audio
var master_volume: float = 0.88
var music_volume: float = 0.72
var sfx_volume: float = 0.82
var voice_blips_enabled: bool = true
var music_enabled: bool = true
var music_mode: String = "auto"

# Reading & Accessibility
var text_speed_idx: int = 1  # 0=Slow (24 cps), 1=Comfortable (44 cps), 2=Fast (82 cps), 3=Instant
var auto_delay_sec: float = 2.4
var reduced_motion: bool = false
var fullscreen_enabled: bool = false

# Live Music State (driven by Main Menu / Story Stage)
var desired_music_track: String = "morning"

# Runtime Transition Payload (when launching or loading into story_stage.tscn)
var pending_load_state: Dictionary = {}
var pending_player_name: String = "Rowan"

# Persistent Meta Progression (Endings, Unlocked CGs, Keepsakes seen)
var unlocked_endings: Array[String] = []
var unlocked_bgs: Array[String] = ["teahouse"]
var unlocked_keepsakes: Array[String] = []
var total_playthroughs: int = 0
var seen_nodes: Dictionary = {}

# Save Slots: "auto", "quick", "slot_1" .. "slot_6"
var save_slots: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	load_meta()
	load_saves()
	apply_display()
	apply_master_volume()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ke: InputEventKey = event as InputEventKey
		if ke.keycode == KEY_F11 or (ke.keycode == KEY_ENTER and ke.alt_pressed):
			set_fullscreen(not fullscreen_enabled)
			get_viewport().set_input_as_handled()


func get_chars_per_sec() -> float:
	match text_speed_idx:
		0:
			return 24.0
		1:
			return 46.0
		2:
			return 88.0
		_:
			return 9999.0


func get_text_speed_label() -> String:
	match text_speed_idx:
		0:
			return "Gentle (Slow)"
		1:
			return "Comfortable"
		2:
			return "Brisk (Fast)"
		_:
			return "Instant"


func set_fullscreen(enabled: bool) -> void:
	fullscreen_enabled = enabled
	apply_display()
	save_settings()
	settings_changed.emit()


func apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var target: int = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen_enabled else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != target:
		DisplayServer.window_set_mode(target)


func apply_master_volume() -> void:
	var bus_idx: int = AudioServer.get_bus_index(&"Master")
	if bus_idx >= 0:
		AudioServer.set_bus_volume_db(bus_idx, -80.0 if master_volume <= 0.005 else linear_to_db(master_volume))


func notify_settings_changed() -> void:
	apply_master_volume()
	save_settings()
	settings_changed.emit()


func set_music_track(track_id: String) -> void:
	if desired_music_track == track_id:
		return
	desired_music_track = track_id
	settings_changed.emit()


func unlock_bg(bg_id: String) -> void:
	if bg_id.is_empty():
		return
	if not unlocked_bgs.has(bg_id):
		unlocked_bgs.append(bg_id)
		save_meta()


func unlock_keepsake(k_id: String) -> void:
	if k_id.is_empty():
		return
	if not unlocked_keepsakes.has(k_id):
		unlocked_keepsakes.append(k_id)
		save_meta()


func unlock_ending(ending_id: String) -> void:
	if ending_id.is_empty():
		return
	if not unlocked_endings.has(ending_id):
		unlocked_endings.append(ending_id)
	total_playthroughs += 1
	save_meta()


func mark_node_seen(node_id: String) -> void:
	if not node_id.is_empty() and not seen_nodes.has(node_id):
		seen_nodes[node_id] = true


func is_node_seen(node_id: String) -> bool:
	return seen_nodes.has(node_id)


func write_save_slot(slot_key: String, payload: Dictionary) -> void:
	var copy: Dictionary = payload.duplicate(true)
	copy["saved_at"] = Time.get_datetime_string_from_system(false, true)
	save_slots[slot_key] = copy
	save_saves()
	save_meta()
	saves_changed.emit()


func get_save_slot(slot_key: String) -> Dictionary:
	if save_slots.has(slot_key) and save_slots[slot_key] is Dictionary:
		return (save_slots[slot_key] as Dictionary).duplicate(true)
	return {}


func delete_save_slot(slot_key: String) -> void:
	if save_slots.has(slot_key):
		save_slots.erase(slot_key)
		save_saves()
		saves_changed.emit()


func has_any_save() -> bool:
	return not save_slots.is_empty()


func get_latest_save_key() -> String:
	var best_key: String = ""
	var best_time: String = ""
	for k in save_slots.keys():
		var d: Variant = save_slots[k]
		if d is Dictionary:
			var ts: String = String((d as Dictionary).get("saved_at", ""))
			if best_key.is_empty() or ts >= best_time:
				best_key = String(k)
				best_time = ts
	return best_key


func save_settings() -> void:
	var data := {
		"master_volume": master_volume,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"voice_blips_enabled": voice_blips_enabled,
		"music_enabled": music_enabled,
		"music_mode": music_mode,
		"text_speed_idx": text_speed_idx,
		"auto_delay_sec": auto_delay_sec,
		"reduced_motion": reduced_motion,
		"fullscreen_enabled": fullscreen_enabled,
	}
	var f: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed as Dictionary
	master_volume = clampf(float(d.get("master_volume", master_volume)), 0.0, 1.0)
	music_volume = clampf(float(d.get("music_volume", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(d.get("sfx_volume", sfx_volume)), 0.0, 1.0)
	voice_blips_enabled = bool(d.get("voice_blips_enabled", voice_blips_enabled))
	music_enabled = bool(d.get("music_enabled", music_enabled))
	music_mode = String(d.get("music_mode", music_mode))
	text_speed_idx = clampi(int(d.get("text_speed_idx", text_speed_idx)), 0, 3)
	auto_delay_sec = clampf(float(d.get("auto_delay_sec", auto_delay_sec)), 0.8, 6.0)
	reduced_motion = bool(d.get("reduced_motion", reduced_motion))
	fullscreen_enabled = bool(d.get("fullscreen_enabled", fullscreen_enabled))


func save_meta() -> void:
	var data := {
		"unlocked_endings": unlocked_endings,
		"unlocked_bgs": unlocked_bgs,
		"unlocked_keepsakes": unlocked_keepsakes,
		"total_playthroughs": total_playthroughs,
		"seen_nodes": seen_nodes.keys(),
	}
	var f: FileAccess = FileAccess.open(META_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


func load_meta() -> void:
	if not FileAccess.file_exists(META_PATH):
		return
	var f: FileAccess = FileAccess.open(META_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed as Dictionary
	unlocked_endings.clear()
	for e in d.get("unlocked_endings", []):
		unlocked_endings.append(String(e))
	unlocked_bgs.clear()
	for b in d.get("unlocked_bgs", ["teahouse"]):
		unlocked_bgs.append(String(b))
	if not unlocked_bgs.has("teahouse"):
		unlocked_bgs.append("teahouse")
	unlocked_keepsakes.clear()
	for k in d.get("unlocked_keepsakes", []):
		unlocked_keepsakes.append(String(k))
	total_playthroughs = int(d.get("total_playthroughs", 0))
	seen_nodes.clear()
	for n in d.get("seen_nodes", []):
		seen_nodes[String(n)] = true


func save_saves() -> void:
	var f: FileAccess = FileAccess.open(SAVES_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(save_slots, "\t"))
		f.close()


func load_saves() -> void:
	if not FileAccess.file_exists(SAVES_PATH):
		return
	var f: FileAccess = FileAccess.open(SAVES_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		save_slots = parsed as Dictionary
