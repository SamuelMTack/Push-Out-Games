extends Node
## Global autoload managing JumperPackConfig, persistent progression (points bank,
## lifetime stats, best records, unlockable characters, discovered evolution stages),
## evolution rule settings, and per-character/per-stage runtime image & threshold overrides.

const ACTIVE_PACK_PATH := "res://config/jumper_pack.tres"
const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"
const JUMPER_GAME_SCENE := "res://scenes/jumper_game.tscn"

enum MenuTab {
	HOME = 0,
	CHARACTERS = 1,
	ALBUM = 2,
}

enum EvolutionMode {
	BOTH = 0,      # Must satisfy BOTH min_points AND min_platforms
	EITHER = 1,    # Evolves as soon as EITHER min_points OR min_platforms is met
	POINTS = 2,    # Evolves based on run Points only
	PLATFORMS = 3, # Evolves based on Platforms Passed only
}

enum FrameStyle {
	CUTOUT = 0,
	CIRCLE = 1,
	NEON_CARD = 2,
	FIT_FULL = 3,
}

signal progress_changed
signal settings_changed
signal character_customized(char_index: int)
signal character_unlocked(char_index: int)

var pack: JumperPackConfig
var pending_menu_tab: int = MenuTab.HOME
var selected_character_index: int = 0

# Persistent progression
var bank_points: int = 0
var lifetime_points: int = 0
var lifetime_platforms: int = 0
var best_run_points: int = 0
var best_run_platforms: int = 0
var total_runs: int = 0
var unlocked_characters: Dictionary = {}   # int char_idx -> true
var discovered_stages: Dictionary = {}     # "c_s" -> true (permanently discovered by reaching in-run)
var character_best_stage: Dictionary = {}  # int char_idx -> highest stage_idx reached

# Settings
var sound_enabled: bool = true
var mouse_steering: bool = false
var particles_enabled: bool = true
var screen_shake_enabled: bool = true
var show_milestone_lines: bool = true
var evolution_mode: int = EvolutionMode.BOTH

# Custom runtime overrides:
#   _char_overrides[char_idx] = { "name": String, "frame_style": int }
#   _stage_overrides["c_s"] = {
#       "image_path": String, "stage_name": String,
#       "min_points": int, "min_platforms": int,
#       "remove_bg": bool, "bg_tolerance": float, "scale": float
#   }
var _char_overrides: Dictionary = {}
var _stage_overrides: Dictionary = {}
var _tex_cache: Dictionary = {} # "c_s" -> Texture2D


func _ready() -> void:
	load_pack(ACTIVE_PACK_PATH)


func load_pack(path: String) -> void:
	var loaded: Resource = ResourceLoader.load(path)
	if loaded is JumperPackConfig:
		pack = loaded as JumperPackConfig
	else:
		push_warning("GameState: Could not load JumperPackConfig at '%s'. Creating fallback pack." % path)
		pack = JumperPackConfig.new()
	_apply_pack_defaults()
	_load_save()
	_ensure_defaults_unlocked()
	progress_changed.emit()
	settings_changed.emit()


func _apply_pack_defaults() -> void:
	if pack != null:
		evolution_mode = clampi(pack.default_evolution_mode, 0, 3)


func _ensure_defaults_unlocked() -> void:
	var n: int = get_character_count()
	for i in range(n):
		var c: CharacterData = get_character(i)
		if c.unlocked_by_default or i == 0:
			unlocked_characters[i] = true
			discovered_stages[_stage_key(i, 0)] = true
	selected_character_index = clampi(selected_character_index, 0, maxi(0, n - 1))
	if not is_character_unlocked(selected_character_index):
		selected_character_index = 0


func get_save_path() -> String:
	var pid: String = pack.pack_id if (pack != null and not pack.pack_id.is_empty()) else "default"
	var clean: String = pid.to_lower().replace(" ", "_").replace("/", "_")
	return "user://jumper_save_%s.cfg" % clean


func get_character_count() -> int:
	return maxi(1, pack.get_character_count()) if pack != null else 1


func get_character(char_index: int) -> CharacterData:
	if pack != null and pack.get_character_count() > 0:
		return pack.get_character(char_index)
	var fb := CharacterData.new()
	fb.unlocked_by_default = true
	return fb


