class_name SettingsModal
extends Control
## Shared Settings modal for mouse sensitivity, FOV, audio sliders, difficulty,
## HUD toggles, sandbox all-guns unlock, sequential vs all-unlocked levels, and save reset.

signal closed
signal sandbox_guns_enabled

var _sens_slider: HSlider
var _sens_val: Label
var _fov_slider: HSlider
var _fov_val: Label
var _invert_chk: CheckButton
var _sfx_chk: CheckButton
var _sfx_slider: HSlider
var _music_chk: CheckButton
var _music_slider: HSlider
var _bob_chk: CheckButton
var _dmg_chk: CheckButton
var _map_chk: CheckButton
var _unlock_chk: CheckButton
var _sandbox_chk: CheckButton
var _diff_btns: Array[Button] = []
var _reset_btn: Button
var _reset_armed: bool = false
var _loading: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func open_modal() -> void:
	_reset_armed = false
	_sync_from_state()
	visible = true


func close_modal() -> void:
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
			close_modal()
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.014, 0.018, 0.045, 0.84)
	bg.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				close_modal()
	)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560.0, 0.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.BORDER_STRONG, 18, 2, 28, 24, 20))
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)
	var title := UiThemeFactory.make_label("SETTINGS", 22, UiThemeFactory.TEXT_PRIMARY, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)
	var xbtn := Button.new()
	xbtn.text = "✕"
	xbtn.custom_minimum_size = Vector2(34, 34)
	UiThemeFactory.style_secondary_button(xbtn, 8, 6, 4, 14)
	xbtn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	hdr.add_child(xbtn)

	# Difficulty Pills
	var d_row := HBoxContainer.new()
	d_row.add_theme_constant_override("separation", 8)
	v.add_child(d_row)
	var dl := UiThemeFactory.make_label("Difficulty", 13, UiThemeFactory.TEXT_SECONDARY)
	dl.custom_minimum_size = Vector2(145, 0)
	d_row.add_child(dl)
	var dnames: Array[String] = ["RECRUIT", "VETERAN", "NIGHTMARE"]
	var dcols: Array[Color] = [UiThemeFactory.ACCENT_LIME, UiThemeFactory.ACCENT_CYAN, UiThemeFactory.ACCENT_CRIMSON]
	for i in range(3):
		var b := Button.new()
		b.text = dnames[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var di: int = i
		b.pressed.connect(func() -> void:
			SfxPlayer.play_nav()
			GameState.difficulty = di
			GameState.notify_settings_changed()
			_sync_diff_pills(dcols)
		)
		d_row.add_child(b)
		_diff_btns.append(b)

	# Mouse Sensitivity
	var s_row := _slider_row(v, "Mouse Sensitivity", 0.0008, 0.0065, 0.0001)
	_sens_slider = s_row[0] as HSlider
	_sens_val = s_row[1] as Label
	_sens_slider.value_changed.connect(func(val: float) -> void:
		if _loading: return
		GameState.mouse_sensitivity = val
		_sens_val.text = "%.1f" % (val * 1000.0)
		GameState.notify_settings_changed()
	)

	# Field of View
	var f_row := _slider_row(v, "Field of View", 65.0, 102.0, 1.0)
	_fov_slider = f_row[0] as HSlider
	_fov_val = f_row[1] as Label
	_fov_slider.value_changed.connect(func(val: float) -> void:
		if _loading: return
		GameState.base_fov = val
		_fov_val.text = "%d°" % int(val)
		GameState.notify_settings_changed()
	)

	# SFX Row
	var sfx_r := HBoxContainer.new()
	sfx_r.add_theme_constant_override("separation", 8)
	v.add_child(sfx_r)
	_sfx_chk = CheckButton.new()
	_sfx_chk.text = "Sound FX"
	_sfx_chk.custom_minimum_size = Vector2(145, 0)
	_sfx_chk.toggled.connect(func(p: bool) -> void:
		if _loading: return
		GameState.sfx_enabled = p
		GameState.notify_settings_changed()
	)
	sfx_r.add_child(_sfx_chk)
	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0; _sfx_slider.max_value = 1.0; _sfx_slider.step = 0.02
	_sfx_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sfx_slider.value_changed.connect(func(val: float) -> void:
		if _loading: return
		GameState.sfx_volume = val
		GameState.notify_settings_changed()
	)
	sfx_r.add_child(_sfx_slider)

	# Synth Music Row
	var mus_r := HBoxContainer.new()
	mus_r.add_theme_constant_override("separation", 8)
	v.add_child(mus_r)
	_music_chk = CheckButton.new()
	_music_chk.text = "Synth Music"
	_music_chk.custom_minimum_size = Vector2(145, 0)
	_music_chk.toggled.connect(func(p: bool) -> void:
		if _loading: return
		GameState.music_enabled = p
		GameState.notify_settings_changed()
	)
	mus_r.add_child(_music_chk)
	_music_slider = HSlider.new()
	_music_slider.min_value = 0.0; _music_slider.max_value = 1.0; _music_slider.step = 0.02
	_music_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_music_slider.value_changed.connect(func(val: float) -> void:
		if _loading: return
		GameState.music_volume = val
		GameState.notify_settings_changed()
	)
	mus_r.add_child(_music_slider)

	# Compact 2-column toggles
	var tg := GridContainer.new()
	tg.columns = 2
	tg.add_theme_constant_override("h_separation", 14)
	tg.add_theme_constant_override("v_separation", 4)
	v.add_child(tg)

	_invert_chk = _make_toggle(tg, "Invert Mouse Y", func(p: bool) -> void: GameState.invert_y = p)
	_bob_chk = _make_toggle(tg, "Camera Head-Bob", func(p: bool) -> void: GameState.head_bob_enabled = p)
	_dmg_chk = _make_toggle(tg, "Damage Numbers", func(p: bool) -> void: GameState.show_damage_numbers = p)
	_map_chk = _make_toggle(tg, "Show Radar Minimap", func(p: bool) -> void: GameState.show_minimap = p)
	_unlock_chk = _make_toggle(tg, "All 10 Levels Unlocked", func(p: bool) -> void: GameState.unlock_all_levels = p)
	_sandbox_chk = _make_toggle(tg, "All 7 Guns Unlocked", func(p: bool) -> void:
		GameState.all_guns_sandbox = p
		if p:
			sandbox_guns_enabled.emit()
	)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = UiThemeFactory.BORDER_SUBTLE
	v.add_child(sep)

	var ftr := HBoxContainer.new()
	ftr.add_theme_constant_override("separation", 10)
	v.add_child(ftr)

	_reset_btn = Button.new()
	_reset_btn.text = "Reset Level Records"
	UiThemeFactory.style_secondary_button(_reset_btn, 9, 12, 8, 12, UiThemeFactory.ACCENT_CRIMSON.darkened(0.15))
	_reset_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		if not _reset_armed:
			_reset_armed = true
			_reset_btn.text = "Click Again to Confirm"
			UiThemeFactory.style_primary_button(_reset_btn, 9, 12, 8, 12, UiThemeFactory.ACCENT_CRIMSON)
			return
		_reset_armed = false
		GameState.reset_progress_only()
		_reset_btn.text = "Records Cleared!"
		UiThemeFactory.style_secondary_button(_reset_btn, 9, 12, 8, 12)
	)
	ftr.add_child(_reset_btn)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ftr.add_child(sp)

	var ok_btn := Button.new()
	ok_btn.text = "DONE"
	UiThemeFactory.style_primary_button(ok_btn, 10, 26, 9, 13, UiThemeFactory.ACCENT_CYAN, true)
	ok_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	ftr.add_child(ok_btn)


