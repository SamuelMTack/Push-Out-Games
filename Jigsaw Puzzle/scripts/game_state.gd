extends Node
## Global autoload storing the active PuzzlePackConfig, scene navigation,
## user preferences, and saved level completion / best times.
##
## To point the entire game at a brand-new pack resource file, change
## `ACTIVE_PACK_PATH` below (or edit `res://config/puzzle_pack.tres` directly).

const ACTIVE_PACK_PATH := "res://config/puzzle_pack.tres"
const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"
const PUZZLE_GAME_SCENE := "res://scenes/puzzle_game.tscn"

signal settings_changed
signal progress_changed

var puzzle_pack: PuzzlePackConfig
var current_level_index: int = 0
var open_level_select_on_menu: bool = false

var sound_enabled: bool = true
var ghost_guide_enabled: bool = true
var unlock_all_levels: bool = true

var _completed_levels: Dictionary = {} # int -> bool
var _best_times: Dictionary = {}       # int -> float (seconds)
var _fallback_cache: Dictionary = {}   # int -> ImageTexture


func _ready() -> void:
	load_pack(ACTIVE_PACK_PATH)


func load_pack(path: String) -> void:
	var loaded := ResourceLoader.load(path)
	if loaded is PuzzlePackConfig:
		puzzle_pack = loaded
	else:
		push_warning("GameState: Could not load PuzzlePackConfig at '%s'. Using fallback pack." % path)
		puzzle_pack = PuzzlePackConfig.new()
	ghost_guide_enabled = puzzle_pack.ghost_guide_default
	unlock_all_levels = puzzle_pack.unlock_all_levels
	_fallback_cache.clear()
	_load_save_data()
	progress_changed.emit()
	settings_changed.emit()


func set_puzzle_pack(new_pack: PuzzlePackConfig) -> void:
	if new_pack == null:
		return
	puzzle_pack = new_pack
	ghost_guide_enabled = puzzle_pack.ghost_guide_default
	unlock_all_levels = puzzle_pack.unlock_all_levels
	_fallback_cache.clear()
	_load_save_data()
	progress_changed.emit()
	settings_changed.emit()


func get_level_count() -> int:
	return puzzle_pack.get_level_count() if puzzle_pack != null else 10


func get_level_title(index: int) -> String:
	return puzzle_pack.get_level_title(index) if puzzle_pack != null else "Level %d" % (index + 1)


func get_level_grid(index: int) -> Vector2i:
	return puzzle_pack.get_level_grid(index) if puzzle_pack != null else Vector2i(3, 3)


func get_snap_distance(index: int, piece_size: Vector2) -> float:
	if puzzle_pack != null:
		return puzzle_pack.get_snap_distance(index, piece_size)
	return maxf(32.0, minf(piece_size.x, piece_size.y) * 0.36)


func get_level_texture(index: int) -> Texture2D:
	if puzzle_pack != null:
		var tex := puzzle_pack.get_level_image(index)
		if tex != null and tex.get_width() > 0 and tex.get_height() > 0:
			return tex
	if not _fallback_cache.has(index):
		_fallback_cache[index] = _create_fallback_texture(index)
	return _fallback_cache[index]


func is_level_completed(index: int) -> bool:
	return bool(_completed_levels.get(index, false))


func get_best_time(index: int) -> float:
	return float(_best_times.get(index, -1.0))


func get_completed_count() -> int:
	var total := 0
	for i in range(get_level_count()):
		if is_level_completed(i):
			total += 1
	return total


func is_level_unlocked(index: int) -> bool:
	if index <= 0 or unlock_all_levels:
		return true
	return is_level_completed(index - 1)


func get_next_unsolved_level() -> int:
	for i in range(get_level_count()):
		if not is_level_completed(i) and is_level_unlocked(i):
			return i
	return 0


func record_level_completion(index: int, elapsed_seconds: float) -> bool:
	_completed_levels[index] = true
	var prev_best := get_best_time(index)
	var is_new_best := prev_best < 0.0 or elapsed_seconds < prev_best
	if is_new_best:
		_best_times[index] = elapsed_seconds
	_save_data()
	progress_changed.emit()
	return is_new_best


