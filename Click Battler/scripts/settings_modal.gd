class_name SettingsModal
extends Control
## Clean Settings Modal for Foreground Hero Opacity, Difficulty, Opponent Mode,
## Audio SFX Volume, Screen Shake, Impact Hit-Stop, and Osu! Timing ms display.

signal closed

var _loading: bool = false
var _opacity_slider: HSlider
var _opacity_val: Label
var _diff_btns: Array[Button] = []
var _roster_opt: OptionButton
var _sound_chk: CheckButton
var _vol_slider: HSlider
var _vol_val: Label
var _shake_chk: CheckButton
var _hitstop_chk: CheckButton
var _timing_ms_chk: CheckButton


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func open_modal() -> void:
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
	backdrop.color = Color(0.012, 0.016, 0.042, 0.84)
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
	panel.custom_minimum_size = Vector2(540.0, 0.0)
	panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.BORDER_STRONG, 18, 2, 30, 24, 20)
	)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	# Header
	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var title := UiThemeFactory.make_label("SETTINGS", 20, UiThemeFactory.ACCENT_BLOCK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	UiThemeFactory.style_primary_button(close_btn, 9, 16, 6, 12, UiThemeFactory.ACCENT_BLOCK, true)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	hdr.add_child(close_btn)

	var sep := HSeparator.new()
	sep.modulate = UiThemeFactory.BORDER_SUBTLE
	vb.add_child(sep)

	# 1. Foreground Hero Opacity Slider (Core visual preference!)
	var op_card := PanelContainer.new()
	op_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, UiThemeFactory.BORDER_SUBTLE, 11, 1, 0, 14, 10))
	vb.add_child(op_card)

	var op_vb := VBoxContainer.new()
	op_vb.add_theme_constant_override("separation", 5)
	op_card.add_child(op_vb)

	var op_row := HBoxContainer.new()
	op_vb.add_child(op_row)
	var op_lbl := UiThemeFactory.make_label("FOREGROUND HERO OPACITY", 12, UiThemeFactory.ACCENT_COUNTER)
	op_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	op_row.add_child(op_lbl)
	_opacity_val = UiThemeFactory.make_label("48%", 13, UiThemeFactory.TEXT_PRIMARY)
	op_row.add_child(_opacity_val)

	_opacity_slider = HSlider.new()
	_opacity_slider.min_value = 0.18
	_opacity_slider.max_value = 0.90
	_opacity_slider.step = 0.02
	_opacity_slider.value_changed.connect(func(v: float) -> void:
		_opacity_val.text = "%d%%" % int(round(v * 100.0))
		if not _loading:
			GameState.set_hero_opacity(v)
	)
	op_vb.add_child(_opacity_slider)

	var op_hint := UiThemeFactory.make_label(
		"Lower values make the foreground Hero more see-through so the Villain behind stands out cleanly.",
		11,
		UiThemeFactory.TEXT_MUTED
	)
	op_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	op_vb.add_child(op_hint)

	# 2. Difficulty Selection
	vb.add_child(UiThemeFactory.make_label("COMBAT DIFFICULTY", 12, UiThemeFactory.TEXT_SECONDARY))
	var d_row := HBoxContainer.new()
	d_row.add_theme_constant_override("separation", 8)
	vb.add_child(d_row)
	for i in range(GameState.DIFFICULTY_NAMES.size()):
		var db := Button.new()
		db.text = GameState.DIFFICULTY_NAMES[i]
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var d_copy: int = i
		db.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			GameState.set_difficulty(d_copy)
			_refresh_diff_buttons()
		)
		d_row.add_child(db)
		_diff_btns.append(db)

	# 3. Opponent Roster Mode (Random vs Pinned Villain)
	var ros_row := HBoxContainer.new()
	ros_row.add_theme_constant_override("separation", 10)
	vb.add_child(ros_row)
	ros_row.add_child(UiThemeFactory.make_label("Opponent Selection:", 12, UiThemeFactory.TEXT_SECONDARY))
	_roster_opt = OptionButton.new()
	_roster_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roster_opt.item_selected.connect(func(idx: int) -> void:
		if _loading:
			return
		SfxPlayer.play_ui_click()
		GameState.set_pinned_villain(idx - 1) # index 0 = Random (-1)
	)
	ros_row.add_child(_roster_opt)

	# 4. Audio Settings
	_sound_chk = CheckButton.new()
	_sound_chk.text = "Enable Combat Sound Effects"
	_sound_chk.toggled.connect(func(on: bool) -> void:
		if _loading:
			return
		GameState.sound_enabled = on
		GameState.save_game()
		if on:
			SfxPlayer.play_ui_click()
	)
	vb.add_child(_sound_chk)

	var v_row := HBoxContainer.new()
	v_row.add_theme_constant_override("separation", 10)
	vb.add_child(v_row)
	v_row.add_child(UiThemeFactory.make_label("SFX Volume:", 12, UiThemeFactory.TEXT_MUTED))
	_vol_slider = HSlider.new()
	_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vol_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.value_changed.connect(func(v: float) -> void:
		_vol_val.text = "%d%%" % int(round(v * 100.0))
		if not _loading:
			GameState.sfx_volume = v
			GameState.save_game()
	)
	v_row.add_child(_vol_slider)
	_vol_val = UiThemeFactory.make_label("85%", 12, UiThemeFactory.ACCENT_BLOCK)
	_vol_val.custom_minimum_size = Vector2(40.0, 0.0)
	_vol_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v_row.add_child(_vol_val)

	# 5. Combat Feel Toggles
	_shake_chk = CheckButton.new()
	_shake_chk.text = "Screen Shake on Parries, Counters & Hits"
	_shake_chk.toggled.connect(func(on: bool) -> void:
		if not _loading:
			GameState.screen_shake_enabled = on
			GameState.save_game()
	)
	vb.add_child(_shake_chk)

	_hitstop_chk = CheckButton.new()
	_hitstop_chk.text = "Impact Hit-Stop Freeze on Parries & Counters"
	_hitstop_chk.toggled.connect(func(on: bool) -> void:
		if not _loading:
			GameState.hit_stop_enabled = on
			GameState.save_game()
	)
	vb.add_child(_hitstop_chk)

	_timing_ms_chk = CheckButton.new()
	_timing_ms_chk.text = "Show Osu! Timing Offset (ms) on Hits"
	_timing_ms_chk.toggled.connect(func(on: bool) -> void:
		if not _loading:
			GameState.show_timing_ms = on
			GameState.save_game()
	)
	vb.add_child(_timing_ms_chk)


