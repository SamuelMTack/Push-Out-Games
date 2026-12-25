extends Node2D
## Root Orchestrator for "Fairy Collector: Gallery in Bottles".
## Connects GladeArena mouse-scoop bottle catching, BottleUI Apothecary Shelf & CG Viewer,
## FairyData persistence, and AudioEngine.

enum Screen { TITLE, REALMS, PLAYING, REVEAL, GALLERY, VIEWER }

var screen: int = Screen.TITLE
var _active_realm_idx: int = 0
var _gallery_return: int = Screen.TITLE

var glade: GladeArena
var ui: BottleUI


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	glade = GladeArena.new()
	glade.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(glade)

	ui = BottleUI.new()
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)

	# Wire GladeArena signals
	glade.hud_updated.connect(ui.update_hud)
	glade.callout_triggered.connect(ui.show_callout)
	glade.fairy_bottled.connect(_on_fairy_bottled)

	# Wire BottleUI signals
	ui.open_realms_requested.connect(_open_realms)
	ui.start_realm_requested.connect(_start_realm)
	ui.open_gallery_requested.connect(_open_gallery)
	ui.back_to_title_requested.connect(_back_to_title)
	ui.gallery_back_requested.connect(_on_gallery_back)
	ui.view_bottle_requested.connect(_open_viewer)
	ui.close_reveal_requested.connect(_close_reveal)
	ui.mute_toggled.connect(_toggle_mute)
	ui.fullscreen_toggled.connect(_toggle_fullscreen)

	ui.update_mute_buttons(AudioEngine.muted)
	_back_to_title()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = (event as InputEventKey).keycode
		match kc:
			KEY_ESCAPE:
				if screen == Screen.VIEWER:
					_open_gallery()
				elif screen == Screen.REVEAL:
					_close_reveal()
				elif screen == Screen.GALLERY:
					_on_gallery_back()
				elif screen == Screen.PLAYING:
					_open_realms()
				elif screen == Screen.REALMS:
					_back_to_title()
			KEY_H:
				if screen == Screen.VIEWER:
					ui.toggle_viewer_chrome()
			KEY_LEFT, KEY_A:
				if screen == Screen.VIEWER:
					ui.step_viewer(-1)
			KEY_RIGHT, KEY_D:
				if screen == Screen.VIEWER:
					ui.step_viewer(1)
			KEY_M:
				_toggle_mute()
			KEY_F11:
				_toggle_fullscreen()


func _back_to_title() -> void:
	get_tree().paused = false
	screen = Screen.TITLE
	glade.set_preview_glade(_active_realm_idx)
	ui.show_title()


func _open_realms() -> void:
	get_tree().paused = false
	screen = Screen.REALMS
	_gallery_return = Screen.REALMS
	glade.set_preview_glade(_active_realm_idx)
	ui.show_realms()


func _start_realm(realm_idx: int) -> void:
	get_tree().paused = false
	_active_realm_idx = clampi(realm_idx, 0, FairyData.REALMS.size() - 1)
	screen = Screen.PLAYING
	ui.show_playing()
	glade.start_realm(_active_realm_idx)


func _resume_glade() -> void:
	get_tree().paused = false
	screen = Screen.PLAYING
	ui.show_playing()


func _on_gallery_back() -> void:
	if _gallery_return == Screen.PLAYING:
		_resume_glade()
	elif _gallery_return == Screen.REALMS:
		_open_realms()
	else:
		_back_to_title()


func _open_gallery() -> void:
	if screen == Screen.PLAYING or screen == Screen.REVEAL:
		_gallery_return = Screen.PLAYING
		get_tree().paused = true
	else:
		get_tree().paused = false
		if screen == Screen.TITLE:
			_gallery_return = Screen.TITLE
		elif screen == Screen.REALMS:
			_gallery_return = Screen.REALMS
	screen = Screen.GALLERY
	ui.show_gallery()


func _open_viewer(fid: String) -> void:
	screen = Screen.VIEWER
	ui.open_bottle_viewer(fid)


func _on_fairy_bottled(fid: String, is_new: bool, _pts: int, _combo: int) -> void:
	if is_new:
		screen = Screen.REVEAL
		get_tree().paused = true
		ui.show_new_bottle_reveal(fid)


func _close_reveal() -> void:
	get_tree().paused = false
	screen = Screen.PLAYING
	ui.hide_reveal()


func _toggle_mute() -> void:
	AudioEngine.set_muted(not AudioEngine.muted)
	ui.update_mute_buttons(AudioEngine.muted)


func _toggle_fullscreen() -> void:
	var mode: int = DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
