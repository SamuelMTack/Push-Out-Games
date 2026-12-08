extends Node
## Global autoload managing FpsPackConfig, persistent progress, settings,
## campaign weapon loadout carry-over, and per-slot custom uploaded enemy images.

const ACTIVE_PACK_PATH := "res://config/fps_pack.tres"
const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"
const FPS_GAME_SCENE := "res://scenes/fps_game.tscn"

enum MenuTab {
	HOME = 0,
	LEVELS = 1,
	ARSENAL = 2,
}

enum Difficulty {
	RECRUIT = 0,
	VETERAN = 1,
	NIGHTMARE = 2,
}

enum FrameMode {
	CUTOUT = 0,
	NEON_CARD = 1,
	CIRCLE = 2,
	FIT_FULL = 3,
}

signal settings_changed
signal progress_changed
signal enemy_customized(slot_index: int)
signal all_enemies_customized

var pack: FpsPackConfig
var current_level_index: int = 0
var current_seed: int = 0 # 0 = auto fresh random seed on enter
var pending_menu_tab: int = MenuTab.HOME
var campaign_mode: bool = false
var campaign_owned_weapons: Array[String] = ["pistol"]
var campaign_score_total: int = 0

# Global user settings
var mouse_sensitivity: float = 0.0024
var invert_y: bool = false
var base_fov: float = 78.0
var sfx_enabled: bool = true
var sfx_volume: float = 0.80
var music_enabled: bool = true
var music_volume: float = 0.52
var difficulty: int = Difficulty.VETERAN
var head_bob_enabled: bool = true
var show_damage_numbers: bool = true
var show_minimap: bool = true
var unlock_all_levels: bool = true
var all_guns_sandbox: bool = false

# Persistent per-level records (level_idx -> Dictionary)
var _records: Dictionary = {}

# Persistent per-enemy custom uploaded image overrides (slot_idx -> Dictionary):
#   image_path: String (saved under user://custom_enemies/enemy_slot_XX.png)
#   source_label: String (original filename for UI display)
#   custom_name: String
#   frame_mode: int (FrameMode)
#   remove_bg: bool
#   bg_tolerance: float
#   scale_mult: float
var _enemy_overrides: Dictionary = {}

# Cached decoded Texture2D per enemy slot & per biome texture path
var _enemy_tex_cache: Dictionary = {} # slot_idx -> Texture2D
var _biome_tex_cache: Dictionary = {} # path -> Texture2D


func _ready() -> void:
	load_pack(ACTIVE_PACK_PATH)


func load_pack(path: String) -> void:
	if ResourceLoader.exists(path):
		var loaded: Resource = ResourceLoader.load(path)
		if loaded is FpsPackConfig:
			pack = loaded as FpsPackConfig
	if pack == null:
		pack = FpsPackConfig.create_default_pack()
	if pack.enemy_configs.is_empty() or pack.level_configs.is_empty():
		var fallback := FpsPackConfig.create_default_pack()
		if pack.enemy_configs.is_empty():
			pack.enemy_configs = fallback.enemy_configs
		if pack.level_configs.is_empty():
			pack.level_configs = fallback.level_configs
	unlock_all_levels = pack.unlock_all_levels
	_enemy_tex_cache.clear()
	_biome_tex_cache.clear()
	_load_save_data()
	progress_changed.emit()
	settings_changed.emit()


func get_save_path() -> String:
	var pid: String = pack.pack_id if (pack != null and not pack.pack_id.is_empty()) else "default"
	var clean: String = pid.to_lower().replace(" ", "_").replace("/", "_")
	return "user://fps_save_%s.cfg" % clean


func get_level_count() -> int:
	return pack.get_level_count() if pack != null else 10


func get_enemy_count() -> int:
	return pack.get_enemy_count() if pack != null else 10


func get_level_data(index: int) -> FpsLevelData:
	return pack.get_level_data(clampi(index, 0, get_level_count() - 1))


func get_enemy_data(slot: int) -> FpsEnemyData:
	return pack.get_enemy_data(clampi(slot, 0, get_enemy_count() - 1))


