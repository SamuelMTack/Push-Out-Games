extends Node
## Global autoload managing pack configuration, Shimmer Points economy,
## upgrade math, per-photo completion & gallery unlocks, persistent scratch masks, and scene navigation.

signal points_changed(new_points: float, lifetime_points: float)
signal upgrade_purchased(upgrade_id: StringName, new_level: int, levels_added: int)
signal photo_state_changed(photo_index: int)
signal settings_changed()

const DEFAULT_PACK_PATH := "res://config/scratch_pack.tres"
const SCENE_MAIN_MENU := "res://scenes/main_menu.tscn"
const SCENE_GAME := "res://scenes/scratch_game.tscn"

const UPGRADE_ORDER: Array[StringName] = [
	&"speed",
	&"size",
	&"pressure",
	&"capacity",
	&"value",
	&"auto_buffer",
]

const UPGRADE_DEFS: Dictionary = {
	&"speed": {
		"title": "Scratch Speed",
		"short": "GLIDE",
		"icon": ">>",
		"desc": "Raises max coin drag speed across the foil.",
		"base_cost": 15.0,
		"growth": 1.50,
		"max_level": 25,
		"accent": Color("#3AD1C5"),
	},
	&"size": {
		"title": "Scratch Size",
		"short": "AREA",
		"icon": "()",
		"desc": "Widens coin radius to uncover more photo per pass.",
		"base_cost": 18.0,
		"growth": 1.56,
		"max_level": 22,
		"accent": Color("#F5C451"),
	},
	&"pressure": {
		"title": "Foil Pressure",
		"short": "POWER",
		"icon": "!!",
		"desc": "Shaves thicker foil per stroke on tougher prints.",
		"base_cost": 22.0,
		"growth": 1.62,
		"max_level": 25,
		"accent": Color("#F27D6B"),
	},
	&"capacity": {
		"title": "Coin Capacity",
		"short": "AMOUNT",
		"icon": "[]",
		"desc": "More foil scratched per sweep & faster polishing.",
		"base_cost": 20.0,
		"growth": 1.54,
		"max_level": 22,
		"accent": Color("#43D695"),
	},
	&"value": {
		"title": "Foil Value",
		"short": "POINTS",
		"icon": "$$",
		"desc": "Multiplies Shimmer Points from flakes, glints & clears.",
		"base_cost": 28.0,
		"growth": 1.68,
		"max_level": 25,
		"accent": Color("#FF6B9D"),
	},
	&"auto_buffer": {
		"title": "Auto-Buffer Orb",
		"short": "IDLE",
		"icon": "@@",
		"desc": "Autonomous brass orb(s) that scratch foil for you.",
		"base_cost": 110.0,
		"growth": 1.88,
		"max_level": 18,
		"accent": Color("#A28BFF"),
	},
}

var pack: ScratchPackConfig
var active_photo_index: int = 0
var pending_menu_tab: StringName = &"home"

# Economy & lifetime stats
var points: float = 0.0
var lifetime_points: float = 0.0
var total_foil_units_scratched: float = 0.0
var total_glints_found: int = 0

# Upgrade levels
var upgrade_levels: Dictionary = {}

# Per-photo progress arrays
var photo_unlocked: Array[bool] = []
var photo_completed: Array[bool] = []
var photo_progress: Array[float] = []
var photo_times_cleared: Array[int] = []
var photo_milestone_mask: Array[int] = []

# Settings
var sound_enabled: bool = true
var particles_enabled: bool = true
var unlock_all_photos: bool = false
var auto_peel_enabled: bool = true
var show_cursor_tether: bool = true
var buy_mode: int = 1 # 1, 5, or -1 (MAX)

var _save_dirty: bool = false
var _autosave_timer: float = 0.0


func _ready() -> void:
	load_pack(DEFAULT_PACK_PATH)


func _process(delta: float) -> void:
	if _save_dirty:
		_autosave_timer += delta
		if _autosave_timer >= 2.5:
			save_progress()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if _save_dirty:
			save_progress()


