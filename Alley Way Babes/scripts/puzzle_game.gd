extends Node2D
## Gameplay scene controller pairing the interactive PuzzleBoard with a sleek
## top HUD bar, toggleable reference preview card, restart confirmation modal,
## and animated Victory celebration overlay.

@onready var _board: PuzzleBoard = $PuzzleBoard
@onready var _hud_layer: CanvasLayer = $HUDLayer

var _level_badge_lbl: Label
var _level_title_lbl: Label
var _progress_lbl: Label
var _progress_bar: ProgressBar
var _timer_lbl: Label

var _ghost_btn: Button
var _preview_btn: Button
var _sound_btn: Button

var _preview_card: PanelContainer
var _preview_tex: TextureRect
var _hint_bar: PanelContainer
var _hint_dismissed: bool = false

var _victory_overlay: ColorRect
var _victory_heading: Label
var _victory_title: Label
var _victory_time_val: Label
var _victory_pieces_val: Label
var _victory_best_val: Label
var _new_best_pill: PanelContainer
var _next_level_btn: Button
var _show_results_pill: Button

var _confirm_overlay: ColorRect
var _progress_tween: Tween
var _hint_tween: Tween
var _level_generation: int = 0


func _ready() -> void:
	_build_hud()
	_board.level_loaded.connect(_on_level_loaded)
	_board.progress_updated.connect(_on_progress_updated)
	_board.level_completed.connect(_on_level_completed)
	_board.load_level(GameState.current_level_index)


func _process(_delta: float) -> void:
	if _timer_lbl != null and _board != null:
		_timer_lbl.text = GameState.format_time(_board.elapsed_seconds)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return

	match key.keycode:
		KEY_ESCAPE:
			if _confirm_overlay.visible:
				_close_confirm()
			elif _victory_overlay.visible:
				_toggle_admire_mode(true)
			elif _preview_card.visible:
				_set_preview_visible(false)
			else:
				SfxPlayer.play_ui_click()
				GameState.go_to_main_menu(true)
			get_viewport().set_input_as_handled()
		KEY_G:
			if not _board.is_solved and not _confirm_overlay.visible:
				_toggle_ghost()
				get_viewport().set_input_as_handled()
		KEY_P, KEY_TAB:
			if not _board.is_solved and not _confirm_overlay.visible:
				_set_preview_visible(not _preview_card.visible)
				SfxPlayer.play_ui_click()
				get_viewport().set_input_as_handled()
		KEY_S:
			if not _board.is_solved and not _confirm_overlay.visible:
				_board.scatter_loose_pieces(true)
				get_viewport().set_input_as_handled()
		KEY_R:
			if not _confirm_overlay.visible:
				_request_restart()
				get_viewport().set_input_as_handled()


