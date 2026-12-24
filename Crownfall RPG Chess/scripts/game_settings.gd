extends Node
## Autoload GameSettings singleton for Crownfall RPG Chess.
## Manages 4K UHD display scaling (720p -> 3840x2160 & 21:9), fullscreen hotkeys (F11 / Alt+Enter),
## music & SFX settings, selected match mode, and persistent career statistics in JSON.

const SAVE_PATH := "user://crownfall_rpg_chess_save.json"
const BASE_VIEWPORT_SIZE := Vector2i(1280, 720)
const MIN_WINDOW_SIZE := Vector2i(960, 540)
const MAX_SUPPORTED_RESOLUTION := Vector2i(3840, 2160)
const MIN_UI_SCALE := 0.75
const MAX_UI_SCALE := 1.15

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

signal display_changed()
signal settings_changed()

var display_mode: int = DisplayMode.WINDOWED
var resolution_size: Vector2i = BASE_VIEWPORT_SIZE
var ui_scale: float = 1.0
var sound_enabled: bool = true
var sfx_volume: float = 0.85
var music_enabled: bool = true
var music_volume: float = 0.62
var music_mode: String = "auto"  # auto, gambit, siege
var reduce_vfx: bool = false
var _has_saved_display: bool = false

# Match selection & Career Stats
var selected_mode_id: String = "skirmish_tactician"
var in_match_scene: bool = false
var match_intense: bool = false

var career_wins: int = 0
var career_losses: int = 0
var career_draws: int = 0
var career_captures: int = 0
var career_abilities_cast: int = 0
var career_max_hero_level: int = 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_data()
	call_deferred("apply_display_settings", _has_saved_display)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var is_f11: bool = event.keycode == KEY_F11
		var is_alt_enter: bool = (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER) and event.alt_pressed
		if is_f11 or is_alt_enter:
			toggle_fullscreen()
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()


func toggle_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cur := DisplayServer.window_get_mode()
	if cur == DisplayServer.WINDOW_MODE_FULLSCREEN or cur == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		set_display_mode(DisplayMode.WINDOWED)
	else:
		set_display_mode(DisplayMode.BORDERLESS_FULLSCREEN)


func set_display_mode(mode: int) -> void:
	display_mode = clampi(mode, DisplayMode.WINDOWED, DisplayMode.EXCLUSIVE_FULLSCREEN)
	_has_saved_display = true
	apply_display_settings(true)
	save_data()


func set_resolution(sz: Vector2i) -> void:
	resolution_size = Vector2i(
		clampi(sz.x, MIN_WINDOW_SIZE.x, MAX_SUPPORTED_RESOLUTION.x),
		clampi(sz.y, MIN_WINDOW_SIZE.y, MAX_SUPPORTED_RESOLUTION.y)
	)
	_has_saved_display = true
	apply_display_settings(true)
	save_data()


func set_ui_scale(sc: float) -> void:
	ui_scale = snappedf(clampf(sc, MIN_UI_SCALE, MAX_UI_SCALE), 0.05)
	_has_saved_display = true
	apply_display_settings(false)
	save_data()


func get_resolution_preset_index() -> int:
	for i in range(RESOLUTION_PRESETS.size()):
		if RESOLUTION_PRESETS[i]["size"] == resolution_size:
			return i
	return -1


func get_synced_display_mode() -> int:
	if DisplayServer.get_name() == "headless":
		return display_mode
	var m := DisplayServer.window_get_mode()
	if m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		return DisplayMode.EXCLUSIVE_FULLSCREEN
	if m == DisplayServer.WINDOW_MODE_FULLSCREEN:
		return DisplayMode.BORDERLESS_FULLSCREEN
	return DisplayMode.WINDOWED