func load_pack(path_or_resource: Variant) -> void:
	var loaded: ScratchPackConfig = null
	if path_or_resource is ScratchPackConfig:
		loaded = path_or_resource as ScratchPackConfig
	elif path_or_resource is String and ResourceLoader.exists(String(path_or_resource)):
		var res: Resource = load(String(path_or_resource))
		if res is ScratchPackConfig:
			loaded = res as ScratchPackConfig
	if loaded == null:
		loaded = ScratchPackConfig.new()
	pack = loaded
	_init_empty_state()
	load_progress()


func _init_empty_state() -> void:
	points = 0.0
	lifetime_points = 0.0
	total_foil_units_scratched = 0.0
	total_glints_found = 0
	upgrade_levels.clear()
	for uid in UPGRADE_ORDER:
		upgrade_levels[uid] = 0

	var count: int = get_photo_count()
	photo_unlocked.clear()
	photo_completed.clear()
	photo_progress.clear()
	photo_times_cleared.clear()
	photo_milestone_mask.clear()
	for i in range(count):
		photo_unlocked.append(i == 0 or pack.unlock_all_photos)
		photo_completed.append(false)
		photo_progress.append(0.0)
		photo_times_cleared.append(0)
		photo_milestone_mask.append(0)

	unlock_all_photos = pack.unlock_all_photos
	active_photo_index = 0


func get_photo_count() -> int:
	return pack.get_photo_count() if pack != null else 1


func get_photo_data(index: int) -> ScratchPhotoData:
	return pack.get_photo_data(index)


func get_photo_texture(index: int) -> Texture2D:
	return pack.get_photo_texture(index)


func get_save_path() -> String:
	var pid: String = "default"
	if pack != null and not pack.pack_id.strip_edges().is_empty():
		pid = pack.pack_id.strip_edges().to_lower().replace(" ", "_")
	return "user://scratch_off_save_%s.cfg" % pid


func get_mask_dir() -> String:
	var pid: String = "default"
	if pack != null and not pack.pack_id.strip_edges().is_empty():
		pid = pack.pack_id.strip_edges().to_lower().replace(" ", "_")
	return "user://scratch_masks_%s" % pid


func get_mask_file_path(index: int) -> String:
	return "%s/photo_%02d.png" % [get_mask_dir(), index + 1]


func is_photo_playable(index: int) -> bool:
	if index < 0 or index >= get_photo_count():
		return false
	if unlock_all_photos or (pack != null and pack.unlock_all_photos):
		return true
	if index == 0:
		return true
	if photo_unlocked[index]:
		return true
	return photo_completed[index - 1]


func is_photo_in_gallery(index: int) -> bool:
	if index < 0 or index >= get_photo_count():
		return false
	if pack != null and pack.debug_unlock_all_gallery:
		return true
	return photo_completed[index]


func get_completed_count() -> int:
	var total: int = 0
	for i in range(get_photo_count()):
		if is_photo_in_gallery(i):
			total += 1
	return total


func get_overall_progress_ratio() -> float:
	var count: int = get_photo_count()
	var sum: float = 0.0
	for i in range(count):
		sum += 1.0 if photo_completed[i] else clampf(photo_progress[i], 0.0, 1.0)
	return sum / float(maxi(1, count))


func get_recommended_photo_index() -> int:
	var count: int = get_photo_count()
	# Prefer currently active photo if playable and still incomplete
	if active_photo_index >= 0 and active_photo_index < count:
		if is_photo_playable(active_photo_index) and photo_progress[active_photo_index] < 0.999:
			return active_photo_index
	# Next, any playable in-progress photo
	for i in range(count):
		if is_photo_playable(i) and photo_progress[i] > 0.001 and photo_progress[i] < 0.999:
			return i
	# Next, first unlocked uncompleted photo
	for i in range(count):
		if is_photo_playable(i) and not photo_completed[i]:
			return i
	return clampi(active_photo_index, 0, count - 1)


func add_points(amount: float) -> void:
	if amount <= 0.0:
		return
	points += amount
	lifetime_points += amount
	_save_dirty = true
	points_changed.emit(points, lifetime_points)


