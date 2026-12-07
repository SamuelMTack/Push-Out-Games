extends Control
## Main Menu, 10-Level Select screen, 30-Image Unlockable Gallery with Lightbox Viewer,
## and Settings modal. Reads branding, levels, and images from `GameState.pack`.

## Optional Inspector override: assign any custom Match3PackConfig `.tres` here
## to swap all branding, 10 levels, and 30 stage images from the editor.
@export var custom_pack: Match3PackConfig

const BRAND_LOGO_PATH := "res://assets/branding/PushOutGames Logo.png"

enum GalleryFilter {
	ALL = 0,
	UNLOCKED = 1,
	LOCKED = 2,
}

var _backdrop: _MenuBackdrop
var _home_view: CenterContainer
var _levels_view: MarginContainer
var _gallery_view: MarginContainer
var _settings_overlay: ColorRect
var _lightbox_overlay: ColorRect

# Home view widgets
var _title_label: Label
var _subtitle_label: Label
var _home_levels_pill: Label
var _home_gallery_pill: Label
var _home_progress_bar: ProgressBar
var _play_button: Button
var _gallery_home_btn: Button
var _preview_tex_rect: TextureRect
var _preview_veil: ColorRect
var _preview_veil_lbl: Label
var _preview_caption: Label
var _preview_sub: Label
var _preview_stage_lbl: Label
var _featured_info: Dictionary = {"level": 0, "stage": 0, "unlocked": false}

# Level Select widgets
var _levels_stats_label: Label
var _levels_gallery_btn: Button
var _levels_sound_btn: Button
var _levels_grid: GridContainer

# Gallery widgets
var _gallery_count_label: Label
var _gallery_progress_bar: ProgressBar
var _gallery_sound_btn: Button
var _filter_all_btn: Button
var _filter_unlocked_btn: Button
var _filter_locked_btn: Button
var _level_filter_option: OptionButton
var _gallery_sections_box: VBoxContainer
var _gallery_filter: int = GalleryFilter.ALL
var _gallery_level_filter: int = -1 # -1 = All 10 levels

# Lightbox state
var _lightbox_entries: Array[Dictionary] = [] # {"level": int, "stage": int}
var _lightbox_cursor: int = 0
var _lightbox_fill_mode: bool = false
var _lightbox_tex: TextureRect
var _lightbox_title: Label
var _lightbox_meta: Label
var _lightbox_caption: Label
var _lightbox_fit_btn: Button
var _lightbox_prev_btn: Button
var _lightbox_next_btn: Button

# Settings widgets
var _sound_toggle_btn: Button
var _mode_toggle_btn: Button
var _hint_toggle_btn: Button
var _unlock_toggle_btn: Button
var _reset_btn: Button
var _reset_armed: bool = false


func _ready() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if custom_pack != null and GameState.pack != custom_pack:
		GameState.set_pack(custom_pack)

	_build_ui()
	_populate_level_filter_dropdown()
	_refresh_all()

	var target_tab: int = GameState.pending_menu_tab
	var target_gal_lv: int = GameState.pending_gallery_level
	GameState.pending_menu_tab = GameState.MenuTab.HOME
	GameState.pending_gallery_level = -1

	match target_tab:
		GameState.MenuTab.LEVELS:
			_show_view(GameState.MenuTab.LEVELS, false)
		GameState.MenuTab.GALLERY:
			if target_gal_lv >= 0 and target_gal_lv < GameState.get_level_count():
				_gallery_level_filter = target_gal_lv
				_level_filter_option.select(target_gal_lv + 1)
				_rebuild_gallery()
			_show_view(GameState.MenuTab.GALLERY, false)
		_:
			_show_view(GameState.MenuTab.HOME, false)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		if _lightbox_overlay.visible:
			if key.keycode == KEY_ESCAPE:
				_close_lightbox()
				get_viewport().set_input_as_handled()
			elif key.keycode == KEY_LEFT:
				_step_lightbox(-1)
				get_viewport().set_input_as_handled()
			elif key.keycode == KEY_RIGHT:
				_step_lightbox(1)
				get_viewport().set_input_as_handled()
			return
		if key.keycode == KEY_ESCAPE:
			if _settings_overlay.visible:
				_close_settings()
				get_viewport().set_input_as_handled()
			elif _levels_view.visible or _gallery_view.visible:
				SfxPlayer.play_ui_click()
				_show_view(GameState.MenuTab.HOME, true)
				get_viewport().set_input_as_handled()


func _build_ui() -> void:
	_backdrop = _MenuBackdrop.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)

	_build_home_view()
	_build_levels_view()
	_build_gallery_view()
	_build_settings_overlay()
	_build_lightbox_overlay()


