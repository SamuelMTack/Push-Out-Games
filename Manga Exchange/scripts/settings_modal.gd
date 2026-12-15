class_name SettingsModal
extends Control
## Clean reusable Exchange Difficulty, Audio, Visual Effects & Save Reset modal.

signal progress_reset()
signal closed()

var _diff_btns: Array[Button] = []
var _toggle_btns: Dictionary = {}
var _vol_slider: HSlider
var _vol_lbl: Label
var _reset_btn: Button
var _reset_armed: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	GameState.settings_changed.connect(refresh)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
			SfxPlayer.play_ui_click()
			close_modal()
			get_viewport().set_input_as_handled()


func open_modal() -> void:
	_reset_armed = false
	visible = true
	refresh()


func close_modal() -> void:
	_reset_armed = false
	visible = false
	closed.emit()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.025, 0.035, 0.065, 0.84)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				close_modal()
	)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520.0, 0.0)
	panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_STRONG, 16, 1, 24, 24, 20)
	)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 11)
	panel.add_child(vb)

	var head := HBoxContainer.new()
	vb.add_child(head)

	var title := Label.new()
	title.text = "EXCHANGE SETTINGS"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	head.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	close_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(close_btn, 8, 12, 5, 11, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_CARD)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	head.add_child(close_btn)

	# Difficulty Selector
	var diff_lbl := Label.new()
	diff_lbl.text = "FLOOR DIFFICULTY (APPLIES ON NEXT TRADING DAY)"
	diff_lbl.add_theme_font_size_override("font_size", 11)
	diff_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	vb.add_child(diff_lbl)

	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 8)
	vb.add_child(diff_row)

	_diff_btns.clear()
	for i in range(GameState.DIFFICULTIES.size()):
		var d: Dictionary = GameState.DIFFICULTIES[i]
		var b := Button.new()
		b.text = str(d["name"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		var captured_i: int = i
		b.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			GameState.set_difficulty(captured_i)
		)
		diff_row.add_child(b)
		_diff_btns.append(b)

	# Volume Row
	var vol_row := HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 10)
	vb.add_child(vol_row)

	var vl := Label.new()
	vl.text = "SFX Volume"
	vl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vl.add_theme_font_size_override("font_size", 13)
	vl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	vol_row.add_child(vl)

	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.custom_minimum_size = Vector2(180.0, 20.0)
	_vol_slider.focus_mode = Control.FOCUS_NONE
	_vol_slider.value_changed.connect(func(v: float) -> void:
		GameState.sfx_volume = clampf(v, 0.0, 1.0)
		GameState.save_progress()
		if _vol_lbl != null:
			_vol_lbl.text = "%d%%" % int(round(GameState.sfx_volume * 100.0))
	)
	vol_row.add_child(_vol_slider)

	_vol_lbl = Label.new()
	_vol_lbl.custom_minimum_size = Vector2(40.0, 0.0)
	_vol_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_vol_lbl.add_theme_font_size_override("font_size", 12)
	_vol_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_BULL)
	vol_row.add_child(_vol_lbl)

	_add_toggle_row(vb, &"sound", "Exchange Audio Effects", "Opening bells, trade fills, hype wire alerts & ticks")
	_add_toggle_row(vb, &"holo_shaders", "Holographic Foil Covers", "Prismatic shimmer over Rare, 1st-Print & Grail covers")
	_add_toggle_row(vb, &"screen_shake", "Market Impact Shake", "Subtle punch on monster flips and hype waves")
	_add_toggle_row(vb, &"floating_text", "Floating P&L Popups", "Show instant +$ profit banners on rapid sales")

	var sep := HSeparator.new()
	vb.add_child(sep)

	var foot := HBoxContainer.new()
	vb.add_child(foot)

	var reset_note := Label.new()
	reset_note.text = "Clear Broker Vault, Upgrades & Collector Records:"
	reset_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_note.add_theme_font_size_override("font_size", 11)
	reset_note.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	foot.add_child(reset_note)

	_reset_btn = Button.new()
	_reset_btn.text = "RESET SAVE"
	_reset_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(_reset_btn, 8, 12, 5, 11, UiThemeFactory.ACCENT_BEAR, Color("#2A141C"))
	_reset_btn.pressed.connect(_on_reset_pressed)
	foot.add_child(_reset_btn)


func _add_toggle_row(parent: VBoxContainer, key: StringName, title_txt: String, sub_txt: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 1)
	row.add_child(info)

	var l1 := Label.new()
	l1.text = title_txt
	l1.add_theme_font_size_override("font_size", 13)
	l1.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	info.add_child(l1)

	var l2 := Label.new()
	l2.text = sub_txt
	l2.add_theme_font_size_override("font_size", 10)
	l2.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	info.add_child(l2)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(74.0, 28.0)
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.toggle_setting(key)
	)
	row.add_child(btn)
	_toggle_btns[key] = btn


func _on_reset_pressed() -> void:
	if not _reset_armed:
		_reset_armed = true
		SfxPlayer.play_ui_click()
		_reset_btn.text = "CONFIRM RESET?"
		UiThemeFactory.style_primary_button(_reset_btn, 8, 12, 5, 11, UiThemeFactory.ACCENT_BEAR, false)
	else:
		_reset_armed = false
		SfxPlayer.play_day_result(false)
		GameState.reset_all_progress()
		progress_reset.emit()
		refresh()


func refresh() -> void:
	if _vol_slider == null:
		return
	for i in range(_diff_btns.size()):
		var d: Dictionary = GameState.DIFFICULTIES[i]
		var accent: Color = d["accent"] as Color
		UiThemeFactory.style_pill_toggle(_diff_btns[i], GameState.difficulty == i, accent, 12, 12, 6)

	_vol_slider.set_value_no_signal(GameState.sfx_volume)
	_vol_lbl.text = "%d%%" % int(round(GameState.sfx_volume * 100.0))

	_style_toggle(&"sound", GameState.sound_enabled)
	_style_toggle(&"holo_shaders", GameState.show_holo_shaders)
	_style_toggle(&"screen_shake", GameState.screen_shake_enabled)
	_style_toggle(&"floating_text", GameState.show_floating_text)

	if not _reset_armed:
		_reset_btn.text = "RESET SAVE"
		UiThemeFactory.style_secondary_button(_reset_btn, 8, 12, 5, 11, UiThemeFactory.ACCENT_BEAR, Color("#2A141C"))


func _style_toggle(key: StringName, active: bool) -> void:
	if not _toggle_btns.has(key):
		return
	var btn: Button = _toggle_btns[key] as Button
	btn.text = "ON" if active else "OFF"
	UiThemeFactory.style_pill_toggle(btn, active, UiThemeFactory.ACCENT_BULL, 11, 10, 4)
