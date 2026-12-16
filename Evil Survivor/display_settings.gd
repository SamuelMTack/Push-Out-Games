extends Node
## Global display scaling (up to 4K 3840x2160), fullscreen hotkeys, audio volumes, and accessibility settings for Evil Survivor.

const SETTINGS_PATH := "user://evil_survivor_settings.json"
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
signal audio_changed()

var display_mode: int = DisplayMode.WINDOWED
var resolution_size: Vector2i = BASE_VIEWPORT_SIZE
var ui_scale: float = 1.0
var master_volume: float = 0.90
var music_volume: float = 0.65
var sfx_volume: float = 0.85
var reduce_screen_shake: bool = false
var _has_saved_display_settings: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	_apply_master_bus()
	call_deferred("apply_display_settings", _has_saved_display_settings)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var is_f11: bool = event.keycode == KEY_F11
		var is_alt_enter: bool = (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER) and event.alt_pressed
		if is_f11 or is_alt_enter:
			toggle_fullscreen()
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()


func set_display_mode(mode: int) -> void:
	display_mode = clampi(mode, DisplayMode.WINDOWED, DisplayMode.EXCLUSIVE_FULLSCREEN)
	_has_saved_display_settings = true
	apply_display_settings(true)
	save_settings()


func set_resolution(target_size: Vector2i) -> void:
	resolution_size = Vector2i(
		clampi(target_size.x, MIN_WINDOW_SIZE.x, MAX_SUPPORTED_RESOLUTION.x),
		clampi(target_size.y, MIN_WINDOW_SIZE.y, MAX_SUPPORTED_RESOLUTION.y)
	)
	_has_saved_display_settings = true
	apply_display_settings(true)
	save_settings()


func set_ui_scale(scale_val: float) -> void:
	ui_scale = snappedf(clampf(scale_val, MIN_UI_SCALE, MAX_UI_SCALE), 0.05)
	_has_saved_display_settings = true
	apply_display_settings(false)
	save_settings()


func set_master_volume(val: float) -> void:
	master_volume = clampf(val, 0.0, 1.0)
	_apply_master_bus()
	save_settings()
	audio_changed.emit()


func set_music_volume(val: float) -> void:
	music_volume = clampf(val, 0.0, 1.0)
	save_settings()
	audio_changed.emit()


func set_sfx_volume(val: float) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)
	save_settings()
	audio_changed.emit()


func set_reduce_screen_shake(enabled: bool) -> void:
	reduce_screen_shake = enabled
	save_settings()


func _apply_master_bus() -> void:
	var master_bus := AudioServer.get_bus_index("Master")
	if master_bus == -1:
		return
	if master_volume <= 0.005:
		AudioServer.set_bus_mute(master_bus, true)
		AudioServer.set_bus_volume_db(master_bus, -80.0)
	else:
		AudioServer.set_bus_mute(master_bus, false)
		AudioServer.set_bus_volume_db(master_bus, linear_to_db(clampf(master_volume, 0.005, 1.0)))


func apply_volume_to_player(player: AudioStreamPlayer, linear_vol: float) -> void:
	if player == null:
		return
	if linear_vol <= 0.005:
		player.volume_db = -80.0
	else:
		player.volume_db = linear_to_db(clampf(linear_vol, 0.005, 1.0))


func toggle_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cur_mode := DisplayServer.window_get_mode()
	var is_fs := (
		cur_mode == DisplayServer.WINDOW_MODE_FULLSCREEN
		or cur_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)
	if is_fs:
		set_display_mode(DisplayMode.WINDOWED)
	else:
		set_display_mode(DisplayMode.BORDERLESS_FULLSCREEN)


func get_resolution_preset_index() -> int:
	for i in range(RESOLUTION_PRESETS.size()):
		if RESOLUTION_PRESETS[i]["size"] == resolution_size:
			return i
	return -1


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
		win.max_size = Vector2i.ZERO # Unbounded so window scales freely up to 4K (3840x2160) & beyond

	if apply_window_geometry and not is_headless:
		if is_web:
			if display_mode == DisplayMode.WINDOWED:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			else:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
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
	if display_mode != DisplayMode.WINDOWED:
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return

	var screen_idx := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(screen_idx)
	var target := Vector2i(
		clampi(resolution_size.x, MIN_WINDOW_SIZE.x, MAX_SUPPORTED_RESOLUTION.x),
		clampi(resolution_size.y, MIN_WINDOW_SIZE.y, MAX_SUPPORTED_RESOLUTION.y)
	)
	if usable.size.x > 0 and usable.size.y > 0:
		target.x = mini(target.x, usable.size.x)
		target.y = mini(target.y, usable.size.y)

	DisplayServer.window_set_size(target)
	if usable.size.x > 0 and usable.size.y > 0:
		var pos := usable.position + (usable.size - target) / 2
		pos.x = maxi(usable.position.x, pos.x)
		pos.y = maxi(usable.position.y, pos.y)
		DisplayServer.window_set_position(pos)
	display_changed.emit()


func get_active_render_resolution() -> Vector2i:
	var win := get_window()
	if win != null and win.size.x > 0 and win.size.y > 0:
		return win.size
	return DisplayServer.window_get_size()


func get_logical_viewport_size() -> Vector2:
	var win := get_window()
	if win != null:
		return win.get_visible_rect().size
	return Vector2(BASE_VIEWPORT_SIZE)


func get_effective_scale() -> float:
	var phys := get_active_render_resolution()
	var logical := get_logical_viewport_size()
	if logical.x <= 1.0 or logical.y <= 1.0:
		return 1.0
	return minf(float(phys.x) / logical.x, float(phys.y) / logical.y)


func get_synced_display_mode() -> int:
	if DisplayServer.get_name() == "headless":
		return display_mode
	var cur_mode := DisplayServer.window_get_mode()
	if cur_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		return DisplayMode.EXCLUSIVE_FULLSCREEN
	if cur_mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		return DisplayMode.BORDERLESS_FULLSCREEN
	return DisplayMode.WINDOWED


func save_settings() -> void:
	var payload := {
		"display_mode": display_mode,
		"resolution_width": resolution_size.x,
		"resolution_height": resolution_size.y,
		"ui_scale": ui_scale,
		"master_volume": master_volume,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"reduce_screen_shake": reduce_screen_shake,
	}
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var txt := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	if d.has("display_mode") or d.has("resolution_width") or d.has("ui_scale"):
		_has_saved_display_settings = true
		display_mode = clampi(int(d.get("display_mode", DisplayMode.WINDOWED)), DisplayMode.WINDOWED, DisplayMode.EXCLUSIVE_FULLSCREEN)
		var rw: int = clampi(int(d.get("resolution_width", BASE_VIEWPORT_SIZE.x)), MIN_WINDOW_SIZE.x, MAX_SUPPORTED_RESOLUTION.x)
		var rh: int = clampi(int(d.get("resolution_height", BASE_VIEWPORT_SIZE.y)), MIN_WINDOW_SIZE.y, MAX_SUPPORTED_RESOLUTION.y)
		resolution_size = Vector2i(rw, rh)
		ui_scale = clampf(float(d.get("ui_scale", 1.0)), MIN_UI_SCALE, MAX_UI_SCALE)
	master_volume = clampf(float(d.get("master_volume", 0.90)), 0.0, 1.0)
	music_volume = clampf(float(d.get("music_volume", 0.65)), 0.0, 1.0)
	sfx_volume = clampf(float(d.get("sfx_volume", 0.85)), 0.0, 1.0)
	reduce_screen_shake = bool(d.get("reduce_screen_shake", false))