func get_stage_count(char_index: int) -> int:
	return get_character(char_index).get_stage_count()


func get_stage_data(char_index: int, stage_index: int) -> CharacterStageData:
	return get_character(char_index).get_stage(stage_index)


func get_character_display_name(char_index: int) -> String:
	if _char_overrides.has(char_index):
		var ov: Dictionary = _char_overrides[char_index]
		var custom_name: String = String(ov.get("name", "")).strip_edges()
		if not custom_name.is_empty():
			return custom_name
	return get_character(char_index).display_name


func get_character_frame_style(char_index: int) -> int:
	if _char_overrides.has(char_index):
		var ov: Dictionary = _char_overrides[char_index]
		if ov.has("frame_style"):
			return clampi(int(ov["frame_style"]), 0, 3)
	return pack.default_frame_style if pack != null else FrameStyle.CUTOUT


func get_stage_name(char_index: int, stage_index: int) -> String:
	var k: String = _stage_key(char_index, stage_index)
	if _stage_overrides.has(k):
		var s: String = String((_stage_overrides[k] as Dictionary).get("stage_name", "")).strip_edges()
		if not s.is_empty():
			return s
	return get_stage_data(char_index, stage_index).stage_name


func get_stage_min_points(char_index: int, stage_index: int) -> int:
	var k: String = _stage_key(char_index, stage_index)
	if _stage_overrides.has(k) and (_stage_overrides[k] as Dictionary).has("min_points"):
		return maxi(0, int((_stage_overrides[k] as Dictionary)["min_points"]))
	return maxi(0, get_stage_data(char_index, stage_index).min_points)


func get_stage_min_platforms(char_index: int, stage_index: int) -> int:
	var k: String = _stage_key(char_index, stage_index)
	if _stage_overrides.has(k) and (_stage_overrides[k] as Dictionary).has("min_platforms"):
		return maxi(0, int((_stage_overrides[k] as Dictionary)["min_platforms"]))
	return maxi(0, get_stage_data(char_index, stage_index).min_platforms)


func get_stage_scale(char_index: int, stage_index: int) -> float:
	var k: String = _stage_key(char_index, stage_index)
	if _stage_overrides.has(k) and (_stage_overrides[k] as Dictionary).has("scale"):
		return clampf(float((_stage_overrides[k] as Dictionary)["scale"]), 0.65, 1.65)
	return get_stage_data(char_index, stage_index).visual_scale


func get_stage_override(char_index: int, stage_index: int) -> Dictionary:
	var k: String = _stage_key(char_index, stage_index)
	if _stage_overrides.has(k):
		return (_stage_overrides[k] as Dictionary).duplicate(true)
	return {}


func has_custom_stage_image(char_index: int, stage_index: int) -> bool:
	var k: String = _stage_key(char_index, stage_index)
	if not _stage_overrides.has(k):
		return false
	var p: String = String((_stage_overrides[k] as Dictionary).get("image_path", ""))
	return not p.is_empty() and FileAccess.file_exists(p)


func get_stage_texture(char_index: int, stage_index: int) -> Texture2D:
	var k: String = _stage_key(char_index, stage_index)
	if _tex_cache.has(k):
		var cached: Variant = _tex_cache[k]
		if cached is Texture2D:
			return cached as Texture2D

	var ch: CharacterData = get_character(char_index)
	var st: CharacterStageData = ch.get_stage(stage_index)
	var ov: Dictionary = _stage_overrides.get(k, {})
	var custom_path: String = String(ov.get("image_path", ""))
	var remove_bg: bool = bool(ov.get("remove_bg", false))
	var tol: float = float(ov.get("bg_tolerance", 0.22))
	var default_tex: Texture2D = ch.get_default_stage_texture(stage_index)
	var tex: Texture2D = ImageUploadUtil.build_stage_texture(
		custom_path,
		default_tex,
		st.fallback_image_path,
		remove_bg,
		tol
	)
	if tex != null:
		_tex_cache[k] = tex
	return tex


