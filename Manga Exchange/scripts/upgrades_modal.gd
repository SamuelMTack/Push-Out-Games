class_name UpgradesModal
extends Control
## Trading Desk Upgrades Workshop where players spend persistent Broker Vault Cash
## to upgrade Advance Brief lead time, brokerage fees, rumor accuracy, Grail spawns,
## starting capital, and trading bell duration.

signal closed()

var _vault_lbl: Label
var _cards: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	GameState.vault_changed.connect(func(_v: int, _p: int) -> void: refresh())
	GameState.upgrades_changed.connect(refresh)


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
	visible = true
	refresh()


func close_modal() -> void:
	visible = false
	closed.emit()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.025, 0.035, 0.065, 0.85)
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
	panel.custom_minimum_size = Vector2(780.0, 520.0)
	panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_DARK, UiThemeFactory.ACCENT_GOLD, 16, 2, 26, 22, 18)
	)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	vb.add_child(head)

	var title := Label.new()
	title.text = "BROKER DESK UPGRADES"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	head.add_child(title)

	var vault_pill := PanelContainer.new()
	vault_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#12261D"), UiThemeFactory.ACCENT_BULL, 999, 1, 0, 12, 4))
	head.add_child(vault_pill)

	_vault_lbl = Label.new()
	_vault_lbl.text = "VAULT: $0"
	_vault_lbl.add_theme_font_size_override("font_size", 13)
	_vault_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_BULL)
	vault_pill.add_child(_vault_lbl)

	var close_btn := Button.new()
	close_btn.text = "CLOSE [ESC]"
	close_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(close_btn, 8, 12, 5, 11, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_CARD)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	head.add_child(close_btn)

	var note := Label.new()
	note.text = "Profits earned at each Closing Bell bank into your permanent Broker Vault. Desk Upgrades carry across every trading day!"
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	vb.add_child(note)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	vb.add_child(grid)

	_cards.clear()
	for u in GameState.UPGRADES:
		var uid: StringName = u["id"]
		var accent: Color = u["accent"] as Color

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiThemeFactory.make_accent_card(UiThemeFactory.BG_PANEL, accent, UiThemeFactory.BORDER_SUBTLE, 11, 4, 13, 10))
		grid.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 6)
		card.add_child(cvb)

		var top_r := HBoxContainer.new()
		cvb.add_child(top_r)

		var n_lbl := Label.new()
		n_lbl.text = str(u["name"])
		n_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n_lbl.add_theme_font_size_override("font_size", 14)
		n_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		top_r.add_child(n_lbl)

		var lv_lbl := Label.new()
		lv_lbl.text = "LV 0 / %d" % int(u["max_level"])
		lv_lbl.add_theme_font_size_override("font_size", 11)
		lv_lbl.add_theme_color_override("font_color", accent)
		top_r.add_child(lv_lbl)

		var desc := Label.new()
		desc.text = str(u["desc"])
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc.add_theme_font_size_override("font_size", 11)
		desc.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
		cvb.add_child(desc)

		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0.0, 6.0)
		bar.min_value = 0.0
		bar.max_value = float(u["max_level"])
		UiThemeFactory.style_progress_bar(bar, accent)
		cvb.add_child(bar)

		var buy_btn := Button.new()
		buy_btn.text = "UPGRADE • $400"
		buy_btn.focus_mode = Control.FOCUS_NONE
		var captured_id: StringName = uid
		buy_btn.pressed.connect(func() -> void:
			if GameState.buy_upgrade(captured_id):
				SfxPlayer.play_upgrade()
			else:
				SfxPlayer.play_error()
			refresh()
		)
		cvb.add_child(buy_btn)

		_cards.append({
			"id": uid,
			"max_lv": int(u["max_level"]),
			"accent": accent,
			"lv_lbl": lv_lbl,
			"bar": bar,
			"btn": buy_btn,
		})


func refresh() -> void:
	if _vault_lbl == null:
		return
	_vault_lbl.text = "VAULT: %s" % NumberFormatter.cash(float(GameState.vault_cash))

	for c in _cards:
		var uid: StringName = c["id"]
		var lv: int = GameState.get_upgrade_level(uid)
		var max_lv: int = int(c["max_lv"])
		var accent: Color = c["accent"] as Color
		var lv_lbl: Label = c["lv_lbl"] as Label
		var bar: ProgressBar = c["bar"] as ProgressBar
		var btn: Button = c["btn"] as Button

		lv_lbl.text = "MAXED (%d/%d)" % [lv, max_lv] if lv >= max_lv else "LV %d / %d" % [lv, max_lv]
		bar.value = float(lv)

		if lv >= max_lv:
			btn.text = "MAX LEVEL"
			btn.disabled = true
			UiThemeFactory.style_secondary_button(btn, 8, 10, 6, 11, UiThemeFactory.BORDER_SUBTLE, UiThemeFactory.BG_DARK)
		else:
			var cost: int = GameState.get_upgrade_cost(uid)
			btn.text = "UPGRADE • %s" % NumberFormatter.cash(float(cost))
			var afford: bool = GameState.vault_cash >= cost
			btn.disabled = not afford
			if afford:
				UiThemeFactory.style_primary_button(btn, 8, 10, 6, 12, accent, accent.get_luminance() > 0.44)
			else:
				UiThemeFactory.style_secondary_button(btn, 8, 10, 6, 12, UiThemeFactory.BORDER_SUBTLE, UiThemeFactory.BG_CARD)
