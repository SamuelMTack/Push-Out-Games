extends Control
## Main Menu and 10-Level Select gallery.
## Reads branding and all 10 level images directly from `GameState.puzzle_pack`
## (`res://config/puzzle_pack.tres` by default).

## Optional Inspector override: assign any custom PuzzlePackConfig `.tres` here
## to swap out the entire game's images and branding from the scene editor.
@export var custom_puzzle_pack: PuzzlePackConfig

const BRAND_LOGO_PATH := "res://assets/branding/PushOutGames Logo.png"

var _backdrop: _MenuBackdrop
var _home_view: CenterContainer
var _levels_view: MarginContainer
var _settings_overlay: ColorRect

var _title_label: Label
var _subtitle_label: Label
var _home_progress_label: Label
var _home_progress_bar: ProgressBar
var _play_button: Button
var _levels_button: Button
var _preview_tex_rect: TextureRect
var _preview_caption: Label
var _preview_sub: Label

var _levels_progress_label: Label
var _levels_sound_btn: Button
var _levels_grid: GridContainer

var _sound_toggle_btn: Button
var _ghost_toggle_btn: Button
var _unlock_toggle_btn: Button
var _reset_btn: Button
var _reset_armed: bool = false


func _ready() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if custom_puzzle_pack != null and GameState.puzzle_pack != custom_puzzle_pack:
		GameState.set_puzzle_pack(custom_puzzle_pack)

	_build_ui()
	_refresh_all()

	if GameState.open_level_select_on_menu:
		GameState.open_level_select_on_menu = false
		_show_levels_view(false)
	else:
		_show_home_view(false)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
			if _settings_overlay.visible:
				_close_settings()
				get_viewport().set_input_as_handled()
			elif _levels_view.visible:
				SfxPlayer.play_ui_click()
				_show_home_view(true)
				get_viewport().set_input_as_handled()


func _build_ui() -> void:
	# Animated floating jigsaw silhouettes backdrop
	_backdrop = _MenuBackdrop.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)

	_build_home_view()
	_build_levels_view()
	_build_settings_overlay()