func evaluate_stage_for_run(char_index: int, run_points: int, run_platforms: int) -> int:
	## Returns the highest stage index earned given the current run's Points and Platforms Passed.
	var count: int = get_stage_count(char_index)
	var best: int = 0
	for s in range(1, count):
		var req_pts: int = get_stage_min_points(char_index, s)
		var req_plat: int = get_stage_min_platforms(char_index, s)
		var pts_ok: bool = run_points >= req_pts
		var plat_ok: bool = run_platforms >= req_plat
		var qualifies: bool = false
		match evolution_mode:
			EvolutionMode.BOTH:
				qualifies = pts_ok and plat_ok
			EvolutionMode.EITHER:
				qualifies = pts_ok or plat_ok
			EvolutionMode.POINTS:
				qualifies = pts_ok
			EvolutionMode.PLATFORMS:
				qualifies = plat_ok
		if qualifies:
			best = s
		else:
			# Check later stages too in case user set custom out-of-order thresholds
			pass
	return best


func get_evolution_mode_short_label(mode: int = -1) -> String:
	var m: int = evolution_mode if mode < 0 else mode
	match m:
		EvolutionMode.EITHER:
			return "PTS OR PLATS"
		EvolutionMode.POINTS:
			return "POINTS ONLY"
		EvolutionMode.PLATFORMS:
			return "PLATFORMS ONLY"
		_:
			return "PTS & PLATS"


func cycle_evolution_mode() -> void:
	evolution_mode = (evolution_mode + 1) % 4
	save_all()
	settings_changed.emit()


# ============================ CHARACTER UNLOCKS ============================

func is_character_unlocked(char_index: int) -> bool:
	var c: CharacterData = get_character(char_index)
	if c.unlocked_by_default or char_index == 0:
		return true
	return bool(unlocked_characters.get(char_index, false))


func get_unlocked_character_count() -> int:
	var total: int = 0
	for i in range(get_character_count()):
		if is_character_unlocked(i):
			total += 1
	return total


func can_afford_character(char_index: int) -> bool:
	if is_character_unlocked(char_index):
		return false
	return bank_points >= get_character(char_index).unlock_cost_points


func try_unlock_character(char_index: int) -> bool:
	if is_character_unlocked(char_index):
		return true
	var c: CharacterData = get_character(char_index)
	if bank_points < c.unlock_cost_points:
		return false
	bank_points -= c.unlock_cost_points
	unlocked_characters[char_index] = true
	discovered_stages[_stage_key(char_index, 0)] = true
	selected_character_index = char_index
	save_all()
	character_unlocked.emit(char_index)
	progress_changed.emit()
	return true


func select_character(char_index: int) -> bool:
	if not is_character_unlocked(char_index):
		return false
	selected_character_index = clampi(char_index, 0, get_character_count() - 1)
	save_all()
	progress_changed.emit()
	return true


func get_next_locked_character_index() -> int:
	var best_idx: int = -1
	var best_cost: int = 1 << 30
	for i in range(get_character_count()):
		if not is_character_unlocked(i):
			var cost: int = get_character(i).unlock_cost_points
			if cost < best_cost:
				best_cost = cost
				best_idx = i
	return best_idx


func mark_stage_discovered(char_index: int, stage_index: int) -> bool:
	var k: String = _stage_key(char_index, stage_index)
	var was_new: bool = not bool(discovered_stages.get(k, false))
	discovered_stages[k] = true
	var prev_best: int = int(character_best_stage.get(char_index, 0))
	if stage_index > prev_best:
		character_best_stage[char_index] = stage_index
	if was_new or stage_index > prev_best:
		save_all()
		progress_changed.emit()
	return was_new


func is_stage_discovered(char_index: int, stage_index: int) -> bool:
	if stage_index == 0 and is_character_unlocked(char_index):
		return true
	return bool(discovered_stages.get(_stage_key(char_index, stage_index), false))


func get_discovered_stage_count(char_index: int = -1) -> int:
	var total: int = 0
	if char_index >= 0:
		for s in range(get_stage_count(char_index)):
			if is_stage_discovered(char_index, s):
				total += 1
		return total
	for c in range(get_character_count()):
		for s in range(get_stage_count(c)):
			if is_stage_discovered(c, s):
				total += 1
	return total


func get_total_stage_count() -> int:
	var total: int = 0
	for c in range(get_character_count()):
		total += get_stage_count(c)
	return total


