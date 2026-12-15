class_name BenchShopModal
extends Control

signal closed

var _credits_lbl: Label
var _upgrades_box: VBoxContainer
var _themes_box: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	GameState.state_changed.connect(_refresh)


func open_shop() -> void:
	_refresh()
	visible = true


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.05, 0.07, 0.82)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 560)
	panel.add_theme_stylebox_override(
		"panel",
		UIThemeFactory.make_panel_style(Color(0.055, 0.090, 0.118, 0.98), UIThemeFactory.COL_AMBER, 14, 2, 24, 20)
	)
	center.add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	panel.add_child(root)

	var hdr := HBoxContainer.new()
	root.add_child(hdr)

	var title := Label.new()
	title.text = "WORKSHOP TOOLS & ESD MAT SHOP"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", UIThemeFactory.COL_TEXT)
	hdr.add_child(title)

	_credits_lbl = Label.new()
	_credits_lbl.add_theme_font_size_override("font_size", 18)
	_credits_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_AMBER)
	hdr.add_child(_credits_lbl)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 18)
	root.add_child(cols)

	# Left column: Bench Upgrades
	var left_v := VBoxContainer.new()
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.add_theme_constant_override("separation", 8)
	cols.add_child(left_v)

	var up_hdr := Label.new()
	up_hdr.text = "PRECISION BENCH UPGRADES"
	up_hdr.add_theme_font_size_override("font_size", 13)
	up_hdr.add_theme_color_override("font_color", UIThemeFactory.COL_ACCENT)
	left_v.add_child(up_hdr)

	_upgrades_box = VBoxContainer.new()
	_upgrades_box.add_theme_constant_override("separation", 8)
	left_v.add_child(_upgrades_box)

	# Right column: ESD Mat Themes
	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 8)
	cols.add_child(right_v)

	var th_hdr := Label.new()
	th_hdr.text = "ESD WORKBENCH MAT THEMES"
	th_hdr.add_theme_font_size_override("font_size", 13)
	th_hdr.add_theme_color_override("font_color", UIThemeFactory.COL_ACCENT)
	right_v.add_child(th_hdr)

	_themes_box = VBoxContainer.new()
	_themes_box.add_theme_constant_override("separation", 8)
	right_v.add_child(_themes_box)

	var close_btn := Button.new()
	close_btn.text = "Close Shop"
	UIThemeFactory.style_button(close_btn, UIThemeFactory.COL_ACCENT, false, 15)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play("click")
		visible = false
		closed.emit()
	)
	root.add_child(close_btn)


func _refresh() -> void:
	if not _credits_lbl:
		return
	_credits_lbl.text = "⚡ %d Credits" % GameState.credits

	for ch in _upgrades_box.get_children():
		ch.queue_free()
	for uid_var in GameState.UPGRADES.keys():
		var uid: String = str(uid_var)
		var info: Dictionary = GameState.UPGRADES[uid]
		var owned: bool = GameState.has_upgrade(uid)
		var cost: int = int(info["cost"])
		var card := PanelContainer.new()
		card.add_theme_stylebox_override(
			"panel",
			UIThemeFactory.make_panel_style(
				Color(0.08, 0.13, 0.16, 0.94),
				UIThemeFactory.COL_SUCCESS if owned else UIThemeFactory.COL_BORDER,
				9, 1, 12, 10
			)
		)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)

		var row := HBoxContainer.new()
		vb.add_child(row)
		var nl := Label.new()
		nl.text = str(info["name"])
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.add_theme_font_size_override("font_size", 14)
		nl.add_theme_color_override("font_color", UIThemeFactory.COL_TEXT)
		row.add_child(nl)

		var btn := Button.new()
		btn.text = "OWNED" if owned else "⚡ %d" % cost
		btn.disabled = owned or GameState.credits < cost
		UIThemeFactory.style_button(btn, UIThemeFactory.COL_SUCCESS if owned else UIThemeFactory.COL_AMBER, not owned, 12)
		btn.pressed.connect(func() -> void:
			if GameState.buy_upgrade(uid):
				SfxPlayer.play("buy")
				_refresh()
		)
		row.add_child(btn)

		var dl := Label.new()
		dl.text = str(info["desc"])
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", 11)
		dl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
		vb.add_child(dl)
		_upgrades_box.add_child(card)

	for ch in _themes_box.get_children():
		ch.queue_free()
	for tid_var in GameState.MAT_THEMES.keys():
		var tid: String = str(tid_var)
		var tinfo: Dictionary = GameState.MAT_THEMES[tid]
		var owned: bool = GameState.has_mat_theme(tid)
		var active: bool = (GameState.active_mat_theme == tid)
		var cost: int = int(tinfo["cost"])
		var card := PanelContainer.new()
		card.add_theme_stylebox_override(
			"panel",
			UIThemeFactory.make_panel_style(
				Color(0.08, 0.13, 0.16, 0.94),
				tinfo["accent"] if active else UIThemeFactory.COL_BORDER,
				9, 2 if active else 1, 12, 10
			)
		)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var swatch := ColorRect.new()
		swatch.custom_minimum_size = Vector2(36, 36)
		swatch.color = tinfo["base"].lightened(0.18)
		row.add_child(swatch)

		var nl := Label.new()
		nl.text = str(tinfo["name"])
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.add_theme_font_size_override("font_size", 14)
		nl.add_theme_color_override("font_color", UIThemeFactory.COL_TEXT)
		row.add_child(nl)

		var btn := Button.new()
		if active:
			btn.text = "ACTIVE"
			btn.disabled = true
			UIThemeFactory.style_button(btn, UIThemeFactory.COL_SUCCESS, false, 12)
		elif owned:
			btn.text = "EQUIP"
			UIThemeFactory.style_button(btn, UIThemeFactory.COL_ACCENT, true, 12)
		else:
			btn.text = "⚡ %d" % cost
			btn.disabled = GameState.credits < cost
			UIThemeFactory.style_button(btn, UIThemeFactory.COL_AMBER, true, 12)

		btn.pressed.connect(func() -> void:
			if GameState.buy_or_equip_theme(tid):
				SfxPlayer.play("buy" if not owned else "click")
				_refresh()
		)
		row.add_child(btn)
		_themes_box.add_child(card)