func _slider_row(parent: Control, label: String, min_v: float, max_v: float, step_v: float) -> Array:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	parent.add_child(r)
	var l := UiThemeFactory.make_label(label, 13, UiThemeFactory.TEXT_SECONDARY)
	l.custom_minimum_size = Vector2(145, 0)
	r.add_child(l)
	var sl := HSlider.new()
	sl.min_value = min_v; sl.max_value = max_v; sl.step = step_v
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(sl)
	var vl := UiThemeFactory.make_label("", 12, UiThemeFactory.TEXT_PRIMARY)
	vl.custom_minimum_size = Vector2(46, 0)
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(vl)
	return [sl, vl]


func _make_toggle(parent: Control, text: String, cb: Callable) -> CheckButton:
	var chk := CheckButton.new()
	chk.text = text
	chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chk.add_theme_font_size_override("font_size", 12)
	chk.toggled.connect(func(p: bool) -> void:
		if _loading: return
		cb.call(p)
		GameState.notify_settings_changed()
	)
	parent.add_child(chk)
	return chk


func _sync_diff_pills(dcols: Array[Color]) -> void:
	for i in range(_diff_btns.size()):
		UiThemeFactory.style_pill_toggle(_diff_btns[i], GameState.difficulty == i, dcols[i], 11, 10, 6)


func _sync_from_state() -> void:
	_loading = true
	_sens_slider.value = GameState.mouse_sensitivity
	_sens_val.text = "%.1f" % (GameState.mouse_sensitivity * 1000.0)
	_fov_slider.value = GameState.base_fov
	_fov_val.text = "%d°" % int(GameState.base_fov)
	_sfx_chk.button_pressed = GameState.sfx_enabled
	_sfx_slider.value = GameState.sfx_volume
	_music_chk.button_pressed = GameState.music_enabled
	_music_slider.value = GameState.music_volume
	_invert_chk.button_pressed = GameState.invert_y
	_bob_chk.button_pressed = GameState.head_bob_enabled
	_dmg_chk.button_pressed = GameState.show_damage_numbers
	_map_chk.button_pressed = GameState.show_minimap
	_unlock_chk.button_pressed = GameState.unlock_all_levels
	_sandbox_chk.button_pressed = GameState.all_guns_sandbox
	_sync_diff_pills([UiThemeFactory.ACCENT_LIME, UiThemeFactory.ACCENT_CYAN, UiThemeFactory.ACCENT_CRIMSON])
	_reset_btn.text = "Reset Level Records"
	UiThemeFactory.style_secondary_button(_reset_btn, 9, 12, 8, 12, UiThemeFactory.ACCENT_CRIMSON.darkened(0.15))
	_loading = false
