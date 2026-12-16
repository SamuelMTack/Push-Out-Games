class_name VaultShopModal
extends Control
## The King's Treasury — spend earned Royal Tokens on 10 permanent roguelike buffs.

signal closed()

var _panel: PanelContainer
var _tokens_label: Label
var _grid: GridContainer
var _status_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	_update_panel_size()
	_refresh()
	resized.connect(_update_panel_size)
	GameState.tokens_changed.connect(_on_state_changed)
	GameState.upgrades_changed.connect(_on_upgrades_changed)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		SfxPlayer.play_ui_click()
		closed.emit()
		queue_free()
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _update_panel_size() -> void:
	if _panel == null:
		return
	var vp := get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	var max_w := maxf(480.0, vp.x - 32.0)
	var max_h := maxf(360.0, vp.y - 32.0)
	var target_w := clampf(vp.x * 0.78, minf(660.0, max_w), minf(1260.0, max_w))
	var target_h := clampf(vp.y * 0.85, minf(440.0, max_h), minf(840.0, max_h))
	_panel.custom_minimum_size = Vector2(target_w, target_h)


func _exit_tree() -> void:
	if GameState.tokens_changed.is_connected(_on_state_changed):
		GameState.tokens_changed.disconnect(_on_state_changed)
	if GameState.upgrades_changed.is_connected(_on_upgrades_changed):
		GameState.upgrades_changed.disconnect(_on_upgrades_changed)


func _on_state_changed(_new_val: int) -> void:
	_refresh()


func _on_upgrades_changed() -> void:
	_refresh()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.01, 0.04, 0.82)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(960, 610)
	_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_OBSIDIAN, UiThemeFactory.BORDER_GOLD, 16, 2, 18, 22, 18
	))
	center.add_child(_panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	_panel.add_child(root_v)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	root_v.add_child(hdr)

	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title_v)

	var title := UiThemeFactory.make_label("♛  THE KING'S TREASURY — PERMANENT BUFFS", 23, UiThemeFactory.ACCENT_GOLD, true)
	title_v.add_child(title)
	var sub := UiThemeFactory.make_label("Spend Royal Tokens earned from unlocking doorways to permanently empower every future run.", 13, UiThemeFactory.TEXT_WARM)
	title_v.add_child(sub)

	var tok_box := PanelContainer.new()
	tok_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color(0.18, 0.13, 0.06, 0.96), UiThemeFactory.ACCENT_GOLD, 10, 2, 4, 14, 6
	))
	hdr.add_child(tok_box)
	_tokens_label = UiThemeFactory.make_label("♛ 0 Tokens", 18, UiThemeFactory.ACCENT_GOLD, true)
	tok_box.add_child(_tokens_label)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	UiThemeFactory.style_secondary_button(close_btn, UiThemeFactory.BORDER_GOLD, 13, 8, 16, 8)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		closed.emit()
		queue_free()
	)
	hdr.add_child(close_btn)

	# Scrollable 2-column grid of permanent upgrades
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_grid)

	# Footer status
	_status_label = UiThemeFactory.make_label("Permanent upgrades take effect immediately on your next run.", 12, UiThemeFactory.TEXT_MUTED)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_v.add_child(_status_label)


func _refresh() -> void:
	if _tokens_label != null:
		_tokens_label.text = "♛ %d Royal Tokens" % GameState.tokens
	if _grid == null:
		return
	for ch in _grid.get_children():
		ch.queue_free()

	for def in GameData.PERMANENT_UPGRADES:
		var uid: String = String(def["id"])
		var lv: int = GameState.get_upgrade_level(uid)
		var max_lv: int = int(def["max_level"])
		var cost: int = GameData.get_upgrade_cost(uid, lv)
		var is_max: bool = lv >= max_lv
		var can_buy: bool = (not is_max) and (GameState.tokens >= cost)
		var accent: Color = def["accent"]

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var brd := accent if can_buy else (UiThemeFactory.ACCENT_EMERALD if is_max else UiThemeFactory.BORDER_IRON)
		card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
			UiThemeFactory.BG_CARD, brd, 11, 2 if (can_buy or is_max) else 1, 5, 14, 10
		))
		_grid.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		# Icon medallion
		var icon_panel := PanelContainer.new()
		icon_panel.custom_minimum_size = Vector2(46, 46)
		icon_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var ibg := accent.darkened(0.68)
		ibg.a = 0.95
		icon_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(ibg, accent, 10, 2, 0, 4, 4))
		row.add_child(icon_panel)
		var ilbl := UiThemeFactory.make_label(String(def["icon"]), 22, accent.lightened(0.28), true)
		ilbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ilbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		icon_panel.add_child(ilbl)

		# Info column
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 3)
		row.add_child(info)

		var top_line := HBoxContainer.new()
		top_line.add_theme_constant_override("separation", 8)
		info.add_child(top_line)

		var name_lbl := UiThemeFactory.make_label(String(def["name"]), 15, UiThemeFactory.TEXT_IVORY, true)
		top_line.add_child(name_lbl)

		var cur_bonus: int = lv * int(def["per_level"])
		var effect_txt: String = String(def["effect_fmt"]) % cur_bonus
		var eff_badge := UiThemeFactory.make_badge(effect_txt, accent if lv > 0 else UiThemeFactory.TEXT_MUTED, 11)
		top_line.add_child(eff_badge)

		var desc := UiThemeFactory.make_label(String(def["desc"]), 12, UiThemeFactory.TEXT_WARM)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(desc)

		# Pip bar for levels
		var pips := HBoxContainer.new()
		pips.add_theme_constant_override("separation", 4)
		info.add_child(pips)
		for i in range(max_lv):
			var pip := ColorRect.new()
			pip.custom_minimum_size = Vector2(18, 6)
			pip.color = accent if i < lv else Color(0.22, 0.18, 0.28, 0.9)
			pips.add_child(pip)
		var lv_lbl := UiThemeFactory.make_label("  Lv %d / %d" % [lv, max_lv], 11, UiThemeFactory.TEXT_MUTED)
		pips.add_child(lv_lbl)

		# Buy button
		var buy_btn := Button.new()
		buy_btn.custom_minimum_size = Vector2(116, 44)
		buy_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if is_max:
			buy_btn.text = "MAXED"
			buy_btn.disabled = true
			UiThemeFactory.style_secondary_button(buy_btn, UiThemeFactory.ACCENT_EMERALD, 13, 9, 10, 6)
		else:
			buy_btn.text = "♛ %d" % cost
			buy_btn.disabled = not can_buy
			UiThemeFactory.style_primary_button(buy_btn, accent if can_buy else Color("#3A3148"), 14, 9, 10, 6)
			buy_btn.pressed.connect(func() -> void:
				if GameState.buy_upgrade(uid):
					SfxPlayer.play_vault_buy()
					_status_label.text = "Upgraded %s to Level %d!" % [String(def["name"]), GameState.get_upgrade_level(uid)]
			)
		row.add_child(buy_btn)
