extends Control

const BG_SHADER := preload("res://shaders/studio_paper_bg.gdshader")
const STUDIO_SCENE := "res://scenes/coloring_studio.tscn"

var _chapter_tabs: Array[Button] = []
var _chapter_title_lbl: Label
var _chapter_desc_lbl: Label
var _progress_lbl: Label
var _stats_lbl: Label
var _continue_btn: Button
var _grid: GridContainer
var _settings_modal: SettingsModal
var _deco_canvas: Control
var _anim_t: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	GameState.state_changed.connect(_refresh_all)
	_refresh_all()
	set_process(true)


func _process(delta: float) -> void:
	_anim_t += delta
	if _deco_canvas != null:
		_deco_canvas.queue_redraw()


func _build_ui() -> void:
	# Warm watercolor studio paper shader background
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = BG_SHADER
	bg.material = mat
	add_child(bg)

	# Gentle botanical ambient leaf drift layer
	_deco_canvas = Control.new()
	_deco_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_deco_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deco_canvas.draw.connect(_on_deco_draw)
	add_child(_deco_canvas)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	# HEADER BAR
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 16)
	root.add_child(hdr)

	var brand_v := VBoxContainer.new()
	brand_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand_v.add_theme_constant_override("separation", 2)
	hdr.add_child(brand_v)

	var kicker := Label.new()
	kicker.text = "BOTANICAL FILL-TOOL COLORING STUDIO  •  60 ESCALATING NATURE SCENES"
	kicker.add_theme_font_size_override("font_size", 11)
	kicker.add_theme_color_override("font_color", UIThemeFactory.COL_FOREST)
	brand_v.add_child(kicker)

	var title := Label.new()
	title.text = "NATURE COLOR"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", UIThemeFactory.COL_FOREST_DEEP)
	brand_v.add_child(title)

	# Studio Stats Pill
	var stat_panel := PanelContainer.new()
	stat_panel.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_PANEL, UIThemeFactory.COL_BORDER, 12, 2, 16, 8, true))
	hdr.add_child(stat_panel)

	var stat_v := VBoxContainer.new()
	stat_v.alignment = BoxContainer.ALIGNMENT_CENTER
	stat_v.add_theme_constant_override("separation", 2)
	stat_panel.add_child(stat_v)

	_progress_lbl = Label.new()
	_progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_progress_lbl.add_theme_font_size_override("font_size", 15)
	_progress_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_FOREST)
	stat_v.add_child(_progress_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats_lbl.add_theme_font_size_override("font_size", 12)
	_stats_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	stat_v.add_child(_stats_lbl)

	# Header Quick Actions
	var act_v := VBoxContainer.new()
	act_v.alignment = BoxContainer.ALIGNMENT_CENTER
	act_v.add_theme_constant_override("separation", 6)
	hdr.add_child(act_v)

	_continue_btn = Button.new()
	_continue_btn.text = "Continue Lv 01 →"
	UIThemeFactory.style_primary_button(_continue_btn, 18, 8)
	_continue_btn.pressed.connect(func():
		_open_level(GameState.get_next_uncompleted_level())
	)
	act_v.add_child(_continue_btn)

	var set_btn := Button.new()
	set_btn.text = "⚙ Settings"
	UIThemeFactory.style_button(set_btn, UIThemeFactory.COL_PANEL, UIThemeFactory.COL_SAGE_SOFT, UIThemeFactory.COL_BORDER, UIThemeFactory.COL_TEXT, 9, 14, 5)
	set_btn.pressed.connect(func():
		_settings_modal.open_modal()
	)
	act_v.add_child(set_btn)

	# CHAPTER TABS (6 Chapters = 60 Levels)
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	root.add_child(tab_row)
	_chapter_tabs.clear()
	for ch in LevelCatalog.CHAPTERS:
		var ch_idx: int = ch["index"]
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 12)
		btn.pressed.connect(func():
			GameState.selected_chapter = ch_idx
			GameState.save_game()
			SfxPlayer.play_click()
			_refresh_all()
		)
		tab_row.add_child(btn)
		_chapter_tabs.append(btn)

	# CHAPTER INFO BANNER
	var ch_bar := HBoxContainer.new()
	ch_bar.add_theme_constant_override("separation", 12)
	root.add_child(ch_bar)

	_chapter_title_lbl = Label.new()
	_chapter_title_lbl.add_theme_font_size_override("font_size", 16)
	_chapter_title_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_FOREST_DEEP)
	ch_bar.add_child(_chapter_title_lbl)

	_chapter_desc_lbl = Label.new()
	_chapter_desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chapter_desc_lbl.add_theme_font_size_override("font_size", 13)
	_chapter_desc_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	ch_bar.add_child(_chapter_desc_lbl)

	var hint_lbl := Label.new()
	hint_lbl.text = "Click any scene to color • Save PNG to Desktop anytime"
	hint_lbl.add_theme_font_size_override("font_size", 12)
	hint_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_TERRACOTTA)
	ch_bar.add_child(hint_lbl)

	# 5x2 LEVEL GALLERY GRID
	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	root.add_child(_grid)

	# Settings Modal
	_settings_modal = SettingsModal.new()
	_settings_modal.settings_updated.connect(_refresh_all)
	add_child(_settings_modal)


