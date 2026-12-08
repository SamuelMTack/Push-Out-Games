extends Node
## Global autoload managing the active DancePackConfig, persistent player progress
## (scores, accuracies, ranks, full combos, clears), global gameplay settings,
## and per-level runtime custom background image & custom music overrides.

const ACTIVE_PACK_PATH := "res://config/dance_pack.tres"
const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"
const DANCE_GAME_SCENE := "res://scenes/dance_game.tscn"

enum MenuTab {
	HOME = 0,
	LEVELS = 1,
}

signal settings_changed
signal progress_changed
signal level_customized(level_index: int)

var pack: DancePackConfig
var current_level_index: int = 0
var pending_menu_tab: int = MenuTab.HOME

# Global user settings
var music_volume: float = 0.85
var sfx_enabled: bool = true
var sfx_volume: float = 0.78
var hit_sfx_enabled: bool = true
var audio_offset_ms: int = 0 # -150..+150 ms calibration
var up_scroll: bool = true
var beat_snap_colors: bool = false # false = per-lane neon colors, true = DDR 1/4 1/8 1/16 colors
var speed_multiplier: float = 1.0 # 0.75, 1.0, 1.25, 1.5, 2.0
var difficulty_mode: int = ChartGenerator.DIFF_STANDARD # 0=Chill, 1=Standard, 2=Turbo
var allow_alt_keys: bool = true # Arrow Keys ALWAYS active; optionally also WASD / DFJK
var no_fail_mode: bool = false
var auto_play_mode: bool = false
var particles_enabled: bool = true
var screen_pulse_enabled: bool = true
var show_timing_bar: bool = true
var unlock_all_levels: bool = true
var menu_music_preview: bool = true
var global_bg_dim_offset: float = 0.0 # -0.20..+0.35

# Persistent per-level records (level_idx -> Dictionary)
var _records: Dictionary = {}

# Persistent per-level runtime custom overrides (level_idx -> Dictionary):
#   title: String, bg_path: String, music_path: String, bpm: float,
#   offset_ms: int, bg_dim: float (-1 = default), crop_to_fill: int (-1=def, 0=fit, 1=fill)
var _custom_overrides: Dictionary = {}

# Cached decoded runtime assets so we don't re-parse files on every menu hover
var _bg_cache: Dictionary = {}    # path -> Texture2D
var _music_cache: Dictionary = {} # path -> AudioStream


func _ready() -> void:
	load_pack(ACTIVE_PACK_PATH)


func load_pack(path: String) -> void:
	var loaded: Resource = ResourceLoader.load(path)
	if loaded is DancePackConfig:
		pack = loaded as DancePackConfig
	else:
		push_warning("GameState: Could not load DancePackConfig at '%s'. Using fallback pack." % path)
		pack = DancePackConfig.new()
	_apply_pack_defaults()
	_load_save_data()
	progress_changed.emit()
	settings_changed.emit()


func apply_custom_pack(new_pack: DancePackConfig) -> void:
	if new_pack == null:
		return
	pack = new_pack
	_bg_cache.clear()
	_music_cache.clear()
	_apply_pack_defaults()
	_load_save_data()
	progress_changed.emit()
	settings_changed.emit()


func _apply_pack_defaults() -> void:
	if pack == null:
		return
	unlock_all_levels = pack.unlock_all_levels
	up_scroll = pack.up_scroll_default
	global_bg_dim_offset = pack.global_dim_bias


func get_save_path() -> String:
	var pid: String = pack.pack_id if (pack != null and not pack.pack_id.is_empty()) else "default"
	var clean: String = pid.to_lower().replace(" ", "_").replace("/", "_")
	return "user://dance_save_%s.cfg" % clean


func get_level_count() -> int:
	return pack.get_level_count() if pack != null else 10


func get_level_data(index: int) -> DanceLevelData:
	var clamped: int = clampi(index, 0, get_level_count() - 1)
	if pack != null:
		return pack.get_level_data(clamped)
	var fb := DanceLevelData.new()
	fb.level_title = "Stage %02d" % (clamped + 1)
	return fb