func try_early_unlock_photo(index: int) -> bool:
	if index < 0 or index >= get_photo_count():
		return false
	if is_photo_playable(index):
		return true
	var data: ScratchPhotoData = get_photo_data(index)
	if data.early_unlock_cost <= 0.0 or points < data.early_unlock_cost:
		return false
	points -= data.early_unlock_cost
	photo_unlocked[index] = true
	save_progress()
	points_changed.emit(points, lifetime_points)
	photo_state_changed.emit(index)
	return true


func update_photo_progress(index: int, ratio: float, foil_delta: float = 0.0) -> void:
	if index < 0 or index >= get_photo_count():
		return
	photo_progress[index] = clampf(ratio, 0.0, 1.0)
	if foil_delta > 0.0:
		total_foil_units_scratched += foil_delta
	_save_dirty = true


func claim_milestone(index: int, milestone_idx: int) -> float:
	if index < 0 or index >= get_photo_count():
		return 0.0
	var bit: int = 1 << milestone_idx
	if (photo_milestone_mask[index] & bit) != 0:
		return 0.0
	photo_milestone_mask[index] |= bit
	var data: ScratchPhotoData = get_photo_data(index)
	var share: float = 0.14 + float(milestone_idx) * 0.06 # 14%, 20%, 26% of completion bonus
	var replay_mult: float = get_photo_replay_multiplier(index)
	var reward: float = roundf(data.completion_bonus * share * get_value_multiplier() * replay_mult)
	add_points(reward)
	save_progress()
	return reward


func get_photo_replay_multiplier(index: int) -> float:
	if index < 0 or index >= photo_times_cleared.size():
		return 1.0
	if photo_times_cleared[index] <= 0:
		return 1.0
	var base_mult: float = pack.replay_bonus_multiplier if pack != null else 1.25
	return base_mult


func mark_photo_completed(index: int) -> Dictionary:
	var result: Dictionary = {
		"first_time": false,
		"bonus": 0.0,
		"unlocked_next": -1,
	}
	if index < 0 or index >= get_photo_count():
		return result
	var was_completed: bool = photo_completed[index]
	var replay_mult: float = get_photo_replay_multiplier(index)
	var data: ScratchPhotoData = get_photo_data(index)
	var bonus: float = roundf(data.completion_bonus * get_value_multiplier() * replay_mult)

	photo_completed[index] = true
	photo_progress[index] = 1.0
	photo_milestone_mask[index] = 7
	photo_times_cleared[index] += 1

	var unlocked_next: int = -1
	if index + 1 < get_photo_count() and not photo_unlocked[index + 1]:
		photo_unlocked[index + 1] = true
		unlocked_next = index + 1

	delete_mask_image(index)
	add_points(bonus)
	save_progress()
	photo_state_changed.emit(index)
	if unlocked_next != -1:
		photo_state_changed.emit(unlocked_next)

	result["first_time"] = not was_completed
	result["bonus"] = bonus
	result["unlocked_next"] = unlocked_next
	return result


func refoil_photo(index: int) -> void:
	if index < 0 or index >= get_photo_count():
		return
	photo_progress[index] = 0.0
	photo_milestone_mask[index] = 0
	delete_mask_image(index)
	save_progress()
	photo_state_changed.emit(index)


func record_glint_found() -> void:
	total_glints_found += 1
	_save_dirty = true


# --- Upgrade Math ---

func get_upgrade_def(uid: StringName) -> Dictionary:
	if UPGRADE_DEFS.has(uid):
		return UPGRADE_DEFS[uid] as Dictionary
	return {}


func get_upgrade_level(uid: StringName) -> int:
	return int(upgrade_levels.get(uid, 0))


func get_upgrade_max_level(uid: StringName) -> int:
	var def: Dictionary = get_upgrade_def(uid)
	return int(def.get("max_level", 20))


func is_upgrade_maxed(uid: StringName) -> bool:
	return get_upgrade_level(uid) >= get_upgrade_max_level(uid)


func get_single_level_cost(uid: StringName, level_idx: int) -> float:
	var def: Dictionary = get_upgrade_def(uid)
	var base_cost: float = float(def.get("base_cost", 20.0))
	var growth: float = float(def.get("growth", 1.5))
	return floorf(base_cost * pow(growth, float(level_idx)) + 0.5)