func _refresh_all() -> void:
	var done_total := GameState.get_completed_count()
	_progress_lbl.text = "Completed: %d / 60 Scenes" % done_total
	_stats_lbl.text = "%d Regions Painted  •  %d Saved to Desktop" % [GameState.total_regions_filled, GameState.total_exports]

	var next_lv := GameState.get_next_uncompleted_level()
	var next_info := LevelCatalog.get_level_info(next_lv)
	_continue_btn.text = "Play Lv %02d: %s →" % [next_lv, next_info["title"]]

	# Refresh Chapter Tabs
	var cur_ch := GameState.selected_chapter
	for i in range(_chapter_tabs.size()):
		var ch := LevelCatalog.get_chapter_info(i)
		var c_done := GameState.get_chapter_completed_count(i)
		var btn := _chapter_tabs[i]
		btn.text = "%d. %s (%d/10)" % [i + 1, ch["name"], c_done]
		if i == cur_ch:
			var acc: Color = ch["accent"]
			UIThemeFactory.style_button(btn, acc, acc.lightened(0.08), acc.darkened(0.25), UIThemeFactory.COL_LIGHT_TEXT, 9, 8, 7)
		else:
			UIThemeFactory.style_button(btn, UIThemeFactory.COL_PANEL, UIThemeFactory.COL_SAGE_SOFT, UIThemeFactory.COL_BORDER, UIThemeFactory.COL_TEXT, 9, 8, 7)

	# Chapter Banner
	var ch_info := LevelCatalog.get_chapter_info(cur_ch)
	var first_lv := cur_ch * 10 + 1
	var last_lv := first_lv + 9
	var min_parts := NatureSceneFactory.get_region_count(first_lv)
	var max_parts := NatureSceneFactory.get_region_count(last_lv)
	_chapter_title_lbl.text = "Chapter %d: %s  (%s • %d–%d Parts)" % [cur_ch + 1, ch_info["name"], ch_info["tier"], min_parts, max_parts]
	_chapter_desc_lbl.text = "— %s" % ch_info["desc"]

	# Rebuild 10 Level Cards
	for child in _grid.get_children():
		child.queue_free()

	var levels := LevelCatalog.get_chapter_levels(cur_ch)
	for info in levels:
		_grid.add_child(_make_level_card(info, next_lv))


