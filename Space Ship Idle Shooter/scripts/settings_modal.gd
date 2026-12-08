class_name SettingsModal
extends Control
## Clean reusable Settings & Save Management modal shared by Main Menu and Gameplay.

signal progress_reset()
signal closed()

var _rows: Dictionary = {}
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
	dim.color = Color(0.015, 0.025, 0.06, 0.78)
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
	panel.custom_minimum_size = Vector2(460.0, 0.0)
	panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color("#0F172D"), UiThemeFactory.BORDER_STRONG, 16, 1, 24, 24, 20)
	)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 11)
	panel.add_child(vb)

	var head := HBoxContainer.new()
	vb.add_child(head)

	var title := Label.new()
	title.text = "SYSTEM SETTINGS"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	head.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	UiThemeFactory.style_secondary_button(close_btn, 8, 12, 5, 11, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_CARD)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	head.add_child(close_btn)

	var sep1 := HSeparator.new()
	sep1.modulate = UiThemeFactory.BORDER_SUBTLE
	vb.add_child(sep1)

	var defs := [
		[&"sound", "Sound Effects", "Procedural laser, lightning, explosion & unlock audio"],
		[&"auto_overdrive", "Auto-Fire Overdrive", "Automatically engage Hyper-Barrage when off cooldown"],
		[&"auto_advance", "Auto-Advance Waves", "Move directly to the next alien wave after clearing"],
		[&"damage_numbers", "Damage Numbers", "Show floating damage & critical hit popups"],
		[&"particles", "Particles & Point Orbs", "Explosions, spark bursts & magnetic star point orbs"],
		[&"screen_shake", "Screen Shake", "Subtle impact recoil on crits, blasts & boss kills"],
		[&"crop_gallery", "Gallery Fill Mode", "Crop thumbnails edge-to-edge instead of full-image fit"],
	]
	for d in defs:
		var key: StringName = d[0]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		vb.add_child(row)

		var lvb := VBoxContainer.new()
		lvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lvb.add_theme_constant_override("separation", 1)
		row.add_child(lvb)

		var lbl := Label.new()
		lbl.text = d[1]
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		lvb.add_child(lbl)

		var desc := Label.new()
		desc.text = d[2]
		desc.add_theme_font_size_override("font_size", 11)
		desc.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
		lvb.add_child(desc)

		var toggle := Button.new()
		toggle.custom_minimum_size = Vector2(78.0, 30.0)
		var k_copy: StringName = key
		toggle.pressed.connect(func() -> void:
			GameState.toggle_setting(k_copy)
			SfxPlayer.play_ui_click()
			refresh()
		)
		row.add_child(toggle)
		_rows[key] = toggle

	var sep2 := HSeparator.new()
	sep2.modulate = UiThemeFactory.BORDER_SUBTLE
	vb.add_child(sep2)

	var save_lbl := Label.new()
	save_lbl.text = "Progress saves automatically every few seconds and on purchases."
	save_lbl.add_theme_font_size_override("font_size", 11)
	save_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	save_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(save_lbl)

	_reset_btn = Button.new()
	_reset_btn.pressed.connect(_on_reset_pressed)
	vb.add_child(_reset_btn)


func refresh() -> void:
	if _rows.is_empty():
		return
	_set_toggle(_rows[&"sound"], GameState.sound_enabled)
	_set_toggle(_rows[&"auto_overdrive"], GameState.auto_overdrive)
	_set_toggle(_rows[&"auto_advance"], GameState.auto_advance_waves)
	_set_toggle(_rows[&"damage_numbers"], GameState.show_damage_numbers)
	_set_toggle(_rows[&"particles"], GameState.particles_enabled)
	_set_toggle(_rows[&"screen_shake"], GameState.screen_shake_enabled)
	_set_toggle(_rows[&"crop_gallery"], GameState.crop_to_fill_gallery)

	if _reset_armed:
		_reset_btn.text = "CLICK AGAIN TO CONFIRM FULL RESET"
		UiThemeFactory.style_primary_button(_reset_btn, 9, 14, 8, 12, UiThemeFactory.ACCENT_CORAL, false)
	else:
		_reset_btn.text = "Reset Save Data (Points, Upgrades & Gallery)"
		UiThemeFactory.style_secondary_button(_reset_btn, 9, 14, 8, 12, Color("#6E3242"), Color("#22121B"))


func _set_toggle(btn: Button, on: bool) -> void:
	btn.text = "ON" if on else "OFF"
	UiThemeFactory.style_pill_toggle(btn, on, UiThemeFactory.ACCENT_EMERALD if on else UiThemeFactory.ACCENT_CYAN, 11, 14, 4)


func _on_reset_pressed() -> void:
	if not _reset_armed:
		_reset_armed = true
		SfxPlayer.play_ui_click()
		refresh()
		return
	_reset_armed = false
	GameState.reset_all_progress()
	SfxPlayer.play_overdrive()
	progress_reset.emit()
	close_modal()
