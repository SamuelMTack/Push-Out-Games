class_name VaultModal
extends Control
## Interactive Gem Vault, 18-Mineral Discovery Codex, and 12-Shape Click-Zone Guide.
## Includes a live 4K Mouse-Tilt Facet Inspection Pedestal so players can examine every shiny gem!

signal closed()

var initial_inspect_gem: Dictionary = {}

var _panel: PanelContainer
var _tab_btns: Dictionary = {}
var _active_tab: String = "vault"
var _content_holder: Control
var _selected_gem: Dictionary = {}

# Interactive Inspector widgets
var _inspect_icon: GemIcon
var _inspect_title: Label
var _inspect_sub: Label
var _inspect_details: Label
var _inspect_lore: Label
var _fav_btn: Button
var _vault_grid: GridContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if not initial_inspect_gem.is_empty():
		_selected_gem = initial_inspect_gem
	elif not GameState.vault_gems.is_empty():
		_selected_gem = GameState.vault_gems[0]
	_build_ui()
	_update_panel_size()
	resized.connect(_update_panel_size)
	_switch_tab("vault")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_G:
			SfxPlayer.play_ui_click()
			_close()
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()


func _close() -> void:
	closed.emit()
	queue_free()


func _update_panel_size() -> void:
	if _panel == null:
		return
	var vp: Vector2 = get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	_panel.custom_minimum_size = Vector2(
		clampf(vp.x * 0.88, 760.0, 1240.0),
		clampf(vp.y * 0.88, 520.0, 820.0)
	)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.06, 0.82)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(980, 610)
	_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_PANEL, UiTheme.BORDER_AMETHYST, 16, 2, 22, 20, 16
	))
	center.add_child(_panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	_panel.add_child(root)

	# Header bar
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	root.add_child(hdr)

	var title := UiTheme.make_label("GEM VAULT & DISCOVERY CODEX", 22, UiTheme.ACCENT_GOLD, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var prog := GameState.get_codex_progress()
	var stat_lbl := UiTheme.make_label(
		"Minerals: %d/%d   •   Shapes: %d/%d   •   Geodes Smashed: %s" % [
			int(prog["minerals_found"]), int(prog["minerals_total"]),
			int(prog["shapes_found"]), int(prog["shapes_total"]),
			GemData.format_number(float(GameState.geodes_smashed)),
		],
		13, UiTheme.ACCENT_CYAN
	)
	hdr.add_child(stat_lbl)

	var close_btn := Button.new()
	close_btn.text = "CLOSE [G]"
	close_btn.custom_minimum_size = Vector2(106, 36)
	UiTheme.style_button(close_btn, UiTheme.BORDER_GOLD, 13, true)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_close()
	)
	hdr.add_child(close_btn)

	# Tabs row
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	root.add_child(tabs)

	var tab_defs := [
		{"id": "vault", "label": "PRIZED VAULT (%d)" % GameState.vault_gems.size(), "col": UiTheme.BORDER_GOLD},
		{"id": "minerals", "label": "MINERAL CODEX (%d/%d)" % [int(prog["minerals_found"]), int(prog["minerals_total"])], "col": UiTheme.BORDER_CYAN},
		{"id": "shapes", "label": "SHAPE CUT GUIDE (%d/%d)" % [int(prog["shapes_found"]), int(prog["shapes_total"])], "col": UiTheme.BORDER_AMETHYST},
	]
	for td in tab_defs:
		var tid: String = String(td["id"])
		var btn := Button.new()
		btn.text = String(td["label"])
		btn.custom_minimum_size = Vector2(190, 36)
		btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_switch_tab(tid)
		)
		tabs.add_child(btn)
		_tab_btns[tid] = {"btn": btn, "col": td["col"]}

	# Content area
	_content_holder = Control.new()
	_content_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(_content_holder)