func _sync_from_state() -> void:
	_loading = true
	_opacity_slider.value = GameState.hero_opacity
	_opacity_val.text = "%d%%" % int(round(GameState.hero_opacity * 100.0))
	_refresh_diff_buttons()

	_roster_opt.clear()
	_roster_opt.add_item("Random Villain Each Wave (Recommended)")
	for i in range(GameState.get_villain_count()):
		_roster_opt.add_item("Pin: %d. %s" % [i + 1, GameState.get_effective_villain_name(i)])
	_roster_opt.selected = clampi(GameState.pinned_villain_index + 1, 0, _roster_opt.item_count - 1)

	_sound_chk.button_pressed = GameState.sound_enabled
	_vol_slider.value = GameState.sfx_volume
	_vol_val.text = "%d%%" % int(round(GameState.sfx_volume * 100.0))
	_shake_chk.button_pressed = GameState.screen_shake_enabled
	_hitstop_chk.button_pressed = GameState.hit_stop_enabled
	_timing_ms_chk.button_pressed = GameState.show_timing_ms
	_loading = false


func _refresh_diff_buttons() -> void:
	var tints: Array[Color] = [UiThemeFactory.ACCENT_MINT, UiThemeFactory.ACCENT_COUNTER, UiThemeFactory.ACCENT_ATTACK]
	for i in range(_diff_btns.size()):
		if i == GameState.difficulty:
			UiThemeFactory.style_primary_button(_diff_btns[i], 9, 10, 7, 12, tints[i], i != 2)
		else:
			UiThemeFactory.style_secondary_button(_diff_btns[i], 9, 10, 7, 12)