# ==============================================================================
# HOME VIEW (MAIN MENU)
# ==============================================================================
func _build_home_view() -> void:
	_home_view = CenterContainer.new()
	_home_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_home_view)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	_home_view.add_child(margin)

	var hero := PanelContainer.new()
	hero.custom_minimum_size = Vector2(1010, 540)
	hero.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#1D132E", 0.94), UiThemeFactory.BORDER_STRONG, 26, 2, 26, 42, 34
	))
	margin.add_child(hero)

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 40)
	hero.add_child(split)

	# --- Left column: Branding, title, stats, primary actions ---
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.25
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 14)
	split.add_child(left)

	var brand_row := HBoxContainer.new()
	brand_row.add_theme_constant_override("separation", 10)
	brand_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	left.add_child(brand_row)

	if ResourceLoader.exists(BRAND_LOGO_PATH):
		var logo_frame := PanelContainer.new()
		logo_frame.custom_minimum_size = Vector2(36, 36)
		logo_frame.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
			Color.WHITE, UiThemeFactory.ACCENT_ROSE, 10, 1, 0, 2, 2
		))
		var logo_tex := TextureRect.new()
		logo_tex.texture = ResourceLoader.load(BRAND_LOGO_PATH) as Texture2D
		logo_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo_frame.add_child(logo_tex)
		brand_row.add_child(logo_frame)

	var studio_lbl := Label.new()
	studio_lbl.text = "PUSHOUT GAMES  •  MATCH-3"
	studio_lbl.add_theme_font_size_override("font_size", 12)
	studio_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_ROSE_HOVER)
	brand_row.add_child(studio_lbl)

	_title_label = Label.new()
	_title_label.text = "Heartbloom Match"
	_title_label.add_theme_font_size_override("font_size", 46)
	_title_label.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	left.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.text = "10 Dates • 30 Unlockable Gallery Portraits"
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.add_theme_font_size_override("font_size", 16)
	_subtitle_label.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	left.add_child(_subtitle_label)

	# Decorative gem ribbon strip showing the actual glossy tokens!
	var gem_strip := HBoxContainer.new()
	gem_strip.add_theme_constant_override("separation", 8)
	left.add_child(gem_strip)
	for g in range(6):
		var gr := TextureRect.new()
		gr.custom_minimum_size = Vector2(26, 26)
		gr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		gr.texture = GemTextureFactory.get_texture(g)
		gem_strip.add_child(gr)

	# Progress card (Levels Cleared + Gallery Unlocked)
	var prog_panel := PanelContainer.new()
	prog_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#140C24"), UiThemeFactory.BORDER_SUBTLE, 14, 1, 0, 16, 12
	))
	left.add_child(prog_panel)

	var prog_col := VBoxContainer.new()
	prog_col.add_theme_constant_override("separation", 8)
	prog_panel.add_child(prog_col)

	var stat_row := HBoxContainer.new()
	stat_row.add_theme_constant_override("separation", 12)
	prog_col.add_child(stat_row)

	_home_levels_pill = Label.new()
	_home_levels_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_levels_pill.text = "Levels Cleared: 0 / 10"
	_home_levels_pill.add_theme_font_size_override("font_size", 13)
	_home_levels_pill.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	stat_row.add_child(_home_levels_pill)

	_home_gallery_pill = Label.new()
	_home_gallery_pill.text = "Gallery: 0 / 30 Portraits"
	_home_gallery_pill.add_theme_font_size_override("font_size", 13)
	_home_gallery_pill.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	stat_row.add_child(_home_gallery_pill)

	_home_progress_bar = ProgressBar.new()
	_home_progress_bar.min_value = 0.0
	_home_progress_bar.max_value = 30.0
	_home_progress_bar.value = 0.0
	_home_progress_bar.show_percentage = false
	_home_progress_bar.custom_minimum_size = Vector2(0, 10)
	_home_progress_bar.add_theme_stylebox_override("background", UiThemeFactory.make_progress_bg(6))
	_home_progress_bar.add_theme_stylebox_override("fill", UiThemeFactory.make_progress_fill(UiThemeFactory.ACCENT_ROSE, 5))
	prog_col.add_child(_home_progress_bar)

	# Primary Play CTA
	_play_button = Button.new()
	_play_button.text = "▶  Play Level 1 — Hana"
	_play_button.custom_minimum_size = Vector2(0, 54)
	UiThemeFactory.style_primary_button(_play_button, 14, 26, 13, 19, UiThemeFactory.ACCENT_ROSE)
	_play_button.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.start_level(GameState.get_next_uncompleted_level())
	)
	left.add_child(_play_button)

	# Secondary button row: Select Level + Gallery
	var btn_row_1 := HBoxContainer.new()
	btn_row_1.add_theme_constant_override("separation", 10)
	left.add_child(btn_row_1)

	var levels_btn := Button.new()
	levels_btn.text = "✦  Select Level (10)"
	levels_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	levels_btn.custom_minimum_size = Vector2(0, 44)
	UiThemeFactory.style_secondary_button(levels_btn, 12, 16, 10, 15)
	levels_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_show_view(GameState.MenuTab.LEVELS, true)
	)
	btn_row_1.add_child(levels_btn)

	_gallery_home_btn = Button.new()
	_gallery_home_btn.text = "♥  Gallery (0/30)"
	_gallery_home_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gallery_home_btn.custom_minimum_size = Vector2(0, 44)
	UiThemeFactory.style_gold_button(_gallery_home_btn, 12, 16, 10, 15)
	_gallery_home_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_show_view(GameState.MenuTab.GALLERY, true)
	)
	btn_row_1.add_child(_gallery_home_btn)

	# Utility row: Settings + Quit
	var btn_row_2 := HBoxContainer.new()
	btn_row_2.add_theme_constant_override("separation", 10)
	left.add_child(btn_row_2)

	var settings_btn := Button.new()
	settings_btn.text = "⚙  Settings"
	settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_btn.custom_minimum_size = Vector2(0, 40)
	UiThemeFactory.style_secondary_button(settings_btn, 12, 16, 8, 14)
	settings_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_open_settings()
	)
	btn_row_2.add_child(settings_btn)

	if not OS.has_feature("web"):
		var quit_btn := Button.new()
		quit_btn.text = "Quit"
		quit_btn.custom_minimum_size = Vector2(106, 40)
		UiThemeFactory.style_secondary_button(quit_btn, 12, 14, 8, 14)
		quit_btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			get_tree().quit()
		)
		btn_row_2.add_child(quit_btn)

	var tip := Label.new()
	tip.text = "Drag entire rows or columns to match 3+ • Hit 3 point goals per level to unlock every portrait"
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_size_override("font_size", 11)
	tip.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	left.add_child(tip)

	# --- Right column: Tall Featured Portrait Card ---
	var right_card := PanelContainer.new()
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_stretch_ratio = 0.85
	right_card.custom_minimum_size = Vector2(340, 0)
	right_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#130B22"), UiThemeFactory.ACCENT_ROSE.lightened(0.1), 20, 2, 16, 12, 12
	))
	split.add_child(right_card)

	var r_col := VBoxContainer.new()
	r_col.add_theme_constant_override("separation", 10)
	right_card.add_child(r_col)

	var preview_holder := Control.new()
	preview_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_holder.clip_contents = true
	r_col.add_child(preview_holder)

	_preview_tex_rect = TextureRect.new()
	_preview_tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preview_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_preview_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_holder.add_child(_preview_tex_rect)

	_preview_veil = ColorRect.new()
	_preview_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preview_veil.color = Color(0.08, 0.04, 0.16, 0.56)
	_preview_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_holder.add_child(_preview_veil)

	var v_center := CenterContainer.new()
	v_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_veil.add_child(v_center)

	var v_pill := PanelContainer.new()
	v_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#1E1233", 0.90), UiThemeFactory.ACCENT_GOLD, 14, 1, 10, 18, 12
	))
	v_center.add_child(v_pill)

	_preview_veil_lbl = Label.new()
	_preview_veil_lbl.text = "✦  30 Portraits\nto Unlock!"
	_preview_veil_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_veil_lbl.add_theme_font_size_override("font_size", 15)
	_preview_veil_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	v_pill.add_child(_preview_veil_lbl)

	var click_preview := Button.new()
	click_preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiThemeFactory.make_empty_button(click_preview)
	click_preview.tooltip_text = "Click to open in Gallery or play!"
	click_preview.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		if bool(_featured_info.get("unlocked", false)):
			_open_lightbox_for(int(_featured_info["level"]), int(_featured_info["stage"]))
		else:
			GameState.start_level(int(_featured_info.get("level", 0)))
	)
	preview_holder.add_child(click_preview)

	var cap_row := HBoxContainer.new()
	cap_row.add_theme_constant_override("separation", 8)
	r_col.add_child(cap_row)

	var cap_col := VBoxContainer.new()
	cap_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap_col.add_theme_constant_override("separation", 1)
	cap_row.add_child(cap_col)

	_preview_caption = Label.new()
	_preview_caption.text = "Up Next · Hana"
	_preview_caption.add_theme_font_size_override("font_size", 15)
	_preview_caption.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	cap_col.add_child(_preview_caption)

	_preview_sub = Label.new()
	_preview_sub.text = "Sakura Terrace"
	_preview_sub.add_theme_font_size_override("font_size", 12)
	_preview_sub.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	cap_col.add_child(_preview_sub)

	var badge_p := PanelContainer.new()
	badge_p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge_p.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#2D1C47"), UiThemeFactory.BORDER_STRONG, 99, 1, 0, 10, 4
	))
	cap_row.add_child(badge_p)

	_preview_stage_lbl = Label.new()
	_preview_stage_lbl.text = "Play ▶"
	_preview_stage_lbl.add_theme_font_size_override("font_size", 11)
	_preview_stage_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	badge_p.add_child(_preview_stage_lbl)