func _switch_tab(tab_id: String) -> void:
	_active_tab = tab_id
	for k in _tab_btns.keys():
		var info: Dictionary = _tab_btns[k]
		UiTheme.style_button(info["btn"] as Button, info["col"] as Color, 13, k == tab_id)

	for child in _content_holder.get_children():
		child.queue_free()

	match tab_id:
		"vault":
			_build_vault_tab()
		"minerals":
			_build_minerals_tab()
		"shapes":
			_build_shapes_tab()


func _build_vault_tab() -> void:
	var split := HBoxContainer.new()
	split.set_anchors_preset(Control.PRESET_FULL_RECT)
	split.add_theme_constant_override("separation", 14)
	_content_holder.add_child(split)

	# Left: Scrollable Vault Grid
	var left_panel := PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 1.45
	left_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.BG_PANEL_DARK, UiTheme.BORDER_SLATE, 12, 1, 0, 10, 10))
	split.add_child(left_panel)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_panel.add_child(scroll)

	if GameState.vault_gems.is_empty():
		var empty_c := CenterContainer.new()
		empty_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_c.size_flags_vertical = Control.SIZE_EXPAND_FILL
		empty_c.custom_minimum_size = Vector2(360, 320)
		var empty_lbl := UiTheme.make_label("No gems in your Vault yet.\nSmash a geode to reveal your first crystal!", 16, UiTheme.TEXT_MUTED)
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_c.add_child(empty_lbl)
		scroll.add_child(empty_c)
	else:
		_vault_grid = GridContainer.new()
		_vault_grid.columns = 4
		_vault_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_vault_grid.add_theme_constant_override("h_separation", 8)
		_vault_grid.add_theme_constant_override("v_separation", 8)
		scroll.add_child(_vault_grid)

		for gem in GameState.vault_gems:
			_vault_grid.add_child(_make_vault_tile(gem))

	# Right: Interactive 4K Light-Tilt Inspection Pedestal
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 1.0
	right_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.BG_CARD, UiTheme.BORDER_GOLD, 14, 2, 10, 16, 14))
	split.add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right_panel.add_child(rv)

	var cap := UiTheme.make_label("INTERACTIVE FACET INSPECTOR", 12, UiTheme.ACCENT_CYAN, true)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(cap)

	var tip := UiTheme.make_label("Move your cursor over the gem to tilt light across its facets", 11, UiTheme.TEXT_MUTED)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(tip)

	var ped_frame := PanelContainer.new()
	ped_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ped_frame.custom_minimum_size = Vector2(220, 210)
	ped_frame.add_theme_stylebox_override("panel", UiTheme.make_panel(Color("#0D0A1B"), UiTheme.BORDER_SLATE, 14, 1, 0, 8, 8))
	rv.add_child(ped_frame)

	_inspect_icon = GemIcon.new()
	_inspect_icon.interactive_light = true
	_inspect_icon.pad_fraction = 0.78
	_inspect_icon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inspect_icon.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ped_frame.add_child(_inspect_icon)

	_inspect_title = UiTheme.make_label("Select a Gem", 19, UiTheme.ACCENT_GOLD, true)
	_inspect_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(_inspect_title)

	_inspect_sub = UiTheme.make_label("", 13, UiTheme.ACCENT_CYAN)
	_inspect_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(_inspect_sub)

	_inspect_details = UiTheme.make_label("", 12, UiTheme.TEXT_SOFT)
	_inspect_details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_inspect_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_inspect_details)

	_inspect_lore = UiTheme.make_label("", 11, UiTheme.TEXT_MUTED)
	_inspect_lore.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_inspect_lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_inspect_lore)

	_fav_btn = Button.new()
	_fav_btn.text = "★ PIN FAVORITE"
	_fav_btn.custom_minimum_size = Vector2(0, 34)
	UiTheme.style_button(_fav_btn, UiTheme.BORDER_GOLD, 13)
	_fav_btn.pressed.connect(_on_toggle_favorite)
	rv.add_child(_fav_btn)

	_refresh_inspector()