func _build_home_view() -> void:
	_home_view = CenterContainer.new()
	_home_view.name = "HomeView"
	_home_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_home_view)

	var outer_margin := MarginContainer.new()
	outer_margin.add_theme_constant_override("margin_left", 42)
	outer_margin.add_theme_constant_override("margin_right", 42)
	outer_margin.add_theme_constant_override("margin_top", 28)
	outer_margin.add_theme_constant_override("margin_bottom", 28)
	_home_view.add_child(outer_margin)

	var hero_panel := PanelContainer.new()
	hero_panel.custom_minimum_size = Vector2(980, 490)
	hero_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#181E2E", 0.94), UiThemeFactory.BORDER_SUBTLE, 24, 2, 24, 42, 36
	))
	outer_margin.add_child(hero_panel)

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 42)
	hero_panel.add_child(split)

	# --- Left column: branding, title, progress, CTA buttons ---
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.05
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 14)
	split.add_child(left)

	# Studio tag row
	var brand_row := HBoxContainer.new()
	brand_row.add_theme_constant_override("separation", 10)
	brand_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	left.add_child(brand_row)

	if ResourceLoader.exists(BRAND_LOGO_PATH):
		var logo_frame := PanelContainer.new()
		logo_frame.custom_minimum_size = Vector2(36, 36)
		logo_frame.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
			Color.WHITE, UiThemeFactory.ACCENT_GOLD, 10, 1, 0, 2, 2
		))
		var logo_rect := TextureRect.new()
		logo_rect.texture = load(BRAND_LOGO_PATH)
		logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo_rect.custom_minimum_size = Vector2(30, 30)
		logo_frame.add_child(logo_rect)
		brand_row.add_child(logo_frame)

	var badge_pill := PanelContainer.new()
	badge_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#2A241A"), Color("#F2A93B", 0.55), 99, 1, 0, 12, 4
	))
	var badge_lbl := Label.new()
	badge_lbl.text = "PUSH OUT GAMES"
	badge_lbl.add_theme_font_size_override("font_size", 11)
	badge_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	badge_pill.add_child(badge_lbl)
	brand_row.add_child(badge_pill)

	_title_label = Label.new()
	_title_label.text = "Jigsaw Puzzle"
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.add_theme_font_size_override("font_size", 50)
	_title_label.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	left.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.text = "Classic 10-Level Picture Puzzles"
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.add_theme_font_size_override("font_size", 18)
	_subtitle_label.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	left.add_child(_subtitle_label)

	var spacer_top := Control.new()
	spacer_top.custom_minimum_size = Vector2(0, 6)
	left.add_child(spacer_top)

	# Completion progress card
	var prog_box := PanelContainer.new()
	prog_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#121725"), UiThemeFactory.BORDER_SUBTLE, 12, 1, 0, 16, 11
	))
	left.add_child(prog_box)

	var prog_col := VBoxContainer.new()
	prog_col.add_theme_constant_override("separation", 6)
	prog_box.add_child(prog_col)

	_home_progress_label = Label.new()
	_home_progress_label.text = "0 / 10 Levels Complete"
	_home_progress_label.add_theme_font_size_override("font_size", 13)
	_home_progress_label.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	prog_col.add_child(_home_progress_label)

	_home_progress_bar = ProgressBar.new()
	_home_progress_bar.min_value = 0.0
	_home_progress_bar.max_value = 10.0
	_home_progress_bar.value = 0.0
	_home_progress_bar.show_percentage = false
	_home_progress_bar.custom_minimum_size = Vector2(0, 10)
	_home_progress_bar.add_theme_stylebox_override("background", UiThemeFactory.make_progress_bg(5))
	_home_progress_bar.add_theme_stylebox_override("fill", UiThemeFactory.make_progress_fill(UiThemeFactory.ACCENT_GOLD, 5))
	prog_col.add_child(_home_progress_bar)

	var spacer_mid := Control.new()
	spacer_mid.custom_minimum_size = Vector2(0, 8)
	left.add_child(spacer_mid)

	# Primary Play CTA
	_play_button = Button.new()
	_play_button.text = "Play Level 1"
	_play_button.custom_minimum_size = Vector2(0, 56)
	UiThemeFactory.style_primary_button(_play_button, 14, 28, 14, 21)
	_play_button.pressed.connect(_on_play_pressed)
	left.add_child(_play_button)

	# Secondary buttons row
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	left.add_child(btn_row)

	_levels_button = Button.new()
	_levels_button.text = "Select Level"
	_levels_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_levels_button.custom_minimum_size = Vector2(0, 44)
	UiThemeFactory.style_secondary_button(_levels_button, 12, 16, 10, 15)
	_levels_button.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_show_levels_view(true)
	)
	btn_row.add_child(_levels_button)

	var settings_btn := Button.new()
	settings_btn.text = "Settings"
	settings_btn.custom_minimum_size = Vector2(110, 44)
	UiThemeFactory.style_secondary_button(settings_btn, 12, 16, 10, 15)
	settings_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_open_settings()
	)
	btn_row.add_child(settings_btn)

	if not OS.has_feature("web"):
		var quit_btn := Button.new()
		quit_btn.text = "Quit"
		quit_btn.custom_minimum_size = Vector2(82, 44)
		UiThemeFactory.style_secondary_button(quit_btn, 12, 14, 10, 15)
		quit_btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			get_tree().quit()
		)
		btn_row.add_child(quit_btn)

	# --- Right column: interactive featured puzzle preview card ---
	var right_card := PanelContainer.new()
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_stretch_ratio = 1.15
	right_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#111624"), Color("#424F70"), 18, 2, 14, 14, 14
	))
	split.add_child(right_card)

	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 12)
	right_card.add_child(right_col)

	var preview_holder := Control.new()
	preview_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_holder.custom_minimum_size = Vector2(390, 290)
	preview_holder.clip_contents = true
	preview_holder.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	right_col.add_child(preview_holder)

	_preview_tex_rect = TextureRect.new()
	_preview_tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preview_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_preview_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_holder.add_child(_preview_tex_rect)

	var cutout_overlay := _JigsawPreviewOverlay.new()
	cutout_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cutout_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_holder.add_child(cutout_overlay)

	var preview_click := Button.new()
	preview_click.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview_click.flat = true
	var empty_preview := StyleBoxEmpty.new()
	preview_click.add_theme_stylebox_override("normal", empty_preview)
	preview_click.add_theme_stylebox_override("hover", empty_preview)
	preview_click.add_theme_stylebox_override("pressed", empty_preview)
	preview_click.add_theme_stylebox_override("focus", empty_preview)
	preview_click.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	preview_click.tooltip_text = "Click to play this puzzle"
	preview_click.pressed.connect(_on_play_pressed)
	preview_holder.add_child(preview_click)

	var cap_row := HBoxContainer.new()
	cap_row.add_theme_constant_override("separation", 8)
	right_col.add_child(cap_row)

	var cap_col := VBoxContainer.new()
	cap_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap_col.add_theme_constant_override("separation", 2)
	cap_row.add_child(cap_col)

	_preview_caption = Label.new()
	_preview_caption.text = "Up Next · Sunset Peaks"
	_preview_caption.add_theme_font_size_override("font_size", 16)
	_preview_caption.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	cap_col.add_child(_preview_caption)

	_preview_sub = Label.new()
	_preview_sub.text = "Level 1  •  2×2 Grid (4 pieces)"
	_preview_sub.add_theme_font_size_override("font_size", 13)
	_preview_sub.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	cap_col.add_child(_preview_sub)

	var hint_pill := PanelContainer.new()
	hint_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hint_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#242E47"), UiThemeFactory.BORDER_SUBTLE, 99, 1, 0, 12, 5
	))
	var hint_lbl := Label.new()
	hint_lbl.text = "Click to Play ▶"
	hint_lbl.add_theme_font_size_override("font_size", 12)
	hint_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	hint_pill.add_child(hint_lbl)
	cap_row.add_child(hint_pill)


