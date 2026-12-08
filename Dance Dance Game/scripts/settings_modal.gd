class_name SettingsModal
extends Control
## Shared Settings, Audio Sync Calibration, Gameplay Modifiers & Save Reset modal.

signal closed
signal progress_reset

var _music_slider: HSlider
var _music_val: Label
var _sfx_slider: HSlider
var _sfx_val: Label
var _offset_slider: HSlider
var _offset_val: Label
var _dim_slider: HSlider
var _dim_val: Label

var _toggles: Dictionary = {}
var _reset_scores_btn: Button
var _reset_all_btn: Button
var _armed_scores: bool = false
var _armed_all: bool = false
var _updating: bool = false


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
			close_modal()
			get_viewport().set_input_as_handled()


func open_modal() -> void:
	_armed_scores = false
	_armed_all = false
	visible = true
	refresh()


func close_modal() -> void:
	_armed_scores = false
	_armed_all = false
	visible = false
	closed.emit()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.015, 0.022, 0.06, 0.80)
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
	panel.custom_minimum_size = Vector2(560.0, 0.0)
	panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.BORDER_STRONG, 18, 1, 28, 24, 20)
	)
	center.add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	panel.add_child(root)

	# Header
	var head := HBoxContainer.new()
	root.add_child(head)

	var title := Label.new()
	title.text = "SETTINGS & AUDIO CALIBRATION"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	head.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	UiThemeFactory.style_secondary_button(close_btn, 8, 13, 5, 11, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_CARD)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	head.add_child(close_btn)

	var sep0 := HSeparator.new()
	sep0.modulate = UiThemeFactory.BORDER_SUBTLE
	root.add_child(sep0)

	# Scrollable settings body (safe on compact viewports)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, 445.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 9)
	scroll.add_child(vb)

	# Sliders section
	var m_row: Dictionary = _add_slider_row(vb, "Music Volume", "Loudness of per-level custom music tracks", 0.0, 1.0, 0.05)
	_music_slider = m_row["slider"] as HSlider
	_music_val = m_row["label"] as Label
	_music_slider.value_changed.connect(func(v: float) -> void:
		if _updating:
			return
		GameState.music_volume = v
		GameState.notify_settings_changed()
	)

	var s_row: Dictionary = _add_slider_row(vb, "SFX Volume", "Menu clicks, hit ticks, count-in & victory fanfares", 0.0, 1.0, 0.05)
	_sfx_slider = s_row["slider"] as HSlider
	_sfx_val = s_row["label"] as Label
	_sfx_slider.value_changed.connect(func(v: float) -> void:
		if _updating:
			return
		GameState.sfx_volume = v
		GameState.notify_settings_changed()
	)

	var o_row: Dictionary = _add_slider_row(vb, "Audio Sync Offset", "Fine-tune arrow timing if audio feels early/late", -150.0, 150.0, 5.0)
	_offset_slider = o_row["slider"] as HSlider
	_offset_val = o_row["label"] as Label
	_offset_slider.value_changed.connect(func(v: float) -> void:
		if _updating:
			return
		GameState.audio_offset_ms = int(round(v))
		GameState.notify_settings_changed()
	)

	var d_row: Dictionary = _add_slider_row(vb, "Global Background Dim", "Adjust darkness across all 10 stage backgrounds", -0.20, 0.35, 0.05)
	_dim_slider = d_row["slider"] as HSlider
	_dim_val = d_row["label"] as Label
	_dim_slider.value_changed.connect(func(v: float) -> void:
		if _updating:
			return
		GameState.global_bg_dim_offset = v
		GameState.notify_settings_changed()
	)

	var sep1 := HSeparator.new()
	sep1.modulate = UiThemeFactory.BORDER_SUBTLE
	vb.add_child(sep1)

	# Toggles
	var toggle_defs := [
		[&"up_scroll", "Scroll Direction", "UP = classic DDR rising arrows • DOWN = falling arrows"],
		[&"beat_colors", "Arrow Color Mode", "LANE = Pink/Cyan/Lime/Gold • BEAT = 1/4, 1/8, 1/16 snap"],
		[&"hit_sfx", "Arrow Hit Snap SFX", "Play crisp clap/tick audio feedback on arrow hits"],
		[&"alt_keys", "Also Allow WASD Keys", "Arrow Keys (← ↓ ↑ →) are always active alongside WASD"],
		[&"no_fail", "No-Fail Mode", "Keep dancing through the entire song even at 0% groove"],
		[&"timing_bar", "Micro Timing Precision Bar", "Display live FAST / SLOW hit accuracy strip on highway"],
		[&"particles", "Particles & Spark Bursts", "Hit shockwaves, starbursts & hold-note sparkles"],
		[&"pulse", "Beat Background Zoom", "Gentle camera pulse on custom stage backgrounds"],
		[&"menu_preview", "Menu Music Preview", "Play a preview clip when hovering/selecting levels"],
		[&"unlock_all", "Unlock All 10 Levels", "Play any stage freely (OFF = sequential progression)"],
	]
	for td in toggle_defs:
		var key: StringName = td[0]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		vb.add_child(row)

		var lvb := VBoxContainer.new()
		lvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lvb.add_theme_constant_override("separation", 1)
		row.add_child(lvb)

		var lbl := Label.new()
		lbl.text = String(td[1])
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		lvb.add_child(lbl)

		var desc := Label.new()
		desc.text = String(td[2])
		desc.add_theme_font_size_override("font_size", 11)
		desc.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
		lvb.add_child(desc)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(88.0, 28.0)
		var k_copy: StringName = key
		btn.pressed.connect(func() -> void:
			_on_toggle(k_copy)
			SfxPlayer.play_ui_click()
		)
		row.add_child(btn)
		_toggles[key] = btn

	var sep2 := HSeparator.new()
	sep2.modulate = UiThemeFactory.BORDER_SUBTLE
	root.add_child(sep2)

	# Reset buttons row
	var reset_row := HBoxContainer.new()
	reset_row.add_theme_constant_override("separation", 10)
	root.add_child(reset_row)

	_reset_scores_btn = Button.new()
	_reset_scores_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reset_scores_btn.pressed.connect(_on_reset_scores)
	reset_row.add_child(_reset_scores_btn)

	_reset_all_btn = Button.new()
	_reset_all_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reset_all_btn.pressed.connect(_on_reset_all)
	reset_row.add_child(_reset_all_btn)