# ==============================================================================
# LEVEL SELECT VIEW (10 LEVELS)
# ==============================================================================
func _build_levels_view() -> void:
	_levels_view = MarginContainer.new()
	_levels_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_levels_view.add_theme_constant_override("margin_left", 28)
	_levels_view.add_theme_constant_override("margin_right", 28)
	_levels_view.add_theme_constant_override("margin_top", 18)
	_levels_view.add_theme_constant_override("margin_bottom", 18)
	_levels_view.visible = false
	add_child(_levels_view)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	_levels_view.add_child(col)

	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#1D132E", 0.94), UiThemeFactory.BORDER_SUBTLE, 16, 1, 10, 16, 10
	))
	col.add_child(top)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	top.add_child(row)

	var back_btn := Button.new()
	back_btn.text = "← Home"
	UiThemeFactory.style_secondary_button(back_btn, 10, 14, 7, 14)
	back_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_show_view(GameState.MenuTab.HOME, true)
	)
	row.add_child(back_btn)

	var heading := Label.new()
	heading.text = "Select Level"
	heading.add_theme_font_size_override("font_size", 22)
	heading.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	row.add_child(heading)

	_levels_stats_label = Label.new()
	_levels_stats_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_levels_stats_label.text = "0 / 10 Cleared  •  0 / 30 Portraits"
	_levels_stats_label.add_theme_font_size_override("font_size", 13)
	_levels_stats_label.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	row.add_child(_levels_stats_label)

	_levels_gallery_btn = Button.new()
	_levels_gallery_btn.text = "♥ Gallery (0/30)"
	UiThemeFactory.style_gold_button(_levels_gallery_btn, 10, 14, 7, 13)
	_levels_gallery_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_show_view(GameState.MenuTab.GALLERY, true)
	)
	row.add_child(_levels_gallery_btn)

	_levels_sound_btn = Button.new()
	_levels_sound_btn.custom_minimum_size = Vector2(42, 36)
	_levels_sound_btn.pressed.connect(_toggle_sound)
	row.add_child(_levels_sound_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)

	var grid_margin := MarginContainer.new()
	grid_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_margin.add_theme_constant_override("margin_left", 4)
	grid_margin.add_theme_constant_override("margin_right", 4)
	grid_margin.add_theme_constant_override("margin_top", 4)
	grid_margin.add_theme_constant_override("margin_bottom", 8)
	scroll.add_child(grid_margin)

	_levels_grid = GridContainer.new()
	_levels_grid.columns = 5
	_levels_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_levels_grid.add_theme_constant_override("h_separation", 14)
	_levels_grid.add_theme_constant_override("v_separation", 14)
	grid_margin.add_child(_levels_grid)


# ==============================================================================
# GALLERY VIEW (30 UNLOCKABLE IMAGES)
# ==============================================================================
func _build_gallery_view() -> void:
	_gallery_view = MarginContainer.new()
	_gallery_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gallery_view.add_theme_constant_override("margin_left", 28)
	_gallery_view.add_theme_constant_override("margin_right", 28)
	_gallery_view.add_theme_constant_override("margin_top", 18)
	_gallery_view.add_theme_constant_override("margin_bottom", 18)
	_gallery_view.visible = false
	add_child(_gallery_view)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	_gallery_view.add_child(col)

	# Header bar
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#1D132E", 0.94), UiThemeFactory.BORDER_SUBTLE, 16, 1, 10, 16, 10
	))
	col.add_child(top)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	top.add_child(row)

	var back_btn := Button.new()
	back_btn.text = "← Home"
	UiThemeFactory.style_secondary_button(back_btn, 10, 14, 7, 14)
	back_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_show_view(GameState.MenuTab.HOME, true)
	)
	row.add_child(back_btn)

	var heading := Label.new()
	heading.text = "Portrait Gallery"
	heading.add_theme_font_size_override("font_size", 22)
	heading.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	row.add_child(heading)

	var p_col := VBoxContainer.new()
	p_col.custom_minimum_size = Vector2(210, 0)
	p_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p_col.add_theme_constant_override("separation", 3)
	row.add_child(p_col)

	_gallery_count_label = Label.new()
	_gallery_count_label.text = "0 / 30 Unlocked (0%)"
	_gallery_count_label.add_theme_font_size_override("font_size", 12)
	_gallery_count_label.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	p_col.add_child(_gallery_count_label)

	_gallery_progress_bar = ProgressBar.new()
	_gallery_progress_bar.min_value = 0.0
	_gallery_progress_bar.max_value = 30.0
	_gallery_progress_bar.value = 0.0
	_gallery_progress_bar.show_percentage = false
	_gallery_progress_bar.custom_minimum_size = Vector2(0, 8)
	_gallery_progress_bar.add_theme_stylebox_override("background", UiThemeFactory.make_progress_bg(4))
	_gallery_progress_bar.add_theme_stylebox_override("fill", UiThemeFactory.make_progress_fill(UiThemeFactory.ACCENT_GOLD, 3))
	p_col.add_child(_gallery_progress_bar)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)

	var play_lv_btn := Button.new()
	play_lv_btn.text = "Select Level ▶"
	UiThemeFactory.style_primary_button(play_lv_btn, 10, 14, 7, 13, UiThemeFactory.ACCENT_ROSE)
	play_lv_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_show_view(GameState.MenuTab.LEVELS, true)
	)
	row.add_child(play_lv_btn)

	_gallery_sound_btn = Button.new()
	_gallery_sound_btn.custom_minimum_size = Vector2(42, 36)
	_gallery_sound_btn.pressed.connect(_toggle_sound)
	row.add_child(_gallery_sound_btn)

	# Filter strip
	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 8)
	col.add_child(filter_row)

	_filter_all_btn = Button.new()
	_filter_all_btn.text = "All"
	_filter_all_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_gallery_filter = GalleryFilter.ALL
		_rebuild_gallery()
	)
	filter_row.add_child(_filter_all_btn)

	_filter_unlocked_btn = Button.new()
	_filter_unlocked_btn.text = "Unlocked"
	_filter_unlocked_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_gallery_filter = GalleryFilter.UNLOCKED
		_rebuild_gallery()
	)
	filter_row.add_child(_filter_unlocked_btn)

	_filter_locked_btn = Button.new()
	_filter_locked_btn.text = "Locked"
	_filter_locked_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_gallery_filter = GalleryFilter.LOCKED
		_rebuild_gallery()
	)
	filter_row.add_child(_filter_locked_btn)

	var f_sp := Control.new()
	f_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_row.add_child(f_sp)

	var lv_lbl := Label.new()
	lv_lbl.text = "Level:"
	lv_lbl.add_theme_font_size_override("font_size", 13)
	lv_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	filter_row.add_child(lv_lbl)

	_level_filter_option = OptionButton.new()
	_level_filter_option.custom_minimum_size = Vector2(215, 34)
	UiThemeFactory.style_secondary_button(_level_filter_option, 10, 12, 6, 13)
	_level_filter_option.item_selected.connect(func(idx: int) -> void:
		SfxPlayer.play_ui_click()
		_gallery_level_filter = idx - 1
		_rebuild_gallery()
	)
	filter_row.add_child(_level_filter_option)

	# Scrollable grouped sections
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)

	var sm := MarginContainer.new()
	sm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sm.add_theme_constant_override("margin_left", 2)
	sm.add_theme_constant_override("margin_right", 6)
	sm.add_theme_constant_override("margin_bottom", 14)
	scroll.add_child(sm)

	_gallery_sections_box = VBoxContainer.new()
	_gallery_sections_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gallery_sections_box.add_theme_constant_override("separation", 16)
	sm.add_child(_gallery_sections_box)