func _build_hud() -> void:
	var root := Control.new()
	root.name = "HudRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(root)

	# --- Top HUD bar ---
	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 62.0
	var bar_style := StyleBoxFlat.new()
	bar_style.bg_color = Color("#0F1421", 0.95)
	bar_style.border_color = UiThemeFactory.BORDER_SUBTLE
	bar_style.border_width_bottom = 1
	bar_style.content_margin_left = 14
	bar_style.content_margin_right = 14
	bar_style.content_margin_top = 8
	bar_style.content_margin_bottom = 8
	top_bar.add_theme_stylebox_override("panel", bar_style)
	root.add_child(top_bar)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	top_bar.add_child(row)

	# Left navigation + title
	var menu_btn := Button.new()
	menu_btn.text = "← Menu"
	menu_btn.custom_minimum_size = Vector2(88, 38)
	UiThemeFactory.style_secondary_button(menu_btn, 9, 12, 6, 13)
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_main_menu(false)
	)
	row.add_child(menu_btn)

	var levels_btn := Button.new()
	levels_btn.text = "Levels"
	levels_btn.custom_minimum_size = Vector2(74, 38)
	UiThemeFactory.style_secondary_button(levels_btn, 9, 12, 6, 13)
	levels_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_main_menu(true)
	)
	row.add_child(levels_btn)

	var lv_pill := PanelContainer.new()
	lv_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lv_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#2A2215"), Color("#F2A93B", 0.65), 8, 1, 0, 10, 4
	))
	_level_badge_lbl = Label.new()
	_level_badge_lbl.text = "LV 1/10"
	_level_badge_lbl.add_theme_font_size_override("font_size", 12)
	_level_badge_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	lv_pill.add_child(_level_badge_lbl)
	row.add_child(lv_pill)

	_level_title_lbl = Label.new()
	_level_title_lbl.text = "Sunset Peaks"
	_level_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_level_title_lbl.add_theme_font_size_override("font_size", 18)
	_level_title_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	row.add_child(_level_title_lbl)

	# Center progress & timer pills
	var prog_pill := PanelContainer.new()
	prog_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prog_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#181F31"), UiThemeFactory.BORDER_SUBTLE, 10, 1, 0, 12, 6
	))
	var prog_hbox := HBoxContainer.new()
	prog_hbox.add_theme_constant_override("separation", 10)
	prog_pill.add_child(prog_hbox)

	_progress_lbl = Label.new()
	_progress_lbl.text = "0 / 4"
	_progress_lbl.custom_minimum_size = Vector2(54, 0)
	_progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_progress_lbl.add_theme_font_size_override("font_size", 13)
	_progress_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	prog_hbox.add_child(_progress_lbl)

	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 1.0
	_progress_bar.value = 0.0
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size = Vector2(118, 10)
	_progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_progress_bar.add_theme_stylebox_override("background", UiThemeFactory.make_progress_bg(5))
	_progress_bar.add_theme_stylebox_override("fill", UiThemeFactory.make_progress_fill(UiThemeFactory.ACCENT_GOLD, 5))
	prog_hbox.add_child(_progress_bar)
	row.add_child(prog_pill)

	var time_pill := PanelContainer.new()
	time_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	time_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#181F31"), UiThemeFactory.BORDER_SUBTLE, 10, 1, 0, 12, 6
	))
	_timer_lbl = Label.new()
	_timer_lbl.text = "00:00"
	_timer_lbl.custom_minimum_size = Vector2(52, 0)
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_lbl.add_theme_font_size_override("font_size", 14)
	_timer_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	time_pill.add_child(_timer_lbl)
	row.add_child(time_pill)

	var right_spacer := Control.new()
	right_spacer.custom_minimum_size = Vector2(6, 0)
	row.add_child(right_spacer)

	# Right utility buttons
	_ghost_btn = Button.new()
	_ghost_btn.text = "Guide"
	_ghost_btn.tooltip_text = "Toggle faint ghost image on board (G)"
	_ghost_btn.custom_minimum_size = Vector2(72, 38)
	_ghost_btn.pressed.connect(_toggle_ghost)
	row.add_child(_ghost_btn)

	_preview_btn = Button.new()
	_preview_btn.text = "Preview"
	_preview_btn.tooltip_text = "Show floating reference picture (P)"
	_preview_btn.custom_minimum_size = Vector2(82, 38)
	_preview_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_set_preview_visible(not _preview_card.visible)
	)
	row.add_child(_preview_btn)

	var scatter_btn := Button.new()
	scatter_btn.text = "Scatter"
	scatter_btn.tooltip_text = "Neatly re-scatter loose pieces around board (S)"
	scatter_btn.custom_minimum_size = Vector2(78, 38)
	UiThemeFactory.style_secondary_button(scatter_btn, 9, 12, 6, 13)
	scatter_btn.pressed.connect(func() -> void:
		_board.scatter_loose_pieces(true)
	)
	row.add_child(scatter_btn)

	var restart_btn := Button.new()
	restart_btn.text = "Restart"
	restart_btn.tooltip_text = "Restart this level (R)"
	restart_btn.custom_minimum_size = Vector2(76, 38)
	UiThemeFactory.style_secondary_button(restart_btn, 9, 12, 6, 13)
	restart_btn.pressed.connect(_request_restart)
	row.add_child(restart_btn)

	_sound_btn = Button.new()
	_sound_btn.text = "SFX"
	_sound_btn.tooltip_text = "Toggle sound effects"
	_sound_btn.custom_minimum_size = Vector2(58, 38)
	_sound_btn.pressed.connect(func() -> void:
		GameState.set_sound_enabled(not GameState.sound_enabled)
		if GameState.sound_enabled:
			SfxPlayer.play_ui_click()
		_refresh_toggle_styles()
	)
	row.add_child(_sound_btn)

	# --- Floating Reference Preview Card (top-right below HUD) ---
	_preview_card = PanelContainer.new()
	_preview_card.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_preview_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_preview_card.offset_top = 74.0
	_preview_card.offset_bottom = 74.0
	_preview_card.offset_left = -16.0
	_preview_card.offset_right = -16.0
	_preview_card.custom_minimum_size = Vector2(276, 212)
	_preview_card.visible = false
	_preview_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#141926", 0.96), UiThemeFactory.ACCENT_GOLD, 14, 2, 16, 10, 8
	))
	root.add_child(_preview_card)

	var pcol := VBoxContainer.new()
	pcol.add_theme_constant_override("separation", 6)
	_preview_card.add_child(pcol)

	var phdr := HBoxContainer.new()
	pcol.add_child(phdr)

	var plbl := Label.new()
	plbl.text = "REFERENCE"
	plbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plbl.add_theme_font_size_override("font_size", 11)
	plbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	phdr.add_child(plbl)

	var pclose := Button.new()
	pclose.text = "✕"
	pclose.custom_minimum_size = Vector2(26, 22)
	UiThemeFactory.style_secondary_button(pclose, 6, 4, 1, 11)
	pclose.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_set_preview_visible(false)
	)
	phdr.add_child(pclose)

	_preview_tex = TextureRect.new()
	_preview_tex.custom_minimum_size = Vector2(252, 168)
	_preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pcol.add_child(_preview_tex)

	# --- Quiet bottom helper hint (auto-fades after first snap) ---
	_hint_bar = PanelContainer.new()
	_hint_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint_bar.offset_top = -14.0
	_hint_bar.offset_bottom = -14.0
	_hint_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_bar.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#0E1320", 0.80), UiThemeFactory.BORDER_SUBTLE, 99, 1, 0, 18, 6
	))
	var hint_lbl := Label.new()
	hint_lbl.text = "Drag pieces onto the board — they snap when close!   •   G: Guide   P: Preview   S: Scatter"
	hint_lbl.add_theme_font_size_override("font_size", 12)
	hint_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_bar.add_child(hint_lbl)
	root.add_child(_hint_bar)

	# --- Admire mode floating return button ---
	_show_results_pill = Button.new()
	_show_results_pill.text = "Show Results ▲"
	_show_results_pill.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_show_results_pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_show_results_pill.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_show_results_pill.offset_top = -20.0
	_show_results_pill.offset_bottom = -20.0
	_show_results_pill.custom_minimum_size = Vector2(180, 44)
	_show_results_pill.visible = false
	UiThemeFactory.style_primary_button(_show_results_pill, 99, 22, 10, 15)
	_show_results_pill.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_toggle_admire_mode(false)
	)
	root.add_child(_show_results_pill)

	_build_victory_overlay(root)
	_build_confirm_overlay(root)
	_refresh_toggle_styles()