func _make_vault_tile(gem: Dictionary) -> Control:
	var rarity := GemData.get_rarity(String(gem.get("rarity", "common")))
	var mineral := GemData.get_mineral(String(gem.get("mineral_id", "quartz")))
	var shape := GemData.get_shape(String(gem.get("shape_id", "diamond")))
	var is_sel: bool = (String(gem.get("uid", "")) == String(_selected_gem.get("uid", "")))
	var is_fav: bool = bool(gem.get("favorite", false))

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(124, 136)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var border_c: Color = UiTheme.ACCENT_GOLD if is_sel else (rarity["border"] as Color)
	UiTheme.style_button(btn, border_c, 12, is_sel, 10, 6, 6)
	btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_selected_gem = gem
		_switch_tab("vault")
	)

	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	btn.add_child(v)

	var top_r := HBoxContainer.new()
	top_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(top_r)
	var r_lbl := UiTheme.make_label(String(rarity["name"]).left(4), 10, rarity["color"])
	r_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_r.add_child(r_lbl)
	if is_fav:
		var star := UiTheme.make_label("★", 12, UiTheme.ACCENT_GOLD)
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_r.add_child(star)

	var icon := GemIcon.new()
	icon.set_gem(gem)
	icon.custom_minimum_size = Vector2(68, 68)
	icon.size_flags_vertical = Control.SIZE_EXPAND_FILL
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(icon)

	var n_lbl := UiTheme.make_label(String(mineral["name"]), 11, UiTheme.TEXT_IVORY)
	n_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n_lbl.clip_text = true
	n_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(n_lbl)

	var s_lbl := UiTheme.make_label("%s • %.1fct" % [String(shape["name"]).get_slice(" ", 0), float(gem.get("carat", 1.0))], 10, UiTheme.TEXT_MUTED)
	s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s_lbl.clip_text = true
	s_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(s_lbl)

	return btn


func _refresh_inspector() -> void:
	if _inspect_icon == null:
		return
	if _selected_gem.is_empty():
		_inspect_icon.set_gem({})
		_inspect_title.text = "Vault Empty"
		_inspect_sub.text = ""
		_inspect_details.text = "Crack open a geode to inspect shiny gems here."
		_inspect_lore.text = ""
		_fav_btn.disabled = true
		return

	var mineral := GemData.get_mineral(String(_selected_gem.get("mineral_id", "quartz")))
	var shape := GemData.get_shape(String(_selected_gem.get("shape_id", "diamond")))
	var rarity := GemData.get_rarity(String(_selected_gem.get("rarity", "common")))
	var luster := GemData.get_luster(String(_selected_gem.get("luster_id", "raw")))
	var zone := GemData.get_zone(String(_selected_gem.get("zone_id", "core")))
	var geode := GemData.get_geode(String(_selected_gem.get("geode_id", "river_cobble")))

	_inspect_icon.set_gem(_selected_gem)
	_inspect_title.text = "%s %s" % [String(luster["name"]), String(mineral["name"])]
	_inspect_title.add_theme_color_override("font_color", rarity["color"])
	_inspect_sub.text = "%s  •  %s  •  %.1f ct" % [
		String(rarity["name"]),
		String(shape["name"]),
		float(_selected_gem.get("carat", 1.0)),
	]
	_inspect_details.text = "Appraisal: %s Coins\nCleaved From: %s (%s)" % [
		GemData.format_number(float(_selected_gem.get("value", 0))),
		String(zone["name"]),
		String(geode["name"]),
	]
	_inspect_lore.text = "\"%s\"" % String(mineral["lore"])

	var is_fav: bool = bool(_selected_gem.get("favorite", false))
	_fav_btn.disabled = false
	_fav_btn.text = "★ PINNED IN VAULT" if is_fav else "☆ PIN FAVORITE"
	UiTheme.style_button(_fav_btn, UiTheme.BORDER_GOLD, 13, is_fav)


func _on_toggle_favorite() -> void:
	if _selected_gem.is_empty():
		return
	SfxPlayer.play_ui_click()
	var uid := String(_selected_gem.get("uid", ""))
	var new_fav := GameState.toggle_vault_favorite(uid)
	_selected_gem["favorite"] = new_fav
	_switch_tab("vault")