# ==============================================================================
# SETTINGS MODAL
# ==============================================================================
func _build_settings_overlay() -> void:
	_settings_overlay = ColorRect.new()
	_settings_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.color = Color(0.04, 0.02, 0.09, 0.76)
	_settings_overlay.visible = false
	add_child(_settings_overlay)

	var dismiss := Button.new()
	dismiss.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiThemeFactory.make_empty_button(dismiss)
	dismiss.pressed.connect(_close_settings)
	_settings_overlay.add_child(dismiss)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_settings_overlay.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(490, 0)
	card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_STRONG, 22, 2, 24, 30, 26
	))
	cc.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	card.add_child(col)

	var title := Label.new()
	title.text = "Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	col.add_child(title)

	_sound_toggle_btn = _add_setting_row(col, "Sound Effects", "Chimes, match cascades, and unlock fanfare")
	_sound_toggle_btn.pressed.connect(_toggle_sound)

	_mode_toggle_btn = _add_setting_row(col, "Move Style", "HuniePop row/col drag slide or classic swap")
	_mode_toggle_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.set_slide_mode_enabled(not GameState.slide_mode_enabled)
		_refresh_settings_buttons()
	)

	_hint_toggle_btn = _add_setting_row(col, "Auto Hints", "Gently highlight a valid move when idle")
	_hint_toggle_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.set_auto_hints_enabled(not GameState.auto_hints_enabled)
		_refresh_settings_buttons()
	)

	_unlock_toggle_btn = _add_setting_row(col, "Unlock All Levels", "Play any of the 10 levels in any order")
	_unlock_toggle_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.set_unlock_all_levels(not GameState.unlock_all_levels)
		_refresh_all()
	)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = UiThemeFactory.BORDER_SUBTLE
	col.add_child(sep)

	var reset_row := HBoxContainer.new()
	reset_row.add_theme_constant_override("separation", 12)
	col.add_child(reset_row)

	var r_txt := VBoxContainer.new()
	r_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var r_title := Label.new()
	r_title.text = "Reset Progress"
	r_title.add_theme_font_size_override("font_size", 14)
	r_title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	r_txt.add_child(r_title)
	var r_sub := Label.new()
	r_sub.text = "Clears unlocked gallery portraits & high scores"
	r_sub.add_theme_font_size_override("font_size", 11)
	r_sub.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	r_txt.add_child(r_sub)
	reset_row.add_child(r_txt)

	_reset_btn = Button.new()
	_reset_btn.custom_minimum_size = Vector2(150, 38)
	_reset_btn.text = "Reset Save"
	UiThemeFactory.style_danger_button(_reset_btn, 10, 14, 7, 13)
	_reset_btn.pressed.connect(_on_reset_pressed)
	reset_row.add_child(_reset_btn)

	var close_btn := Button.new()
	close_btn.text = "Done"
	close_btn.custom_minimum_size = Vector2(0, 44)
	UiThemeFactory.style_primary_button(close_btn, 12, 20, 10, 15, UiThemeFactory.ACCENT_ROSE)
	close_btn.pressed.connect(_close_settings)
	col.add_child(close_btn)


func _add_setting_row(parent: VBoxContainer, title_txt: String, sub_txt: String) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)

	var txt := VBoxContainer.new()
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt.add_theme_constant_override("separation", 1)
	row.add_child(txt)

	var t := Label.new()
	t.text = title_txt
	t.add_theme_font_size_override("font_size", 14)
	t.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	txt.add_child(t)

	var s := Label.new()
	s.text = sub_txt
	s.add_theme_font_size_override("font_size", 11)
	s.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	txt.add_child(s)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(150, 36)
	row.add_child(btn)
	return btn


# ==============================================================================
# LIGHTBOX VIEWER MODAL (FOR UNLOCKED GALLERY IMAGES)
# ==============================================================================
func _build_lightbox_overlay() -> void:
	_lightbox_overlay = ColorRect.new()
	_lightbox_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lightbox_overlay.color = Color(0.03, 0.01, 0.07, 0.92)
	_lightbox_overlay.visible = false
	add_child(_lightbox_overlay)

	var dismiss := Button.new()
	dismiss.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiThemeFactory.make_empty_button(dismiss)
	dismiss.pressed.connect(_close_lightbox)
	_lightbox_overlay.add_child(dismiss)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lightbox_overlay.add_child(margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(col)

	# Top bar
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#1C122D", 0.92), UiThemeFactory.BORDER_STRONG, 14, 1, 10, 16, 8
	))
	col.add_child(top)

	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 12)
	top.add_child(trow)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 1)
	trow.add_child(title_box)

	_lightbox_title = Label.new()
	_lightbox_title.add_theme_font_size_override("font_size", 17)
	_lightbox_title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	title_box.add_child(_lightbox_title)

	_lightbox_meta = Label.new()
	_lightbox_meta.add_theme_font_size_override("font_size", 12)
	_lightbox_meta.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	title_box.add_child(_lightbox_meta)

	_lightbox_fit_btn = Button.new()
	_lightbox_fit_btn.text = "Fit Screen"
	_lightbox_fit_btn.custom_minimum_size = Vector2(104, 34)
	UiThemeFactory.style_secondary_button(_lightbox_fit_btn, 10, 12, 6, 13)
	_lightbox_fit_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_lightbox_fill_mode = not _lightbox_fill_mode
		_apply_lightbox_stretch()
	)
	trow.add_child(_lightbox_fit_btn)

	var close_btn := Button.new()
	close_btn.text = "✕ Close"
	close_btn.custom_minimum_size = Vector2(88, 34)
	UiThemeFactory.style_secondary_button(close_btn, 10, 12, 6, 13)
	close_btn.pressed.connect(_close_lightbox)
	trow.add_child(close_btn)

	# Middle row: Prev button | Framed Portrait | Next button
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 16)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(mid)

	_lightbox_prev_btn = Button.new()
	_lightbox_prev_btn.text = "‹"
	_lightbox_prev_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_lightbox_prev_btn.custom_minimum_size = Vector2(54, 86)
	UiThemeFactory.style_secondary_button(_lightbox_prev_btn, 14, 12, 12, 32)
	_lightbox_prev_btn.pressed.connect(func() -> void:
		_step_lightbox(-1)
	)
	mid.add_child(_lightbox_prev_btn)

	var img_frame := Control.new()
	img_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	img_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	img_frame.clip_contents = true
	img_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(img_frame)

	_lightbox_tex = TextureRect.new()
	_lightbox_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lightbox_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lightbox_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_lightbox_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	img_frame.add_child(_lightbox_tex)

	_lightbox_next_btn = Button.new()
	_lightbox_next_btn.text = "›"
	_lightbox_next_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_lightbox_next_btn.custom_minimum_size = Vector2(54, 86)
	UiThemeFactory.style_secondary_button(_lightbox_next_btn, 14, 12, 12, 32)
	_lightbox_next_btn.pressed.connect(func() -> void:
		_step_lightbox(1)
	)
	mid.add_child(_lightbox_next_btn)

	# Bottom caption bar
	_lightbox_caption = Label.new()
	_lightbox_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lightbox_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lightbox_caption.add_theme_font_size_override("font_size", 14)
	_lightbox_caption.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	col.add_child(_lightbox_caption)


