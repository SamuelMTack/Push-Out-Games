class_name SettingsModal
extends Control
## Audio, motion, fast-roll pacing, and save-reset modal for Kings Chamber.

signal closed()

var _confirm_reset: bool = false
var _reset_btn: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.01, 0.04, 0.80)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 410)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_OBSIDIAN, UiThemeFactory.BORDER_GOLD, 16, 2, 18, 24, 20
	))
	center.add_child(panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 14)
	panel.add_child(root_v)

	var hdr := HBoxContainer.new()
	root_v.add_child(hdr)
	var title := UiThemeFactory.make_label("CHAMBER SETTINGS", 21, UiThemeFactory.ACCENT_GOLD, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "DONE"
	UiThemeFactory.style_secondary_button(close_btn, UiThemeFactory.BORDER_GOLD, 13, 8, 14, 7)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		closed.emit()
		queue_free()
	)
	hdr.add_child(close_btn)

	# Sound Toggle
	var snd_check := CheckButton.new()
	snd_check.text = "Sound Effects Enabled"
	snd_check.button_pressed = GameState.sound_enabled
	snd_check.add_theme_font_size_override("font_size", 15)
	snd_check.add_theme_color_override("font_color", UiThemeFactory.TEXT_IVORY)
	snd_check.toggled.connect(func(v: bool) -> void:
		GameState.sound_enabled = v
		GameState.notify_settings_changed()
		if v:
			SfxPlayer.play_ui_click()
	)
	root_v.add_child(snd_check)

	# Volume Slider
	var vol_v := VBoxContainer.new()
	vol_v.add_theme_constant_override("separation", 4)
	root_v.add_child(vol_v)
	var vol_lbl := UiThemeFactory.make_label("SFX Volume: %d%%" % int(round(GameState.sfx_volume * 100.0)), 14, UiThemeFactory.TEXT_WARM)
	vol_v.add_child(vol_lbl)
	var vol_slider := HSlider.new()
	vol_slider.min_value = 0.0
	vol_slider.max_value = 1.0
	vol_slider.step = 0.05
	vol_slider.value = GameState.sfx_volume
	vol_slider.value_changed.connect(func(val: float) -> void:
		GameState.sfx_volume = val
		vol_lbl.text = "SFX Volume: %d%%" % int(round(val * 100.0))
		GameState.notify_settings_changed()
	)
	vol_v.add_child(vol_slider)

	# Fast Tumbler Rolls
	var fast_check := CheckButton.new()
	fast_check.text = "Fast Tumbler Rolls (Snappier Pacing)"
	fast_check.button_pressed = GameState.fast_rolls
	fast_check.add_theme_font_size_override("font_size", 15)
	fast_check.add_theme_color_override("font_color", UiThemeFactory.TEXT_IVORY)
	fast_check.toggled.connect(func(v: bool) -> void:
		GameState.fast_rolls = v
		GameState.notify_settings_changed()
		SfxPlayer.play_ui_click()
	)
	root_v.add_child(fast_check)

	# Reduce Screen Shake
	var shake_check := CheckButton.new()
	shake_check.text = "Reduce Screen Shake"
	shake_check.button_pressed = GameState.reduce_shake
	shake_check.add_theme_font_size_override("font_size", 15)
	shake_check.add_theme_color_override("font_color", UiThemeFactory.TEXT_IVORY)
	shake_check.toggled.connect(func(v: bool) -> void:
		GameState.reduce_shake = v
		GameState.notify_settings_changed()
		SfxPlayer.play_ui_click()
	)
	root_v.add_child(shake_check)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(spacer)

	# Lifetime stats line
	var stats_lbl := UiThemeFactory.make_label(
		"Best Doorway: %d  •  Total Runs: %d  •  Locks Picked: %d" % [GameState.best_doorway, GameState.total_runs, GameState.total_unlocks],
		12, UiThemeFactory.TEXT_MUTED
	)
	stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_v.add_child(stats_lbl)

	# Reset Save (2-click confirm)
	_reset_btn = Button.new()
	_reset_btn.text = "Reset Permanent Progress & Tokens"
	UiThemeFactory.style_secondary_button(_reset_btn, UiThemeFactory.ACCENT_CRIMSON, 13, 8, 12, 8)
	_reset_btn.pressed.connect(_on_reset_pressed)
	root_v.add_child(_reset_btn)


func _on_reset_pressed() -> void:
	SfxPlayer.play_ui_click()
	if not _confirm_reset:
		_confirm_reset = true
		_reset_btn.text = "CLICK AGAIN TO CONFIRM FULL RESET"
		UiThemeFactory.style_primary_button(_reset_btn, UiThemeFactory.ACCENT_CRIMSON, 13, 8, 12, 8)
	else:
		GameState.reset_progress()
		_confirm_reset = false
		_reset_btn.text = "Progress Cleared!"
		UiThemeFactory.style_secondary_button(_reset_btn, UiThemeFactory.BORDER_IRON, 13, 8, 12, 8)
