extends Node2D
## Root Orchestrator for "Mega Advertiser City Builder: Advertisement Boards".
## Connects CityWorld, HudMenus, CityData persistence, AudioEngine & hotkeys.

enum Screen { TITLE, LEVELS, PLAYING, PAUSED, ENDED }

var screen: int = Screen.TITLE
var _active_level_idx: int = 0
var _active_is_infinity: bool = false

var city: CityWorld
var ui: HudMenus


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	city = CityWorld.new()
	city.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(city)

	ui = HudMenus.new()
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)

	# Wire CityWorld signals
	city.hud_updated.connect(ui.update_hud)
	city.board_selected.connect(ui.show_board_inspector)
	city.board_deselected.connect(ui.hide_board_inspector)
	city.event_banner.connect(ui.show_banner)
	city.level_finished.connect(_on_level_finished)

	# Wire HudMenus signals
	ui.open_levels_requested.connect(_open_levels)
	ui.start_level_requested.connect(_start_campaign_level)
	ui.start_infinity_requested.connect(_start_infinity)
	ui.back_to_title_requested.connect(_back_to_title)
	ui.upgrade_board_requested.connect(func() -> void: city.upgrade_selected_board())
	ui.relocate_board_requested.connect(func() -> void: city.start_relocate_selected_board())
	ui.deselect_board_requested.connect(func() -> void: city.cancel_selection())
	ui.speed_selected.connect(func(spd: float) -> void: city.set_sim_speed(spd))
	ui.plan_pause_toggled.connect(func() -> void: city.toggle_plan_pause())
	ui.pause_menu_requested.connect(_pause_game)
	ui.resume_requested.connect(_resume_game)
	ui.restart_requested.connect(_restart_current)
	ui.next_level_requested.connect(_start_next_level)
	ui.finish_infinity_requested.connect(_finish_infinity_run)
	ui.mute_toggled.connect(_toggle_mute)
	ui.fullscreen_toggled.connect(_toggle_fullscreen)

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
				elif screen == Screen.LEVELS:
					_back_to_title()
			KEY_SPACE:
				if screen == Screen.PLAYING:
					city.toggle_plan_pause()
			KEY_1:
				if screen == Screen.PLAYING: city.set_sim_speed(1.0)
			KEY_2:
				if screen == Screen.PLAYING: city.set_sim_speed(2.0)
			KEY_3:
				if screen == Screen.PLAYING: city.set_sim_speed(3.0)
			KEY_U:
				if screen == Screen.PLAYING:
					city.upgrade_selected_board()
			KEY_R:
				if screen == Screen.PAUSED or screen == Screen.ENDED:
					_restart_current()
			KEY_M:
				_toggle_mute()
			KEY_F11:
				_toggle_fullscreen()


func _back_to_title() -> void:
	get_tree().paused = false
	screen = Screen.TITLE
	city.start_preview_city()
	ui.show_title()


func _open_levels() -> void:
	get_tree().paused = false
	screen = Screen.LEVELS
	city.start_preview_city()
	ui.show_levels()


func _start_campaign_level(lvl_idx: int) -> void:
	get_tree().paused = false
	_active_level_idx = clampi(lvl_idx, 0, CityData.LEVELS.size() - 1)
	_active_is_infinity = false
	screen = Screen.PLAYING
	ui.show_playing()
	city.start_campaign_level(_active_level_idx)


func _start_infinity() -> void:
	get_tree().paused = false
	_active_is_infinity = true
	screen = Screen.PLAYING
	ui.show_playing()
	city.start_infinity_mode()


func _restart_current() -> void:
	if _active_is_infinity:
		_start_infinity()
	else:
		_start_campaign_level(_active_level_idx)


func _start_next_level() -> void:
	var nxt: int = mini(_active_level_idx + 1, CityData.LEVELS.size() - 1)
	_start_campaign_level(nxt)


func _pause_game() -> void:
	screen = Screen.PAUSED
	get_tree().paused = true
	ui.show_pause(AudioEngine.muted)


func _resume_game() -> void:
	get_tree().paused = false
	screen = Screen.PLAYING
	ui.hide_pause()


func _finish_infinity_run() -> void:
	if not _active_is_infinity or screen != Screen.PLAYING:
		return
	city.is_running = false
	var summary: Dictionary = city.get_current_summary()
	CityData.record_infinity_run(int(summary["score"]), int(summary["total_impressions"]))
	AudioEngine.play("victory", 1.0, 0.95)
	screen = Screen.ENDED
	ui.show_end_summary(true, 3, summary)


func _on_level_finished(victory: bool, summary: Dictionary) -> void:
	screen = Screen.ENDED
	var stars: int = 0
	if victory and not bool(summary["is_infinity"]):
		stars = CityData.record_level_victory(int(summary["level_id"]), int(summary["score"]))
	ui.show_end_summary(victory, stars, summary)


func _toggle_mute() -> void:
	AudioEngine.set_muted(not AudioEngine.muted)
	ui.update_mute_buttons(AudioEngine.muted)


func _toggle_fullscreen() -> void:
	var mode: int = DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