# ==============================================================================
# VIEW REFRESH & STATE HELPERS
# ==============================================================================
func _show_view(tab: int, animate: bool) -> void:
	_home_view.visible = (tab == GameState.MenuTab.HOME)
	_levels_view.visible = (tab == GameState.MenuTab.LEVELS)
	_gallery_view.visible = (tab == GameState.MenuTab.GALLERY)

	var target: Control = _home_view
	if tab == GameState.MenuTab.LEVELS:
		target = _levels_view
		_rebuild_levels_grid()
	elif tab == GameState.MenuTab.GALLERY:
		target = _gallery_view
		_rebuild_gallery()
	else:
		_refresh_home()

	if animate:
		target.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(target, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _populate_level_filter_dropdown() -> void:
	_level_filter_option.clear()
	_level_filter_option.add_item("All %d Levels" % GameState.get_level_count())
	for lv in range(GameState.get_level_count()):
		var data: Match3LevelData = GameState.get_level_data(lv)
		_level_filter_option.add_item("Lv %d — %s" % [lv + 1, data.level_title])
	_level_filter_option.select(0)


func _refresh_all() -> void:
	_refresh_home()
	_rebuild_levels_grid()
	_rebuild_gallery()
	_refresh_settings_buttons()
	_refresh_sound_buttons()


func _refresh_home() -> void:
	if GameState.pack != null:
		_title_label.text = GameState.pack.game_title
		_subtitle_label.text = GameState.pack.game_subtitle

	var total_lv: int = GameState.get_level_count()
	var cleared_lv: int = GameState.get_cleared_level_count()
	var total_img: int = GameState.get_total_image_count()
	var unlocked_img: int = GameState.get_total_unlocked_images()

	_home_levels_pill.text = "Levels Cleared: %d / %d" % [cleared_lv, total_lv]
	_home_gallery_pill.text = "Gallery: %d / %d Portraits" % [unlocked_img, total_img]
	_home_progress_bar.max_value = float(maxi(1, total_img))
	_home_progress_bar.value = float(unlocked_img)
	_gallery_home_btn.text = "♥  Gallery (%d/%d)" % [unlocked_img, total_img]

	var next_lv: int = GameState.get_next_uncompleted_level()
	var next_data: Match3LevelData = GameState.get_level_data(next_lv)
	if cleared_lv >= total_lv:
		_play_button.text = "▶  Replay Level 1 — %s" % GameState.get_level_data(0).level_title
	elif unlocked_img > 0:
		_play_button.text = "▶  Continue: Lv %d — %s" % [next_lv + 1, next_data.level_title]
	else:
		_play_button.text = "▶  Play Level 1 — %s" % next_data.level_title

	_featured_info = GameState.get_featured_showcase()
	var f_lv: int = int(_featured_info["level"])
	var f_st: int = int(_featured_info["stage"])
	var f_unlocked: bool = bool(_featured_info["unlocked"])
	var f_data: Match3LevelData = GameState.get_level_data(f_lv)
	var romans := PackedStringArray(["I", "II", "III"])
	var roman: String = romans[clampi(f_st, 0, 2)]

	_preview_tex_rect.texture = GameState.get_stage_texture(f_lv, f_st)
	_preview_veil.visible = not f_unlocked
	if f_unlocked:
		_preview_caption.text = "Unlocked · %s" % f_data.level_title
		_preview_sub.text = "Level %d • Stage %s: %s" % [f_lv + 1, roman, f_data.get_stage_title(f_st)]
		_preview_stage_lbl.text = "View ★"
	else:
		_preview_caption.text = "Up Next · %s" % f_data.level_title
		_preview_sub.text = "Level %d • %s" % [f_lv + 1, f_data.subtitle]
		_preview_stage_lbl.text = "Play ▶"
		_preview_veil_lbl.text = "✦  %d Portraits\nto Unlock!\n\nHit %s pts to start" % [
			total_img, UiThemeFactory.format_points(f_data.get_stage_threshold(0))
		]


func _rebuild_levels_grid() -> void:
	for ch in _levels_grid.get_children():
		ch.queue_free()

	var total_lv: int = GameState.get_level_count()
	var cleared_lv: int = GameState.get_cleared_level_count()
	var total_img: int = GameState.get_total_image_count()
	var unlocked_img: int = GameState.get_total_unlocked_images()
	_levels_stats_label.text = "%d / %d Cleared  •  %d / %d Portraits" % [cleared_lv, total_lv, unlocked_img, total_img]
	_levels_gallery_btn.text = "♥ Gallery (%d/%d)" % [unlocked_img, total_img]

	for lv in range(total_lv):
		var data: Match3LevelData = GameState.get_level_data(lv)
		var playable: bool = GameState.is_level_playable(lv)
		var cleared: bool = GameState.is_level_cleared(lv)
		var hi_stage: int = GameState.get_highest_unlocked_stage(lv)
		var unlocked_cnt: int = GameState.get_level_unlocked_count(lv)
		var best_score: int = GameState.get_best_score(lv)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 282)
		var normal_border: Color = UiThemeFactory.ACCENT_GOLD if cleared else (data.accent_color.darkened(0.22) if playable else UiThemeFactory.BORDER_SUBTLE)
		var normal_sb: StyleBoxFlat = UiThemeFactory.make_panel(
			Color("#211635"), normal_border, 16, 2 if cleared else 1, 10, 10, 10
		)
		var hover_sb: StyleBoxFlat = UiThemeFactory.make_panel(
			Color("#2B1D46"), data.accent_color.lightened(0.25), 16, 2, 14, 10, 10
		)
		card.add_theme_stylebox_override("panel", normal_sb)
		_levels_grid.add_child(card)

		var c_col := VBoxContainer.new()
		c_col.add_theme_constant_override("separation", 7)
		card.add_child(c_col)

		# Portrait thumbnail
		var thumb_box := Control.new()
		thumb_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		thumb_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		thumb_box.clip_contents = true
		c_col.add_child(thumb_box)

		var tr := TextureRect.new()
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.texture = GameState.get_stage_texture(lv, maxi(0, hi_stage))
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not playable:
			tr.modulate = Color(0.18, 0.14, 0.25, 0.45)
		elif hi_stage < 0:
			tr.modulate = Color(0.55, 0.48, 0.68, 0.72)
		thumb_box.add_child(tr)

		# Top-left Level badge
		var lv_tag := PanelContainer.new()
		lv_tag.position = Vector2(6, 6)
		lv_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lv_tag.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
			Color("#140B24", 0.86), data.accent_color, 8, 1, 0, 8, 3
		))
		var lv_lbl := Label.new()
		lv_lbl.text = "LV %d" % (lv + 1)
		lv_lbl.add_theme_font_size_override("font_size", 11)
		lv_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		lv_tag.add_child(lv_lbl)
		thumb_box.add_child(lv_tag)

		# Top-right cleared / lock badge
		if cleared:
			var clr_tag := PanelContainer.new()
			clr_tag.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
			clr_tag.offset_left = -62
			clr_tag.offset_right = -6
			clr_tag.offset_top = 6
			clr_tag.offset_bottom = 28
			clr_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			clr_tag.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
				Color("#3A280A", 0.92), UiThemeFactory.ACCENT_GOLD, 8, 1, 0, 6, 2
			))
			var cl := Label.new()
			cl.text = "★ 3/3"
			cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cl.add_theme_font_size_override("font_size", 10)
			cl.add_theme_color_override("font_color", Color("#FFF3C2"))
			clr_tag.add_child(cl)
			thumb_box.add_child(clr_tag)
		elif not playable:
			var lock_c := CenterContainer.new()
			lock_c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			lock_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var l_lbl := Label.new()
			l_lbl.text = "🔒\nClear Lv %d" % lv
			l_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l_lbl.add_theme_font_size_override("font_size", 12)
			l_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
			lock_c.add_child(l_lbl)
			thumb_box.add_child(lock_c)

		# Clickable overlay over entire card thumbnail
		var btn := Button.new()
		btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		UiThemeFactory.make_empty_button(btn)
		btn.disabled = not playable
		btn.tooltip_text = ("Play Level %d — %s" % [lv + 1, data.level_title]) if playable else ("Clear Level %d to unlock" % lv)
		var lv_copy: int = lv
		btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			GameState.start_level(lv_copy)
		)
		if playable:
			btn.mouse_entered.connect(func() -> void:
				card.add_theme_stylebox_override("panel", hover_sb)
			)
			btn.mouse_exited.connect(func() -> void:
				card.add_theme_stylebox_override("panel", normal_sb)
			)
		thumb_box.add_child(btn)

		# Title + favorite gem row
		var info_row := HBoxContainer.new()
		info_row.add_theme_constant_override("separation", 6)
		c_col.add_child(info_row)

		var t_col := VBoxContainer.new()
		t_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_col.add_theme_constant_override("separation", 0)
		info_row.add_child(t_col)

		var name_l := Label.new()
		name_l.text = data.level_title
		name_l.add_theme_font_size_override("font_size", 15)
		name_l.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		t_col.add_child(name_l)

		var sub_l := Label.new()
		sub_l.text = data.subtitle
		sub_l.clip_text = true
		sub_l.add_theme_font_size_override("font_size", 11)
		sub_l.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
		t_col.add_child(sub_l)

		var fav_icon := TextureRect.new()
		fav_icon.custom_minimum_size = Vector2(24, 24)
		fav_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fav_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fav_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fav_icon.texture = GemTextureFactory.get_texture(data.get_favorite_gem_index())
		fav_icon.tooltip_text = "Favorite Gem: %s (+50%%)" % GemTextureFactory.get_gem_name(data.get_favorite_gem_index())
		info_row.add_child(fav_icon)

		# Bottom meta: 3 stage hearts + Best score
		var foot := HBoxContainer.new()
		foot.add_theme_constant_override("separation", 4)
		c_col.add_child(foot)

		var pips_str: String = ""
		for s in range(3):
			pips_str += "♥ " if GameState.is_image_unlocked(lv, s) else "♡ "
		var pips_l := Label.new()
		pips_l.text = "%s(%d/3)" % [pips_str, unlocked_cnt]
		pips_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pips_l.add_theme_font_size_override("font_size", 11)
		pips_l.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER if unlocked_cnt == 3 else (data.accent_color.lightened(0.3) if unlocked_cnt > 0 else UiThemeFactory.TEXT_MUTED))
		foot.add_child(pips_l)

		var sc_l := Label.new()
		sc_l.text = ("Best %s" % UiThemeFactory.format_points(best_score)) if best_score > 0 else ("Goal %s" % UiThemeFactory.format_points(data.get_stage_threshold(2)))
		sc_l.add_theme_font_size_override("font_size", 11)
		sc_l.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY if best_score > 0 else UiThemeFactory.TEXT_MUTED)
		foot.add_child(sc_l)