func get_difficulty_label(diff: int = -1) -> String:
	var d: int = difficulty if diff < 0 else diff
	match d:
		Difficulty.RECRUIT:
			return "RECRUIT"
		Difficulty.NIGHTMARE:
			return "NIGHTMARE"
		_:
			return "VETERAN"


func get_difficulty_hp_mult() -> float:
	match difficulty:
		Difficulty.RECRUIT:
			return 0.72
		Difficulty.NIGHTMARE:
			return 1.42
		_:
			return 1.0


func get_difficulty_dmg_mult() -> float:
	match difficulty:
		Difficulty.RECRUIT:
			return 0.65
		Difficulty.NIGHTMARE:
			return 1.50
		_:
			return 1.0


func get_difficulty_score_mult() -> float:
	match difficulty:
		Difficulty.RECRUIT:
			return 0.85
		Difficulty.NIGHTMARE:
			return 1.50
		_:
			return 1.0


func generate_fresh_seed() -> int:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return rng.randi_range(100000, 9999999)


func reset_campaign_loadout() -> void:
	campaign_owned_weapons = ["pistol"]
	campaign_score_total = 0


func register_campaign_weapon(weapon_id: String) -> void:
	if not campaign_owned_weapons.has(weapon_id):
		campaign_owned_weapons.append(weapon_id)


func get_starting_weapons_for_level(level_idx: int) -> Array[String]:
	if all_guns_sandbox:
		var all_w: Array[String] = []
		for wid in WeaponDatabase.ORDER:
			all_w.append(wid)
		return all_w
	var out: Array[String] = ["pistol"]
	if campaign_mode:
		for wid in campaign_owned_weapons:
			if not out.has(wid):
				out.append(wid)
	# Also ensure hopping straight into a higher level gives fair firepower
	if level_idx >= 1 and not out.has("shotgun"):
		out.append("shotgun")
	if level_idx >= 2 and not out.has("smg"):
		out.append("smg")
	if level_idx >= 4 and not out.has("plasma"):
		out.append("plasma")
	if level_idx >= 6 and not out.has("rail"):
		out.append("rail")
	if level_idx >= 8 and not out.has("minigun"):
		out.append("minigun")
	return out


# ==============================================================================
# BIOME TEXTURE LOADING (Inspector override -> disk PNG)
# ==============================================================================
func get_level_texture(level_idx: int, kind: String) -> Texture2D:
	var lv: FpsLevelData = get_level_data(level_idx)
	var direct: Texture2D = null
	var path: String = ""
	match kind:
		"wall":
			direct = lv.wall_texture
			path = lv.wall_texture_path
		"accent":
			direct = lv.accent_texture
			path = lv.accent_texture_path
		"floor":
			direct = lv.floor_texture
			path = lv.floor_texture_path
		"ceiling":
			direct = lv.ceiling_texture
			path = lv.ceiling_texture_path
		"crate":
			path = "res://assets/textures/crate.png"
	if direct != null:
		return direct
	if path.is_empty():
		return null
	if _biome_tex_cache.has(path):
		return _biome_tex_cache[path] as Texture2D
	var tex: Texture2D = ImageUploadUtil.load_texture_from_path(path, 1024)
	if tex != null:
		_biome_tex_cache[path] = tex
	return tex


# ==============================================================================
# CUSTOM ENEMY IMAGE OVERRIDES (Upload, Apply All, Live Signal, Persistence)
# ==============================================================================
func get_enemy_override(slot: int) -> Dictionary:
	var s: int = clampi(slot, 0, get_enemy_count() - 1)
	if _enemy_overrides.has(s):
		return (_enemy_overrides[s] as Dictionary).duplicate(true)
	return {}


func has_custom_enemy_image(slot: int) -> bool:
	var ov: Dictionary = _enemy_overrides.get(slot, {})
	var p: String = String(ov.get("image_path", ""))
	return not p.is_empty() and (p.begins_with("res://") or FileAccess.file_exists(p))


func has_any_custom_enemy(slot: int) -> bool:
	var ov: Dictionary = _enemy_overrides.get(slot, {})
	return not ov.is_empty()


func get_custom_enemy_count() -> int:
	var c: int = 0
	for i in range(get_enemy_count()):
		if has_custom_enemy_image(i):
			c += 1
	return c


