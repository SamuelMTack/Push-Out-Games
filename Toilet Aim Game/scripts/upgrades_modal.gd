class_name UpgradesModal
extends Control
## Optional Point Upgrades Shop (Steady Grip, Hydration Tank, Golden Stream, Zen Focus).

signal closed

var _pts_lbl: Label
var _cards_vbox: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	GameState.economy_changed.connect(_refresh)
	GameState.upgrades_changed.connect(_refresh)


func open_modal() -> void:
	_refresh()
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
	panel.custom_minimum_size = Vector2(680.0, 500.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.BORDER_STRONG, 18, 2, 24, 22, 18))
	center.add_child(panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	panel.add_child(root_v)

	var hdr := HBoxContainer.new()
	root_v.add_child(hdr)

	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(UiThemeFactory.make_label("STREAM UPGRADES", 20, UiThemeFactory.ACCENT_GOLD, true))
	tv.add_child(UiThemeFactory.make_label("Improve your stream stability, duration, multiplier & focus control.", 12, UiThemeFactory.TEXT_MUTED))
	hdr.add_child(tv)

	_pts_lbl = UiThemeFactory.make_label("PTS: 0", 16, UiThemeFactory.ACCENT_GOLD, true)
	hdr.add_child(_pts_lbl)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(10.0, 0.0)
	hdr.add_child(spacer)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(36.0, 36.0)
	UiThemeFactory.style_secondary_button(close_btn, 9, 8, 4, 15)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	hdr.add_child(close_btn)

	_cards_vbox = VBoxContainer.new()
	_cards_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cards_vbox.add_theme_constant_override("separation", 10)
	root_v.add_child(_cards_vbox)


func _refresh() -> void:
	if _cards_vbox == null:
		return
	_pts_lbl.text = "PTS: %s" % NumberFormatter.format_int(GameState.points)

	for ch in _cards_vbox.get_children():
		ch.queue_free()

	for udef in GameState.UPGRADE_DEFS:
		var uid: String = String(udef["id"])
		var lv: int = GameState.get_upgrade_level(uid)
		var max_lv: int = int(udef["max_level"])
		var cost: int = GameState.get_upgrade_cost(uid)

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.075, 0.135, 0.22, 0.96), UiThemeFactory.BORDER_SUBTLE, 12, 1, 4, 14, 12))
		_cards_vbox.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 14)
		card.add_child(hb)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		hb.add_child(info)

		var row1 := HBoxContainer.new()
		row1.add_theme_constant_override("separation", 10)
		info.add_child(row1)
		row1.add_child(UiThemeFactory.make_label(String(udef["name"]), 15, UiThemeFactory.TEXT_PRIMARY, true))
		row1.add_child(UiThemeFactory.make_label("LV %d / %d" % [lv, max_lv], 12, UiThemeFactory.ACCENT_AQUA, true))

		info.add_child(UiThemeFactory.make_label(String(udef["desc"]), 12, UiThemeFactory.TEXT_MUTED))

		# Level pips bar
		var pips := HBoxContainer.new()
		pips.add_theme_constant_override("separation", 5)
		info.add_child(pips)
		for pi in range(max_lv):
			var pip := ColorRect.new()
			pip.custom_minimum_size = Vector2(28.0, 6.0)
			pip.color = UiThemeFactory.ACCENT_GOLD if pi < lv else Color(0.16, 0.25, 0.37, 0.9)
			pips.add_child(pip)

		var buy_btn := Button.new()
		buy_btn.custom_minimum_size = Vector2(146.0, 44.0)
		if cost < 0:
			buy_btn.text = "MAXED"
			buy_btn.disabled = true
			UiThemeFactory.style_secondary_button(buy_btn, 9, 12, 8, 13, UiThemeFactory.ACCENT_MINT)
		else:
			buy_btn.text = "UPGRADE\n%s PTS" % NumberFormatter.format_int(cost)
			buy_btn.disabled = GameState.points < cost
			UiThemeFactory.style_primary_button(buy_btn, 9, 12, 6, 12, UiThemeFactory.ACCENT_GOLD, true)
			var uid_copy: String = uid
			buy_btn.pressed.connect(func() -> void:
				if GameState.buy_upgrade(uid_copy):
					SfxPlayer.play_upgrade()
			)
		hb.add_child(buy_btn)