func _build_victory_overlay(root: Control) -> void:
	_victory_overlay = ColorRect.new()
	_victory_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_victory_overlay.color = Color(0.03, 0.04, 0.09, 0.62)
	_victory_overlay.visible = false
	root.add_child(_victory_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_victory_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(468, 0)
	card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#181E2F", 0.97), UiThemeFactory.ACCENT_GOLD, 22, 2, 28, 32, 28
	))
	center.add_child(card)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)

	_new_best_pill = PanelContainer.new()
	_new_best_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_new_best_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#153D2C"), UiThemeFactory.ACCENT_EMERALD, 99, 1, 0, 14, 4
	))
	var nb_lbl := Label.new()
	nb_lbl.text = "★  NEW BEST TIME  ★"
	nb_lbl.add_theme_font_size_override("font_size", 12)
	nb_lbl.add_theme_color_override("font_color", Color("#93F7C5"))
	_new_best_pill.add_child(nb_lbl)
	col.add_child(_new_best_pill)

	_victory_heading = Label.new()
	_victory_heading.text = "Level Complete!"
	_victory_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_heading.add_theme_font_size_override("font_size", 34)
	_victory_heading.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	col.add_child(_victory_heading)

	_victory_title = Label.new()
	_victory_title.text = "Sunset Peaks"
	_victory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_title.add_theme_font_size_override("font_size", 17)
	_victory_title.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	col.add_child(_victory_title)

	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 10)
	col.add_child(stats_row)

	_victory_time_val = _make_stat_tile(stats_row, "TIME", "00:00")
	_victory_pieces_val = _make_stat_tile(stats_row, "PIECES", "4")
	_victory_best_val = _make_stat_tile(stats_row, "BEST", "00:00")

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	col.add_child(spacer)

	_next_level_btn = Button.new()
	_next_level_btn.text = "Next Level →"
	_next_level_btn.custom_minimum_size = Vector2(0, 52)
	UiThemeFactory.style_primary_button(_next_level_btn, 14, 24, 12, 19)
	_next_level_btn.pressed.connect(_on_next_level_pressed)
	col.add_child(_next_level_btn)

	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 10)
	col.add_child(sub_row)

	var admire_btn := Button.new()
	admire_btn.text = "Admire Art"
	admire_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	admire_btn.custom_minimum_size = Vector2(0, 40)
	UiThemeFactory.style_secondary_button(admire_btn, 10, 12, 8, 13)
	admire_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_toggle_admire_mode(true)
	)
	sub_row.add_child(admire_btn)

	var replay_btn := Button.new()
	replay_btn.text = "Replay"
	replay_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	replay_btn.custom_minimum_size = Vector2(0, 40)
	UiThemeFactory.style_secondary_button(replay_btn, 10, 12, 8, 13)
	replay_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_restart_now()
	)
	sub_row.add_child(replay_btn)

	var lv_btn := Button.new()
	lv_btn.text = "All Levels"
	lv_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv_btn.custom_minimum_size = Vector2(0, 40)
	UiThemeFactory.style_secondary_button(lv_btn, 10, 12, 8, 13)
	lv_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_main_menu(true)
	)
	sub_row.add_child(lv_btn)