func _build_levels_view() -> void:
	_levels_view = MarginContainer.new()
	_levels_view.name = "LevelSelectView"
	_levels_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_levels_view.add_theme_constant_override("margin_left", 34)
	_levels_view.add_theme_constant_override("margin_right", 34)
	_levels_view.add_theme_constant_override("margin_top", 24)
	_levels_view.add_theme_constant_override("margin_bottom", 24)
	_levels_view.visible = false
	add_child(_levels_view)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	_levels_view.add_child(vbox)

	# Header bar
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#181E2E", 0.94), UiThemeFactory.BORDER_SUBTLE, 16, 1, 10, 20, 12
	))
	vbox.add_child(header)

	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 14)
	header.add_child(hrow)

	var back_btn := Button.new()
	back_btn.text = "← Menu"
	back_btn.custom_minimum_size = Vector2(106, 40)
	UiThemeFactory.style_secondary_button(back_btn, 10, 14, 8, 15)
	back_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_show_home_view(true)
	)
	hrow.add_child(back_btn)

	var htitle := Label.new()
	htitle.text = "Select Level"
	htitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	htitle.add_theme_font_size_override("font_size", 26)
	htitle.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	hrow.add_child(htitle)

	var prog_pill := PanelContainer.new()
	prog_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prog_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#111624"), UiThemeFactory.BORDER_SUBTLE, 99, 1, 0, 14, 6
	))
	_levels_progress_label = Label.new()
	_levels_progress_label.text = "0 / 10 Solved"
	_levels_progress_label.add_theme_font_size_override("font_size", 14)
	_levels_progress_label.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	prog_pill.add_child(_levels_progress_label)
	hrow.add_child(prog_pill)

	_levels_sound_btn = Button.new()
	_levels_sound_btn.text = "Sound: On"
	_levels_sound_btn.custom_minimum_size = Vector2(112, 40)
	_levels_sound_btn.pressed.connect(func() -> void:
		GameState.set_sound_enabled(not GameState.sound_enabled)
		if GameState.sound_enabled:
			SfxPlayer.play_ui_click()
		_refresh_settings_labels()
	)
	hrow.add_child(_levels_sound_btn)

	var gear_btn := Button.new()
	gear_btn.text = "Settings"
	gear_btn.custom_minimum_size = Vector2(100, 40)
	UiThemeFactory.style_secondary_button(gear_btn, 10, 14, 8, 14)
	gear_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_open_settings()
	)
	hrow.add_child(gear_btn)

	# Scrollable 5x2 level gallery
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var center_wrap := MarginContainer.new()
	center_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_wrap.add_theme_constant_override("margin_left", 4)
	center_wrap.add_theme_constant_override("margin_right", 4)
	center_wrap.add_theme_constant_override("margin_top", 4)
	center_wrap.add_theme_constant_override("margin_bottom", 8)
	scroll.add_child(center_wrap)

	_levels_grid = GridContainer.new()
	_levels_grid.columns = 5
	_levels_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_levels_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_levels_grid.add_theme_constant_override("h_separation", 16)
	_levels_grid.add_theme_constant_override("v_separation", 16)
	center_wrap.add_child(_levels_grid)