func get_active_render_resolution() -> Vector2i:
	var win := get_window()
	if win != null and win.size.x > 0 and win.size.y > 0:
		return win.size
	return DisplayServer.window_get_size()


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
			DisplayServer.window_set_mode(
				DisplayServer.WINDOW_MODE_WINDOWED if display_mode == DisplayMode.WINDOWED else DisplayServer.WINDOW_MODE_FULLSCREEN
			)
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
	if display_mode != DisplayMode.WINDOWED or DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	var scr := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(scr)
	var target := Vector2i(
		clampi(resolution_size.x, MIN_WINDOW_SIZE.x, MAX_SUPPORTED_RESOLUTION.x),
		clampi(resolution_size.y, MIN_WINDOW_SIZE.y, MAX_SUPPORTED_RESOLUTION.y)
	)
	if usable.size.x > 0 and usable.size.y > 0:
		target.x = mini(target.x, usable.size.x)
		target.y = mini(target.y, usable.size.y)
	DisplayServer.window_set_size(target)
	if usable.size.x > 0 and usable.size.y > 0:
		var pos := Vector2i(
			usable.position.x + ((usable.size.x - target.x) >> 1),
			usable.position.y + ((usable.size.y - target.y) >> 1)
		)
		DisplayServer.window_set_position(pos)
	display_changed.emit()


func record_match_result(outcome: String, captures: int, abilities: int, peak_lv: int) -> void:
	match outcome:
		"win": career_wins += 1
		"loss": career_losses += 1
		"draw": career_draws += 1
	career_captures += maxi(0, captures)
	career_abilities_cast += maxi(0, abilities)
	career_max_hero_level = maxi(career_max_hero_level, peak_lv)
	save_data()


func save_data() -> void:
	var payload := {
		"version": 1,
		"display_mode": display_mode,
		"resolution_width": resolution_size.x,
		"resolution_height": resolution_size.y,
		"ui_scale": ui_scale,
		"sound_enabled": sound_enabled,
		"sfx_volume": sfx_volume,
		"music_enabled": music_enabled,
		"music_volume": music_volume,
		"music_mode": music_mode,
		"reduce_vfx": reduce_vfx,
		"selected_mode_id": selected_mode_id,
		"career": {
			"wins": career_wins,
			"losses": career_losses,
			"draws": career_draws,
			"captures": career_captures,
			"abilities_cast": career_abilities_cast,
			"max_hero_level": career_max_hero_level,
		},
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()


func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	if d.has("display_mode") or d.has("resolution_width"):
		_has_saved_display = true
		display_mode = clampi(int(d.get("display_mode", 0)), 0, 2)
		resolution_size = Vector2i(
			clampi(int(d.get("resolution_width", BASE_VIEWPORT_SIZE.x)), MIN_WINDOW_SIZE.x, MAX_SUPPORTED_RESOLUTION.x),
			clampi(int(d.get("resolution_height", BASE_VIEWPORT_SIZE.y)), MIN_WINDOW_SIZE.y, MAX_SUPPORTED_RESOLUTION.y)
		)
		ui_scale = clampf(float(d.get("ui_scale", 1.0)), MIN_UI_SCALE, MAX_UI_SCALE)
	sound_enabled = bool(d.get("sound_enabled", true))
	sfx_volume = clampf(float(d.get("sfx_volume", 0.85)), 0.0, 1.0)
	music_enabled = bool(d.get("music_enabled", true))
	music_volume = clampf(float(d.get("music_volume", 0.62)), 0.0, 1.0)
	music_mode = String(d.get("music_mode", "auto"))
	reduce_vfx = bool(d.get("reduce_vfx", false))
	selected_mode_id = String(d.get("selected_mode_id", "skirmish_tactician"))

	var c: Variant = d.get("career", {})
	if typeof(c) == TYPE_DICTIONARY:
		var cd: Dictionary = c
		career_wins = maxi(0, int(cd.get("wins", 0)))
		career_losses = maxi(0, int(cd.get("losses", 0)))
		career_draws = maxi(0, int(cd.get("draws", 0)))
		career_captures = maxi(0, int(cd.get("captures", 0)))
		career_abilities_cast = maxi(0, int(cd.get("abilities_cast", 0)))
		career_max_hero_level = maxi(1, int(cd.get("max_hero_level", 1)))
