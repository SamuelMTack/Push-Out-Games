extends Node
## Global autoload storing the active Match3PackConfig, saved unlocked gallery images,
## per-level best scores, user preferences, and scene transitions.
##
## To point the whole game at a different pack resource, update `ACTIVE_PACK_PATH`
## below or assign `custom_pack` on the root `MainMenu` node.

const ACTIVE_PACK_PATH := "res://config/match3_pack.tres"
const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"
const MATCH3_GAME_SCENE := "res://scenes/match3_game.tscn"

enum MenuTab {
	HOME = 0,
	LEVELS = 1,
	GALLERY = 2,
}

signal settings_changed
signal progress_changed
signal image_unlocked(level_index: int, stage_index: int)

var pack: Match3PackConfig
var current_level_index: int = 0
var pending_menu_tab: int = MenuTab.HOME
var pending_gallery_level: int = -1 # -1 = All levels

var sound_enabled: bool = true
var slide_mode_enabled: bool = true # true = HuniePop Row/Col Slide, false = Classic Swap
var auto_hints_enabled: bool = true
var unlock_all_levels: bool = true

var _unlocked_images: Dictionary = {} # String "L_S" -> bool
var _best_scores: Dictionary = {}     # int level_idx -> int
var _cleared_levels: Dictionary = {}  # int level_idx -> bool
var _last_unlocked_key: String = ""   # Most recently unlocked "L_S" for Main Menu showcase
var _fallback_cache: Dictionary = {}  # String "L_S" -> ImageTexture


func _ready() -> void:
	load_pack(ACTIVE_PACK_PATH)


func load_pack(path: String) -> void:
	var loaded: Resource = ResourceLoader.load(path)
	if loaded is Match3PackConfig:
		pack = loaded as Match3PackConfig
	else:
		push_warning("GameState: Could not load Match3PackConfig at '%s'. Using fallback pack." % path)
		pack = Match3PackConfig.new()
	_apply_pack_defaults()
	_fallback_cache.clear()
	_load_save_data()
	progress_changed.emit()
	settings_changed.emit()


func set_pack(new_pack: Match3PackConfig) -> void:
	if new_pack == null:
		return
	pack = new_pack
	_apply_pack_defaults()
	_fallback_cache.clear()
	_load_save_data()
	progress_changed.emit()
	settings_changed.emit()


func _apply_pack_defaults() -> void:
	if pack == null:
		return
	slide_mode_enabled = pack.slide_mode_default
	auto_hints_enabled = pack.auto_hints_default
	unlock_all_levels = pack.unlock_all_levels


func get_level_count() -> int:
	return pack.get_level_count() if pack != null else 10


func get_total_image_count() -> int:
	return get_level_count() * 3


func get_level_data(level_idx: int) -> Match3LevelData:
	if pack != null:
		return pack.get_level_config(level_idx)
	var fallback := Match3LevelData.new()
	fallback.level_title = "Level %d" % (level_idx + 1)
	return fallback


func get_stage_texture(level_idx: int, stage_idx: int) -> Texture2D:
	var clamped_stage: int = clampi(stage_idx, 0, 2)
	var data: Match3LevelData = get_level_data(level_idx)
	var tex: Texture2D = data.get_stage_image(clamped_stage)
	if tex != null and tex.get_width() > 0 and tex.get_height() > 0:
		return tex
	var key: String = _img_key(level_idx, clamped_stage)
	if not _fallback_cache.has(key):
		_fallback_cache[key] = _create_fallback_texture(level_idx, clamped_stage, data.accent_color)
	return _fallback_cache[key] as Texture2D


func get_intro_texture(level_idx: int) -> Texture2D:
	var data: Match3LevelData = get_level_data(level_idx)
	if data.intro_image != null and data.intro_image.get_width() > 0 and data.intro_image.get_height() > 0:
		return data.intro_image
	return get_stage_texture(level_idx, 0)


func is_image_unlocked(level_idx: int, stage_idx: int) -> bool:
	if pack != null and pack.debug_unlock_all_gallery:
		return true
	if stage_idx == 0 and pack != null and pack.start_with_stage_1_revealed:
		return true
	return bool(_unlocked_images.get(_img_key(level_idx, stage_idx), false))