func _rebuild_gallery() -> void:
	for ch in _gallery_sections_box.get_children():
		ch.queue_free()

	var total_img: int = GameState.get_total_image_count()
	var unlocked_img: int = GameState.get_total_unlocked_images()
	var locked_img: int = maxi(0, total_img - unlocked_img)
	var pct: int = int(round((float(unlocked_img) / float(maxi(1, total_img))) * 100.0))

	_gallery_count_label.text = "%d / %d Unlocked (%d%%)" % [unlocked_img, total_img, pct]
	_gallery_progress_bar.max_value = float(maxi(1, total_img))
	_gallery_progress_bar.value = float(unlocked_img)

	_filter_all_btn.text = "All (%d)" % total_img
	_filter_unlocked_btn.text = "Unlocked (%d)" % unlocked_img
	_filter_locked_btn.text = "Locked (%d)" % locked_img
	UiThemeFactory.style_secondary_button(_filter_all_btn, 10, 14, 6, 13, _gallery_filter == GalleryFilter.ALL, UiThemeFactory.ACCENT_ROSE)
	UiThemeFactory.style_secondary_button(_filter_unlocked_btn, 10, 14, 6, 13, _gallery_filter == GalleryFilter.UNLOCKED, UiThemeFactory.ACCENT_GOLD)
	UiThemeFactory.style_secondary_button(_filter_locked_btn, 10, 14, 6, 13, _gallery_filter == GalleryFilter.LOCKED, UiThemeFactory.ACCENT_CYAN)

	var crop: bool = GameState.pack.portrait_crop_to_fill if GameState.pack != null else false
	var romans: PackedStringArray = ["I", "II", "III"]
	var shown_cards: int = 0

	for lv in range(GameState.get_level_count()):
		if _gallery_level_filter >= 0 and lv != _gallery_level_filter:
			continue

		var visible_stages: Array[int] = []
		for s in range(3):
			var is_un: bool = GameState.is_image_unlocked(lv, s)
			if _gallery_filter == GalleryFilter.UNLOCKED and not is_un:
				continue
			if _gallery_filter == GalleryFilter.LOCKED and is_un:
				continue
			visible_stages.append(s)

		if visible_stages.is_empty():
			continue

		var data: Match3LevelData = GameState.get_level_data(lv)
		var lv_unlocked: int = GameState.get_level_unlocked_count(lv)
		var sec_panel := PanelContainer.new()
		sec_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sec_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
			Color("#1D132E", 0.90), data.accent_color.darkened(0.35), 18, 1, 10, 18, 14
		))
		_gallery_sections_box.add_child(sec_panel)

		var sec_col := VBoxContainer.new()
		sec_col.add_theme_constant_override("separation", 12)
		sec_panel.add_child(sec_col)

		# Section Header
		var sh := HBoxContainer.new()
		sh.add_theme_constant_override("separation", 10)
		sec_col.add_child(sh)

		var lv_badge := PanelContainer.new()
		lv_badge.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
			data.accent_color.darkened(0.55), data.accent_color, 99, 1, 0, 11, 4
		))
		var lb_t := Label.new()
		lb_t.text = "LEVEL %d" % (lv + 1)
		lb_t.add_theme_font_size_override("font_size", 11)
		lb_t.add_theme_color_override("font_color", Color("#FFFFFF"))
		lv_badge.add_child(lb_t)
		sh.add_child(lv_badge)

		var sh_title := Label.new()
		sh_title.text = "%s  •  %s" % [data.level_title, data.subtitle]
		sh_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sh_title.add_theme_font_size_override("font_size", 17)
		sh_title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		sh.add_child(sh_title)

		var cnt_lbl := Label.new()
		cnt_lbl.text = "%d / 3 Unlocked" % lv_unlocked
		cnt_lbl.add_theme_font_size_override("font_size", 12)
		cnt_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER if lv_unlocked == 3 else UiThemeFactory.TEXT_MUTED)
		sh.add_child(cnt_lbl)

		if GameState.is_level_playable(lv):
			var play_b := Button.new()
			play_b.text = "Play Lv %d ▶" % (lv + 1)
			UiThemeFactory.style_secondary_button(play_b, 9, 12, 4, 12, false, data.accent_color)
			var lv_copy: int = lv
			play_b.pressed.connect(func() -> void:
				SfxPlayer.play_ui_click()
				GameState.start_level(lv_copy)
			)
			sh.add_child(play_b)

		# 3 Portrait cards row (always 3-col grid so single/pair filtered cards keep great proportions!)
		var row_grid := GridContainer.new()
		row_grid.columns = 3
		row_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_grid.add_theme_constant_override("h_separation", 14)
		row_grid.add_theme_constant_override("v_separation", 14)
		sec_col.add_child(row_grid)

		for s in visible_stages:
			shown_cards += 1
			var is_un: bool = GameState.is_image_unlocked(lv, s)
			var req_pts: int = data.get_stage_threshold(s)

			var gcard := PanelContainer.new()
			gcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			gcard.custom_minimum_size = Vector2(0, 355)
			var g_norm: StyleBoxFlat = UiThemeFactory.make_panel(
				Color("#130B22"),
				(UiThemeFactory.ACCENT_GOLD if s == 2 else data.accent_color) if is_un else UiThemeFactory.BORDER_SUBTLE,
				15, 2 if is_un else 1, 8, 8, 8
			)
			var g_hov: StyleBoxFlat = UiThemeFactory.make_panel(
				Color("#1C1030"),
				Color("#FFE6A3") if s == 2 else data.accent_color.lightened(0.35),
				15, 2, 14, 8, 8
			)
			gcard.add_theme_stylebox_override("panel", g_norm)
			row_grid.add_child(gcard)

			var gc_col := VBoxContainer.new()
			gc_col.add_theme_constant_override("separation", 6)
			gcard.add_child(gc_col)

			var holder := Control.new()
			holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
			holder.clip_contents = true
			gc_col.add_child(holder)

			var bg_fill := ColorRect.new()
			bg_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			bg_fill.color = data.accent_color.darkened(0.82)
			bg_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(bg_fill)

			var tr := TextureRect.new()
			tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if crop else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.texture = GameState.get_stage_texture(lv, s)
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if not is_un:
				tr.modulate = Color(0.11, 0.08, 0.18, 0.28)
			holder.add_child(tr)

			if not is_un:
				var veil := ColorRect.new()
				veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				veil.color = Color(0.06, 0.03, 0.12, 0.72)
				veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
				holder.add_child(veil)

				var lc := CenterContainer.new()
				lc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				lc.mouse_filter = Control.MOUSE_FILTER_IGNORE
				holder.add_child(lc)

				var l_box := VBoxContainer.new()
				l_box.alignment = BoxContainer.ALIGNMENT_CENTER
				l_box.add_theme_constant_override("separation", 5)
				l_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
				lc.add_child(l_box)

				var li := Label.new()
				li.text = "🔒"
				li.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				li.add_theme_font_size_override("font_size", 28)
				l_box.add_child(li)

				var lt := Label.new()
				lt.text = "Reach %s pts" % UiThemeFactory.format_points(req_pts)
				lt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				lt.add_theme_font_size_override("font_size", 15)
				lt.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
				l_box.add_child(lt)

				var ls := Label.new()
				ls.text = "in Level %d to unlock" % (lv + 1)
				ls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				ls.add_theme_font_size_override("font_size", 11)
				ls.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
				l_box.add_child(ls)

			var click := Button.new()
			click.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			UiThemeFactory.make_empty_button(click)
			var lv_c: int = lv
			var st_c: int = s
			if is_un:
				click.tooltip_text = "Click to inspect full size"
				click.pressed.connect(func() -> void:
					SfxPlayer.play_ui_click()
					_open_lightbox_for(lv_c, st_c)
				)
				click.mouse_entered.connect(func() -> void:
					gcard.add_theme_stylebox_override("panel", g_hov)
				)
				click.mouse_exited.connect(func() -> void:
					gcard.add_theme_stylebox_override("panel", g_norm)
				)
			elif GameState.is_level_playable(lv):
				click.tooltip_text = "Click to play Level %d and unlock this portrait" % (lv + 1)
				click.pressed.connect(func() -> void:
					SfxPlayer.play_ui_click()
					GameState.start_level(lv_c)
				)
			else:
				click.disabled = true
			holder.add_child(click)

			# Card footer
			var f_row := HBoxContainer.new()
			gc_col.add_child(f_row)

			var fl := Label.new()
			fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fl.text = ("Stage %s · %s" % [romans[s], data.get_stage_title(s)]) if is_un else ("Stage %s · Locked" % romans[s])
			fl.clip_text = true
			fl.add_theme_font_size_override("font_size", 12)
			fl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY if is_un else UiThemeFactory.TEXT_MUTED)
			f_row.add_child(fl)

			var fr := Label.new()
			fr.text = "%s pts" % UiThemeFactory.format_points(req_pts)
			fr.add_theme_font_size_override("font_size", 11)
			fr.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER if is_un else UiThemeFactory.TEXT_MUTED)
			f_row.add_child(fr)

	if shown_cards == 0:
		var empty_panel := PanelContainer.new()
		empty_panel.custom_minimum_size = Vector2(0, 260)
		empty_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
			Color("#1D132E", 0.88), UiThemeFactory.BORDER_SUBTLE, 18, 1, 8, 28, 28
		))
		_gallery_sections_box.add_child(empty_panel)

		var ec := VBoxContainer.new()
		ec.alignment = BoxContainer.ALIGNMENT_CENTER
		ec.add_theme_constant_override("separation", 12)
		empty_panel.add_child(ec)

		var et := Label.new()
		et.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		et.add_theme_font_size_override("font_size", 20)
		et.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		var es := Label.new()
		es.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		es.add_theme_font_size_override("font_size", 13)
		es.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)

		if _gallery_filter == GalleryFilter.UNLOCKED:
			et.text = "No Unlocked Portraits Here Yet"
			es.text = "Play any level and hit its 3 point thresholds to fill your Gallery!"
		else:
			et.text = "★ Every Portrait Unlocked!"
			es.text = "Amazing work—you've completed every portrait in this selection."
		ec.add_child(et)
		ec.add_child(es)

		var go_btn := Button.new()
		go_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		go_btn.custom_minimum_size = Vector2(190, 42)
		if _gallery_filter == GalleryFilter.UNLOCKED:
			var target_lv: int = _gallery_level_filter if _gallery_level_filter >= 0 else GameState.get_next_uncompleted_level()
			go_btn.text = "▶  Play Level %d" % (target_lv + 1)
			UiThemeFactory.style_primary_button(go_btn, 12, 18, 9, 14, UiThemeFactory.ACCENT_ROSE)
			go_btn.pressed.connect(func() -> void:
				SfxPlayer.play_ui_click()
				GameState.start_level(target_lv)
			)
		else:
			go_btn.text = "Show All Portraits"
			UiThemeFactory.style_gold_button(go_btn, 12, 18, 9, 14)
			go_btn.pressed.connect(func() -> void:
				SfxPlayer.play_ui_click()
				_gallery_filter = GalleryFilter.ALL
				_rebuild_gallery()
			)
		ec.add_child(go_btn)