func get_override(index: int) -> Dictionary:
	if _custom_overrides.has(index):
		return (_custom_overrides[index] as Dictionary).duplicate(true)
	return {}


func has_custom_background(index: int) -> bool:
	var ov: Dictionary = _custom_overrides.get(index, {})
	var p: String = String(ov.get("bg_path", ""))
	return not p.is_empty() and (p.begins_with("res://") or FileAccess.file_exists(p))


func has_custom_music(index: int) -> bool:
	var ov: Dictionary = _custom_overrides.get(index, {})
	var p: String = String(ov.get("music_path", ""))
	return not p.is_empty() and (p.begins_with("res://") or FileAccess.file_exists(p))


func has_any_custom_override(index: int) -> bool:
	return _custom_overrides.has(index) and not (_custom_overrides[index] as Dictionary).is_empty()


func get_effective_title(index: int) -> String:
	var ov: Dictionary = _custom_overrides.get(index, {})
	var t: String = String(ov.get("title", "")).strip_edges()
	if not t.is_empty():
		return t
	return get_level_data(index).level_title


func get_effective_bpm(index: int) -> float:
	var ov: Dictionary = _custom_overrides.get(index, {})
	var b: float = float(ov.get("bpm", 0.0))
	if b >= 60.0 and b <= 240.0:
		return b
	return get_level_data(index).bpm


func get_effective_offset_sec(index: int) -> float:
	var base_off: float = get_level_data(index).music_offset_sec
	var ov: Dictionary = _custom_overrides.get(index, {})
	if ov.has("offset_ms"):
		base_off = float(int(ov["offset_ms"])) / 1000.0
	return base_off + float(audio_offset_ms) / 1000.0


func get_effective_bg_dim(index: int) -> float:
	var d: float = get_level_data(index).background_dim
	var ov: Dictionary = _custom_overrides.get(index, {})
	var ov_d: float = float(ov.get("bg_dim", -1.0))
	if ov_d >= 0.0:
		d = ov_d
	return clampf(d + global_bg_dim_offset, 0.08, 0.82)


func get_effective_crop_to_fill(index: int) -> bool:
	var ov: Dictionary = _custom_overrides.get(index, {})
	var mode: int = int(ov.get("crop_to_fill", -1))
	if mode == 0:
		return false
	if mode == 1:
		return true
	return get_level_data(index).background_crop_to_fill


func get_effective_background(index: int) -> Texture2D:
	var ov: Dictionary = _custom_overrides.get(index, {})
	var path: String = String(ov.get("bg_path", ""))
	if not path.is_empty():
		if _bg_cache.has(path) and _bg_cache[path] != null:
			return _bg_cache[path] as Texture2D
		var loaded: ImageTexture = AudioLoaderUtil.load_image_texture_from_path(path)
		if loaded != null:
			_bg_cache[path] = loaded
			return loaded
	if pack != null:
		return pack.get_pack_background(index)
	return get_level_data(index).get_resolved_background()


func get_effective_music(index: int) -> AudioStream:
	var ov: Dictionary = _custom_overrides.get(index, {})
	var path: String = String(ov.get("music_path", ""))
	if not path.is_empty():
		if _music_cache.has(path) and _music_cache[path] != null:
			return _music_cache[path] as AudioStream
		var loaded: AudioStream = AudioLoaderUtil.load_audio_stream_from_path(path)
		if loaded != null:
			_music_cache[path] = loaded
			return loaded
	if pack != null:
		return pack.get_pack_music(index)
	return get_level_data(index).get_resolved_music()