func unlock_image(level_idx: int, stage_idx: int) -> bool:
	var clamped_stage: int = clampi(stage_idx, 0, 2)
	var key: String = _img_key(level_idx, clamped_stage)
	if bool(_unlocked_images.get(key, false)):
		return false
	_unlocked_images[key] = true
	_last_unlocked_key = key
	if clamped_stage == 2:
		_cleared_levels[level_idx] = true
	_save_data()
	image_unlocked.emit(level_idx, clamped_stage)
	progress_changed.emit()
	return true


func get_level_unlocked_count(level_idx: int) -> int:
	var count: int = 0
	for s in range(3):
		if is_image_unlocked(level_idx, s):
			count += 1
	return count


func get_highest_unlocked_stage(level_idx: int) -> int:
	for s in range(2, -1, -1):
		if is_image_unlocked(level_idx, s):
			return s
	return -1


func get_total_unlocked_images() -> int:
	var total: int = 0
	for lv in range(get_level_count()):
		total += get_level_unlocked_count(lv)
	return total


func is_level_cleared(level_idx: int) -> bool:
	return bool(_cleared_levels.get(level_idx, false)) or is_image_unlocked(level_idx, 2)


func get_cleared_level_count() -> int:
	var total: int = 0
	for lv in range(get_level_count()):
		if is_level_cleared(lv):
			total += 1
	return total


func is_level_playable(level_idx: int) -> bool:
	if level_idx <= 0 or unlock_all_levels:
		return true
	return is_level_cleared(level_idx - 1)


func get_best_score(level_idx: int) -> int:
	return int(_best_scores.get(level_idx, 0))


func record_score(level_idx: int, score: int, cleared: bool = false) -> bool:
	var prev: int = get_best_score(level_idx)
	var is_new_best: bool = score > prev and score > 0
	if is_new_best:
		_best_scores[level_idx] = score
	if cleared:
		_cleared_levels[level_idx] = true
	_save_data()
	progress_changed.emit()
	return is_new_best


func get_next_uncompleted_level() -> int:
	for i in range(get_level_count()):
		if not is_level_cleared(i) and is_level_playable(i):
			return i
	return 0


func get_featured_showcase() -> Dictionary:
	# Returns {"level": int, "stage": int, "unlocked": bool}
	if not _last_unlocked_key.is_empty() and bool(_unlocked_images.get(_last_unlocked_key, false)):
		var parts: PackedStringArray = _last_unlocked_key.split("_")
		if parts.size() == 2:
			var lv: int = clampi(int(parts[0]), 0, get_level_count() - 1)
			var st: int = clampi(int(parts[1]), 0, 2)
			return {"level": lv, "stage": st, "unlocked": true}
	for lv in range(get_level_count() - 1, -1, -1):
		var hi: int = get_highest_unlocked_stage(lv)
		if hi >= 0:
			return {"level": lv, "stage": hi, "unlocked": true}
	return {"level": get_next_uncompleted_level(), "stage": 0, "unlocked": false}


func set_sound_enabled(enabled: bool) -> void:
	if sound_enabled == enabled:
		return
	sound_enabled = enabled
	_save_data()
	settings_changed.emit()


func set_slide_mode_enabled(enabled: bool) -> void:
	if slide_mode_enabled == enabled:
		return
	slide_mode_enabled = enabled
	_save_data()
	settings_changed.emit()


func set_auto_hints_enabled(enabled: bool) -> void:
	if auto_hints_enabled == enabled:
		return
	auto_hints_enabled = enabled
	_save_data()
	settings_changed.emit()


func set_unlock_all_levels(enabled: bool) -> void:
	if unlock_all_levels == enabled:
		return
	unlock_all_levels = enabled
	_save_data()
	settings_changed.emit()


func reset_progress() -> void:
	_unlocked_images.clear()
	_best_scores.clear()
	_cleared_levels.clear()
	_last_unlocked_key = ""
	_save_data()
	progress_changed.emit()


func start_level(level_idx: int) -> void:
	current_level_index = clampi(level_idx, 0, get_level_count() - 1)
	pending_menu_tab = MenuTab.HOME
	pending_gallery_level = -1
	get_tree().change_scene_to_file(MATCH3_GAME_SCENE)