func get_effective_enemy_name(slot: int) -> String:
	var ov: Dictionary = _enemy_overrides.get(slot, {})
	var cname: String = String(ov.get("custom_name", "")).strip_edges()
	if not cname.is_empty():
		return cname
	return get_enemy_data(slot).enemy_name


func get_effective_enemy_frame_mode(slot: int) -> int:
	var ov: Dictionary = _enemy_overrides.get(slot, {})
	if ov.has("frame_mode"):
		return clampi(int(ov["frame_mode"]), 0, 3)
	return FrameMode.CUTOUT


func get_effective_enemy_scale(slot: int) -> float:
	var ov: Dictionary = _enemy_overrides.get(slot, {})
	return clampf(float(ov.get("scale_mult", 1.0)), 0.65, 1.65)


func get_effective_enemy_remove_bg(slot: int) -> bool:
	var ov: Dictionary = _enemy_overrides.get(slot, {})
	return bool(ov.get("remove_bg", false))


func get_effective_enemy_bg_tolerance(slot: int) -> float:
	var ov: Dictionary = _enemy_overrides.get(slot, {})
	return clampf(float(ov.get("bg_tolerance", 0.22)), 0.05, 0.55)


func get_effective_enemy_texture(slot: int) -> Texture2D:
	var s: int = clampi(slot, 0, get_enemy_count() - 1)
	if _enemy_tex_cache.has(s):
		var cached: Texture2D = _enemy_tex_cache[s] as Texture2D
		if cached != null:
			return cached

	var ed: FpsEnemyData = get_enemy_data(s)
	var ov: Dictionary = _enemy_overrides.get(s, {})
	var custom_path: String = String(ov.get("image_path", ""))
	var remove_bg: bool = bool(ov.get("remove_bg", false))
	var tol: float = clampf(float(ov.get("bg_tolerance", 0.22)), 0.05, 0.55)

	var fallback: Texture2D = ed.sprite_texture
	if fallback == null and pack != null and s < pack.quick_enemy_images.size():
		fallback = pack.quick_enemy_images[s]

	var tex: Texture2D = null
	if not custom_path.is_empty() and (custom_path.begins_with("res://") or FileAccess.file_exists(custom_path)):
		tex = ImageUploadUtil.build_enemy_texture(custom_path, fallback, remove_bg, tol)
	if tex == null and fallback != null:
		if remove_bg:
			tex = ImageUploadUtil.build_enemy_texture("", fallback, true, tol)
		else:
			tex = fallback
	if tex == null:
		tex = ImageUploadUtil.build_enemy_texture(ed.default_image_path, null, remove_bg, tol)
	if tex == null:
		# Ultra-safe generated placeholder diamond so an enemy can never be invisible
		var ph := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		ph.fill(ed.accent_color)
		tex = ImageTexture.create_from_image(ph)

	_enemy_tex_cache[s] = tex
	return tex


func get_enemy_texture_aspect(slot: int) -> float:
	var tex: Texture2D = get_effective_enemy_texture(slot)
	if tex == null or tex.get_height() <= 0:
		return 1.0
	return float(tex.get_width()) / float(tex.get_height())


func set_enemy_override(slot: int, data: Dictionary, emit_sig: bool = true) -> void:
	var s: int = clampi(slot, 0, get_enemy_count() - 1)
	if data.is_empty():
		_enemy_overrides.erase(s)
	else:
		_enemy_overrides[s] = data.duplicate(true)
	_enemy_tex_cache.erase(s)
	save_data()
	if emit_sig:
		enemy_customized.emit(s)


