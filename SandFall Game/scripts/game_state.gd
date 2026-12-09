extends Node
## Global autoload managing SandFallConfig, persistent Alchemy Codex discoveries,
## completed challenges, Alchemy Score, visual/audio settings, and 4 world snapshot slots.

const CONFIG_PATH := "res://config/sandfall_config.tres"
const SAVE_PATH := "user://sandfall_save.cfg"
const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"
const GAME_SCENE := "res://scenes/sandfall_game.tscn"
const SNAPSHOT_SLOTS := 4

signal progress_changed
signal settings_changed
signal reaction_discovered(reaction_id: String, points: int)
signal challenge_completed(challenge_id: String, reward: int)

var config: SandFallConfig

# Launch routing from Main Menu -> Game
var pending_preset_id: String = "terrarium"
var pending_challenge_id: String = ""
var pending_open_codex: bool = false

# Persistent progression
var alchemy_score: int = 0
var discovered_reactions: Dictionary = {} # reaction_id -> true
var completed_challenges: Dictionary = {} # challenge_id -> true
var total_fireworks_launched: int = 0
var total_explosions: int = 0

# Persistent settings
var sound_enabled: bool = true
var sfx_volume: float = 0.85 # 0.0..1.0
var bloom_strength: float = 1.15
var show_grid: bool = false
var show_chunks: bool = false
var screen_shake_enabled: bool = true
var high_res_grid: bool = true # true = 256x144, false = 192x112 (ultra-fast)


func _ready() -> void:
	Elements.ensure_init()
	Reactions.ensure_init()
	_load_config()
	_load_save()


func _load_config() -> void:
	var res: Resource = ResourceLoader.load(CONFIG_PATH)
	if res is SandFallConfig:
		config = res as SandFallConfig
	else:
		config = SandFallConfig.new()
	bloom_strength = config.default_bloom_strength
	show_grid = config.default_show_grid
	screen_shake_enabled = config.default_screen_shake
	pending_preset_id = config.default_preset_id


func get_active_grid_size() -> Vector2i:
	if high_res_grid:
		return Vector2i(config.grid_width, config.grid_height)
	return Vector2i(192, 112)


func record_reaction(reaction_id: String) -> bool:
	Reactions.ensure_init()
	if not Reactions.by_id.has(reaction_id):
		return false
	if discovered_reactions.has(reaction_id):
		return false
	discovered_reactions[reaction_id] = true
	var info: Dictionary = Reactions.by_id[reaction_id]
	var pts: int = int(info.get("points", 50))
	alchemy_score += pts
	save_progress()
	reaction_discovered.emit(reaction_id, pts)
	progress_changed.emit()
	return true


func complete_challenge(challenge_id: String) -> bool:
	Reactions.ensure_init()
	var info: Dictionary = Reactions.get_challenge(challenge_id)
	if info.is_empty():
		return false
	var first_time: bool = not completed_challenges.has(challenge_id)
	if first_time:
		completed_challenges[challenge_id] = true
		var reward: int = int(info.get("reward", 250))
		alchemy_score += reward
		save_progress()
		challenge_completed.emit(challenge_id, reward)
		progress_changed.emit()
	return first_time


func get_discovered_count() -> int:
	return discovered_reactions.size()


func get_total_reactions() -> int:
	Reactions.ensure_init()
	return Reactions.list.size()


func get_completed_challenge_count() -> int:
	return completed_challenges.size()


func get_total_challenges() -> int:
	Reactions.ensure_init()
	return Reactions.challenges.size()


func reset_progress() -> void:
	alchemy_score = 0
	discovered_reactions.clear()
	completed_challenges.clear()
	total_fireworks_launched = 0
	total_explosions = 0
	save_progress()
	progress_changed.emit()


func save_settings() -> void:
	save_progress()
	settings_changed.emit()


func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "alchemy_score", alchemy_score)
	cfg.set_value("progress", "discovered_reactions", discovered_reactions.keys())
	cfg.set_value("progress", "completed_challenges", completed_challenges.keys())
	cfg.set_value("progress", "total_fireworks", total_fireworks_launched)
	cfg.set_value("progress", "total_explosions", total_explosions)

	cfg.set_value("settings", "sound_enabled", sound_enabled)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "bloom_strength", bloom_strength)
	cfg.set_value("settings", "show_grid", show_grid)
	cfg.set_value("settings", "show_chunks", show_chunks)
	cfg.set_value("settings", "screen_shake_enabled", screen_shake_enabled)
	cfg.set_value("settings", "high_res_grid", high_res_grid)
	cfg.save(SAVE_PATH)


