extends Control

const WORKBENCH_SHADER := preload("res://shaders/workbench_bg.gdshader")

var _bg_mat: ShaderMaterial
var _trace_fx_canvas: Control
var _rank_lbl: Label
var _stats_lbl: Label
var _cards_grid: GridContainer
var _shop_modal: BenchShopModal
var _settings_modal: SettingsModal
var _anim_time: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	GameState.state_changed.connect(_refresh)
	_refresh()


func _build_ui() -> void:
	# ESD Mat Shader Background
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_mat = ShaderMaterial.new()
	_bg_mat.shader = WORKBENCH_SHADER
	UIThemeFactory.apply_workbench_theme(_bg_mat)
	bg.material = _bg_mat
	add_child(bg)

	# Decorative live animated PCB traces running around background borders
	_trace_fx_canvas = Control.new()
	_trace_fx_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_trace_fx_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trace_fx_canvas.draw.connect(_on_trace_fx_draw)
	add_child(_trace_fx_canvas)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	margin.add_child(root)

	# HEADER BANNER
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 16)
	root.add_child(hdr)

	var brand_v := VBoxContainer.new()
	brand_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand_v.add_theme_constant_override("separation", 2)
	hdr.add_child(brand_v)

	var sub_kicker := Label.new()
	sub_kicker.text = "PRECISION ELECTRONICS BENCH  //  PCB TRACE RESTORATION PUZZLE"
	sub_kicker.add_theme_font_size_override("font_size", 11)
	sub_kicker.add_theme_color_override("font_color", UIThemeFactory.COL_ACCENT)
	brand_v.add_child(sub_kicker)

	var title := Label.new()
	title.text = "TECH ASSEMBLER"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", UIThemeFactory.COL_TEXT)
	brand_v.add_child(title)

	var status_panel := PanelContainer.new()
	status_panel.add_theme_stylebox_override(
		"panel",
		UIThemeFactory.make_panel_style(Color(0.055, 0.095, 0.125, 0.92), UIThemeFactory.COL_BORDER, 10, 2, 16, 10)
	)
	hdr.add_child(status_panel)

	var stat_v := VBoxContainer.new()
	stat_v.alignment = BoxContainer.ALIGNMENT_CENTER
	stat_v.add_theme_constant_override("separation", 3)
	status_panel.add_child(stat_v)

	_rank_lbl = Label.new()
	_rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rank_lbl.add_theme_font_size_override("font_size", 14)
	_rank_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_ACCENT)
	stat_v.add_child(_rank_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats_lbl.add_theme_font_size_override("font_size", 14)
	_stats_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_AMBER)
	stat_v.add_child(_stats_lbl)

	# SECTION LABEL
	var sec_row := HBoxContainer.new()
	root.add_child(sec_row)

	var sec_lbl := Label.new()
	sec_lbl.text = "SELECT A TECH BUILD ORDER  (CELLPHONES • GAME BOYS • SMARTPHONES • LAPTOPS)"
	sec_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sec_lbl.add_theme_font_size_override("font_size", 12)
	sec_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	sec_row.add_child(sec_lbl)

	# 3x2 DEVICE BLUEPRINT GRID
	_cards_grid = GridContainer.new()
	_cards_grid.columns = 3
	_cards_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cards_grid.add_theme_constant_override("h_separation", 16)
	_cards_grid.add_theme_constant_override("v_separation", 14)
	root.add_child(_cards_grid)

	# FOOTER ACTION BAR
	var ftr := HBoxContainer.new()
	ftr.add_theme_constant_override("separation", 14)
	root.add_child(ftr)

	var lab_btn := Button.new()
	lab_btn.text = "ENDLESS TRACE LAB (PCB PUZZLE SANDBOX)"
	UIThemeFactory.style_button(lab_btn, UIThemeFactory.COL_ACCENT, true, 15)
	lab_btn.pressed.connect(func() -> void:
		SfxPlayer.play("click")
		GameState.trace_lab_mode = true
		GameState.trace_lab_difficulty = "medium"
		get_tree().change_scene_to_file("res://scenes/workbench_game.tscn")
	)
	ftr.add_child(lab_btn)

	var shop_btn := Button.new()
	shop_btn.text = "Bench Shop & Themes"
	UIThemeFactory.style_button(shop_btn, UIThemeFactory.COL_AMBER, false, 15)
	shop_btn.pressed.connect(func() -> void:
		SfxPlayer.play("click")
		_shop_modal.open_shop()
	)
	ftr.add_child(shop_btn)

	var set_btn := Button.new()
	set_btn.text = "Settings"
	UIThemeFactory.style_button(set_btn, UIThemeFactory.COL_MUTED, false, 15)
	set_btn.pressed.connect(func() -> void:
		SfxPlayer.play("click")
		_settings_modal.open_settings()
	)
	ftr.add_child(set_btn)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ftr.add_child(sp)

	var tip := Label.new()
	tip.text = "Tip: Drag parts onto the chassis  •  Press R / Right-Click to rotate  •  Repair broken copper traces!"
	tip.add_theme_font_size_override("font_size", 12)
	tip.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	ftr.add_child(tip)

	# MODALS
	_shop_modal = BenchShopModal.new()
	_shop_modal.visible = false
	add_child(_shop_modal)

	_settings_modal = SettingsModal.new()
	_settings_modal.visible = false
	add_child(_settings_modal)


func _refresh() -> void:
	UIThemeFactory.apply_workbench_theme(_bg_mat)
	_rank_lbl.text = "Rank: %s" % GameState.get_technician_rank()
	_stats_lbl.text = "★ %d / 18 Stars   •   ⚡ %d Credits   •   Lab Boards: %d" % [
		GameState.get_total_stars(),
		GameState.credits,
		GameState.trace_lab_solved,
	]

	for ch in _cards_grid.get_children():
		ch.queue_free()

	for dev in TechData.get_all_devices():
		_cards_grid.add_child(_make_device_card(dev))