func _build_settings_overlay() -> void:
	_settings_overlay = ColorRect.new()
	_settings_overlay.name = "SettingsOverlay"
	_settings_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.color = Color(0.03, 0.04, 0.08, 0.72)
	_settings_overlay.visible = false
	add_child(_settings_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(460, 0)
	card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_STRONG, 20, 2, 24, 28, 24
	))
	center.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	card.add_child(col)

	var hdr := Label.new()
	hdr.text = "Settings"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 26)
	hdr.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	col.add_child(hdr)

	var sep := HSeparator.new()
	col.add_child(sep)

	_sound_toggle_btn = _add_setting_row(col, "Sound Effects", "Click, snap, and victory chimes")
	_sound_toggle_btn.pressed.connect(func() -> void:
		GameState.set_sound_enabled(not GameState.sound_enabled)
		if GameState.sound_enabled:
			SfxPlayer.play_ui_click()
		_refresh_settings_labels()
	)

	_ghost_toggle_btn = _add_setting_row(col, "Ghost Board Guide", "Show faint reference picture on board")
	_ghost_toggle_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.set_ghost_guide_enabled(not GameState.ghost_guide_enabled)
		_refresh_settings_labels()
	)

	_unlock_toggle_btn = _add_setting_row(col, "Unlock All Levels", "Turn off for sequential progression")
	_unlock_toggle_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.set_unlock_all_levels(not GameState.unlock_all_levels)
		_refresh_all()
	)

	var sep2 := HSeparator.new()
	col.add_child(sep2)

	_reset_btn = Button.new()
	_reset_btn.text = "Reset Saved Progress"
	_reset_btn.custom_minimum_size = Vector2(0, 42)
	UiThemeFactory.style_danger_button(_reset_btn, 10, 16, 10, 14)
	_reset_btn.pressed.connect(_on_reset_pressed)
	col.add_child(_reset_btn)

	var done_btn := Button.new()
	done_btn.text = "Done"
	done_btn.custom_minimum_size = Vector2(0, 46)
	UiThemeFactory.style_primary_button(done_btn, 12, 20, 10, 17)
	done_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_close_settings()
	)
	col.add_child(done_btn)


func _add_setting_row(parent: VBoxContainer, title: String, subtitle: String) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 2)
	row.add_child(text_col)

	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 16)
	t.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	text_col.add_child(t)

	var s := Label.new()
	s.text = subtitle
	s.add_theme_font_size_override("font_size", 12)
	s.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	text_col.add_child(s)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(90, 38)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(btn)
	return btn


func _refresh_all() -> void:
	var pack := GameState.puzzle_pack
	var total := GameState.get_level_count()
	var solved := GameState.get_completed_count()
	var next_idx := GameState.get_next_unsolved_level()

	_title_label.text = pack.game_title if pack != null else "Jigsaw Puzzle"
	_subtitle_label.text = pack.game_subtitle if pack != null else "Classic 10-Level Picture Puzzles"

	_home_progress_bar.max_value = float(maxi(1, total))
	_home_progress_bar.value = float(solved)
	var fill_col := UiThemeFactory.ACCENT_EMERALD if solved >= total else UiThemeFactory.ACCENT_GOLD
	_home_progress_bar.add_theme_stylebox_override("fill", UiThemeFactory.make_progress_fill(fill_col, 5))

	if solved >= total:
		_home_progress_label.text = "All %d / %d Levels Solved!" % [solved, total]
		_play_button.text = "Replay Level 1"
	elif solved > 0:
		_home_progress_label.text = "%d / %d Levels Solved" % [solved, total]
		_play_button.text = "Continue · Level %d" % (next_idx + 1)
	else:
		_home_progress_label.text = "0 / %d Levels Solved" % total
		_play_button.text = "Play · Level 1"

	_levels_button.text = "Levels (%d)" % total
	_levels_progress_label.text = "%d / %d Solved" % [solved, total]

	# Featured artwork preview card
	var grid := GameState.get_level_grid(next_idx)
	_preview_tex_rect.texture = GameState.get_level_texture(next_idx)
	_preview_caption.text = "Up Next · %s" % GameState.get_level_title(next_idx)
	_preview_sub.text = "Level %d  •  %d×%d Grid (%d pieces)" % [next_idx + 1, grid.x, grid.y, grid.x * grid.y]

	_rebuild_level_cards()
	_refresh_settings_labels()