func set_level_override(index: int, override_dict: Dictionary) -> void:
	var clean: Dictionary = {}
	var t: String = String(override_dict.get("title", "")).strip_edges()
	var def_data: DanceLevelData = get_level_data(index)
	if not t.is_empty() and t != def_data.level_title:
		clean["title"] = t

	var bg_p: String = String(override_dict.get("bg_path", "")).strip_edges()
	if not bg_p.is_empty():
		clean["bg_path"] = bg_p
		_bg_cache.erase(bg_p)

	var mus_p: String = String(override_dict.get("music_path", "")).strip_edges()
	if not mus_p.is_empty():
		clean["music_path"] = mus_p
		_music_cache.erase(mus_p)

	var bpm_v: float = float(override_dict.get("bpm", 0.0))
	if bpm_v >= 60.0 and bpm_v <= 240.0 and absf(bpm_v - def_data.bpm) > 0.05:
		clean["bpm"] = bpm_v

	if override_dict.has("offset_ms"):
		var oms: int = clampi(int(override_dict["offset_ms"]), -1000, 1000)
		var def_ms: int = int(round(def_data.music_offset_sec * 1000.0))
		if oms != def_ms:
			clean["offset_ms"] = oms

	var dim_v: float = float(override_dict.get("bg_dim", -1.0))
	if dim_v >= 0.0 and absf(dim_v - def_data.background_dim) > 0.005:
		clean["bg_dim"] = clampf(dim_v, 0.10, 0.80)

	var crop_v: int = int(override_dict.get("crop_to_fill", -1))
	var def_crop: int = 1 if def_data.background_crop_to_fill else 0
	if crop_v >= 0 and crop_v != def_crop:
		clean["crop_to_fill"] = crop_v

	if clean.is_empty():
		_custom_overrides.erase(index)
	else:
		_custom_overrides[index] = clean

	save_data()
	level_customized.emit(index)


func reset_level_override(index: int) -> void:
	_custom_overrides.erase(index)
	save_data()
	level_customized.emit(index)


func is_level_unlocked(index: int) -> bool:
	if index <= 0 or unlock_all_levels:
		return true
	return is_level_cleared(index - 1)


func is_level_cleared(index: int) -> bool:
	var rec: Dictionary = _records.get(index, {})
	return bool(rec.get("cleared", false))


func get_level_record(index: int) -> Dictionary:
	var rec: Dictionary = _records.get(index, {})
	return {
		"cleared": bool(rec.get("cleared", false)),
		"score": int(rec.get("score", 0)),
		"accuracy": float(rec.get("accuracy", 0.0)),
		"max_combo": int(rec.get("max_combo", 0)),
		"rank": String(rec.get("rank", "")),
		"full_combo": bool(rec.get("full_combo", false)),
		"plays": int(rec.get("plays", 0)),
	}


func get_cleared_count() -> int:
	var c: int = 0
	for i in range(get_level_count()):
		if is_level_cleared(i):
			c += 1
	return c


func get_full_combo_count() -> int:
	var c: int = 0
	for i in range(get_level_count()):
		if bool(get_level_record(i)["full_combo"]):
			c += 1
	return c


func get_total_best_score() -> int:
	var total: int = 0
	for i in range(get_level_count()):
		total += int(get_level_record(i)["score"])
	return total


func get_next_unplayed_level() -> int:
	for i in range(get_level_count()):
		if not is_level_cleared(i) and is_level_unlocked(i):
			return i
	return clampi(current_level_index, 0, get_level_count() - 1)


static func compute_rank(accuracy_pct: float, full_combo: bool, misses: int) -> String:
	if accuracy_pct >= 99.0 and full_combo and misses == 0:
		return "SSS"
	if accuracy_pct >= 95.0:
		return "S+"
	if accuracy_pct >= 90.0:
		return "S"
	if accuracy_pct >= 80.0:
		return "A"
	if accuracy_pct >= 70.0:
		return "B"
	if accuracy_pct >= 60.0:
		return "C"
	return "D"