func _make_stat_tile(parent: HBoxContainer, label_text: String, value_text: String) -> Label:
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#111624"), UiThemeFactory.BORDER_SUBTLE, 12, 1, 0, 12, 10
	))
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 3)
	box.add_child(col)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	col.add_child(lbl)

	var val := Label.new()
	val.text = value_text
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.add_theme_font_size_override("font_size", 20)
	val.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	col.add_child(val)

	parent.add_child(box)
	return val


func _build_confirm_overlay(root: Control) -> void:
	_confirm_overlay = ColorRect.new()
	_confirm_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm_overlay.color = Color(0.03, 0.04, 0.08, 0.68)
	_confirm_overlay.visible = false
	root.add_child(_confirm_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(360, 0)
	card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_STRONG, 18, 2, 20, 26, 22
	))
	center.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)

	var heading := Label.new()
	heading.text = "Restart Level?"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 22)
	heading.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	col.add_child(heading)

	var body := Label.new()
	body.text = "All placed pieces and the timer for this level will reset."
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 14)
	body.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	col.add_child(body)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)

	var cancel_btn := Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_btn.custom_minimum_size = Vector2(0, 42)
	UiThemeFactory.style_secondary_button(cancel_btn, 10, 14, 8, 15)
	cancel_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_close_confirm()
	)
	row.add_child(cancel_btn)

	var ok_btn := Button.new()
	ok_btn.text = "Restart"
	ok_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok_btn.custom_minimum_size = Vector2(0, 42)
	UiThemeFactory.style_danger_button(ok_btn, 10, 14, 8, 15)
	ok_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_close_confirm()
		_restart_now()
	)
	row.add_child(ok_btn)


func _on_level_loaded(index: int, total_pieces: int) -> void:
	_level_generation += 1
	if _hint_tween != null and _hint_tween.is_valid():
		_hint_tween.kill()
	if _progress_tween != null and _progress_tween.is_valid():
		_progress_tween.kill()
	var total_levels := GameState.get_level_count()
	_level_badge_lbl.text = "LV %d/%d" % [index + 1, total_levels]
	_level_title_lbl.text = GameState.get_level_title(index)
	_preview_tex.texture = _board.puzzle_texture
	_set_preview_visible(false)

	_victory_overlay.visible = false
	_show_results_pill.visible = false
	_confirm_overlay.visible = false
	_board.input_locked = false

	_progress_bar.max_value = float(maxi(1, total_pieces))
	_progress_bar.value = 0.0
	_progress_bar.add_theme_stylebox_override("fill", UiThemeFactory.make_progress_fill(UiThemeFactory.ACCENT_GOLD, 5))
	_progress_lbl.text = "0 / %d" % total_pieces

	_hint_dismissed = false
	_hint_bar.visible = true
	_hint_bar.modulate.a = 1.0
	_refresh_toggle_styles()