func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	alchemy_score = int(cfg.get_value("progress", "alchemy_score", 0))
	total_fireworks_launched = int(cfg.get_value("progress", "total_fireworks", 0))
	total_explosions = int(cfg.get_value("progress", "total_explosions", 0))

	discovered_reactions.clear()
	var dr_raw: Variant = cfg.get_value("progress", "discovered_reactions", [])
	if dr_raw is Array:
		for k in (dr_raw as Array):
			discovered_reactions[String(k)] = true

	completed_challenges.clear()
	var cc_raw: Variant = cfg.get_value("progress", "completed_challenges", [])
	if cc_raw is Array:
		for k in (cc_raw as Array):
			completed_challenges[String(k)] = true

	sound_enabled = bool(cfg.get_value("settings", "sound_enabled", true))
	sfx_volume = clampf(float(cfg.get_value("settings", "sfx_volume", 0.85)), 0.0, 1.0)
	bloom_strength = clampf(float(cfg.get_value("settings", "bloom_strength", config.default_bloom_strength)), 0.0, 2.2)
	show_grid = bool(cfg.get_value("settings", "show_grid", config.default_show_grid))
	show_chunks = bool(cfg.get_value("settings", "show_chunks", false))
	screen_shake_enabled = bool(cfg.get_value("settings", "screen_shake_enabled", config.default_screen_shake))
	high_res_grid = bool(cfg.get_value("settings", "high_res_grid", true))


# ------------------------------------------------------------------------------
# 4-SLOT WORLD SNAPSHOT PERSISTENCE
# ------------------------------------------------------------------------------

func _slot_data_path(slot: int) -> String:
	return "user://sandfall_slot_%d.dat" % clampi(slot, 0, SNAPSHOT_SLOTS - 1)


func _slot_thumb_path(slot: int) -> String:
	return "user://sandfall_slot_%d.png" % clampi(slot, 0, SNAPSHOT_SLOTS - 1)


func save_snapshot(slot: int, sim: SandSim, label_text: String = "") -> bool:
	var data: Dictionary = sim.export_snapshot()
	var dt_dict: Dictionary = Time.get_datetime_dict_from_system()
	var stamp_str: String = "%02d:%02d  •  %s px" % [
		int(dt_dict.get("hour", 0)),
		int(dt_dict.get("minute", 0)),
		UiThemeFactory.format_int(sim.total_particles),
	]
	data["label"] = label_text if not label_text.is_empty() else ("World Slot %d" % (slot + 1))
	data["meta"] = stamp_str

	var f: FileAccess = FileAccess.open(_slot_data_path(slot), FileAccess.WRITE)
	if f == null:
		return false
	f.store_var(data, false)
	f.close()

	var thumb: Image = sim.build_thumbnail_image()
	thumb.save_png(_slot_thumb_path(slot))
	return true


func load_snapshot(slot: int) -> Dictionary:
	var path: String = _slot_data_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var raw: Variant = f.get_var(false)
	f.close()
	if raw is Dictionary:
		return raw as Dictionary
	return {}


func delete_snapshot(slot: int) -> void:
	var dp: String = _slot_data_path(slot)
	var tp: String = _slot_thumb_path(slot)
	if FileAccess.file_exists(dp):
		DirAccess.remove_absolute(dp)
	if FileAccess.file_exists(tp):
		DirAccess.remove_absolute(tp)


func get_snapshot_info(slot: int) -> Dictionary:
	var data: Dictionary = load_snapshot(slot)
	if data.is_empty():
		return {"exists": false}
	var thumb_tex: ImageTexture = null
	var tp: String = _slot_thumb_path(slot)
	if FileAccess.file_exists(tp):
		var img := Image.new()
		if img.load(tp) == OK:
			thumb_tex = ImageTexture.create_from_image(img)
	return {
		"exists": true,
		"label": String(data.get("label", "Slot %d" % (slot + 1))),
		"meta": String(data.get("meta", "")),
		"particles": int(data.get("particles", 0)),
		"w": int(data.get("w", 256)),
		"h": int(data.get("h", 144)),
		"thumb": thumb_tex,
	}


func export_canvas_png(canvas: SandCanvas) -> String:
	var img: Image = canvas.capture_png_image()
	var ts: int = int(Time.get_unix_time_from_system())
	var out_path: String = "user://sandfall_capture_%d.png" % ts
	if img.save_png(out_path) == OK:
		return ProjectSettings.globalize_path(out_path)
	return ""
