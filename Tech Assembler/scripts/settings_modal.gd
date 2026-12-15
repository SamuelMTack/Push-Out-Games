class_name SettingsModal
extends Control

signal closed

var _vol_slider: HSlider
var _vol_lbl: Label
var _mute_chk: CheckButton
var _xray_chk: CheckButton
var _pins_chk: CheckButton
var _confirm_reset: bool = false
var _reset_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func open_settings() -> void:
	_confirm_reset = false
	_reset_btn.text = "Reset Workshop Progress"
	_vol_slider.value = GameState.sfx_volume * 100.0
	_vol_lbl.text = "%d%%" % int(round(GameState.sfx_volume * 100.0))
	_mute_chk.button_pressed = GameState.muted
	_xray_chk.button_pressed = GameState.default_xray_hints
	_pins_chk.button_pressed = GameState.show_pin_labels
	visible = true


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.05, 0.07, 0.82)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 380)
	panel.add_theme_stylebox_override(
		"panel",
		UIThemeFactory.make_panel_style(Color(0.055, 0.090, 0.118, 0.98), UIThemeFactory.COL_ACCENT, 14, 2, 24, 20)
	)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "WORKBENCH SETTINGS"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", UIThemeFactory.COL_TEXT)
	vb.add_child(title)

	# Volume slider
	var vol_row := HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 10)
	vb.add_child(vol_row)

	var vl := Label.new()
	vl.text = "SFX Volume"
	vl.custom_minimum_size = Vector2(120, 0)
	vl.add_theme_color_override("font_color", UIThemeFactory.COL_TEXT)
	vol_row.add_child(vl)

	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 100.0
	_vol_slider.step = 5.0
	_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vol_slider.value_changed.connect(func(val: float) -> void:
		GameState.sfx_volume = val / 100.0
		_vol_lbl.text = "%d%%" % int(round(val))
		GameState.save_game()
	)
	vol_row.add_child(_vol_slider)

	_vol_lbl = Label.new()
	_vol_lbl.custom_minimum_size = Vector2(46, 0)
	_vol_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_ACCENT)
	vol_row.add_child(_vol_lbl)

	_mute_chk = CheckButton.new()
	_mute_chk.text = "Mute All Audio"
	_mute_chk.toggled.connect(func(on: bool) -> void:
		GameState.muted = on
		GameState.save_game()
	)
	vb.add_child(_mute_chk)

	_xray_chk = CheckButton.new()
	_xray_chk.text = "Enable X-Ray Blueprint Labels by Default"
	_xray_chk.toggled.connect(func(on: bool) -> void:
		GameState.default_xray_hints = on
		GameState.save_game()
	)
	vb.add_child(_xray_chk)

	_pins_chk = CheckButton.new()
	_pins_chk.text = "Show Pin Signal Names (VCC/CLK/DATA) on PCB Pads"
	_pins_chk.toggled.connect(func(on: bool) -> void:
		GameState.show_pin_labels = on
		GameState.save_game()
	)
	vb.add_child(_pins_chk)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(spacer)

	var ftr := HBoxContainer.new()
	ftr.add_theme_constant_override("separation", 12)
	vb.add_child(ftr)

	_reset_btn = Button.new()
	_reset_btn.text = "Reset Workshop Progress"
	UIThemeFactory.style_button(_reset_btn, UIThemeFactory.COL_DANGER, false, 13)
	_reset_btn.pressed.connect(func() -> void:
		if not _confirm_reset:
			_confirm_reset = true
			_reset_btn.text = "Click Again to Confirm Reset"
			SfxPlayer.play("error")
		else:
			GameState.reset_progress()
			SfxPlayer.play("click")
			_confirm_reset = false
			_reset_btn.text = "Progress Cleared"
	)
	ftr.add_child(_reset_btn)

	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ftr.add_child(sp2)

	var close_btn := Button.new()
	close_btn.text = "Done"
	UIThemeFactory.style_button(close_btn, UIThemeFactory.COL_ACCENT, true, 15)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play("click")
		visible = false
		closed.emit()
	)
	ftr.add_child(close_btn)