func record_stage_result(
	index: int,
	cleared: bool,
	score: int,
	accuracy_pct: float,
	max_combo: int,
	rank: String,
	full_combo: bool,
	is_auto_play: bool
) -> bool:
	var prev: Dictionary = get_level_record(index)
	var plays: int = int(prev["plays"]) + 1
	var is_new_best: bool = false

	# Don't overwrite player's legitimate high scores from an Auto-Play showcase run
	if is_auto_play:
		return false

	var best_score: int = int(prev["score"])
	if score > best_score:
		best_score = score
		is_new_best = true

	var best_acc: float = maxf(float(prev["accuracy"]), accuracy_pct)
	var best_combo: int = maxi(int(prev["max_combo"]), max_combo)
	var best_cleared: bool = bool(prev["cleared"]) or cleared
	var best_fc: bool = bool(prev["full_combo"]) or (cleared and full_combo)
	var best_rank: String = _higher_rank(String(prev["rank"]), rank) if cleared else String(prev["rank"])

	_records[index] = {
		"cleared": best_cleared,
		"score": best_score,
		"accuracy": best_acc,
		"max_combo": best_combo,
		"rank": best_rank,
		"full_combo": best_fc,
		"plays": plays,
	}
	save_data()
	progress_changed.emit()
	return is_new_best


static func _higher_rank(a: String, b: String) -> String:
	const ORDER := ["", "D", "C", "B", "A", "S", "S+", "SSS"]
	var ia: int = ORDER.find(a)
	var ib: int = ORDER.find(b)
	return b if ib > ia else a


func notify_settings_changed() -> void:
	save_data()
	settings_changed.emit()


func get_difficulty_mode_label(mode: int = -1) -> String:
	var m: int = difficulty_mode if mode < 0 else mode
	match m:
		ChartGenerator.DIFF_CHILL:
			return "CHILL"
		ChartGenerator.DIFF_TURBO:
			return "TURBO"
		_:
			return "STANDARD"


func cycle_speed_multiplier() -> float:
	const SPEEDS := [0.75, 1.0, 1.25, 1.5, 1.75, 2.0]
	var cur_idx: int = 1
	for i in range(SPEEDS.size()):
		if absf(speed_multiplier - float(SPEEDS[i])) < 0.05:
			cur_idx = i
			break
	speed_multiplier = float(SPEEDS[(cur_idx + 1) % SPEEDS.size()])
	notify_settings_changed()
	return speed_multiplier


func cycle_difficulty_mode() -> int:
	difficulty_mode = (difficulty_mode + 1) % 3
	notify_settings_changed()
	return difficulty_mode


func start_level(index: int) -> void:
	current_level_index = clampi(index, 0, get_level_count() - 1)
	get_tree().change_scene_to_file(DANCE_GAME_SCENE)


func go_to_menu(tab: int = MenuTab.HOME) -> void:
	pending_menu_tab = tab
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func reset_scores_only() -> void:
	_records.clear()
	save_data()
	progress_changed.emit()


func reset_all_progress() -> void:
	_records.clear()
	_custom_overrides.clear()
	_bg_cache.clear()
	_music_cache.clear()
	save_data()
	progress_changed.emit()
	for i in range(get_level_count()):
		level_customized.emit(i)


func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "music_volume", music_volume)
	cfg.set_value("settings", "sfx_enabled", sfx_enabled)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "hit_sfx_enabled", hit_sfx_enabled)
	cfg.set_value("settings", "audio_offset_ms", audio_offset_ms)
	cfg.set_value("settings", "up_scroll", up_scroll)
	cfg.set_value("settings", "beat_snap_colors", beat_snap_colors)
	cfg.set_value("settings", "speed_multiplier", speed_multiplier)
	cfg.set_value("settings", "difficulty_mode", difficulty_mode)
	cfg.set_value("settings", "allow_alt_keys", allow_alt_keys)
	cfg.set_value("settings", "no_fail_mode", no_fail_mode)
	cfg.set_value("settings", "particles_enabled", particles_enabled)
	cfg.set_value("settings", "screen_pulse_enabled", screen_pulse_enabled)
	cfg.set_value("settings", "show_timing_bar", show_timing_bar)
	cfg.set_value("settings", "unlock_all_levels", unlock_all_levels)
	cfg.set_value("settings", "menu_music_preview", menu_music_preview)
	cfg.set_value("settings", "global_bg_dim_offset", global_bg_dim_offset)

	for idx_var in _records.keys():
		var idx: int = int(idx_var)
		var sec: String = "record_%02d" % idx
		var r: Dictionary = _records[idx]
		cfg.set_value(sec, "cleared", bool(r.get("cleared", false)))
		cfg.set_value(sec, "score", int(r.get("score", 0)))
		cfg.set_value(sec, "accuracy", float(r.get("accuracy", 0.0)))
		cfg.set_value(sec, "max_combo", int(r.get("max_combo", 0)))
		cfg.set_value(sec, "rank", String(r.get("rank", "")))
		cfg.set_value(sec, "full_combo", bool(r.get("full_combo", false)))
		cfg.set_value(sec, "plays", int(r.get("plays", 0)))

	for idx_var in _custom_overrides.keys():
		var idx: int = int(idx_var)
		var sec: String = "custom_%02d" % idx
		var ov: Dictionary = _custom_overrides[idx]
		for k_var in ov.keys():
			cfg.set_value(sec, String(k_var), ov[k_var])

	cfg.save(get_save_path())


