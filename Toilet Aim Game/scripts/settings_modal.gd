class_name SettingsModal
extends Control
## Settings modal: Audio, Difficulty, Endless Mode, Mouse Sensitivity, Aim Helpers, Reset Save.

signal closed

var _loading: bool = false
var _reset_armed: bool = false

var _sound_chk: CheckButton
var _vol_slider: HSlider
var _vol_val: Label
var _diff_btns: Array[Button] = []
var _endless_chk: CheckButton
var _sens_slider: HSlider
var _sens_val: Label
var _arrow_chk: CheckButton
var _rings_chk: CheckButton
var _reset_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.05, 0.09, 0.84)
	backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				close_modal()
	)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540.0, 500.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.BORDER_STRONG, 18, 2, 24, 22, 18))
	center.add_child(panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	panel.add_child(root_v)

	var hdr := HBoxContainer.new()
	root_v.add_child(hdr)
	var hl := UiThemeFactory.make_label("SETTINGS", 20, UiThemeFactory.TEXT_PRIMARY, true)
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(hl)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(36.0, 36.0)
	UiThemeFactory.style_secondary_button(close_btn, 9, 8, 4, 15)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	hdr.add_child(close_btn)

	# Difficulty
	root_v.add_child(UiThemeFactory.make_label("Stream Pull Difficulty", 12, UiThemeFactory.ACCENT_AQUA, true))
	var diff_h := HBoxContainer.new()
	diff_h.add_theme_constant_override("separation", 8)
	root_v.add_child(diff_h)
	_diff_btns.clear()
	for di in range(GameState.DIFFICULTY_NAMES.size()):
		var b := Button.new()
		b.text = GameState.DIFFICULTY_NAMES[di]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var d_idx: int = di
		b.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			GameState.difficulty = d_idx
			GameState.notify_settings_changed()
			_sync_from_state()
		)
		diff_h.add_child(b)
		_diff_btns.append(b)

	# Sound & Volume
	_sound_chk = CheckButton.new()
	_sound_chk.text = "Sound Effects Enabled"
	_sound_chk.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	_sound_chk.toggled.connect(func(v: bool) -> void:
		if _loading:
			return
		GameState.sound_enabled = v
		GameState.notify_settings_changed()
	)
	root_v.add_child(_sound_chk)

	var vol_h := HBoxContainer.new()
	root_v.add_child(vol_h)
	var vl := UiThemeFactory.make_label("SFX Volume", 12, UiThemeFactory.TEXT_SECONDARY)
	vl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vol_h.add_child(vl)
	_vol_val = UiThemeFactory.make_label("85%", 12, UiThemeFactory.ACCENT_GOLD)
	vol_h.add_child(_vol_val)

	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.value_changed.connect(func(v: float) -> void:
		if _loading:
			return
		GameState.sfx_volume = v
		_vol_val.text = "%d%%" % int(round(v * 100.0))
		GameState.notify_settings_changed()
	)
	root_v.add_child(_vol_slider)

	# Mouse Sensitivity
	var sens_h := HBoxContainer.new()
	root_v.add_child(sens_h)
	var sl := UiThemeFactory.make_label("Mouse Aim Sensitivity", 12, UiThemeFactory.TEXT_SECONDARY)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sens_h.add_child(sl)
	_sens_val = UiThemeFactory.make_label("1.00×", 12, UiThemeFactory.ACCENT_AQUA)
	sens_h.add_child(_sens_val)

	_sens_slider = HSlider.new()
	_sens_slider.min_value = 0.50
	_sens_slider.max_value = 2.00
	_sens_slider.step = 0.05
	_sens_slider.value_changed.connect(func(v: float) -> void:
		if _loading:
			return
		GameState.mouse_sensitivity = v
		_sens_val.text = "%.2f×" % v
		GameState.notify_settings_changed()
	)
	root_v.add_child(_sens_slider)

	# Visual & Gameplay Toggles
	_endless_chk = CheckButton.new()
	_endless_chk.text = "Endless Freeplay Mode (Infinite Bladder)"
	_endless_chk.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	_endless_chk.toggled.connect(func(v: bool) -> void:
		if _loading:
			return
		GameState.endless_mode = v
		GameState.notify_settings_changed()
	)
	root_v.add_child(_endless_chk)

	_arrow_chk = CheckButton.new()
	_arrow_chk.text = "Show Random Pull Direction Arrow"
	_arrow_chk.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	_arrow_chk.toggled.connect(func(v: bool) -> void:
		if _loading:
			return
		GameState.show_pull_arrow = v
		GameState.notify_settings_changed()
	)
	root_v.add_child(_arrow_chk)

	_rings_chk = CheckButton.new()
	_rings_chk.text = "Show Water Bullseye Target Rings"
	_rings_chk.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	_rings_chk.toggled.connect(func(v: bool) -> void:
		if _loading:
			return
		GameState.show_target_rings = v
		GameState.notify_settings_changed()
	)
	root_v.add_child(_rings_chk)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(sp)

	var foot := HBoxContainer.new()
	root_v.add_child(foot)

	_reset_btn = Button.new()
	_reset_btn.text = "Reset All Progress & Skins"
	UiThemeFactory.style_secondary_button(_reset_btn, 8, 12, 7, 12, UiThemeFactory.ACCENT_CORAL)
	_reset_btn.pressed.connect(_on_reset_pressed)
	foot.add_child(_reset_btn)

	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp2)

	var done_btn := Button.new()
	done_btn.text = "DONE"
	UiThemeFactory.style_primary_button(done_btn, 9, 20, 8, 13, UiThemeFactory.ACCENT_AQUA, true)
	done_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	foot.add_child(done_btn)


func _sync_from_state() -> void:
	_loading = true
	_sound_chk.button_pressed = GameState.sound_enabled
	_vol_slider.value = GameState.sfx_volume
	_vol_val.text = "%d%%" % int(round(GameState.sfx_volume * 100.0))
	_sens_slider.value = GameState.mouse_sensitivity
	_sens_val.text = "%.2f×" % GameState.mouse_sensitivity
	_endless_chk.button_pressed = GameState.endless_mode
	_arrow_chk.button_pressed = GameState.show_pull_arrow
	_rings_chk.button_pressed = GameState.show_target_rings
	_reset_btn.text = "Reset All Progress & Skins"
	for di in range(_diff_btns.size()):
		UiThemeFactory.style_pill_toggle(_diff_btns[di], di == GameState.difficulty, UiThemeFactory.ACCENT_GOLD, 12, 10, 6)
	_loading = false


func _on_reset_pressed() -> void:
	if not _reset_armed:
		_reset_armed = true
		_reset_btn.text = "Click Again to Wipe Save!"
		SfxPlayer.play_ui_click()
		return
	GameState.reset_all_progress()
	SfxPlayer.play_ui_click()
	_reset_armed = false
	_sync_from_state()