func get_upgrade_bundle(uid: StringName, desired_mode: int = 0) -> Dictionary:
	var mode: int = desired_mode if desired_mode != 0 else buy_mode
	var cur: int = get_upgrade_level(uid)
	var max_lvl: int = get_upgrade_max_level(uid)
	var remaining: int = maxi(0, max_lvl - cur)
	if remaining == 0:
		return {"count": 0, "cost": 0.0, "affordable": false, "maxed": true}

	if mode == -1:
		var count: int = 0
		var total_cost: float = 0.0
		while count < remaining:
			var step_cost: float = get_single_level_cost(uid, cur + count)
			if total_cost + step_cost <= points + 0.0001:
				total_cost += step_cost
				count += 1
			else:
				break
		if count == 0:
			var first_cost: float = get_single_level_cost(uid, cur)
			return {"count": 1, "cost": first_cost, "affordable": false, "maxed": false}
		return {"count": count, "cost": total_cost, "affordable": true, "maxed": false}

	var target_count: int = mini(maxi(1, mode), remaining)
	var sum_cost: float = 0.0
	for i in range(target_count):
		sum_cost += get_single_level_cost(uid, cur + i)
	return {
		"count": target_count,
		"cost": sum_cost,
		"affordable": points + 0.0001 >= sum_cost,
		"maxed": false,
	}


func buy_upgrade(uid: StringName, desired_mode: int = 0) -> int:
	var bundle: Dictionary = get_upgrade_bundle(uid, desired_mode)
	if bool(bundle.get("maxed", false)) or not bool(bundle.get("affordable", false)):
		return 0
	var count: int = int(bundle.get("count", 0))
	var cost: float = float(bundle.get("cost", 0.0))
	if count <= 0:
		return 0
	points = maxf(0.0, points - cost)
	var new_lvl: int = get_upgrade_level(uid) + count
	upgrade_levels[uid] = new_lvl
	save_progress()
	points_changed.emit(points, lifetime_points)
	upgrade_purchased.emit(uid, new_lvl, count)
	return count


func get_affordable_upgrade_count() -> int:
	var n: int = 0
	for uid in UPGRADE_ORDER:
		if not is_upgrade_maxed(uid) and points + 0.0001 >= get_single_level_cost(uid, get_upgrade_level(uid)):
			n += 1
	return n


func get_scratch_speed(level_override: int = -1) -> float:
	var lvl: float = float(get_upgrade_level(&"speed") if level_override < 0 else level_override)
	return 46.0 + lvl * 10.5 + pow(lvl, 1.35) * 1.4


func get_brush_radius(level_override: int = -1) -> float:
	var lvl: float = float(get_upgrade_level(&"size") if level_override < 0 else level_override)
	return 7.5 + lvl * 1.35


func get_foil_pressure(level_override: int = -1) -> float:
	var lvl: float = float(get_upgrade_level(&"pressure") if level_override < 0 else level_override)
	return 0.72 * pow(1.195, lvl) + lvl * 0.14


func get_max_charge(level_override: int = -1) -> float:
	var lvl: float = float(get_upgrade_level(&"capacity") if level_override < 0 else level_override)
	return 14.0 + lvl * 8.5 + pow(lvl, 1.75) * 1.15


func get_recharge_rate(level_override: int = -1) -> float:
	var lvl: float = float(get_upgrade_level(&"capacity") if level_override < 0 else level_override)
	return 6.8 + lvl * 3.8 + pow(lvl, 1.65) * 0.55


func get_value_multiplier(level_override: int = -1) -> float:
	var lvl: float = float(get_upgrade_level(&"value") if level_override < 0 else level_override)
	return pow(1.18, lvl) + lvl * 0.12


func get_auto_orb_count(level_override: int = -1) -> int:
	var lvl: int = get_upgrade_level(&"auto_buffer") if level_override < 0 else level_override
	if lvl <= 0:
		return 0
	if lvl <= 5:
		return 1
	if lvl <= 11:
		return 2
	return 3


