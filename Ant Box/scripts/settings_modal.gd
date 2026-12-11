class_name SettingsModal
extends Control
## Clean Terrarium Settings dialog for Ant Box.

signal closed
signal colony_reset_requested

var _sound_chk: CheckButton
var _vol_slider: HSlider
var _vol_lbl: Label
var _auto_wave_chk: CheckButton
var _all_bubbles_chk: CheckButton
var _speed_btns: Array[Button] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.02, 0.01, 0.72)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(460.0, 0.0)
	card.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_WOOD_DARK, UiThemeFactory.BORDER_BRASS, 16, 2, 18, 22, 18)
	)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	# Header
	var head := HBoxContainer.new()
	vbox.add_child(head)
	var title := UiThemeFactory.make_label("ANT BOX SETTINGS", 20, UiThemeFactory.ACCENT_HONEY, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "Close"
	UiThemeFactory.style_card_button(close_btn, false, UiThemeFactory.BORDER_BRASS, 12, 8, 12, 6)
	close_btn.pressed.connect(close_modal)
	head.add_child(close_btn)

	# Sound Toggle
	_sound_chk = CheckButton.new()
	_sound_chk.text = "Sound Effects Enabled"
	_sound_chk.add_theme_color_override("font_color", UiThemeFactory.TEXT_CREAM)
	_sound_chk.toggled.connect(func(on: bool) -> void:
		GameState.sound_enabled = on
		GameState.save_data()
		GameState.settings_changed.emit()
		if on:
			SfxPlayer.play_ui_click()
	)
	vbox.add_child(_sound_chk)

	# Volume Slider
	var vol_row := HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 10)
	vbox.add_child(vol_row)
	vol_row.add_child(UiThemeFactory.make_label("SFX Volume", 13, UiThemeFactory.TEXT_WARM))
	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vol_slider.value_changed.connect(func(v: float) -> void:
		GameState.sfx_volume = v
		_vol_lbl.text = "%d%%" % int(round(v * 100.0))
		GameState.save_data()
		GameState.settings_changed.emit()
	)
	vol_row.add_child(_vol_slider)
	_vol_lbl = UiThemeFactory.make_label("80%", 13, UiThemeFactory.TEXT_CREAM)
	_vol_lbl.custom_minimum_size = Vector2(42.0, 0.0)
	vol_row.add_child(_vol_lbl)

	# Auto-Waves Toggle
	_auto_wave_chk = CheckButton.new()
	_auto_wave_chk.text = "Auto-Waves (Bugs invade automatically over time)"
	_auto_wave_chk.add_theme_color_override("font_color", UiThemeFactory.TEXT_CREAM)
	_auto_wave_chk.toggled.connect(func(on: bool) -> void:
		GameState.auto_waves = on
		GameState.save_data()
		GameState.settings_changed.emit()
		SfxPlayer.play_ui_click()
	)
	vbox.add_child(_auto_wave_chk)

	# Show All Thought Bubbles Toggle
	_all_bubbles_chk = CheckButton.new()
	_all_bubbles_chk.text = "Show All Thought Bubbles (Off = neat anti-overlap)"
	_all_bubbles_chk.add_theme_color_override("font_color", UiThemeFactory.TEXT_CREAM)
	_all_bubbles_chk.toggled.connect(func(on: bool) -> void:
		GameState.show_all_bubbles = on
		GameState.save_data()
		GameState.settings_changed.emit()
		SfxPlayer.play_ui_click()
	)
	vbox.add_child(_all_bubbles_chk)

	# Simulation Speed
	var spd_row := HBoxContainer.new()
	spd_row.add_theme_constant_override("separation", 8)
	vbox.add_child(spd_row)
	spd_row.add_child(UiThemeFactory.make_label("Simulation Speed:", 13, UiThemeFactory.TEXT_WARM))
	for spd in [1.0, 1.5, 2.0]:
		var sb := Button.new()
		sb.text = "%.1fx" % spd if spd != 1.0 and spd != 2.0 else "%dx" % int(spd)
		var captured_spd: float = spd
		sb.pressed.connect(func() -> void:
			GameState.sim_speed = captured_spd
			GameState.save_data()
			GameState.settings_changed.emit()
			SfxPlayer.play_ui_click()
			_sync_ui()
		)
		_speed_btns.append(sb)
		spd_row.add_child(sb)

	# Divider & Reset Session Button
	var sep := HSeparator.new()
	vbox.add_child(sep)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	vbox.add_child(foot)

	var reset_btn := Button.new()
	reset_btn.text = "Fresh Terrarium Colony"
	UiThemeFactory.style_card_button(reset_btn, false, UiThemeFactory.ACCENT_CORAL, 12, 8, 12, 7)
	reset_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.reset_colony_session()
		colony_reset_requested.emit()
		close_modal()
	)
	foot.add_child(reset_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(spacer)

	var done_btn := Button.new()
	done_btn.text = "Done"
	UiThemeFactory.style_primary_button(done_btn, UiThemeFactory.ACCENT_HONEY, 14, 10, 20, 8)
	done_btn.pressed.connect(close_modal)
	foot.add_child(done_btn)


func open_modal() -> void:
	_sync_ui()
	visible = true


func close_modal() -> void:
	SfxPlayer.play_ui_click()
	visible = false
	closed.emit()


func _sync_ui() -> void:
	_sound_chk.button_pressed = GameState.sound_enabled
	_vol_slider.value = GameState.sfx_volume
	_vol_lbl.text = "%d%%" % int(round(GameState.sfx_volume * 100.0))
	_auto_wave_chk.button_pressed = GameState.auto_waves
	_all_bubbles_chk.button_pressed = GameState.show_all_bubbles

	var speeds: Array[float] = [1.0, 1.5, 2.0]
	for i in range(_speed_btns.size()):
		var active: bool = absf(GameState.sim_speed - speeds[i]) < 0.05
		UiThemeFactory.style_card_button(_speed_btns[i], active, UiThemeFactory.ACCENT_HONEY, 12, 8, 12, 6)