func _open_lightbox_for(level_idx: int, stage_idx: int) -> void:
	_lightbox_entries.clear()
	_lightbox_cursor = 0
	for lv in range(GameState.get_level_count()):
		for s in range(3):
			if GameState.is_image_unlocked(lv, s):
				if lv == level_idx and s == stage_idx:
					_lightbox_cursor = _lightbox_entries.size()
				_lightbox_entries.append({"level": lv, "stage": s})
	if _lightbox_entries.is_empty():
		return
	_lightbox_fill_mode = false
	_apply_lightbox_stretch()
	_refresh_lightbox_content()
	_lightbox_overlay.visible = true
	_lightbox_overlay.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_lightbox_overlay, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _step_lightbox(delta_step: int) -> void:
	if _lightbox_entries.size() <= 1:
		return
	SfxPlayer.play_ui_click()
	_lightbox_cursor = posmod(_lightbox_cursor + delta_step, _lightbox_entries.size())
	_refresh_lightbox_content()


func _refresh_lightbox_content() -> void:
	var entry: Dictionary = _lightbox_entries[_lightbox_cursor]
	var lv: int = int(entry["level"])
	var st: int = int(entry["stage"])
	var data: Match3LevelData = GameState.get_level_data(lv)
	var romans_lb := PackedStringArray(["I", "II", "III"])
	var roman: String = romans_lb[clampi(st, 0, 2)]

	_lightbox_tex.texture = GameState.get_stage_texture(lv, st)
	_lightbox_title.text = "Level %d — %s  •  Stage %s: %s" % [
		lv + 1, data.level_title, roman, data.get_stage_title(st)
	]
	_lightbox_meta.text = "Unlocked at %s pts   •   Portrait %d of %d" % [
		UiThemeFactory.format_points(data.get_stage_threshold(st)),
		_lightbox_cursor + 1,
		_lightbox_entries.size(),
	]
	var cap: String = data.get_stage_caption(st)
	_lightbox_caption.text = ("“%s”" % cap) if not cap.is_empty() else data.subtitle
	var multi: bool = _lightbox_entries.size() > 1
	_lightbox_prev_btn.visible = multi
	_lightbox_next_btn.visible = multi


