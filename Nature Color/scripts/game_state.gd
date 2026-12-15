extends Node

signal state_changed

const SAVE_PATH := "user://nature_color_save.json"

var active_level: int = 1
var selected_chapter: int = 0

# Map: str(level_id) -> { str(region_idx): "#rrggbb" }
var level_fills: Dictionary = {}
# Map: str(level_id) -> true
var completed_levels: Dictionary = {}
var total_regions_filled: int = 0
var total_exports: int = 0

var sfx_enabled: bool = true
var sfx_volume: float = 0.85
var paper_style: String = "warm_cotton" # warm_cotton, pure_white, vintage_cream
var outline_weight: String = "medium"   # fine, medium, bold
var show_guide_default: bool = false
var recent_colors: Array[String] = []


func _ready() -> void:
	load_game()


func get_level_fills(level_id: int) -> Dictionary:
	var key := str(level_id)
	if level_fills.has(key) and level_fills[key] is Dictionary:
		return (level_fills[key] as Dictionary).duplicate()
	return {}


func save_level_fills(level_id: int, fills: Dictionary, total_regions: int) -> bool:
	var key := str(level_id)
	var clean_fills: Dictionary = {}
	for k in fills.keys():
		var col_val = fills[k]
		if col_val is Color:
			clean_fills[str(k)] = "#" + (col_val as Color).to_html(false)
		elif col_val is String and not (col_val as String).is_empty():
			clean_fills[str(k)] = col_val

	var prev_count: int = 0
	if level_fills.has(key) and level_fills[key] is Dictionary:
		prev_count = (level_fills[key] as Dictionary).size()

	level_fills[key] = clean_fills
	if clean_fills.size() > prev_count:
		total_regions_filled += (clean_fills.size() - prev_count)

	var was_completed: bool = is_level_completed(level_id)
	var now_completed: bool = (total_regions > 0 and clean_fills.size() >= total_regions)
	if now_completed:
		completed_levels[key] = true

	save_game()
	state_changed.emit()
	return now_completed and not was_completed


func clear_level_fills(level_id: int) -> void:
	var key := str(level_id)
	level_fills.erase(key)
	save_game()
	state_changed.emit()


func is_level_completed(level_id: int) -> bool:
	return bool(completed_levels.get(str(level_id), false))


func get_completed_count() -> int:
	return completed_levels.size()


func get_chapter_completed_count(chapter_idx: int) -> int:
	var start_lv: int = chapter_idx * 10 + 1
	var end_lv: int = start_lv + 9
	var count: int = 0
	for lv in range(start_lv, end_lv + 1):
		if is_level_completed(lv):
			count += 1
	return count


func get_next_uncompleted_level() -> int:
	for lv in range(1, 61):
		if not is_level_completed(lv):
			return lv
	return 60


func record_export() -> void:
	total_exports += 1
	save_game()
	state_changed.emit()


func add_recent_color(col: Color) -> void:
	var hex := "#" + col.to_html(false)
	recent_colors.erase(hex)
	recent_colors.push_front(hex)
	if recent_colors.size() > 12:
		recent_colors.resize(12)
	save_game()


func get_paper_color() -> Color:
	match paper_style:
		"pure_white":
			return Color(0.992, 0.992, 0.990, 1.0)
		"vintage_cream":
			return Color(0.968, 0.942, 0.882, 1.0)
		_:
			return Color(0.985, 0.976, 0.955, 1.0)


func get_outline_width() -> float:
	match outline_weight:
		"fine":
			return 1.85
		"bold":
			return 3.25
		_:
			return 2.45


func get_desktop_directory() -> String:
	var desktop := OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP)
	if not desktop.is_empty() and DirAccess.dir_exists_absolute(desktop):
		return desktop
	# Windows OneDrive Desktop fallback
	var user_profile := OS.get_environment("USERPROFILE")
	if not user_profile.is_empty():
		var onedrive_desk := user_profile.path_join("OneDrive").path_join("Desktop")
		if DirAccess.dir_exists_absolute(onedrive_desk):
			return onedrive_desk
		var std_desk := user_profile.path_join("Desktop")
		if DirAccess.dir_exists_absolute(std_desk):
			return std_desk
	var home := OS.get_environment("HOME")
	if not home.is_empty():
		var home_desk := home.path_join("Desktop")
		if DirAccess.dir_exists_absolute(home_desk):
			return home_desk
	return ProjectSettings.globalize_path("user://")


func reset_all_progress() -> void:
	level_fills.clear()
	completed_levels.clear()
	total_regions_filled = 0
	active_level = 1
	selected_chapter = 0
	save_game()
	state_changed.emit()


func save_game() -> void:
	var data := {
		"active_level": active_level,
		"selected_chapter": selected_chapter,
		"level_fills": level_fills,
		"completed_levels": completed_levels,
		"total_regions_filled": total_regions_filled,
		"total_exports": total_exports,
		"sfx_enabled": sfx_enabled,
		"sfx_volume": sfx_volume,
		"paper_style": paper_style,
		"outline_weight": outline_weight,
		"show_guide_default": show_guide_default,
		"recent_colors": recent_colors,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed
	active_level = clampi(int(d.get("active_level", 1)), 1, 60)
	selected_chapter = clampi(int(d.get("selected_chapter", 0)), 0, 5)
	if d.get("level_fills") is Dictionary:
		level_fills = d["level_fills"]
	if d.get("completed_levels") is Dictionary:
		completed_levels = d["completed_levels"]
	total_regions_filled = int(d.get("total_regions_filled", 0))
	total_exports = int(d.get("total_exports", 0))
	sfx_enabled = bool(d.get("sfx_enabled", true))
	sfx_volume = clampf(float(d.get("sfx_volume", 0.85)), 0.0, 1.0)
	paper_style = str(d.get("paper_style", "warm_cotton"))
	outline_weight = str(d.get("outline_weight", "medium"))
	show_guide_default = bool(d.get("show_guide_default", false))
	recent_colors.clear()
	var rc = d.get("recent_colors", [])
	if rc is Array:
		for item in rc:
			recent_colors.append(str(item))