func _rebuild_level_cards() -> void:
	for child in _levels_grid.get_children():
		child.queue_free()

	var total := GameState.get_level_count()
	for i in range(total):
		_levels_grid.add_child(_create_level_card(i))


func _create_level_card(index: int) -> Control:
	var unlocked := GameState.is_level_unlocked(index)
	var solved := GameState.is_level_completed(index)
	var best := GameState.get_best_time(index)
	var grid := GameState.get_level_grid(index)
	var piece_count := grid.x * grid.y
	var title := GameState.get_level_title(index)

	var border_col := UiThemeFactory.ACCENT_EMERALD if solved else UiThemeFactory.BORDER_SUBTLE
	var normal_style := UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, border_col, 14, 2 if solved else 1, 8, 10, 10)
	var hover_style := UiThemeFactory.make_panel(UiThemeFactory.BG_CARD_HOVER, UiThemeFactory.ACCENT_GOLD, 14, 2, 12, 10, 10)
	var locked_style := UiThemeFactory.make_panel(Color("#151A28"), Color("#283044"), 14, 1, 2, 10, 10)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(205, 250)
	card.add_theme_stylebox_override("panel", normal_style if unlocked else locked_style)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)

	# Thumbnail container with overlaid pills
	var thumb_box := Control.new()
	thumb_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thumb_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	thumb_box.custom_minimum_size = Vector2(0, 148)
	thumb_box.clip_contents = true
	col.add_child(thumb_box)

	var thumb := TextureRect.new()
	thumb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	thumb.texture = GameState.get_level_texture(index)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not unlocked:
		thumb.modulate = Color(0.28, 0.30, 0.38, 1.0)
	thumb_box.add_child(thumb)

	# Slight bottom gradient/border line on thumbnail
	var thumb_border := ReferenceRect.new()
	thumb_border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	thumb_border.border_color = Color(1.0, 1.0, 1.0, 0.14)
	thumb_border.border_width = 1.0
	thumb_border.editor_only = false
	thumb_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb_box.add_child(thumb_border)

	# Level number badge (top-left)
	var num_pill := PanelContainer.new()
	num_pill.position = Vector2(8, 8)
	num_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#0E121D", 0.86), Color(1, 1, 1, 0.18), 8, 1, 0, 8, 3
	))
	var num_lbl := Label.new()
	num_lbl.text = "LV %d" % (index + 1)
	num_lbl.add_theme_font_size_override("font_size", 11)
	num_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	num_pill.add_child(num_lbl)
	thumb_box.add_child(num_pill)

	# Status badge (top-right)
	var status_pill := PanelContainer.new()
	status_pill.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	status_pill.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	status_pill.offset_top = 8
	status_pill.offset_bottom = 8
	status_pill.offset_left = -8
	status_pill.offset_right = -8
	status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var status_lbl := Label.new()
	status_lbl.add_theme_font_size_override("font_size", 11)
	if solved:
		status_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
			Color("#153D2C", 0.94), UiThemeFactory.ACCENT_EMERALD, 8, 1, 0, 8, 3
		))
		status_lbl.text = "✓ SOLVED"
		status_lbl.add_theme_color_override("font_color", Color("#8CF2BF"))
	elif not unlocked:
		status_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
			Color("#141824", 0.92), Color("#465068"), 8, 1, 0, 8, 3
		))
		status_lbl.text = "LOCKED"
		status_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	else:
		status_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
			Color("#2C2416", 0.90), UiThemeFactory.ACCENT_GOLD, 8, 1, 0, 8, 3
		))
		status_lbl.text = "%d pcs" % piece_count
		status_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	status_pill.add_child(status_lbl)
	thumb_box.add_child(status_pill)

	# Info footer
	var name_lbl := Label.new()
	name_lbl.text = title
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.add_theme_font_size_override("font_size", 16)
	name_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY if unlocked else UiThemeFactory.TEXT_MUTED)
	col.add_child(name_lbl)

	var meta_row := HBoxContainer.new()
	col.add_child(meta_row)

	var grid_lbl := Label.new()
	grid_lbl.text = "%d×%d (%d pcs)" % [grid.x, grid.y, piece_count]
	grid_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_lbl.add_theme_font_size_override("font_size", 12)
	grid_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	meta_row.add_child(grid_lbl)

	var time_lbl := Label.new()
	time_lbl.text = "Best %s" % GameState.format_time(best) if solved and best >= 0.0 else ("Beat LV %d" % index if not unlocked else "Ready")
	time_lbl.add_theme_font_size_override("font_size", 12)
	time_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_EMERALD if solved else UiThemeFactory.TEXT_MUTED)
	meta_row.add_child(time_lbl)

	# Full-card invisible hit button for clean click + hover styling
	var hit := Button.new()
	hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hit.flat = true
	var empty_sb := StyleBoxEmpty.new()
	hit.add_theme_stylebox_override("normal", empty_sb)
	hit.add_theme_stylebox_override("hover", empty_sb)
	hit.add_theme_stylebox_override("pressed", empty_sb)
	hit.add_theme_stylebox_override("focus", empty_sb)
	hit.add_theme_stylebox_override("disabled", empty_sb)
	hit.disabled = not unlocked
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if unlocked else Control.CURSOR_FORBIDDEN
	if unlocked:
		hit.mouse_entered.connect(func() -> void: card.add_theme_stylebox_override("panel", hover_style))
		hit.mouse_exited.connect(func() -> void: card.add_theme_stylebox_override("panel", normal_style))
		hit.focus_entered.connect(func() -> void: card.add_theme_stylebox_override("panel", hover_style))
		hit.focus_exited.connect(func() -> void: card.add_theme_stylebox_override("panel", normal_style))
		hit.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			GameState.start_level(index)
		)
	var wrapper := Control.new()
	wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrapper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wrapper.custom_minimum_size = Vector2(205, 250)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wrapper.add_child(card)
	wrapper.add_child(hit)
	return wrapper


