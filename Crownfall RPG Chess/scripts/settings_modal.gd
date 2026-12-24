class_name SettingsModal
extends Control
## 4K Display, Audio, Soundtrack & Accessibility Modal for Crownfall RPG Chess.

signal closed()

var _mode_opt: OptionButton
var _res_opt: OptionButton
var _ui_lbl: Label
var _ui_slider: HSlider
var _out_lbl: Label
var _syncing: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_refresh_display_controls()
	GameSettings.display_changed.connect(_refresh_display_controls)


func _exit_tree() -> void:
	if GameSettings.display_changed.is_connected(_refresh_display_controls):
		GameSettings.display_changed.disconnect(_refresh_display_controls)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_close()
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.01, 0.05, 0.80)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(540, 520)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_PANEL, UiTheme.BORDER_GOLD, 16, 2, 22, 24, 20
	))
	center.add_child(card)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	card.add_child(root_v)

	var title := UiTheme.make_label("SETTINGS, MUSIC & 4K DISPLAY", 22, UiTheme.ACCENT_GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_v.add_child(title)
	root_v.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(scroll)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 9)
	scroll.add_child(v)

	# Display Mode
	var r1 := HBoxContainer.new()
	v.add_child(r1)
	var m_lbl := UiTheme.make_label("Display Mode", 14, UiTheme.TEXT_SOFT)
	m_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r1.add_child(m_lbl)
	_mode_opt = OptionButton.new()
	_mode_opt.custom_minimum_size = Vector2(240, 34)
	_mode_opt.add_item("Windowed (Resizable)", GameSettings.DisplayMode.WINDOWED)
	_mode_opt.add_item("Borderless Fullscreen", GameSettings.DisplayMode.BORDERLESS_FULLSCREEN)
	if not OS.has_feature("web"):
		_mode_opt.add_item("Exclusive Fullscreen", GameSettings.DisplayMode.EXCLUSIVE_FULLSCREEN)
	_mode_opt.item_selected.connect(func(idx: int) -> void:
		if _syncing: return
		SfxPlayer.play_ui_click()
		GameSettings.set_display_mode(_mode_opt.get_item_id(idx))
	)
	r1.add_child(_mode_opt)

	# Resolution Preset
	var r2 := HBoxContainer.new()
	v.add_child(r2)
	var res_lbl := UiTheme.make_label("Window Resolution", 14, UiTheme.TEXT_SOFT)
	res_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r2.add_child(res_lbl)
	_res_opt = OptionButton.new()
	_res_opt.custom_minimum_size = Vector2(240, 34)
	for i in range(GameSettings.RESOLUTION_PRESETS.size()):
		_res_opt.add_item(String(GameSettings.RESOLUTION_PRESETS[i]["label"]), i)
	_res_opt.item_selected.connect(func(idx: int) -> void:
		if _syncing: return
		SfxPlayer.play_ui_click()
		if idx >= 0 and idx < GameSettings.RESOLUTION_PRESETS.size():
			GameSettings.set_resolution(GameSettings.RESOLUTION_PRESETS[idx]["size"])
	)
	r2.add_child(_res_opt)

	# UI Scale
	var r3 := HBoxContainer.new()
	v.add_child(r3)
	_ui_lbl = UiTheme.make_label("UI Scale: 100%", 14, UiTheme.TEXT_SOFT)
	_ui_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r3.add_child(_ui_lbl)
	_ui_slider = HSlider.new()
	_ui_slider.custom_minimum_size = Vector2(240, 24)
	_ui_slider.min_value = GameSettings.MIN_UI_SCALE
	_ui_slider.max_value = GameSettings.MAX_UI_SCALE
	_ui_slider.step = 0.05
	_ui_slider.value_changed.connect(func(val: float) -> void:
		if _syncing: return
		_ui_lbl.text = "UI Scale: %d%%" % int(round(val * 100.0))
		GameSettings.set_ui_scale(val)
	)
	r3.add_child(_ui_slider)

	_out_lbl = UiTheme.make_label("", 12, UiTheme.ACCENT_CYAN)
	v.add_child(_out_lbl)
	v.add_child(HSeparator.new())

	# Soundtrack toggle & track selector
	var mus_chk := CheckButton.new()
	mus_chk.text = "Background Music"
	mus_chk.button_pressed = GameSettings.music_enabled
	mus_chk.toggled.connect(func(on: bool) -> void:
		GameSettings.music_enabled = on
		GameSettings.save_data()
		GameSettings.settings_changed.emit()
		SfxPlayer.play_ui_click()
	)
	v.add_child(mus_chk)

	var r_tr := HBoxContainer.new()
	v.add_child(r_tr)
	var tr_lbl := UiTheme.make_label("Soundtrack Mode", 14, UiTheme.TEXT_SOFT)
	tr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_tr.add_child(tr_lbl)
	var tr_opt := OptionButton.new()
	tr_opt.custom_minimum_size = Vector2(240, 34)
	for i in range(MusicManager.TRACKS.size()):
		var t: Dictionary = MusicManager.TRACKS[i]
		tr_opt.add_item(String(t["label"]), i)
		if String(t["id"]) == GameSettings.music_mode:
			tr_opt.select(i)
	tr_opt.item_selected.connect(func(idx: int) -> void:
		if idx >= 0 and idx < MusicManager.TRACKS.size():
			GameSettings.music_mode = String(MusicManager.TRACKS[idx]["id"])
			GameSettings.save_data()
			GameSettings.settings_changed.emit()
			SfxPlayer.play_ui_click()
	)
	r_tr.add_child(tr_opt)

	var r_mv := HBoxContainer.new()
	v.add_child(r_mv)
	var mv_lbl := UiTheme.make_label("Music Volume: %d%%" % int(round(GameSettings.music_volume * 100.0)), 14, UiTheme.TEXT_SOFT)
	mv_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_mv.add_child(mv_lbl)
	var mv_s := HSlider.new()
	mv_s.custom_minimum_size = Vector2(240, 24)
	mv_s.min_value = 0.0
	mv_s.max_value = 1.0
	mv_s.step = 0.05
	mv_s.value = GameSettings.music_volume
	mv_s.value_changed.connect(func(val: float) -> void:
		GameSettings.music_volume = val
		mv_lbl.text = "Music Volume: %d%%" % int(round(val * 100.0))
		GameSettings.save_data()
		GameSettings.settings_changed.emit()
	)
	r_mv.add_child(mv_s)

	# SFX toggle & volume
	var sfx_chk := CheckButton.new()
	sfx_chk.text = "Sound Effects"
	sfx_chk.button_pressed = GameSettings.sound_enabled
	sfx_chk.toggled.connect(func(on: bool) -> void:
		GameSettings.sound_enabled = on
		GameSettings.save_data()
		if on:
			SfxPlayer.play_ui_click()
	)
	v.add_child(sfx_chk)

	var r_sv := HBoxContainer.new()
	v.add_child(r_sv)
	var sv_lbl := UiTheme.make_label("SFX Volume: %d%%" % int(round(GameSettings.sfx_volume * 100.0)), 14, UiTheme.TEXT_SOFT)
	sv_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_sv.add_child(sv_lbl)
	var sv_s := HSlider.new()
	sv_s.custom_minimum_size = Vector2(240, 24)
	sv_s.min_value = 0.0
	sv_s.max_value = 1.0
	sv_s.step = 0.05
	sv_s.value = GameSettings.sfx_volume
	sv_s.value_changed.connect(func(val: float) -> void:
		GameSettings.sfx_volume = val
		sv_lbl.text = "SFX Volume: %d%%" % int(round(val * 100.0))
		GameSettings.save_data()
	)
	r_sv.add_child(sv_s)

	var shake_chk := CheckButton.new()
	shake_chk.text = "Reduce Board Screen Shake & Particles"
	shake_chk.button_pressed = GameSettings.reduce_vfx
	shake_chk.toggled.connect(func(on: bool) -> void:
		GameSettings.reduce_vfx = on
		GameSettings.save_data()
		SfxPlayer.play_ui_click()
	)
	v.add_child(shake_chk)

	var close_btn := Button.new()
	close_btn.text = "DONE"
	close_btn.custom_minimum_size = Vector2(0, 44)
	UiTheme.style_button(close_btn, UiTheme.BORDER_GOLD, 15, true, 9, 14, 8)
	close_btn.pressed.connect(_close)
	root_v.add_child(close_btn)


func _refresh_display_controls() -> void:
	_syncing = true
	var cur_mode: int = GameSettings.get_synced_display_mode()
	var m_idx: int = _mode_opt.get_item_index(cur_mode)
	if m_idx != -1:
		_mode_opt.select(m_idx)
	var r_idx: int = GameSettings.get_resolution_preset_index()
	if r_idx != -1:
		_res_opt.select(r_idx)
	_res_opt.disabled = OS.has_feature("web") or (cur_mode != GameSettings.DisplayMode.WINDOWED)
	_ui_slider.set_value_no_signal(GameSettings.ui_scale)
	_ui_lbl.text = "UI Scale: %d%%" % int(round(GameSettings.ui_scale * 100.0))
	var phys: Vector2i = GameSettings.get_active_render_resolution()
	_out_lbl.text = "Active Output: %d × %d  •  F11 / Alt+Enter toggles Fullscreen" % [phys.x, phys.y]
	_syncing = false


func _close() -> void:
	SfxPlayer.play_ui_click()
	closed.emit()
	queue_free()