func _make_level_card(info: Dictionary, next_lv: int) -> Control:
	var lv: int = info["id"]
	var total_parts := NatureSceneFactory.get_region_count(lv)
	var saved_fills := GameState.get_level_fills(lv)
	var filled_parts := saved_fills.size()
	var is_done := GameState.is_level_completed(lv)
	var is_next := (lv == next_lv)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var border_col := UIThemeFactory.COL_FOREST if is_done else (UIThemeFactory.COL_TERRACOTTA if is_next else UIThemeFactory.COL_BORDER)
	var bg_col := Color(0.955, 0.980, 0.952, 0.97) if is_done else UIThemeFactory.COL_PANEL
	card.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(bg_col, border_col, 12, 2, 10, 9, true))
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)

	# Top row: LV badge + Parts difficulty badge
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(top)

	var lv_lbl := Label.new()
	lv_lbl.text = "LV %02d" % lv
	lv_lbl.add_theme_font_size_override("font_size", 12)
	lv_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_FOREST_DEEP)
	top.add_child(lv_lbl)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(sp)

	var badge := Label.new()
	if is_done:
		badge.text = "✓ %d Parts" % total_parts
		badge.add_theme_color_override("font_color", UIThemeFactory.COL_FOREST)
	elif filled_parts > 0:
		badge.text = "%d/%d Parts" % [filled_parts, total_parts]
		badge.add_theme_color_override("font_color", UIThemeFactory.COL_TERRACOTTA)
	else:
		badge.text = "%d Parts" % total_parts
		badge.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	badge.add_theme_font_size_override("font_size", 11)
	top.add_child(badge)

	# Live Vector Preview Thumbnail!
	var thumb_frame := PanelContainer.new()
	thumb_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	thumb_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb_frame.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color(0.99, 0.99, 0.98), UIThemeFactory.COL_BORDER, 7, 1, 4, 4))
	v.add_child(thumb_frame)

	var thumb := LevelPreviewThumb.new()
	thumb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thumb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb.setup(lv, false)
	thumb_frame.add_child(thumb)

	# Title & Subtitle
	var title_lbl := Label.new()
	title_lbl.text = str(info["title"])
	title_lbl.add_theme_font_size_override("font_size", 14)
	title_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_TEXT)
	title_lbl.clip_text = true
	v.add_child(title_lbl)

	# Mini progress bar
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = float(maxi(total_parts, 1))
	bar.value = float(filled_parts)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 6)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.86, 0.85, 0.80)
	bg_sb.set_corner_radius_all(3)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = UIThemeFactory.COL_FOREST if is_done else UIThemeFactory.COL_TERRACOTTA
	fill_sb.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", bg_sb)
	bar.add_theme_stylebox_override("fill", fill_sb)
	v.add_child(bar)

	# Interactive click & hover feedback
	card.mouse_entered.connect(func():
		card.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_SAGE_SOFT.lerp(Color.WHITE, 0.55), UIThemeFactory.COL_FOREST, 12, 2, 10, 9, true))
	)
	card.mouse_exited.connect(func():
		card.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(bg_col, border_col, 12, 2, 10, 9, true))
	)
	card.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				_open_level(lv)
	)
	return card


func _open_level(lv: int) -> void:
	GameState.active_level = clampi(lv, 1, 60)
	GameState.selected_chapter = int((GameState.active_level - 1) / 10)
	GameState.save_game()
	SfxPlayer.play_click()
	get_tree().change_scene_to_file(STUDIO_SCENE)


func _on_deco_draw() -> void:
	# Soft drifting botanical leaves in outer corners
	var sz := size
	for i in range(6):
		var phase := _anim_t * 0.45 + float(i) * 1.15
		var x := (45.0 + float(i % 2) * (sz.x - 90.0)) + sin(phase) * 18.0
		var y := fmod(float(i) * 130.0 + _anim_t * 14.0, sz.y + 40.0) - 20.0
		var col := Color(0.42, 0.62, 0.45, 0.14) if i % 2 == 0 else Color(0.84, 0.56, 0.36, 0.13)
		_deco_canvas.draw_circle(Vector2(x, y), 10.0 + float(i % 3) * 4.0, col)