func _build_minerals_tab() -> void:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content_holder.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

	for m in GemData.MINERALS:
		var mid: String = String(m["id"])
		var found_cnt: int = int(GameState.discovered_minerals.get(mid, 0))
		var discovered: bool = found_cnt > 0
		var rarity := GemData.get_rarity(String(m["rarity"]))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiTheme.make_panel(
			UiTheme.BG_CARD if discovered else UiTheme.BG_PANEL_DARK,
			(rarity["border"] as Color) if discovered else UiTheme.BORDER_SLATE,
			12, 2 if discovered else 1, 0, 12, 10
		))
		grid.add_child(card)

		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		card.add_child(h)

		var ico := GemIcon.new()
		ico.custom_minimum_size = Vector2(72, 72)
		ico.interactive_light = discovered
		ico.silhouette_locked = not discovered
		ico.set_gem({
			"mineral_id": mid,
			"shape_id": "diamond",
			"luster_id": "flawless",
			"seed": mid.hash(),
		})
		h.add_child(ico)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 3)
		h.add_child(info)

		var nm := UiTheme.make_label(String(m["name"]) if discovered else "??? Undiscovered Mineral", 15, (rarity["color"] as Color) if discovered else UiTheme.TEXT_MUTED, discovered)
		info.add_child(nm)

		var z_names: Array[String] = []
		for z in (m["zones"] as Array):
			z_names.append(String(GemData.get_zone(String(z))["short"]))
		var sub := UiTheme.make_label("%s  •  Found: %d  •  Hot Zones: %s" % [
			String(rarity["name"]), found_cnt, ", ".join(z_names)
		], 11, UiTheme.ACCENT_CYAN if discovered else UiTheme.TEXT_MUTED)
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(sub)

		var lore := UiTheme.make_label(String(m["lore"]) if discovered else "Crack higher-tier geodes or click its preferred zones to reveal.", 11, UiTheme.TEXT_SOFT if discovered else UiTheme.TEXT_MUTED)
		lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(lore)


func _build_shapes_tab() -> void:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content_holder.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

	var preview_minerals := ["star_diamond", "ruby", "astral_prismite", "amethyst", "aquamarine", "emerald", "sapphire", "citrine", "moonstone", "emerald", "fire_opal", "tourmaline"]
	for i in range(GemData.SHAPES.size()):
		var s: Dictionary = GemData.SHAPES[i]
		var sid: String = String(s["id"])
		var found_cnt: int = int(GameState.discovered_shapes.get(sid, 0))
		var discovered: bool = found_cnt > 0

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiTheme.make_panel(
			UiTheme.BG_CARD if discovered else UiTheme.BG_PANEL_DARK,
			UiTheme.BORDER_AMETHYST if discovered else UiTheme.BORDER_SLATE,
			12, 2 if discovered else 1, 0, 12, 10
		))
		grid.add_child(card)

		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		card.add_child(h)

		var ico := GemIcon.new()
		ico.custom_minimum_size = Vector2(72, 72)
		ico.interactive_light = discovered
		ico.silhouette_locked = not discovered
		ico.set_gem({
			"mineral_id": preview_minerals[i % preview_minerals.size()],
			"shape_id": sid,
			"luster_id": "radiant",
			"seed": sid.hash(),
		})
		h.add_child(ico)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 3)
		h.add_child(info)

		var nm := UiTheme.make_label(String(s["name"]), 15, UiTheme.ACCENT_GOLD if discovered else UiTheme.TEXT_SOFT, discovered)
		info.add_child(nm)

		var mult_lbl := UiTheme.make_label("Value ×%.2f  •  Uncovered: %d" % [float(s["mult"]), found_cnt], 11, UiTheme.ACCENT_EMERALD if discovered else UiTheme.TEXT_MUTED)
		info.add_child(mult_lbl)

		var hint := UiTheme.make_label("Click Tip: %s" % String(s["hint"]), 11, UiTheme.TEXT_SOFT)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(hint)