func _on_progress_updated(snapped_count: int, total_pieces: int) -> void:
	_progress_lbl.text = "%d / %d" % [snapped_count, total_pieces]
	if _progress_tween != null and _progress_tween.is_valid():
		_progress_tween.kill()
	_progress_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_progress_tween.tween_property(_progress_bar, "value", float(snapped_count), 0.20)
	if snapped_count >= total_pieces:
		_progress_bar.add_theme_stylebox_override("fill", UiThemeFactory.make_progress_fill(UiThemeFactory.ACCENT_EMERALD, 5))

	if snapped_count >= 1 and not _hint_dismissed:
		_hint_dismissed = true
		if _hint_tween != null and _hint_tween.is_valid():
			_hint_tween.kill()
		_hint_tween = create_tween()
		_hint_tween.tween_property(_hint_bar, "modulate:a", 0.0, 0.45)
		_hint_tween.tween_callback(func() -> void: _hint_bar.visible = false)


func _on_level_completed(elapsed_seconds: float, is_new_best: bool) -> void:
	_set_preview_visible(false)
	var idx := _board.level_index
	var total_levels := GameState.get_level_count()
	var is_last := idx >= total_levels - 1
	var all_solved := GameState.get_completed_count() >= total_levels

	_new_best_pill.visible = is_new_best
	if all_solved and is_last:
		_victory_heading.text = "All %d Levels Solved!" % total_levels
	else:
		_victory_heading.text = "Level %d Complete!" % (idx + 1)
	_victory_title.text = GameState.get_level_title(idx)
	_victory_time_val.text = GameState.format_time(elapsed_seconds)
	_victory_pieces_val.text = str(_board.get_total_pieces())
	_victory_best_val.text = GameState.format_time(GameState.get_best_time(idx))
	_next_level_btn.text = "Back to Level 1 ▶" if is_last else "Next Level (%d) →" % (idx + 2)

	# Brief pause so the player watches the seamless finished artwork & confetti first.
	var gen := _level_generation
	var timer := get_tree().create_timer(0.85)
	timer.timeout.connect(func() -> void:
		if not is_instance_valid(self) or _level_generation != gen or not _board.is_solved:
			return
		_victory_overlay.visible = true
		_victory_overlay.modulate.a = 0.0
		create_tween().tween_property(_victory_overlay, "modulate:a", 1.0, 0.28)
	)


func _toggle_ghost() -> void:
	SfxPlayer.play_ui_click()
	var next_state := not _board.ghost_enabled
	_board.set_ghost_enabled(next_state)
	GameState.set_ghost_guide_enabled(next_state)
	_refresh_toggle_styles()


func _set_preview_visible(show_card: bool) -> void:
	_preview_card.visible = show_card
	_refresh_toggle_styles()


func _refresh_toggle_styles() -> void:
	var ghost_on := _board.ghost_enabled if _board != null else GameState.ghost_guide_enabled
	UiThemeFactory.style_secondary_button(_ghost_btn, 9, 12, 6, 13, ghost_on)
	UiThemeFactory.style_secondary_button(_preview_btn, 9, 12, 6, 13, _preview_card.visible)
	_sound_btn.text = "SFX" if GameState.sound_enabled else "Mute"
	UiThemeFactory.style_secondary_button(_sound_btn, 9, 10, 6, 13, GameState.sound_enabled)


func _request_restart() -> void:
	SfxPlayer.play_ui_click()
	if _board.get_snapped_count() == 0 or _board.is_solved:
		_restart_now()
		return
	_board.input_locked = true
	_confirm_overlay.visible = true
	_confirm_overlay.modulate.a = 0.0
	create_tween().tween_property(_confirm_overlay, "modulate:a", 1.0, 0.14)


func _close_confirm() -> void:
	_confirm_overlay.visible = false
	_board.input_locked = false


func _restart_now() -> void:
	_board.load_level(_board.level_index)


func _toggle_admire_mode(admire: bool) -> void:
	_victory_overlay.visible = not admire
	_show_results_pill.visible = admire


func _on_next_level_pressed() -> void:
	SfxPlayer.play_ui_click()
	var total := GameState.get_level_count()
	var next_idx := (_board.level_index + 1) % total
	GameState.current_level_index = next_idx
	_board.load_level(next_idx)