func _make_device_card(dev: Dictionary) -> Control:
	var did := str(dev["id"])
	var rec := GameState.get_device_record(did)
	var completed := bool(rec.get("completed", false))
	var stars := int(rec.get("stars", 0))
	var accent: Color = dev["accent_color"]

	var pcb_count := 0
	for c in dev["components"]:
		if c.has("pcb_puzzle"):
			pcb_count += 1

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override(
		"panel",
		UIThemeFactory.make_panel_style(
			Color(0.062, 0.098, 0.128, 0.94),
			UIThemeFactory.COL_SUCCESS if completed else accent.darkened(0.18),
			12,
			2,
			14,
			12
		)
	)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	card.add_child(hbox)

	# Miniature procedural chassis silhouette preview
	var preview := Control.new()
	preview.custom_minimum_size = Vector2(96, 126)
	preview.draw.connect(func() -> void:
		var csz: Vector2 = dev["chassis_size"]
		var sc := minf(84.0 / csz.x, 114.0 / csz.y)
		preview.draw_set_transform((preview.size - csz * sc) * 0.5, 0.0, Vector2(sc, sc))
		ComponentRenderer.draw_chassis(preview, dev, Vector2.ZERO, _anim_time, completed)
		if completed:
			ComponentRenderer.draw_boot_screen(preview, ThemeDB.fallback_font, dev, Vector2.ZERO, 1.0, _anim_time)
		preview.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	)
	hbox.add_child(preview)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 5)
	hbox.add_child(info)

	var top_row := HBoxContainer.new()
	info.add_child(top_row)

	var cat_lbl := Label.new()
	cat_lbl.text = "%s  •  %s" % [str(dev["category"]).to_upper(), str(dev["era"])]
	cat_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cat_lbl.add_theme_font_size_override("font_size", 10)
	cat_lbl.add_theme_color_override("font_color", accent.lightened(0.2))
	top_row.add_child(cat_lbl)

	var star_lbl := Label.new()
	var s_txt := ""
	for i in range(3):
		s_txt += "★" if i < stars else "☆"
	star_lbl.text = s_txt
	star_lbl.add_theme_font_size_override("font_size", 14)
	star_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_AMBER if stars > 0 else UIThemeFactory.COL_MUTED)
	top_row.add_child(star_lbl)

	var name_lbl := Label.new()
	name_lbl.text = str(dev["name"])
	name_lbl.add_theme_font_size_override("font_size", 18)
	name_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_TEXT)
	info.add_child(name_lbl)

	var desc_lbl := Label.new()
	desc_lbl.text = str(dev["description"])
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_lbl.add_theme_font_size_override("font_size", 11)
	desc_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	info.add_child(desc_lbl)

	var meta_row := HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 6)
	info.add_child(meta_row)

	meta_row.add_child(UIThemeFactory.make_badge("%d Parts" % (dev["components"] as Array).size(), UIThemeFactory.COL_ACCENT, 10))
	meta_row.add_child(UIThemeFactory.make_badge("%d PCB %s" % [pcb_count, "Repair" if pcb_count == 1 else "Repairs"], UIThemeFactory.COL_AMBER, 10))

	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_row.add_child(sp2)

	var play_btn := Button.new()
	play_btn.text = "REBUILD" if completed else "ASSEMBLE"
	UIThemeFactory.style_button(play_btn, UIThemeFactory.COL_SUCCESS if completed else accent, true, 13)
	play_btn.pressed.connect(func() -> void:
		SfxPlayer.play("click")
		GameState.trace_lab_mode = false
		GameState.selected_device_id = did
		get_tree().change_scene_to_file("res://scenes/workbench_game.tscn")
	)
	meta_row.add_child(play_btn)

	return card


func _process(delta: float) -> void:
	_anim_time += delta
	_trace_fx_canvas.queue_redraw()


func _on_trace_fx_draw() -> void:
	var w := size.x
	var h := size.y
	var theme := GameState.get_active_theme()
	var col: Color = theme["accent"]

	var routes := [
		PackedVector2Array([Vector2(0, 82), Vector2(140, 82), Vector2(180, 122), Vector2(420, 122)]),
		PackedVector2Array([Vector2(w, 96), Vector2(w - 190, 96), Vector2(w - 240, 146), Vector2(w - 430, 146)]),
		PackedVector2Array([Vector2(0, h - 78), Vector2(220, h - 78), Vector2(260, h - 118), Vector2(540, h - 118)]),
		PackedVector2Array([Vector2(w, h - 92), Vector2(w - 180, h - 92), Vector2(w - 230, h - 142), Vector2(w - 500, h - 142)]),
	]

	for i in range(routes.size()):
		var pts: PackedVector2Array = routes[i]
		_trace_fx_canvas.draw_polyline(pts, col * Color(1, 1, 1, 0.14), 2.5, true)
		_trace_fx_canvas.draw_circle(pts[pts.size() - 1], 4.5, col * Color(1, 1, 1, 0.25))
		var t := fposmod(_anim_time * 0.45 + float(i) * 0.27, 1.0)
		var seg_f := t * float(pts.size() - 1)
		var si := clampi(int(floorf(seg_f)), 0, pts.size() - 2)
		var pulse_pos := pts[si].lerp(pts[si + 1], seg_f - float(si))
		_trace_fx_canvas.draw_circle(pulse_pos, 3.6, col * Color(1, 1, 1, 0.65))