func apply_enemy_override_to_all(source_path: String, source_label: String, frame_mode: int, remove_bg: bool, bg_tolerance: float, scale_mult: float, custom_name_prefix: String = "") -> bool:
	var img: Image = ImageUploadUtil.load_image_from_path(source_path)
	if img == null or img.is_empty():
		return false
	for i in range(get_enemy_count()):
		var saved_path: String = ImageUploadUtil.save_uploaded_enemy_from_image(i, img)
		if saved_path.is_empty():
			continue
		var entry: Dictionary = {
			"image_path": saved_path,
			"source_label": source_label,
			"frame_mode": clampi(frame_mode, 0, 3),
			"remove_bg": remove_bg,
			"bg_tolerance": clampf(bg_tolerance, 0.05, 0.55),
			"scale_mult": clampf(scale_mult, 0.65, 1.65),
		}
		if not custom_name_prefix.strip_edges().is_empty():
			entry["custom_name"] = custom_name_prefix.strip_edges()
		elif _enemy_overrides.has(i) and (_enemy_overrides[i] as Dictionary).has("custom_name"):
			entry["custom_name"] = String((_enemy_overrides[i] as Dictionary)["custom_name"])
		_enemy_overrides[i] = entry
		_enemy_tex_cache.erase(i)
	save_data()
	all_enemies_customized.emit()
	for i in range(get_enemy_count()):
		enemy_customized.emit(i)
	return true


func reset_enemy_override(slot: int) -> void:
	var s: int = clampi(slot, 0, get_enemy_count() - 1)
	ImageUploadUtil.delete_custom_enemy_file(s)
	_enemy_overrides.erase(s)
	_enemy_tex_cache.erase(s)
	save_data()
	enemy_customized.emit(s)


func reset_all_enemy_overrides() -> void:
	for i in range(get_enemy_count()):
		ImageUploadUtil.delete_custom_enemy_file(i)
	_enemy_overrides.clear()
	_enemy_tex_cache.clear()
	save_data()
	all_enemies_customized.emit()
	for i in range(get_enemy_count()):
		enemy_customized.emit(i)


# ==============================================================================
# PROGRESSION & RECORDS
# ==============================================================================
func is_level_unlocked(index: int) -> bool:
	if unlock_all_levels or index <= 0:
		return true
	var prev: Dictionary = _records.get(index - 1, {})
	return bool(prev.get("cleared", false))


func get_level_record(index: int) -> Dictionary:
	return (_records.get(index, {}) as Dictionary).duplicate(true)


func get_cleared_count() -> int:
	var c: int = 0
	for i in range(get_level_count()):
		var r: Dictionary = _records.get(i, {})
		if bool(r.get("cleared", false)):
			c += 1
	return c


func get_total_best_score() -> int:
	var total: int = 0
	for i in range(get_level_count()):
		var r: Dictionary = _records.get(i, {})
		total += int(r.get("best_score", 0))
	return total


static func compute_rank(score: int, clear_time: float, par_time: float, accuracy: float, hp_ratio: float) -> String:
	var pts: float = 0.0
	if clear_time <= par_time * 0.80:
		pts += 3.2
	elif clear_time <= par_time:
		pts += 2.5
	elif clear_time <= par_time * 1.35:
		pts += 1.6
	else:
		pts += 0.8
	pts += clampf(accuracy / 55.0, 0.0, 1.5)
	pts += clampf(hp_ratio * 1.3, 0.0, 1.3)
	if score >= 2500:
		pts += 0.5
	if pts >= 5.3:
		return "S+"
	elif pts >= 4.5:
		return "S"
	elif pts >= 3.6:
		return "A"
	elif pts >= 2.6:
		return "B"
	return "C"


static func rank_order(rank_str: String) -> int:
	match rank_str:
		"S+": return 5
		"S": return 4
		"A": return 3
		"B": return 2
		"C": return 1
		_: return 0


func record_level_clear(index: int, score: int, clear_time: float, kills: int, accuracy: float, best_streak: int, rank_str: String, seed_val: int) -> bool:
	var prev: Dictionary = _records.get(index, {})
	var is_new_best: bool = score > int(prev.get("best_score", 0))
	var best_score: int = maxi(score, int(prev.get("best_score", 0)))
	var prev_time: float = float(prev.get("best_time", 99999.0))
	var best_time: float = minf(clear_time, prev_time)
	var prev_rank: String = String(prev.get("best_rank", ""))
	var best_rank: String = rank_str if rank_order(rank_str) >= rank_order(prev_rank) else prev_rank

	_records[index] = {
		"cleared": true,
		"best_score": best_score,
		"best_time": best_time,
		"best_rank": best_rank,
		"best_kills": maxi(kills, int(prev.get("best_kills", 0))),
		"best_accuracy": maxf(accuracy, float(prev.get("best_accuracy", 0.0))),
		"best_streak": maxi(best_streak, int(prev.get("best_streak", 0))),
		"last_seed": seed_val,
		"clears": int(prev.get("clears", 0)) + 1,
	}
	save_data()
	progress_changed.emit()
	return is_new_best


