class_name SettingsModal
extends Control
## Settings modal: Audio, Volume, Altitude Wind Ambience, Screen Shake,
## High-Detail Particles, Auto-Trigger Royal Fever, Manual Save & Reset Progress.

signal closed

var _loading: bool = false
var _reset_armed: bool = false

var _sound_chk: CheckButton
var _vol_slider: HSlider
var _vol_val: Label
var _wind_chk: CheckButton
var _shake_chk: CheckButton
var _particles_chk: CheckButton
var _auto_frenzy_chk: CheckButton
var _reset_btn: Button
var _save_lbl: Label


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
	backdrop.color = Color(0.02, 0.03, 0.08, 0.84)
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
	panel.custom_minimum_size = Vector2(540.0, 490.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.BORDER_GOLD, 16, 2, 24, 22, 18))
	center.add_child(panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 11)
	panel.add_child(root_v)

	var hdr := HBoxContainer.new()
	root_v.add_child(hdr)
	var hl := UiThemeFactory.make_label("ROYAL SETTINGS", 20, UiThemeFactory.ACCENT_GOLD, true)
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

	_sound_chk = _make_toggle("Sound Effects Enabled", func(v: bool) -> void:
		GameState.sound_enabled = v
		GameState.notify_settings_changed()
	)
	root_v.add_child(_sound_chk)

	var vol_h := HBoxContainer.new()
	root_v.add_child(vol_h)
	var vl := UiThemeFactory.make_label("Master SFX Volume", 12, UiThemeFactory.TEXT_SECONDARY)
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

	_wind_chk = _make_toggle("Altitude Sky Wind Ambience", func(v: bool) -> void:
		GameState.wind_ambience_enabled = v
		GameState.notify_settings_changed()
	)
	root_v.add_child(_wind_chk)

	_shake_chk = _make_toggle("Brick Slam & Story Camera Shake", func(v: bool) -> void:
		GameState.screen_shake_enabled = v
		GameState.notify_settings_changed()
	)
	root_v.add_child(_shake_chk)

	_particles_chk = _make_toggle("High-Detail Mortar Dust & Spark Particles", func(v: bool) -> void:
		GameState.high_detail_particles = v
		GameState.notify_settings_changed()
	)
	root_v.add_child(_particles_chk)

	_auto_frenzy_chk = _make_toggle("Auto-Ignite Royal Fever when Full", func(v: bool) -> void:
		GameState.auto_trigger_frenzy = v
		GameState.notify_settings_changed()
	)
	root_v.add_child(_auto_frenzy_chk)

	var save_row := HBoxContainer.new()
	save_row.add_theme_constant_override("separation", 10)
	root_v.add_child(save_row)

	var save_btn := Button.new()
	save_btn.text = "SAVE PROGRESS NOW"
	UiThemeFactory.style_secondary_button(save_btn, 8, 12, 7, 12, UiThemeFactory.ACCENT_MINT)
	save_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.save_game()
		_save_lbl.text = "Saved cleanly!"
	)
	save_row.add_child(save_btn)

	_save_lbl = UiThemeFactory.make_label("Autosaves every 15 seconds", 11, UiThemeFactory.TEXT_MUTED)
	save_row.add_child(_save_lbl)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(sp)

	var foot := HBoxContainer.new()
	root_v.add_child(foot)

	_reset_btn = Button.new()
	_reset_btn.text = "Reset All Progress"
	UiThemeFactory.style_secondary_button(_reset_btn, 8, 12, 7, 12, UiThemeFactory.ACCENT_CRIMSON)
	_reset_btn.pressed.connect(_on_reset_pressed)
	foot.add_child(_reset_btn)

	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp2)

	var done_btn := Button.new()
	done_btn.text = "DONE"
	UiThemeFactory.style_primary_button(done_btn, 9, 20, 8, 13, UiThemeFactory.ACCENT_GOLD, true)
	done_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	foot.add_child(done_btn)


func _make_toggle(label_txt: String, callback: Callable) -> CheckButton:
	var chk := CheckButton.new()
	chk.text = label_txt
	chk.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	chk.toggled.connect(func(v: bool) -> void:
		if _loading:
			return
		callback.call(v)
	)
	return chk


func _sync_from_state() -> void:
	_loading = true
	_sound_chk.button_pressed = GameState.sound_enabled
	_vol_slider.value = GameState.sfx_volume
	_vol_val.text = "%d%%" % int(round(GameState.sfx_volume * 100.0))
	_wind_chk.button_pressed = GameState.wind_ambience_enabled
	_shake_chk.button_pressed = GameState.screen_shake_enabled
	_particles_chk.button_pressed = GameState.high_detail_particles
	_auto_frenzy_chk.button_pressed = GameState.auto_trigger_frenzy
	_reset_btn.text = "Reset All Progress"
	_save_lbl.text = "Autosaves every 15 seconds"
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
	_save_lbl.text = "Save reset!"