func record_completed_run(char_index: int, run_points: int, run_platforms: int, max_stage_idx: int) -> Dictionary:
	## Banks points, updates high scores, marks discovered stages, and checks platform-milestone unlocks.
	var new_best_pts: bool = run_points > best_run_points
	var new_best_plat: bool = run_platforms > best_run_platforms
	best_run_points = maxi(best_run_points, run_points)
	best_run_platforms = maxi(best_run_platforms, run_platforms)
	bank_points += maxi(0, run_points)
	lifetime_points += maxi(0, run_points)
	lifetime_platforms += maxi(0, run_platforms)
	total_runs += 1

	for s in range(0, max_stage_idx + 1):
		discovered_stages[_stage_key(char_index, s)] = true
	character_best_stage[char_index] = maxi(int(character_best_stage.get(char_index, 0)), max_stage_idx)

	# Check alt-platform skill auto-unlocks!
	var auto_unlocked: Array[int] = []
	for i in range(get_character_count()):
		if is_character_unlocked(i):
			continue
		var c: CharacterData = get_character(i)
		if c.unlock_alt_platforms > 0 and run_platforms >= c.unlock_alt_platforms:
			unlocked_characters[i] = true
			discovered_stages[_stage_key(i, 0)] = true
			auto_unlocked.append(i)
			character_unlocked.emit(i)

	save_all()
	progress_changed.emit()
	return {
		"new_best_points": new_best_pts,
		"new_best_platforms": new_best_plat,
		"auto_unlocked": auto_unlocked,
	}


# ============================ LIVE CUSTOMIZATION ============================

func set_character_override(char_index: int, custom_name: String, frame_style: int) -> void:
	_char_overrides[char_index] = {
		"name": custom_name.strip_edges(),
		"frame_style": clampi(frame_style, 0, 3),
	}
	save_all()
	character_customized.emit(char_index)


func set_stage_override(char_index: int, stage_index: int, data: Dictionary) -> void:
	var k: String = _stage_key(char_index, stage_index)
	_stage_overrides[k] = data.duplicate(true)
	_tex_cache.erase(k)
	save_all()
	character_customized.emit(char_index)


func apply_image_to_all_stages(char_index: int, source_path: String, remove_bg: bool, bg_tolerance: float) -> bool:
	var img: Image = ImageUploadUtil.load_image_from_path(source_path)
	if img == null or img.is_empty():
		return false
	for s in range(get_stage_count(char_index)):
		var saved: String = ImageUploadUtil.save_uploaded_stage_from_image(char_index, s, img)
		if saved.is_empty():
			continue
		var cur: Dictionary = get_stage_override(char_index, s)
		cur["image_path"] = saved
		cur["remove_bg"] = remove_bg
		cur["bg_tolerance"] = bg_tolerance
		_stage_overrides[_stage_key(char_index, s)] = cur
		_tex_cache.erase(_stage_key(char_index, s))
	save_all()
	character_customized.emit(char_index)
	return true


func reset_stage_override(char_index: int, stage_index: int) -> void:
	var k: String = _stage_key(char_index, stage_index)
	_stage_overrides.erase(k)
	_tex_cache.erase(k)
	ImageUploadUtil.delete_custom_stage_file(char_index, stage_index)
	save_all()
	character_customized.emit(char_index)


func reset_character_overrides(char_index: int) -> void:
	_char_overrides.erase(char_index)
	for s in range(get_stage_count(char_index)):
		var k: String = _stage_key(char_index, s)
		_stage_overrides.erase(k)
		_tex_cache.erase(k)
		ImageUploadUtil.delete_custom_stage_file(char_index, s)
	save_all()
	character_customized.emit(char_index)


# ============================ SETTINGS & SAVE ============================

func toggle_setting(key: StringName) -> void:
	match key:
		&"sound":
			sound_enabled = not sound_enabled
		&"mouse_steering":
			mouse_steering = not mouse_steering
		&"particles":
			particles_enabled = not particles_enabled
		&"screen_shake":
			screen_shake_enabled = not screen_shake_enabled
		&"milestone_lines":
			show_milestone_lines = not show_milestone_lines
	save_all()
	settings_changed.emit()