func set_sound_enabled(enabled: bool) -> void:
	if sound_enabled == enabled:
		return
	sound_enabled = enabled
	_save_data()
	settings_changed.emit()


func set_ghost_guide_enabled(enabled: bool) -> void:
	if ghost_guide_enabled == enabled:
		return
	ghost_guide_enabled = enabled
	_save_data()
	settings_changed.emit()


func set_unlock_all_levels(enabled: bool) -> void:
	if unlock_all_levels == enabled:
		return
	unlock_all_levels = enabled
	_save_data()
	settings_changed.emit()


func reset_progress() -> void:
	_completed_levels.clear()
	_best_times.clear()
	_save_data()
	progress_changed.emit()


func start_level(index: int) -> void:
	current_level_index = clampi(index, 0, get_level_count() - 1)
	open_level_select_on_menu = false
	get_tree().change_scene_to_file(PUZZLE_GAME_SCENE)


func go_to_main_menu(show_level_select: bool = false) -> void:
	open_level_select_on_menu = show_level_select
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


static func format_time(seconds: float) -> String:
	if seconds < 0.0:
		return "--:--"
	var total_sec := int(floor(seconds))
	@warning_ignore("integer_division")
	var mins := total_sec / 60
	var secs := total_sec % 60
	return "%02d:%02d" % [mins, secs]


func _get_save_path() -> String:
	var pack_id := "default_pack"
	if puzzle_pack != null and not puzzle_pack.puzzle_pack_id.strip_edges().is_empty():
		pack_id = puzzle_pack.puzzle_pack_id.strip_edges().validate_filename()
	return "user://jigsaw_save_%s.cfg" % pack_id


func _load_save_data() -> void:
	_completed_levels.clear()
	_best_times.clear()
	var cfg := ConfigFile.new()
	if cfg.load(_get_save_path()) != OK:
		return
	sound_enabled = bool(cfg.get_value("settings", "sound_enabled", true))
	ghost_guide_enabled = bool(cfg.get_value("settings", "ghost_guide_enabled", puzzle_pack.ghost_guide_default))
	unlock_all_levels = bool(cfg.get_value("settings", "unlock_all_levels", puzzle_pack.unlock_all_levels))
	for i in range(get_level_count()):
		var key := "level_%02d" % i
		if bool(cfg.get_value("completed", key, false)):
			_completed_levels[i] = true
		var best := float(cfg.get_value("best_times", key, -1.0))
		if best >= 0.0:
			_best_times[i] = best


func _save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "sound_enabled", sound_enabled)
	cfg.set_value("settings", "ghost_guide_enabled", ghost_guide_enabled)
	cfg.set_value("settings", "unlock_all_levels", unlock_all_levels)
	for key_idx in _completed_levels.keys():
		var key := "level_%02d" % int(key_idx)
		cfg.set_value("completed", key, bool(_completed_levels[key_idx]))
	for key_idx in _best_times.keys():
		var key := "level_%02d" % int(key_idx)
		cfg.set_value("best_times", key, float(_best_times[key_idx]))
	cfg.save(_get_save_path())


func _create_fallback_texture(index: int) -> ImageTexture:
	# Generates a colorful patterned texture if a level image slot is left empty.
	var w := 600
	var h := 400
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var hue_a := fmod(float(index) * 0.11 + 0.06, 1.0)
	var hue_b := fmod(hue_a + 0.28, 1.0)
	var c_tl := Color.from_hsv(hue_a, 0.58, 0.88)
	var c_br := Color.from_hsv(hue_b, 0.65, 0.42)
	var cell := 50
	for y in range(h):
		var ty := float(y) / float(h - 1)
		for x in range(w):
			var tx := float(x) / float(w - 1)
			var base := c_tl.lerp(c_br, (tx + ty) * 0.5)
			@warning_ignore("integer_division")
			var checker := ((x / cell) + (y / cell)) % 2 == 0
			if checker:
				base = base.lightened(0.08)
			var dx := float(x) - float(w) * 0.5
			var dy := float(y) - float(h) * 0.5
			var dist := sqrt(dx * dx + dy * dy)
			if dist < 110.0 and dist > 86.0:
				base = base.lightened(0.32)
			img.set_pixel(x, y, base)
	return ImageTexture.create_from_image(img)
