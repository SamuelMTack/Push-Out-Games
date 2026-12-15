class_name UpgradesModal
extends Control
## Cubicle Gear & Desk Upgrade Workshop modal shared by Main Menu and Post-Match/Summary screens.

signal closed()

var _cash_lbl: Label
var _cards: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	GameState.cash_changed.connect(func(_c: int, _l: int) -> void: refresh())
	GameState.upgrades_changed.connect(refresh)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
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
	dim.color = Color(0.03, 0.04, 0.06, 0.82)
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
	panel.custom_minimum_size = Vector2(780.0, 0.0)
	panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_STRONG, 16, 1, 24, 24, 20)
	)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	# Header
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	vb.add_child(head)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	head.add_child(title_box)

	var title := Label.new()
	title.text = "CUBICLE GEAR & DESK UPGRADES"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	title_box.add_child(title)

	var sub := Label.new()
	sub.text = "Spend esports prize money & corporate bonuses to upgrade your stealth setup."
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	title_box.add_child(sub)

	var cash_pill := PanelContainer.new()
	cash_pill.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color("#12261E"), UiThemeFactory.EXCEL_MINT, 10, 1, 0, 14, 7)
	)
	head.add_child(cash_pill)

	_cash_lbl = Label.new()
	_cash_lbl.text = "$0"
	_cash_lbl.add_theme_font_size_override("font_size", 17)
	_cash_lbl.add_theme_color_override("font_color", UiThemeFactory.EXCEL_MINT)
	cash_pill.add_child(_cash_lbl)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	close_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(close_btn, 9, 14, 7, 12, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_CARD)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	head.add_child(close_btn)

	# 2-Column Upgrade Grid
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	vb.add_child(grid)

	_cards.clear()
	for def in GameState.UPGRADE_DEFS:
		var uid: StringName = def["id"]
		var accent: Color = def["accent"] as Color

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override(
			"panel",
			UiThemeFactory.make_accent_card(UiThemeFactory.BG_CARD, accent, UiThemeFactory.BORDER_SUBTLE, 11, 4, 14, 12)
		)
		grid.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 6)
		card.add_child(cvb)

		var top_r := HBoxContainer.new()
		cvb.add_child(top_r)

		var name_lbl := Label.new()
		name_lbl.text = str(def["name"])
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_font_size_override("font_size", 15)
		name_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		top_r.add_child(name_lbl)

		var lvl_lbl := Label.new()
		lvl_lbl.text = "LV 0/6"
		lvl_lbl.add_theme_font_size_override("font_size", 12)
		lvl_lbl.add_theme_color_override("font_color", accent)
		top_r.add_child(lvl_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = str(def["desc"])
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.custom_minimum_size = Vector2(0.0, 34.0)
		desc_lbl.add_theme_font_size_override("font_size", 11)
		desc_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
		cvb.add_child(desc_lbl)

		var bot_r := HBoxContainer.new()
		bot_r.add_theme_constant_override("separation", 10)
		cvb.add_child(bot_r)

		var bar := ProgressBar.new()
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.custom_minimum_size = Vector2(0.0, 8.0)
		bar.max_value = float(def["max_level"])
		UiThemeFactory.style_progress_bar(bar, accent)
		bot_r.add_child(bar)

		var buy_btn := Button.new()
		buy_btn.text = "BUY $120"
		buy_btn.custom_minimum_size = Vector2(118.0, 32.0)
		buy_btn.focus_mode = Control.FOCUS_NONE
		UiThemeFactory.style_primary_button(buy_btn, 8, 12, 5, 12, accent, accent.get_luminance() > 0.42)
		buy_btn.pressed.connect(_on_buy_pressed.bind(uid))
		bot_r.add_child(buy_btn)

		_cards.append({
			"uid": uid,
			"accent": accent,
			"lvl_lbl": lvl_lbl,
			"bar": bar,
			"btn": buy_btn,
			"max_level": int(def["max_level"]),
		})


func _on_buy_pressed(uid: StringName) -> void:
	if GameState.buy_upgrade(uid):
		SfxPlayer.play_upgrade()
		refresh()
	else:
		SfxPlayer.play_cant_afford()


func refresh() -> void:
	if _cash_lbl == null:
		return
	_cash_lbl.text = NumberFormatter.cash(float(GameState.cash))
	for item in _cards:
		var uid: StringName = item["uid"]
		var lvl: int = GameState.get_upgrade_level(uid)
		var max_l: int = int(item["max_level"])
		var lvl_lbl: Label = item["lvl_lbl"] as Label
		var bar: ProgressBar = item["bar"] as ProgressBar
		var btn: Button = item["btn"] as Button
		var accent: Color = item["accent"] as Color

		lvl_lbl.text = "MAXED" if lvl >= max_l else "LV %d / %d" % [lvl, max_l]
		bar.value = float(lvl)

		if lvl >= max_l:
			btn.text = "MAXED"
			btn.disabled = true
		else:
			var cost: int = GameState.get_upgrade_cost(uid)
			btn.text = "BUY %s" % NumberFormatter.cash(float(cost))
			var afford: bool = GameState.cash >= cost
			btn.disabled = not afford
			if afford:
				UiThemeFactory.style_primary_button(btn, 8, 12, 5, 12, accent, accent.get_luminance() > 0.42)
			else:
				UiThemeFactory.style_secondary_button(btn, 8, 12, 5, 12, UiThemeFactory.BORDER_SUBTLE, UiThemeFactory.BG_DARK)