func get_auto_orb_speed(level_override: int = -1) -> float:
	var lvl: float = float(get_upgrade_level(&"auto_buffer") if level_override < 0 else level_override)
	return 34.0 + lvl * 8.5


func get_auto_orb_radius(level_override: int = -1) -> float:
	var lvl: float = float(get_upgrade_level(&"auto_buffer") if level_override < 0 else level_override)
	return 6.0 + lvl * 0.95


func get_auto_orb_power_ratio(level_override: int = -1) -> float:
	var lvl: float = float(get_upgrade_level(&"auto_buffer") if level_override < 0 else level_override)
	return 0.50 + lvl * 0.045


func format_upgrade_stat(uid: StringName, level_val: int) -> String:
	match uid:
		&"speed":
			return "%d px/s" % int(roundf(get_scratch_speed(level_val) * 3.1))
		&"size":
			return "%d px" % int(roundf(get_brush_radius(level_val) * 2.0 * 3.1))
		&"pressure":
			return "%.2f×" % get_foil_pressure(level_val)
		&"capacity":
			return "%d%%" % int(roundf(get_max_charge(level_val)))
		&"value":
			return "%.2f×" % get_value_multiplier(level_val)
		&"auto_buffer":
			var orbs: int = get_auto_orb_count(level_val)
			if orbs <= 0:
				return "Locked"
			return "%d Orb%s" % [orbs, "" if orbs == 1 else "s"]
	return str(level_val)


# --- Persistent Scratch Mask Storage ---

func save_mask_image(index: int, img: Image) -> void:
	if img == null or index < 0 or index >= get_photo_count():
		return
	var dir_path: String = get_mask_dir()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))
	var file_path: String = get_mask_file_path(index)
	img.save_png(file_path)


func load_mask_image(index: int, expected_w: int, expected_h: int) -> Image:
	var file_path: String = get_mask_file_path(index)
	if not FileAccess.file_exists(file_path):
		return null
	var img := Image.new()
	var err: Error = img.load(file_path)
	if err != OK:
		return null
	if img.get_width() != expected_w or img.get_height() != expected_h:
		img.resize(expected_w, expected_h, Image.INTERPOLATE_BILINEAR)
	if img.get_format() != Image.FORMAT_R8:
		img.convert(Image.FORMAT_R8)
	return img


func delete_mask_image(index: int) -> void:
	var file_path: String = get_mask_file_path(index)
	if FileAccess.file_exists(file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file_path))


func delete_all_mask_images() -> void:
	for i in range(get_photo_count()):
		delete_mask_image(i)


# --- ConfigFile Persistence ---

func save_progress() -> void:
	_save_dirty = false
	_autosave_timer = 0.0
	var cfg := ConfigFile.new()
	cfg.set_value("economy", "points", points)
	cfg.set_value("economy", "lifetime_points", lifetime_points)
	cfg.set_value("economy", "total_foil_units", total_foil_units_scratched)
	cfg.set_value("economy", "total_glints", total_glints_found)
	cfg.set_value("economy", "active_photo_index", active_photo_index)

	for uid in UPGRADE_ORDER:
		cfg.set_value("upgrades", String(uid), get_upgrade_level(uid))

	var count: int = get_photo_count()
	for i in range(count):
		var key: String = "photo_%02d" % i
		cfg.set_value("photos", key + "_unlocked", photo_unlocked[i])
		cfg.set_value("photos", key + "_completed", photo_completed[i])
		cfg.set_value("photos", key + "_progress", photo_progress[i])
		cfg.set_value("photos", key + "_clears", photo_times_cleared[i])
		cfg.set_value("photos", key + "_milestones", photo_milestone_mask[i])

	cfg.set_value("settings", "sound_enabled", sound_enabled)
	cfg.set_value("settings", "particles_enabled", particles_enabled)
	cfg.set_value("settings", "unlock_all_photos", unlock_all_photos)
	cfg.set_value("settings", "auto_peel_enabled", auto_peel_enabled)
	cfg.set_value("settings", "show_cursor_tether", show_cursor_tether)
	cfg.set_value("settings", "buy_mode", buy_mode)

	cfg.save(get_save_path())