func _load_save_data() -> void:
	_records.clear()
	_custom_overrides.clear()
	var cfg := ConfigFile.new()
	if cfg.load(get_save_path()) != OK:
		return

	music_volume = clampf(float(cfg.get_value("settings", "music_volume", music_volume)), 0.0, 1.0)
	sfx_enabled = bool(cfg.get_value("settings", "sfx_enabled", sfx_enabled))
	sfx_volume = clampf(float(cfg.get_value("settings", "sfx_volume", sfx_volume)), 0.0, 1.0)
	hit_sfx_enabled = bool(cfg.get_value("settings", "hit_sfx_enabled", hit_sfx_enabled))
	audio_offset_ms = clampi(int(cfg.get_value("settings", "audio_offset_ms", audio_offset_ms)), -150, 150)
	up_scroll = bool(cfg.get_value("settings", "up_scroll", up_scroll))
	beat_snap_colors = bool(cfg.get_value("settings", "beat_snap_colors", beat_snap_colors))
	speed_multiplier = clampf(float(cfg.get_value("settings", "speed_multiplier", speed_multiplier)), 0.75, 2.0)
	difficulty_mode = clampi(int(cfg.get_value("settings", "difficulty_mode", difficulty_mode)), 0, 2)
	allow_alt_keys = bool(cfg.get_value("settings", "allow_alt_keys", allow_alt_keys))
	no_fail_mode = bool(cfg.get_value("settings", "no_fail_mode", no_fail_mode))
	particles_enabled = bool(cfg.get_value("settings", "particles_enabled", particles_enabled))
	screen_pulse_enabled = bool(cfg.get_value("settings", "screen_pulse_enabled", screen_pulse_enabled))
	show_timing_bar = bool(cfg.get_value("settings", "show_timing_bar", show_timing_bar))
	unlock_all_levels = bool(cfg.get_value("settings", "unlock_all_levels", unlock_all_levels))
	menu_music_preview = bool(cfg.get_value("settings", "menu_music_preview", menu_music_preview))
	global_bg_dim_offset = clampf(float(cfg.get_value("settings", "global_bg_dim_offset", global_bg_dim_offset)), -0.25, 0.35)

	for i in range(get_level_count()):
		var rsec: String = "record_%02d" % i
		if cfg.has_section(rsec):
			_records[i] = {
				"cleared": bool(cfg.get_value(rsec, "cleared", false)),
				"score": int(cfg.get_value(rsec, "score", 0)),
				"accuracy": float(cfg.get_value(rsec, "accuracy", 0.0)),
				"max_combo": int(cfg.get_value(rsec, "max_combo", 0)),
				"rank": String(cfg.get_value(rsec, "rank", "")),
				"full_combo": bool(cfg.get_value(rsec, "full_combo", false)),
				"plays": int(cfg.get_value(rsec, "plays", 0)),
			}
		var csec: String = "custom_%02d" % i
		if cfg.has_section(csec):
			var ov: Dictionary = {}
			for k in cfg.get_section_keys(csec):
				ov[k] = cfg.get_value(csec, k)
			if not ov.is_empty():
				_custom_overrides[i] = ov