func reset_progress_only() -> void:
	_records.clear()
	reset_campaign_loadout()
	save_data()
	progress_changed.emit()


func notify_settings_changed() -> void:
	save_data()
	settings_changed.emit()


# ==============================================================================
# PERSISTENCE (ConfigFile)
# ==============================================================================
func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("settings", "invert_y", invert_y)
	cfg.set_value("settings", "base_fov", base_fov)
	cfg.set_value("settings", "sfx_enabled", sfx_enabled)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "music_enabled", music_enabled)
	cfg.set_value("settings", "music_volume", music_volume)
	cfg.set_value("settings", "difficulty", difficulty)
	cfg.set_value("settings", "head_bob_enabled", head_bob_enabled)
	cfg.set_value("settings", "show_damage_numbers", show_damage_numbers)
	cfg.set_value("settings", "show_minimap", show_minimap)
	cfg.set_value("settings", "unlock_all_levels", unlock_all_levels)
	cfg.set_value("settings", "all_guns_sandbox", all_guns_sandbox)

	for idx in _records.keys():
		var r: Dictionary = _records[idx] as Dictionary
		var sec: String = "level_%02d" % (int(idx) + 1)
		for k in r.keys():
			cfg.set_value(sec, String(k), r[k])

	for slot in _enemy_overrides.keys():
		var ov: Dictionary = _enemy_overrides[slot] as Dictionary
		var sec: String = "enemy_%02d" % (int(slot) + 1)
		for k in ov.keys():
			cfg.set_value(sec, String(k), ov[k])

	cfg.save(get_save_path())


func _load_save_data() -> void:
	_records.clear()
	_enemy_overrides.clear()
	var cfg := ConfigFile.new()
	if cfg.load(get_save_path()) != OK:
		return
	mouse_sensitivity = clampf(float(cfg.get_value("settings", "mouse_sensitivity", mouse_sensitivity)), 0.0006, 0.008)
	invert_y = bool(cfg.get_value("settings", "invert_y", invert_y))
	base_fov = clampf(float(cfg.get_value("settings", "base_fov", base_fov)), 60.0, 105.0)
	sfx_enabled = bool(cfg.get_value("settings", "sfx_enabled", sfx_enabled))
	sfx_volume = clampf(float(cfg.get_value("settings", "sfx_volume", sfx_volume)), 0.0, 1.0)
	music_enabled = bool(cfg.get_value("settings", "music_enabled", music_enabled))
	music_volume = clampf(float(cfg.get_value("settings", "music_volume", music_volume)), 0.0, 1.0)
	difficulty = clampi(int(cfg.get_value("settings", "difficulty", difficulty)), 0, 2)
	head_bob_enabled = bool(cfg.get_value("settings", "head_bob_enabled", head_bob_enabled))
	show_damage_numbers = bool(cfg.get_value("settings", "show_damage_numbers", show_damage_numbers))
	show_minimap = bool(cfg.get_value("settings", "show_minimap", show_minimap))
	unlock_all_levels = bool(cfg.get_value("settings", "unlock_all_levels", unlock_all_levels))
	all_guns_sandbox = bool(cfg.get_value("settings", "all_guns_sandbox", all_guns_sandbox))

	for i in range(get_level_count()):
		var sec: String = "level_%02d" % (i + 1)
		if cfg.has_section(sec):
			var d: Dictionary = {}
			for k in cfg.get_section_keys(sec):
				d[k] = cfg.get_value(sec, k)
			_records[i] = d

	for i in range(get_enemy_count()):
		var sec: String = "enemy_%02d" % (i + 1)
		if cfg.has_section(sec):
			var d: Dictionary = {}
			for k in cfg.get_section_keys(sec):
				d[k] = cfg.get_value(sec, k)
			var p: String = String(d.get("image_path", ""))
			if not p.is_empty() and not p.begins_with("res://") and not FileAccess.file_exists(p):
				d.erase("image_path")
			if not d.is_empty():
				_enemy_overrides[i] = d