func load_progress() -> void:
	var cfg := ConfigFile.new()
	var err: Error = cfg.load(get_save_path())
	if err != OK:
		return

	points = maxf(0.0, float(cfg.get_value("economy", "points", 0.0)))
	lifetime_points = maxf(points, float(cfg.get_value("economy", "lifetime_points", 0.0)))
	total_foil_units_scratched = maxf(0.0, float(cfg.get_value("economy", "total_foil_units", 0.0)))
	total_glints_found = maxi(0, int(cfg.get_value("economy", "total_glints", 0)))
	active_photo_index = clampi(int(cfg.get_value("economy", "active_photo_index", 0)), 0, get_photo_count() - 1)

	for uid in UPGRADE_ORDER:
		var max_lvl: int = get_upgrade_max_level(uid)
		upgrade_levels[uid] = clampi(int(cfg.get_value("upgrades", String(uid), 0)), 0, max_lvl)

	var count: int = get_photo_count()
	for i in range(count):
		var key: String = "photo_%02d" % i
		photo_unlocked[i] = bool(cfg.get_value("photos", key + "_unlocked", i == 0))
		photo_completed[i] = bool(cfg.get_value("photos", key + "_completed", false))
		photo_progress[i] = clampf(float(cfg.get_value("photos", key + "_progress", 0.0)), 0.0, 1.0)
		photo_times_cleared[i] = maxi(0, int(cfg.get_value("photos", key + "_clears", 0)))
		photo_milestone_mask[i] = int(cfg.get_value("photos", key + "_milestones", 0))
	photo_unlocked[0] = true

	sound_enabled = bool(cfg.get_value("settings", "sound_enabled", true))
	particles_enabled = bool(cfg.get_value("settings", "particles_enabled", true))
	unlock_all_photos = bool(cfg.get_value("settings", "unlock_all_photos", pack.unlock_all_photos))
	auto_peel_enabled = bool(cfg.get_value("settings", "auto_peel_enabled", true))
	show_cursor_tether = bool(cfg.get_value("settings", "show_cursor_tether", true))
	var saved_mode: int = int(cfg.get_value("settings", "buy_mode", 1))
	buy_mode = saved_mode if saved_mode in [1, 5, -1] else 1


func reset_all_progress() -> void:
	delete_all_mask_images()
	var keep_sound: bool = sound_enabled
	var keep_particles: bool = particles_enabled
	var keep_auto_peel: bool = auto_peel_enabled
	var keep_tether: bool = show_cursor_tether
	_init_empty_state()
	sound_enabled = keep_sound
	particles_enabled = keep_particles
	auto_peel_enabled = keep_auto_peel
	show_cursor_tether = keep_tether
	save_progress()
	points_changed.emit(points, lifetime_points)
	settings_changed.emit()


func set_sound_enabled(val: bool) -> void:
	sound_enabled = val
	save_progress()
	settings_changed.emit()


func set_particles_enabled(val: bool) -> void:
	particles_enabled = val
	save_progress()
	settings_changed.emit()


func set_unlock_all_photos(val: bool) -> void:
	unlock_all_photos = val
	save_progress()
	settings_changed.emit()


func set_auto_peel_enabled(val: bool) -> void:
	auto_peel_enabled = val
	save_progress()
	settings_changed.emit()


func set_show_cursor_tether(val: bool) -> void:
	show_cursor_tether = val
	save_progress()
	settings_changed.emit()


func set_buy_mode(mode: int) -> void:
	if mode in [1, 5, -1]:
		buy_mode = mode
		save_progress()
		settings_changed.emit()


# --- Navigation ---

func go_to_menu(tab: StringName = &"home") -> void:
	pending_menu_tab = tab
	save_progress()
	get_tree().change_scene_to_file(SCENE_MAIN_MENU)


func go_to_photo(index: int) -> void:
	active_photo_index = clampi(index, 0, get_photo_count() - 1)
	save_progress()
	get_tree().change_scene_to_file(SCENE_GAME)