func _add_slider_row(parent: VBoxContainer, title_txt: String, sub_txt: String, min_v: float, max_v: float, step_v: float) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)

	var lvb := VBoxContainer.new()
	lvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lvb.add_theme_constant_override("separation", 1)
	row.add_child(lvb)

	var lbl := Label.new()
	lbl.text = title_txt
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	lvb.add_child(lbl)

	var desc := Label.new()
	desc.text = sub_txt
	desc.add_theme_font_size_override("font_size", 11)
	desc.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	lvb.add_child(desc)

	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(150.0, 24.0)
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)

	var val_lbl := Label.new()
	val_lbl.custom_minimum_size = Vector2(58.0, 0.0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.add_theme_font_size_override("font_size", 12)
	val_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	row.add_child(val_lbl)

	return {"slider": slider, "label": val_lbl}


func _on_toggle(key: StringName) -> void:
	match key:
		&"up_scroll":
			GameState.up_scroll = not GameState.up_scroll
		&"beat_colors":
			GameState.beat_snap_colors = not GameState.beat_snap_colors
		&"hit_sfx":
			GameState.hit_sfx_enabled = not GameState.hit_sfx_enabled
		&"alt_keys":
			GameState.allow_alt_keys = not GameState.allow_alt_keys
		&"no_fail":
			GameState.no_fail_mode = not GameState.no_fail_mode
		&"timing_bar":
			GameState.show_timing_bar = not GameState.show_timing_bar
		&"particles":
			GameState.particles_enabled = not GameState.particles_enabled
		&"pulse":
			GameState.screen_pulse_enabled = not GameState.screen_pulse_enabled
		&"menu_preview":
			GameState.menu_music_preview = not GameState.menu_music_preview
		&"unlock_all":
			GameState.unlock_all_levels = not GameState.unlock_all_levels
	GameState.notify_settings_changed()


func refresh() -> void:
	if _music_slider == null:
		return
	_updating = true
	_music_slider.value = GameState.music_volume
	_music_val.text = "%d%%" % int(round(GameState.music_volume * 100.0))

	_sfx_slider.value = GameState.sfx_volume
	_sfx_val.text = "%d%%" % int(round(GameState.sfx_volume * 100.0))

	_offset_slider.value = float(GameState.audio_offset_ms)
	_offset_val.text = "%+d ms" % GameState.audio_offset_ms

	_dim_slider.value = GameState.global_bg_dim_offset
	_dim_val.text = "%+d%%" % int(round(GameState.global_bg_dim_offset * 100.0))
	_updating = false

	_set_pill(_toggles[&"up_scroll"], "UP ↑" if GameState.up_scroll else "DOWN ↓", true, UiThemeFactory.ACCENT_CYAN if GameState.up_scroll else UiThemeFactory.ACCENT_VIOLET)
	_set_pill(_toggles[&"beat_colors"], "BEAT" if GameState.beat_snap_colors else "LANE", true, UiThemeFactory.ACCENT_GOLD if GameState.beat_snap_colors else UiThemeFactory.ACCENT_PINK)
	_set_pill(_toggles[&"hit_sfx"], "ON" if GameState.hit_sfx_enabled else "OFF", GameState.hit_sfx_enabled, UiThemeFactory.ACCENT_LIME)
	_set_pill(_toggles[&"alt_keys"], "ON" if GameState.allow_alt_keys else "OFF", GameState.allow_alt_keys, UiThemeFactory.ACCENT_LIME)
	_set_pill(_toggles[&"no_fail"], "ON" if GameState.no_fail_mode else "OFF", GameState.no_fail_mode, UiThemeFactory.ACCENT_GOLD)
	_set_pill(_toggles[&"timing_bar"], "ON" if GameState.show_timing_bar else "OFF", GameState.show_timing_bar, UiThemeFactory.ACCENT_LIME)
	_set_pill(_toggles[&"particles"], "ON" if GameState.particles_enabled else "OFF", GameState.particles_enabled, UiThemeFactory.ACCENT_LIME)
	_set_pill(_toggles[&"pulse"], "ON" if GameState.screen_pulse_enabled else "OFF", GameState.screen_pulse_enabled, UiThemeFactory.ACCENT_LIME)
	_set_pill(_toggles[&"menu_preview"], "ON" if GameState.menu_music_preview else "OFF", GameState.menu_music_preview, UiThemeFactory.ACCENT_LIME)
	_set_pill(_toggles[&"unlock_all"], "ON" if GameState.unlock_all_levels else "OFF", GameState.unlock_all_levels, UiThemeFactory.ACCENT_CYAN)

	if _armed_scores:
		_reset_scores_btn.text = "CONFIRM: CLEAR SCORES"
		UiThemeFactory.style_primary_button(_reset_scores_btn, 9, 12, 7, 11, UiThemeFactory.ACCENT_ORANGE, true)
	else:
		_reset_scores_btn.text = "Reset High Scores"
		UiThemeFactory.style_secondary_button(_reset_scores_btn, 9, 12, 7, 11, Color("#6E4E2E"), Color("#221910"))

	if _armed_all:
		_reset_all_btn.text = "CONFIRM: RESET ALL"
		UiThemeFactory.style_primary_button(_reset_all_btn, 9, 12, 7, 11, UiThemeFactory.ACCENT_CORAL, false)
	else:
		_reset_all_btn.text = "Reset Scores & Custom Files"
		UiThemeFactory.style_secondary_button(_reset_all_btn, 9, 12, 7, 11, Color("#6E3242"), Color("#221118"))


func _set_pill(btn: Button, txt: String, active: bool, col: Color) -> void:
	btn.text = txt
	UiThemeFactory.style_pill_toggle(btn, active, col, 11, 12, 4)


func _on_reset_scores() -> void:
	if not _armed_scores:
		_armed_scores = true
		_armed_all = false
		SfxPlayer.play_ui_click()
		refresh()
		return
	_armed_scores = false
	GameState.reset_scores_only()
	SfxPlayer.play_ui_click()
	progress_reset.emit()
	refresh()


func _on_reset_all() -> void:
	if not _armed_all:
		_armed_all = true
		_armed_scores = false
		SfxPlayer.play_ui_click()
		refresh()
		return
	_armed_all = false
	GameState.reset_all_progress()
	SfxPlayer.play_ui_click()
	progress_reset.emit()
	close_modal()
