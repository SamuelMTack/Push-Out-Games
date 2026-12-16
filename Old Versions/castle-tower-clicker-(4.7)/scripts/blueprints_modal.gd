class_name BlueprintsModal
extends Control
## Architectural Blueprints modal: customize Heraldic Banners, Window Candle/Arcane Glow,
## and Masonry Stone Era appearance (Auto-Evolve with Altitude or lock any unlocked era).

signal closed

var _heraldry_grid: GridContainer
var _window_grid: GridContainer
var _era_grid: GridContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func open_modal() -> void:
	_rebuild_options()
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
	panel.custom_minimum_size = Vector2(760.0, 560.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.BORDER_GOLD, 16, 2, 24, 22, 18))
	center.add_child(panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	panel.add_child(root_v)

	# Header
	var hdr := HBoxContainer.new()
	root_v.add_child(hdr)
	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title_v)
	title_v.add_child(UiThemeFactory.make_label("ROYAL ARCHITECT BLUEPRINTS", 20, UiThemeFactory.ACCENT_GOLD, true))
	title_v.add_child(UiThemeFactory.make_label("Customize your spire's heraldic banners, glowing windows & stonework styles (unlocks as you climb!)", 12, UiThemeFactory.TEXT_SECONDARY))

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(36.0, 36.0)
	UiThemeFactory.style_secondary_button(close_btn, 9, 8, 4, 15)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	hdr.add_child(close_btn)

	# Scrollable body
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(scroll)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	scroll.add_child(body)

	body.add_child(UiThemeFactory.make_label("HERALDIC BANNERS", 12, UiThemeFactory.ACCENT_SKY, true))
	_heraldry_grid = GridContainer.new()
	_heraldry_grid.columns = 3
	_heraldry_grid.add_theme_constant_override("h_separation", 8)
	_heraldry_grid.add_theme_constant_override("v_separation", 8)
	body.add_child(_heraldry_grid)

	body.add_child(UiThemeFactory.make_label("WINDOW STAINED GLASS & GLOW", 12, UiThemeFactory.ACCENT_SKY, true))
	_window_grid = GridContainer.new()
	_window_grid.columns = 3
	_window_grid.add_theme_constant_override("h_separation", 8)
	_window_grid.add_theme_constant_override("v_separation", 8)
	body.add_child(_window_grid)

	body.add_child(UiThemeFactory.make_label("MASONRY STONEWORK APPEARANCE", 12, UiThemeFactory.ACCENT_SKY, true))
	_era_grid = GridContainer.new()
	_era_grid.columns = 3
	_era_grid.add_theme_constant_override("h_separation", 8)
	_era_grid.add_theme_constant_override("v_separation", 8)
	body.add_child(_era_grid)

	var foot := HBoxContainer.new()
	root_v.add_child(foot)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp)
	var done_btn := Button.new()
	done_btn.text = "APPLY & CLOSE"
	UiThemeFactory.style_primary_button(done_btn, 9, 20, 8, 13, UiThemeFactory.ACCENT_GOLD, true)
	done_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	foot.add_child(done_btn)


func _rebuild_options() -> void:
	_clear_children(_heraldry_grid)
	for h in TowerEras.HERALDRY_STYLES:
		var hid: String = String(h["id"])
		var unlocked: bool = GameState.is_heraldry_unlocked(h)
		var active: bool = (GameState.active_heraldry_id == hid)
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 44.0)
		if unlocked:
			btn.text = ("★ " if active else "") + String(h["name"])
			UiThemeFactory.style_pill_toggle(btn, active, h["primary"], 12, 10, 6)
			btn.pressed.connect(func() -> void:
				SfxPlayer.play_ui_click()
				GameState.set_heraldry(hid)
				_rebuild_options()
			)
		else:
			btn.text = "%s (%s)" % [String(h["name"]), NumberFormatter.format_altitude(float(h["unlock_m"]))]
			btn.disabled = true
			UiThemeFactory.style_secondary_button(btn, 7, 10, 6, 11)
		_heraldry_grid.add_child(btn)

	_clear_children(_window_grid)
	for w in TowerEras.WINDOW_STYLES:
		var wid: String = String(w["id"])
		var unlocked: bool = GameState.is_window_style_unlocked(w)
		var active: bool = (GameState.active_window_style_id == wid)
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 44.0)
		if unlocked:
			btn.text = ("★ " if active else "") + String(w["name"])
			UiThemeFactory.style_pill_toggle(btn, active, w["color"], 12, 10, 6)
			btn.pressed.connect(func() -> void:
				SfxPlayer.play_ui_click()
				GameState.set_window_style(wid)
				_rebuild_options()
			)
		else:
			btn.text = "%s (%s)" % [String(w["name"]), NumberFormatter.format_altitude(float(w["unlock_m"]))]
			btn.disabled = true
			UiThemeFactory.style_secondary_button(btn, 7, 10, 6, 11)
		_window_grid.add_child(btn)

	_clear_children(_era_grid)
	# Auto-Evolve default option
	var auto_btn := Button.new()
	auto_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auto_btn.custom_minimum_size = Vector2(0.0, 44.0)
	var is_auto: bool = GameState.locked_era_index < 0
	auto_btn.text = ("★ " if is_auto else "") + "Auto-Evolve with Altitude"
	UiThemeFactory.style_pill_toggle(auto_btn, is_auto, UiThemeFactory.ACCENT_GOLD, 12, 10, 6)
	auto_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.set_locked_era(-1)
		_rebuild_options()
	)
	_era_grid.add_child(auto_btn)

	for i in range(TowerEras.ERAS.size()):
		var era: Dictionary = TowerEras.ERAS[i]
		var unlocked: bool = GameState.is_era_unlocked(i)
		var active: bool = (GameState.locked_era_index == i)
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 44.0)
		var e_idx: int = i
		if unlocked:
			btn.text = ("★ " if active else "") + String(era["name"])
			UiThemeFactory.style_pill_toggle(btn, active, era["accent"], 12, 10, 6)
			btn.pressed.connect(func() -> void:
				SfxPlayer.play_ui_click()
				GameState.set_locked_era(e_idx)
				_rebuild_options()
			)
		else:
			btn.text = "%s (%s)" % [String(era["name"]), NumberFormatter.format_altitude(float(era["start_m"]))]
			btn.disabled = true
			UiThemeFactory.style_secondary_button(btn, 7, 10, 6, 11)
		_era_grid.add_child(btn)


func _clear_children(node: Node) -> void:
	for ch in node.get_children():
		ch.queue_free()
