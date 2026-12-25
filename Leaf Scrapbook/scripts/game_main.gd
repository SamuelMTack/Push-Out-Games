extends Node2D
## Root Orchestrator for "Leaf Scrapbook".
## Connects WindMeadow leaf-catching, ScrapbookUI Hardcover Album & Press Ceremony,
## LeafData persistent saving, and AudioEngine.

enum Screen { TITLE, GROVES, PLAYING, PRESS_MODAL, ALBUM }

var screen: int = Screen.TITLE
var _active_grove_idx: int = 0
var _album_return: int = Screen.TITLE

var meadow: WindMeadow
var ui: ScrapbookUI


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	meadow = WindMeadow.new()
	meadow.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(meadow)

	ui = ScrapbookUI.new()
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)

	# Wire WindMeadow signals
	meadow.hud_updated.connect(ui.update_hud)
	meadow.callout_triggered.connect(ui.show_callout)
	meadow.leaf_caught.connect(_on_leaf_caught)

	# Wire ScrapbookUI signals
	ui.open_groves_requested.connect(_open_groves)
	ui.start_grove_requested.connect(_start_grove)
	ui.open_album_requested.connect(_open_album)
	ui.album_back_requested.connect(_on_album_back)
	ui.back_to_title_requested.connect(_back_to_title)
	ui.close_press_modal_requested.connect(_close_press_modal)
	ui.summon_gust_requested.connect(func() -> void: meadow.trigger_breeze_gust())
	ui.mute_toggled.connect(_toggle_mute)
	ui.fullscreen_toggled.connect(_toggle_fullscreen)

	ui.update_mute_buttons(AudioEngine.muted)
	_back_to_title()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = (event as InputEventKey).keycode
		match kc:
			KEY_ESCAPE:
				if screen == Screen.ALBUM:
					if ui.is_closeup_open():
						ui.close_closeup()
					else:
						_on_album_back()
				elif screen == Screen.PRESS_MODAL:
					_close_press_modal()
				elif screen == Screen.PLAYING:
					_open_groves()
				elif screen == Screen.GROVES:
					_back_to_title()
			KEY_TAB:
				if screen == Screen.PLAYING:
					_open_album(_active_grove_idx)
				elif screen == Screen.ALBUM:
					_on_album_back()
			KEY_LEFT, KEY_A:
				if screen == Screen.ALBUM:
					if ui.is_closeup_open(): ui.step_closeup(-1)
					else: ui.step_spread(-1)
			KEY_RIGHT, KEY_D:
				if screen == Screen.ALBUM:
					if ui.is_closeup_open(): ui.step_closeup(1)
					else: ui.step_spread(1)
			KEY_M:
				_toggle_mute()
			KEY_F11:
				_toggle_fullscreen()


func _back_to_title() -> void:
	get_tree().paused = false
	screen = Screen.TITLE
	meadow.set_preview_grove(_active_grove_idx)
	ui.show_title()


func _open_groves() -> void:
	get_tree().paused = false
	screen = Screen.GROVES
	_album_return = Screen.GROVES
	meadow.set_preview_grove(_active_grove_idx)
	ui.show_groves()


func _start_grove(grove_idx: int) -> void:
	get_tree().paused = false
	_active_grove_idx = clampi(grove_idx, 0, LeafData.GROVES.size() - 1)
	screen = Screen.PLAYING
	ui.show_playing()
	meadow.start_grove(_active_grove_idx)


func _open_album(spread_idx: int) -> void:
	var target_s: int = _active_grove_idx if spread_idx < 0 else spread_idx
	if screen == Screen.PLAYING or screen == Screen.PRESS_MODAL:
		_album_return = Screen.PLAYING
		get_tree().paused = true
	else:
		get_tree().paused = false
		if screen == Screen.TITLE:
			_album_return = Screen.TITLE
		elif screen == Screen.GROVES:
			_album_return = Screen.GROVES
	screen = Screen.ALBUM
	AudioEngine.play("page_flip", 1.0, 0.85)
	ui.show_album(target_s)


func _on_album_back() -> void:
	if _album_return == Screen.PLAYING:
		get_tree().paused = false
		screen = Screen.PLAYING
		ui.show_playing()
	elif _album_return == Screen.GROVES:
		_open_groves()
	else:
		_back_to_title()


func _on_leaf_caught(lid: String, grade: String, is_new: bool, _pts: int, _chain: int) -> void:
	if is_new:
		screen = Screen.PRESS_MODAL
		get_tree().paused = true
		ui.show_press_ceremony(lid, grade)


func _close_press_modal() -> void:
	get_tree().paused = false
	screen = Screen.PLAYING
	ui.hide_press_ceremony()


func _toggle_mute() -> void:
	AudioEngine.set_muted(not AudioEngine.muted)
	ui.update_mute_buttons(AudioEngine.muted)


func _toggle_fullscreen() -> void:
	var mode: int = DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