func _refresh_settings_labels() -> void:
	_sound_toggle_btn.text = "ON" if GameState.sound_enabled else "OFF"
	UiThemeFactory.style_secondary_button(_sound_toggle_btn, 10, 14, 7, 14, GameState.sound_enabled)

	_ghost_toggle_btn.text = "ON" if GameState.ghost_guide_enabled else "OFF"
	UiThemeFactory.style_secondary_button(_ghost_toggle_btn, 10, 14, 7, 14, GameState.ghost_guide_enabled)

	_unlock_toggle_btn.text = "ON" if GameState.unlock_all_levels else "OFF"
	UiThemeFactory.style_secondary_button(_unlock_toggle_btn, 10, 14, 7, 14, GameState.unlock_all_levels)

	_levels_sound_btn.text = "Sound: On" if GameState.sound_enabled else "Sound: Off"
	UiThemeFactory.style_secondary_button(_levels_sound_btn, 10, 14, 8, 14, GameState.sound_enabled)


func _show_home_view(animate: bool) -> void:
	_levels_view.visible = false
	_home_view.visible = true
	if animate:
		_home_view.modulate.a = 0.0
		create_tween().tween_property(_home_view, "modulate:a", 1.0, 0.18)


func _show_levels_view(animate: bool) -> void:
	_home_view.visible = false
	_levels_view.visible = true
	if animate:
		_levels_view.modulate.a = 0.0
		create_tween().tween_property(_levels_view, "modulate:a", 1.0, 0.18)