func _apply_lightbox_stretch() -> void:
	_lightbox_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if _lightbox_fill_mode else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_lightbox_fit_btn.text = "Fill Frame" if _lightbox_fill_mode else "Fit Screen"


func _close_lightbox() -> void:
	SfxPlayer.play_ui_click()
	_lightbox_overlay.visible = false


func _open_settings() -> void:
	_reset_armed = false
	_reset_btn.text = "Reset Save"
	_refresh_settings_buttons()
	_settings_overlay.visible = true


func _close_settings() -> void:
	SfxPlayer.play_ui_click()
	_reset_armed = false
	_reset_btn.text = "Reset Save"
	_settings_overlay.visible = false


func _toggle_sound() -> void:
	GameState.set_sound_enabled(not GameState.sound_enabled)
	_refresh_sound_buttons()
	_refresh_settings_buttons()
	if GameState.sound_enabled:
		SfxPlayer.play_ui_click()


func _refresh_sound_buttons() -> void:
	var icon: String = "🔊" if GameState.sound_enabled else "🔇"
	if _levels_sound_btn != null:
		_levels_sound_btn.text = icon
		UiThemeFactory.style_secondary_button(_levels_sound_btn, 10, 8, 6, 15, GameState.sound_enabled)
	if _gallery_sound_btn != null:
		_gallery_sound_btn.text = icon
		UiThemeFactory.style_secondary_button(_gallery_sound_btn, 10, 8, 6, 15, GameState.sound_enabled)


func _refresh_settings_buttons() -> void:
	if _sound_toggle_btn == null:
		return
	_sound_toggle_btn.text = "On" if GameState.sound_enabled else "Off"
	UiThemeFactory.style_secondary_button(_sound_toggle_btn, 10, 12, 6, 13, GameState.sound_enabled, UiThemeFactory.ACCENT_EMERALD)

	_mode_toggle_btn.text = "Slide (HuniePop)" if GameState.slide_mode_enabled else "Classic Swap"
	UiThemeFactory.style_secondary_button(_mode_toggle_btn, 10, 10, 6, 12, GameState.slide_mode_enabled, UiThemeFactory.ACCENT_ROSE)

	_hint_toggle_btn.text = "On" if GameState.auto_hints_enabled else "Off"
	UiThemeFactory.style_secondary_button(_hint_toggle_btn, 10, 12, 6, 13, GameState.auto_hints_enabled, UiThemeFactory.ACCENT_GOLD)

	_unlock_toggle_btn.text = "All Open" if GameState.unlock_all_levels else "Sequential"
	UiThemeFactory.style_secondary_button(_unlock_toggle_btn, 10, 12, 6, 13, GameState.unlock_all_levels, UiThemeFactory.ACCENT_CYAN)


func _on_reset_pressed() -> void:
	if not _reset_armed:
		SfxPlayer.play_ui_click()
		_reset_armed = true
		_reset_btn.text = "Click to Confirm!"
		return
	SfxPlayer.play_invalid()
	_reset_armed = false
	_reset_btn.text = "Cleared!"
	GameState.reset_progress()
	_refresh_all()


class _MenuBackdrop extends Control:
	var _time: float = 0.0
	var _items: Array[Dictionary] = []

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 777
		var cols: Array[Color] = [
			Color("#FF5C97"),
			Color("#F7C254"),
			Color("#9D6BFF"),
			Color("#52E5F2"),
		]
		for i in range(28):
			_items.append({
				"x": rng.randf(),
				"y": rng.randf(),
				"sz": rng.randf_range(8.0, 26.0),
				"spd": rng.randf_range(0.010, 0.030),
				"phase": rng.randf_range(0.0, TAU),
				"kind": i % 3, # 0 = heart, 1 = diamond sparkle, 2 = soft bokeh
				"col": cols[i % cols.size()],
				"a": rng.randf_range(0.05, 0.16),
			})

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var poly := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
		var cols := PackedColorArray([
			Color("#110A1E"),
			Color("#1D1030"),
			Color("#2C153A"),
			Color("#180C26"),
		])
		draw_polygon(poly, cols)

		# Ambient warm corner glows
		draw_circle(Vector2(w * 0.16, h * 0.22), 290.0, Color(1.0, 0.36, 0.59, 0.07))
		draw_circle(Vector2(w * 0.84, h * 0.78), 320.0, Color(0.97, 0.76, 0.33, 0.06))

		for it in _items:
			var px: float = (float(it["x"]) + sin(_time * 0.45 + float(it["phase"])) * 0.025) * w
			var py: float = fposmod(float(it["y"]) - _time * float(it["spd"]), 1.12) * h - 30.0
			var sz: float = float(it["sz"])
			var c: Color = it["col"] as Color
			c.a = float(it["a"])
			var k: int = int(it["kind"])
			var pos := Vector2(px, py)
			if k == 0:
				var r: float = sz * 0.42
				draw_circle(pos + Vector2(-r * 0.75, -r * 0.3), r, c)
				draw_circle(pos + Vector2(r * 0.75, -r * 0.3), r, c)
				draw_colored_polygon(PackedVector2Array([
					pos + Vector2(-sz * 0.72, -r * 0.05),
					pos + Vector2(sz * 0.72, -r * 0.05),
					pos + Vector2(0.0, sz * 0.78),
				]), c)
			elif k == 1:
				var m: float = sz * 0.28
				draw_colored_polygon(PackedVector2Array([
					pos + Vector2(0, -sz), pos + Vector2(m, -m),
					pos + Vector2(sz, 0), pos + Vector2(m, m),
					pos + Vector2(0, sz), pos + Vector2(-m, m),
					pos + Vector2(-sz, 0), pos + Vector2(-m, -m),
				]), c)
			else:
				draw_circle(pos, sz * 2.1, Color(c.r, c.g, c.b, c.a * 0.55))
