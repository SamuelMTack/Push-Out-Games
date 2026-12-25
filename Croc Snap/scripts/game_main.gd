extends Node2D
## Root Orchestrator for "Croc Snap".
## Wires BayouStage platforming, CrocUI menus & Boil Feast finale, CrocData save & AudioEngine.

enum Screen { TITLE, LEVELS, PLAYING, PAUSED, ENDED }

var screen: int = Screen.TITLE
var _active_lvl: int = 0

var stage: BayouStage
var ui: CrocUI


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	stage = BayouStage.new()
	stage.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(stage)

	ui = CrocUI.new()
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)

	stage.hud_updated.connect(ui.update_hud)
	stage.callout_triggered.connect(ui.show_callout)
	stage.stage_cleared.connect(_on_stage_cleared)
	stage.player_defeated.connect(_on_player_defeated)

	ui.open_levels_requested.connect(_open_levels)
	ui.start_level_requested.connect(_start_level)
	ui.back_to_title_requested.connect(_back_to_title)
	ui.retry_requested.connect(_retry_level)
	ui.next_level_requested.connect(_next_level)
	ui.pause_requested.connect(_pause_game)
	ui.resume_requested.connect(_resume_game)
	ui.mute_toggled.connect(_toggle_mute)
	ui.fullscreen_toggled.connect(_toggle_fullscreen)

	ui.update_mute_buttons(AudioEngine.muted)
	_back_to_title()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = (event as InputEventKey).keycode
		match kc:
			KEY_ESCAPE:
				if screen == Screen.PLAYING: _pause_game()
				elif screen == Screen.PAUSED: _resume_game()
				elif screen == Screen.LEVELS: _back_to_title()
			KEY_R:
				if screen == Screen.PLAYING or screen == Screen.PAUSED or screen == Screen.ENDED:
					_retry_level()
			KEY_M:
				_toggle_mute()
			KEY_F11:
				_toggle_fullscreen()


func _back_to_title() -> void:
	get_tree().paused = false
	screen = Screen.TITLE
	stage.set_preview_stage(_active_lvl)
	ui.show_title()


func _open_levels() -> void:
	get_tree().paused = false
	screen = Screen.LEVELS
	stage.set_preview_stage(_active_lvl)
	ui.show_levels()


func _start_level(lvl_idx: int) -> void:
	get_tree().paused = false
	_active_lvl = clampi(lvl_idx, 0, CrocData.LEVELS.size() - 1)
	screen = Screen.PLAYING
	ui.show_playing()
	stage.start_level(_active_lvl)


func _retry_level() -> void:
	_start_level(_active_lvl)


func _next_level() -> void:
	_start_level(mini(_active_lvl + 1, CrocData.LEVELS.size() - 1))


func _pause_game() -> void:
	screen = Screen.PAUSED
	get_tree().paused = true
	ui.show_pause(AudioEngine.muted)


func _resume_game() -> void:
	get_tree().paused = false
	screen = Screen.PLAYING
	ui.hide_pause()


func _on_stage_cleared(summary: Dictionary) -> void:
	screen = Screen.ENDED
	ui.show_boil_clear(summary)


func _on_player_defeated(summary: Dictionary) -> void:
	screen = Screen.ENDED
	ui.show_fail(summary)


func _toggle_mute() -> void:
	AudioEngine.set_muted(not AudioEngine.muted)
	ui.update_mute_buttons(AudioEngine.muted)


func _toggle_fullscreen() -> void:
	var mode: int = DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