func _open_settings() -> void:
	_reset_armed = false
	_reset_btn.text = "Reset Saved Progress"
	_refresh_settings_labels()
	_settings_overlay.visible = true
	_settings_overlay.modulate.a = 0.0
	create_tween().tween_property(_settings_overlay, "modulate:a", 1.0, 0.14)


func _close_settings() -> void:
	_reset_armed = false
	_settings_overlay.visible = false


func _on_play_pressed() -> void:
	SfxPlayer.play_ui_click()
	GameState.start_level(GameState.get_next_unsolved_level())


func _on_reset_pressed() -> void:
	SfxPlayer.play_ui_click()
	if not _reset_armed:
		_reset_armed = true
		_reset_btn.text = "Click Again to Confirm Reset"
		return
	_reset_armed = false
	_reset_btn.text = "Progress Reset!"
	GameState.reset_progress()
	_refresh_all()


class _MenuBackdrop extends Control:
	var _floaters: Array[Dictionary] = []
	var _time: float = 0.0

	func _ready() -> void:
		var sample := JigsawGeometry.build_puzzle_grid(3, 3, Vector2(270, 270), 777)
		var polys: Array = sample["pieces"]
		var rng := RandomNumberGenerator.new()
		rng.seed = 2026
		for i in range(14):
			var pdata: Dictionary = polys[i % polys.size()]
			var poly: PackedVector2Array = pdata["polygon"]
			var closed := PackedVector2Array(poly)
			closed.append(poly[0])
			_floaters.append({
				"poly": poly,
				"closed": closed,
				"nx": rng.randf_range(0.04, 0.96),
				"ny": rng.randf_range(0.06, 0.94),
				"scale": rng.randf_range(0.55, 1.25),
				"rot": rng.randf_range(0.0, TAU),
				"rot_spd": rng.randf_range(-0.14, 0.14),
				"bob_amp": rng.randf_range(8.0, 20.0),
				"bob_spd": rng.randf_range(0.4, 0.9),
				"phase": rng.randf_range(0.0, TAU),
				"tint": Color("#F2A93B") if i % 4 == 0 else Color("#6C82B5"),
			})

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var sz := size
		draw_rect(Rect2(Vector2.ZERO, sz), Color("#111522"), true)
		# Soft radial ambient glows
		var c1 := Vector2(sz.x * 0.25, sz.y * 0.28)
		var c2 := Vector2(sz.x * 0.78, sz.y * 0.72)
		for k in range(5, 0, -1):
			var t := float(k) / 5.0
			draw_circle(c1, sz.x * 0.36 * t, Color(0.95, 0.66, 0.23, 0.024 * (1.0 - t * 0.45)))
			draw_circle(c2, sz.x * 0.40 * t, Color(0.24, 0.44, 0.76, 0.028 * (1.0 - t * 0.45)))

		for f in _floaters:
			var px := float(f["nx"]) * sz.x
			var py := float(f["ny"]) * sz.y + sin(_time * float(f["bob_spd"]) + float(f["phase"])) * float(f["bob_amp"])
			var rot := float(f["rot"]) + _time * float(f["rot_spd"])
			var sc := float(f["scale"])
			var tint: Color = f["tint"]
			draw_set_transform(Vector2(px, py), rot, Vector2(sc, sc))
			draw_colored_polygon(f["poly"], Color(tint.r, tint.g, tint.b, 0.045))
			draw_polyline(f["closed"], Color(tint.r, tint.g, tint.b, 0.11), 1.6, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


class _JigsawPreviewOverlay extends Control:
	var _cached_size: Vector2 = Vector2.ZERO
	var _curves: Array[PackedVector2Array] = []

	func _draw() -> void:
		if size.x < 20.0 or size.y < 20.0:
			return
		if not size.is_equal_approx(_cached_size):
			_cached_size = size
			var layout := JigsawGeometry.build_puzzle_grid(3, 2, size, 12345)
			_curves.assign(layout["interior_curves"])
		for curve in _curves:
			draw_polyline(curve, Color(0.0, 0.0, 0.0, 0.28), 2.6, true)
			draw_polyline(curve, Color(1.0, 1.0, 1.0, 0.32), 1.3, true)