func go_to_main_menu(tab: int = MenuTab.HOME, gallery_level_filter: int = -1) -> void:
	pending_menu_tab = tab
	pending_gallery_level = gallery_level_filter
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


static func _img_key(level_idx: int, stage_idx: int) -> String:
	return "%d_%d" % [level_idx, stage_idx]


func _get_save_path() -> String:
	var pid: String = "heartbloom_default"
	if pack != null and not pack.pack_id.strip_edges().is_empty():
		pid = pack.pack_id.strip_edges().validate_filename()
	return "user://match3_save_%s.cfg" % pid


func _load_save_data() -> void:
	_unlocked_images.clear()
	_best_scores.clear()
	_cleared_levels.clear()
	_last_unlocked_key = ""

	var cfg := ConfigFile.new()
	if cfg.load(_get_save_path()) != OK:
		return

	sound_enabled = bool(cfg.get_value("settings", "sound_enabled", true))
	var default_slide: bool = pack.slide_mode_default if pack != null else true
	var default_hints: bool = pack.auto_hints_default if pack != null else true
	var default_unlock: bool = pack.unlock_all_levels if pack != null else true
	slide_mode_enabled = bool(cfg.get_value("settings", "slide_mode_enabled", default_slide))
	auto_hints_enabled = bool(cfg.get_value("settings", "auto_hints_enabled", default_hints))
	unlock_all_levels = bool(cfg.get_value("settings", "unlock_all_levels", default_unlock))
	_last_unlocked_key = str(cfg.get_value("meta", "last_unlocked_key", ""))

	for lv in range(get_level_count()):
		var lv_key: String = "level_%02d" % lv
		var best: int = int(cfg.get_value("best_scores", lv_key, 0))
		if best > 0:
			_best_scores[lv] = best
		if bool(cfg.get_value("cleared", lv_key, false)):
			_cleared_levels[lv] = true
		for st in range(3):
			var ikey: String = _img_key(lv, st)
			if bool(cfg.get_value("gallery", ikey, false)):
				_unlocked_images[ikey] = true


func _save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "sound_enabled", sound_enabled)
	cfg.set_value("settings", "slide_mode_enabled", slide_mode_enabled)
	cfg.set_value("settings", "auto_hints_enabled", auto_hints_enabled)
	cfg.set_value("settings", "unlock_all_levels", unlock_all_levels)
	cfg.set_value("meta", "last_unlocked_key", _last_unlocked_key)

	for lv_variant in _best_scores.keys():
		var lv: int = int(lv_variant)
		cfg.set_value("best_scores", "level_%02d" % lv, int(_best_scores[lv_variant]))
	for lv_variant in _cleared_levels.keys():
		var lv: int = int(lv_variant)
		cfg.set_value("cleared", "level_%02d" % lv, bool(_cleared_levels[lv_variant]))
	for ikey_variant in _unlocked_images.keys():
		var ikey: String = str(ikey_variant)
		cfg.set_value("gallery", ikey, bool(_unlocked_images[ikey_variant]))

	cfg.save(_get_save_path())


func _create_fallback_texture(level_idx: int, stage_idx: int, accent: Color) -> ImageTexture:
	# Clean gradient card generated if an image slot is accidentally left empty.
	var w: int = 360
	var h: int = 480
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var top_col: Color = accent.darkened(0.62 - float(stage_idx) * 0.10)
	var bot_col: Color = accent.lightened(float(stage_idx) * 0.14)
	var center := Vector2(float(w) * 0.5, float(h) * 0.44)
	var ring_r: float = 64.0 + float(stage_idx) * 26.0
	for y in range(h):
		var ty: float = float(y) / float(h - 1)
		for x in range(w):
			var base: Color = top_col.lerp(bot_col, ty)
			var dist: float = Vector2(float(x), float(y)).distance_to(center)
			if dist < ring_r:
				var glow: float = (1.0 - dist / ring_r) * (0.28 + float(stage_idx) * 0.14)
				base = base.lightened(glow)
			if absf(dist - ring_r) < 2.2:
				base = base.lerp(Color.WHITE, 0.55)
			@warning_ignore("integer_division")
			var stripe: bool = ((x + y + level_idx * 17) / 28) % 2 == 0
			if stripe:
				base = base.lightened(0.03)
			img.set_pixel(x, y, base)
	return ImageTexture.create_from_image(img)
