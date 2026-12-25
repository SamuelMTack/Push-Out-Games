extends Node2D
## Root Orchestrator for "Sea Babes Gravity Catcher" (Isekai Fisher).
## Connects OceanArena, UiScreens, GameData persistent progression, and AudioEngine.

enum Screen { TITLE, LEVELS, GALLERY, VIEWER, PLAYING, PAUSED, RESULT, FAILED }

var screen: int = Screen.TITLE
var _gallery_return_screen: int = Screen.TITLE
var _active_level_idx: int = 0

var arena: OceanArena
var ui: UiScreens


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	arena = OceanArena.new()
	arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(arena)

	ui = UiScreens.new()
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)

	# Wire OceanArena signals
	arena.hud_updated.connect(ui.update_dive_hud)
	arena.callout_triggered.connect(ui.show_callout)
	arena.dive_succeeded.connect(_on_dive_succeeded)
	arena.dive_failed.connect(_on_dive_failed)

	# Wire UiScreens signals
	ui.open_levels_requested.connect(_open_levels)
	ui.open_gallery_requested.connect(_open_gallery)
	ui.back_to_title_requested.connect(_back_to_title)
	ui.start_level_requested.connect(_start_level)
	ui.retry_level_requested.connect(_retry_level)
	ui.next_level_requested.connect(_next_level)
	ui.resume_requested.connect(_resume_game)
	ui.mute_toggled.connect(_toggle_mute)
	ui.fullscreen_toggled.connect(_toggle_fullscreen)
	ui.view_gallery_item_requested.connect(_open_cg_viewer)

	ui.update_mute_buttons(AudioEngine.muted)
	_back_to_title()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = (event as InputEventKey).keycode
		match kc:
			KEY_ESCAPE:
				if screen == Screen.PLAYING:
					_pause_game()
				elif screen == Screen.PAUSED:
					_resume_game()
				elif screen == Screen.VIEWER:
					_open_gallery()
				elif screen == Screen.GALLERY:
					if _gallery_return_screen == Screen.LEVELS:
						_open_levels()
					else:
						_back_to_title()
				elif screen == Screen.LEVELS:
					_back_to_title()
			KEY_R:
				if screen == Screen.PLAYING or screen == Screen.PAUSED or screen == Screen.FAILED or screen == Screen.RESULT:
					_retry_level()
			KEY_M:
				_toggle_mute()
			KEY_F11:
				_toggle_fullscreen()
			KEY_H:
				if screen == Screen.VIEWER:
					ui.toggle_viewer_chrome()
			KEY_LEFT, KEY_A:
				if screen == Screen.VIEWER:
					ui.step_viewer(-1)
			KEY_RIGHT, KEY_D:
				if screen == Screen.VIEWER:
					ui.step_viewer(1)


func _back_to_title() -> void:
	get_tree().paused = false
	screen = Screen.TITLE
	arena.set_preview_scene(_active_level_idx)
	ui.show_title()


func _open_levels() -> void:
	get_tree().paused = false
	screen = Screen.LEVELS
	_gallery_return_screen = Screen.LEVELS
	arena.set_preview_scene(_active_level_idx)
	ui.show_level_select()


func _open_gallery() -> void:
	get_tree().paused = false
	if screen == Screen.TITLE:
		_gallery_return_screen = Screen.TITLE
	elif screen == Screen.LEVELS:
		_gallery_return_screen = Screen.LEVELS
	screen = Screen.GALLERY
	arena.set_preview_scene(_active_level_idx)
	ui.show_gallery()


func _open_cg_viewer(gid: String) -> void:
	get_tree().paused = false
	screen = Screen.VIEWER
	ui.open_cg_viewer(gid)


func _start_level(level_idx: int) -> void:
	get_tree().paused = false
	_active_level_idx = clampi(level_idx, 0, GameData.LEVELS.size() - 1)
	screen = Screen.PLAYING
	ui.show_playing()
	arena.start_level(_active_level_idx)


func _retry_level() -> void:
	_start_level(_active_level_idx)


func _next_level() -> void:
	var nxt: int = mini(_active_level_idx + 1, GameData.LEVELS.size() - 1)
	_start_level(nxt)


func _pause_game() -> void:
	screen = Screen.PAUSED
	get_tree().paused = true
	ui.show_pause(AudioEngine.muted)


func _resume_game() -> void:
	get_tree().paused = false
	screen = Screen.PLAYING
	ui.hide_pause()


func _on_dive_succeeded(res: Dictionary) -> void:
	screen = Screen.RESULT
	var newly_unlocked: Array[String] = GameData.record_catch(
		int(res["level_idx"]),
		float(res["impact_speed"]),
		int(res["score"]),
		int(res["pearls"]),
		String(res["rank"])
	)
	ui.show_catch_victory(res, newly_unlocked)


func _on_dive_failed(reason: String, stats: Dictionary) -> void:
	screen = Screen.FAILED
	ui.show_dive_failed(reason, stats)


func _toggle_mute() -> void:
	AudioEngine.set_muted(not AudioEngine.muted)
	ui.update_mute_buttons(AudioEngine.muted)


func _toggle_fullscreen() -> void:
	var mode: int = DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