func unlock_all_characters_sandbox() -> void:
	for i in range(get_character_count()):
		unlocked_characters[i] = true
		discovered_stages[_stage_key(i, 0)] = true
	save_all()
	progress_changed.emit()


func reset_all_progress() -> void:
	bank_points = 0
	lifetime_points = 0
	lifetime_platforms = 0
	best_run_points = 0
	best_run_platforms = 0
	total_runs = 0
	unlocked_characters.clear()
	discovered_stages.clear()
	character_best_stage.clear()
	selected_character_index = 0
	_ensure_defaults_unlocked()
	save_all()
	progress_changed.emit()


func save_all() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "bank_points", bank_points)
	cfg.set_value("progress", "lifetime_points", lifetime_points)
	cfg.set_value("progress", "lifetime_platforms", lifetime_platforms)
	cfg.set_value("progress", "best_run_points", best_run_points)
	cfg.set_value("progress", "best_run_platforms", best_run_platforms)
	cfg.set_value("progress", "total_runs", total_runs)
	cfg.set_value("progress", "selected_character", selected_character_index)
	cfg.set_value("progress", "unlocked_characters", unlocked_characters)
	cfg.set_value("progress", "discovered_stages", discovered_stages)
	cfg.set_value("progress", "character_best_stage", character_best_stage)

	cfg.set_value("settings", "sound_enabled", sound_enabled)
	cfg.set_value("settings", "mouse_steering", mouse_steering)
	cfg.set_value("settings", "particles_enabled", particles_enabled)
	cfg.set_value("settings", "screen_shake_enabled", screen_shake_enabled)
	cfg.set_value("settings", "show_milestone_lines", show_milestone_lines)
	cfg.set_value("settings", "evolution_mode", evolution_mode)

	cfg.set_value("custom", "char_overrides", _char_overrides)
	cfg.set_value("custom", "stage_overrides", _stage_overrides)
	cfg.save(get_save_path())


func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(get_save_path()) != OK:
		return
	bank_points = int(cfg.get_value("progress", "bank_points", 0))
	lifetime_points = int(cfg.get_value("progress", "lifetime_points", 0))
	lifetime_platforms = int(cfg.get_value("progress", "lifetime_platforms", 0))
	best_run_points = int(cfg.get_value("progress", "best_run_points", 0))
	best_run_platforms = int(cfg.get_value("progress", "best_run_platforms", 0))
	total_runs = int(cfg.get_value("progress", "total_runs", 0))
	selected_character_index = int(cfg.get_value("progress", "selected_character", 0))

	var u_raw: Variant = cfg.get_value("progress", "unlocked_characters", {})
	if u_raw is Dictionary:
		unlocked_characters = (u_raw as Dictionary).duplicate(true)
	var d_raw: Variant = cfg.get_value("progress", "discovered_stages", {})
	if d_raw is Dictionary:
		discovered_stages = (d_raw as Dictionary).duplicate(true)
	var b_raw: Variant = cfg.get_value("progress", "character_best_stage", {})
	if b_raw is Dictionary:
		character_best_stage = (b_raw as Dictionary).duplicate(true)

	sound_enabled = bool(cfg.get_value("settings", "sound_enabled", true))
	mouse_steering = bool(cfg.get_value("settings", "mouse_steering", false))
	particles_enabled = bool(cfg.get_value("settings", "particles_enabled", true))
	screen_shake_enabled = bool(cfg.get_value("settings", "screen_shake_enabled", true))
	show_milestone_lines = bool(cfg.get_value("settings", "show_milestone_lines", true))
	evolution_mode = clampi(int(cfg.get_value("settings", "evolution_mode", evolution_mode)), 0, 3)

	var co_raw: Variant = cfg.get_value("custom", "char_overrides", {})
	if co_raw is Dictionary:
		_char_overrides = (co_raw as Dictionary).duplicate(true)
	var so_raw: Variant = cfg.get_value("custom", "stage_overrides", {})
	if so_raw is Dictionary:
		_stage_overrides = (so_raw as Dictionary).duplicate(true)
	_tex_cache.clear()


func _stage_key(char_index: int, stage_index: int) -> String:
	return "%d_%d" % [char_index, stage_index]
