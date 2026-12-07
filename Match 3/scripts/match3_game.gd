extends Control
## Active Match-3 gameplay scene controller.
## Coordinates the HUD bar, Match3Board, HuniePop-style side PortraitPanel,
## Passion multiplier bar, curved flying score orbs, instant Gallery unlocks,
## Victory / Out-of-Moves modals, and fullscreen portrait preview.

const MOVE_BONUS_POINTS := 40
const MAX_PASSION_MULT := 2.5

var _level_idx: int = 0
var _level_data: Match3LevelData
var _thresholds: PackedInt32Array = PackedInt32Array([250, 600, 1000])
var _accent: Color = UiThemeFactory.ACCENT_ROSE

var _score: int = 0
var _display_score: float = 0.0
var _moves_left: int = 22
var _moves_used: int = 0
var _shuffles_left: int = 2
var _passion_mult: float = 1.0
var _max_combo: int = 1
var _turn_had_boost: bool = false
var _turn_max_combo: int = 0
var _highest_stage_this_run: int = -1
var _newly_unlocked_stages: Array[int] = []
var _round_finished: bool = false
var _end_sequence_running: bool = false
var _scene_gen: int = 0

var _backdrop: _GameBackdrop
var _board: Match3Board
var _portrait_panel: PortraitPanel
var _orb_layer: _FlyingOrbLayer
var _confetti_layer: _ConfettiLayer

# HUD references
var _level_badge_label: Label
var _fav_icon_rect: TextureRect
var _fav_text_label: Label
var _score_value_label: Label
var _moves_panel: PanelContainer
var _moves_value_label: Label
var _sound_btn: Button
var _mode_btn: Button
var _mode_tip_label: Label
var _passion_label: Label
var _passion_bar: ProgressBar
var _hint_btn: Button
var _shuffle_btn: Button

# Overlays
var _end_overlay: ColorRect
var _end_card_holder: CenterContainer
var _confirm_overlay: ColorRect
var _zoom_overlay: ColorRect
var _zoom_tex_rect: TextureRect
var _zoom_title_label: Label
var _zoom_caption_label: Label


func _ready() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	_build_ui()
	_start_level(GameState.current_level_index)


func _process(delta: float) -> void:
	if absf(_display_score - float(_score)) > 0.4:
		_display_score = lerpf(_display_score, float(_score), minf(1.0, delta * 12.0))
		if absf(_display_score - float(_score)) <= 0.8:
			_display_score = float(_score)
		_score_value_label.text = UiThemeFactory.format_points(int(round(_display_score)))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		match key.keycode:
			KEY_ESCAPE:
				if _zoom_overlay.visible:
					_close_zoom()
				elif _confirm_overlay.visible:
					_confirm_overlay.visible = false
				elif _end_overlay.visible:
					SfxPlayer.play_ui_click()
					GameState.go_to_main_menu(GameState.MenuTab.LEVELS)
				else:
					SfxPlayer.play_ui_click()
					GameState.go_to_main_menu(GameState.MenuTab.LEVELS)
				get_viewport().set_input_as_handled()
			KEY_H:
				if not _has_modal_open():
					_on_hint_pressed()
					get_viewport().set_input_as_handled()
			KEY_S:
				if not _has_modal_open():
					_on_shuffle_pressed()
					get_viewport().set_input_as_handled()
			KEY_M:
				if not _has_modal_open():
					_on_toggle_mode_pressed()
					get_viewport().set_input_as_handled()
			KEY_R:
				if not _has_modal_open():
					_on_restart_pressed()
					get_viewport().set_input_as_handled()


func _has_modal_open() -> bool:
	return _zoom_overlay.visible or _confirm_overlay.visible or _end_overlay.visible


func _build_ui() -> void:
	_backdrop = _GameBackdrop.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)

	var outer := MarginContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("margin_left", 18)
	outer.add_theme_constant_override("margin_right", 18)
	outer.add_theme_constant_override("margin_top", 12)
	outer.add_theme_constant_override("margin_bottom", 14)
	add_child(outer)

	var main_col := VBoxContainer.new()
	main_col.add_theme_constant_override("separation", 12)
	outer.add_child(main_col)

	# === TOP HUD BAR ===
	var hud_panel := PanelContainer.new()
	hud_panel.custom_minimum_size = Vector2(0, 58)
	hud_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#1D142E", 0.94), UiThemeFactory.BORDER_SUBTLE, 16, 1, 10, 14, 8
	))
	main_col.add_child(hud_panel)

	var hud_row := HBoxContainer.new()
	hud_row.add_theme_constant_override("separation", 10)
	hud_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hud_panel.add_child(hud_row)

	var menu_btn := Button.new()
	menu_btn.text = "← Menu"
	menu_btn.custom_minimum_size = Vector2(82, 36)
	UiThemeFactory.style_secondary_button(menu_btn, 10, 12, 6, 13)
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_main_menu(GameState.MenuTab.HOME)
	)
	hud_row.add_child(menu_btn)

	var levels_btn := Button.new()
	levels_btn.text = "Levels"
	levels_btn.custom_minimum_size = Vector2(72, 36)
	UiThemeFactory.style_secondary_button(levels_btn, 10, 12, 6, 13)
	levels_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_main_menu(GameState.MenuTab.LEVELS)
	)
	hud_row.add_child(levels_btn)

	var gal_btn := Button.new()
	gal_btn.text = "Gallery"
	gal_btn.custom_minimum_size = Vector2(76, 36)
	UiThemeFactory.style_secondary_button(gal_btn, 10, 12, 6, 13)
	gal_btn.tooltip_text = "Unlocked images are saved immediately!"
	gal_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_main_menu(GameState.MenuTab.GALLERY, _level_idx)
	)
	hud_row.add_child(gal_btn)

	var spacer_l := Control.new()
	spacer_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_row.add_child(spacer_l)

	# Level identity pill
	var id_pill := PanelContainer.new()
	id_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#2A1D42"), UiThemeFactory.BORDER_STRONG, 99, 1, 0, 16, 6
	))
	hud_row.add_child(id_pill)

	var id_row := HBoxContainer.new()
	id_row.add_theme_constant_override("separation", 10)
	id_pill.add_child(id_row)

	_level_badge_label = Label.new()
	_level_badge_label.text = "LV 1  •  HANA"
	_level_badge_label.add_theme_font_size_override("font_size", 14)
	_level_badge_label.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	id_row.add_child(_level_badge_label)

	var sep_dot := Label.new()
	sep_dot.text = "|"
	sep_dot.add_theme_color_override("font_color", UiThemeFactory.BORDER_STRONG)
	id_row.add_child(sep_dot)

	_fav_icon_rect = TextureRect.new()
	_fav_icon_rect.custom_minimum_size = Vector2(22, 22)
	_fav_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fav_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	id_row.add_child(_fav_icon_rect)

	_fav_text_label = Label.new()
	_fav_text_label.text = "Fav +50%"
	_fav_text_label.add_theme_font_size_override("font_size", 12)
	_fav_text_label.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	id_row.add_child(_fav_text_label)

	var spacer_r := Control.new()
	spacer_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_row.add_child(spacer_r)

	# Score readout pill
	var score_pill := PanelContainer.new()
	score_pill.custom_minimum_size = Vector2(138, 40)
	score_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#140D22"), UiThemeFactory.ACCENT_GOLD.darkened(0.25), 12, 1, 0, 12, 4
	))
	hud_row.add_child(score_pill)

	var score_row := HBoxContainer.new()
	score_row.alignment = BoxContainer.ALIGNMENT_CENTER
	score_row.add_theme_constant_override("separation", 6)
	score_pill.add_child(score_row)

	var score_tag := Label.new()
	score_tag.text = "SCORE"
	score_tag.add_theme_font_size_override("font_size", 10)
	score_tag.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	score_row.add_child(score_tag)

	_score_value_label = Label.new()
	_score_value_label.text = "0"
	_score_value_label.add_theme_font_size_override("font_size", 18)
	_score_value_label.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	score_row.add_child(_score_value_label)

	# Moves readout pill
	_moves_panel = PanelContainer.new()
	_moves_panel.custom_minimum_size = Vector2(106, 40)
	_moves_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#140D22"), UiThemeFactory.ACCENT_ROSE.darkened(0.2), 12, 1, 0, 12, 4
	))
	hud_row.add_child(_moves_panel)

	var mv_row := HBoxContainer.new()
	mv_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mv_row.add_theme_constant_override("separation", 6)
	_moves_panel.add_child(mv_row)

	var mv_tag := Label.new()
	mv_tag.text = "MOVES"
	mv_tag.add_theme_font_size_override("font_size", 10)
	mv_tag.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	mv_row.add_child(mv_tag)

	_moves_value_label = Label.new()
	_moves_value_label.text = "22"
	_moves_value_label.add_theme_font_size_override("font_size", 18)
	_moves_value_label.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	mv_row.add_child(_moves_value_label)

	_sound_btn = Button.new()
	_sound_btn.custom_minimum_size = Vector2(40, 36)
	_sound_btn.tooltip_text = "Toggle Sound Effects"
	_sound_btn.pressed.connect(func() -> void:
		GameState.set_sound_enabled(not GameState.sound_enabled)
		_refresh_sound_btn()
		if GameState.sound_enabled:
			SfxPlayer.play_ui_click()
	)
	hud_row.add_child(_sound_btn)

	var restart_btn := Button.new()
	restart_btn.text = "↺"
	restart_btn.custom_minimum_size = Vector2(40, 36)
	restart_btn.tooltip_text = "Restart Level (R)"
	UiThemeFactory.style_secondary_button(restart_btn, 10, 8, 6, 16)
	restart_btn.pressed.connect(_on_restart_pressed)
	hud_row.add_child(restart_btn)

	# === MAIN SPLIT BODY (BOARD LEFT, SIDE PORTRAIT RIGHT) ===
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 18)
	main_col.add_child(split)

	# Left: Match-3 Board + Action Footer
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.48
	left_col.add_theme_constant_override("separation", 10)
	split.add_child(left_col)

	_board = Match3Board.new()
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board.move_committed.connect(_on_move_committed)
	_board.match_resolved.connect(_on_match_resolved)
	_board.turn_settled.connect(_on_turn_settled)
	left_col.add_child(_board)

	# Compact board footer bar (Passion meter + Mode switch + Hint + Shuffle)
	var foot_panel := PanelContainer.new()
	foot_panel.custom_minimum_size = Vector2(0, 54)
	foot_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#1D142E", 0.94), UiThemeFactory.BORDER_SUBTLE, 14, 1, 8, 14, 8
	))
	left_col.add_child(foot_panel)

	var foot_row := HBoxContainer.new()
	foot_row.add_theme_constant_override("separation", 12)
	foot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	foot_panel.add_child(foot_row)

	# Passion multiplier mini-gauge
	var passion_col := VBoxContainer.new()
	passion_col.custom_minimum_size = Vector2(180, 0)
	passion_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	passion_col.add_theme_constant_override("separation", 3)
	foot_row.add_child(passion_col)

	_passion_label = Label.new()
	_passion_label.text = "🔥 Passion  1.00×"
	_passion_label.add_theme_font_size_override("font_size", 12)
	_passion_label.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	passion_col.add_child(_passion_label)

	_passion_bar = ProgressBar.new()
	_passion_bar.min_value = 1.0
	_passion_bar.max_value = MAX_PASSION_MULT
	_passion_bar.value = 1.0
	_passion_bar.show_percentage = false
	_passion_bar.custom_minimum_size = Vector2(0, 9)
	_passion_bar.add_theme_stylebox_override("background", UiThemeFactory.make_progress_bg(5))
	_passion_bar.add_theme_stylebox_override("fill", UiThemeFactory.make_progress_fill(UiThemeFactory.ACCENT_GOLD, 4))
	passion_col.add_child(_passion_bar)

	# Tip text in middle
	_mode_tip_label = Label.new()
	_mode_tip_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mode_tip_label.text = "Drag any row or column • 4-match = +1 move!"
	_mode_tip_label.add_theme_font_size_override("font_size", 11)
	_mode_tip_label.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	foot_row.add_child(_mode_tip_label)

	_mode_btn = Button.new()
	_mode_btn.custom_minimum_size = Vector2(108, 34)
	_mode_btn.tooltip_text = "Switch between HuniePop Row/Col Slide and Classic Adjacent Swap (M)"
	_mode_btn.pressed.connect(_on_toggle_mode_pressed)
	foot_row.add_child(_mode_btn)

	_hint_btn = Button.new()
	_hint_btn.text = "✦ Hint"
	_hint_btn.custom_minimum_size = Vector2(76, 34)
	_hint_btn.tooltip_text = "Highlight a strong valid move (H)"
	UiThemeFactory.style_secondary_button(_hint_btn, 10, 12, 6, 13)
	_hint_btn.pressed.connect(_on_hint_pressed)
	foot_row.add_child(_hint_btn)

	_shuffle_btn = Button.new()
	_shuffle_btn.text = "⇄ Shuffle (2)"
	_shuffle_btn.custom_minimum_size = Vector2(110, 34)
	_shuffle_btn.tooltip_text = "Reshuffle the board without spending a move (S)"
	UiThemeFactory.style_secondary_button(_shuffle_btn, 10, 12, 6, 13)
	_shuffle_btn.pressed.connect(_on_shuffle_pressed)
	foot_row.add_child(_shuffle_btn)

	# Right: Tall HuniePop-Style Portrait Showcase Panel
	_portrait_panel = PortraitPanel.new()
	_portrait_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_portrait_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_portrait_panel.size_flags_stretch_ratio = 1.0
	_portrait_panel.custom_minimum_size = Vector2(360, 0)
	_portrait_panel.fullscreen_requested.connect(_open_zoom)
	split.add_child(_portrait_panel)

	# === FLYING ENERGY ORB LAYER ===
	_orb_layer = _FlyingOrbLayer.new()
	_orb_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_orb_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_orb_layer.orb_arrived.connect(func() -> void:
		if _portrait_panel != null:
			_portrait_panel.pulse_meter(0.65)
	)
	add_child(_orb_layer)

	# === VICTORY CONFETTI LAYER ===
	_confetti_layer = _ConfettiLayer.new()
	_confetti_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confetti_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_confetti_layer)

	# === END-OF-LEVEL MODAL OVERLAY ===
	_end_overlay = ColorRect.new()
	_end_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_overlay.color = Color(0.04, 0.02, 0.09, 0.78)
	_end_overlay.visible = false
	add_child(_end_overlay)

	_end_card_holder = CenterContainer.new()
	_end_card_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_overlay.add_child(_end_card_holder)

	# === RESTART CONFIRM MODAL ===
	_build_confirm_overlay()

	# === FULLSCREEN PORTRAIT ZOOM MODAL ===
	_build_zoom_overlay()


func _build_confirm_overlay() -> void:
	_confirm_overlay = ColorRect.new()
	_confirm_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm_overlay.color = Color(0.04, 0.02, 0.09, 0.72)
	_confirm_overlay.visible = false
	add_child(_confirm_overlay)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm_overlay.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(390, 0)
	card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_STRONG, 20, 2, 22, 28, 24
	))
	cc.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	card.add_child(col)

	var title := Label.new()
	title.text = "Restart Level?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	col.add_child(title)

	var desc := Label.new()
	desc.text = "Your score and moves for this attempt will reset.\nAny images you already unlocked stay saved in your Gallery."
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 13)
	desc.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	col.add_child(desc)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)

	var cancel_btn := Button.new()
	cancel_btn.text = "Keep Playing"
	cancel_btn.custom_minimum_size = Vector2(140, 40)
	UiThemeFactory.style_secondary_button(cancel_btn, 12, 16, 8, 14)
	cancel_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_confirm_overlay.visible = false
	)
	row.add_child(cancel_btn)

	var yes_btn := Button.new()
	yes_btn.text = "Restart"
	yes_btn.custom_minimum_size = Vector2(130, 40)
	UiThemeFactory.style_danger_button(yes_btn, 12, 16, 8, 14)
	yes_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_confirm_overlay.visible = false
		_start_level(_level_idx)
	)
	row.add_child(yes_btn)


func _build_zoom_overlay() -> void:
	_zoom_overlay = ColorRect.new()
	_zoom_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_zoom_overlay.color = Color(0.03, 0.01, 0.07, 0.90)
	_zoom_overlay.visible = false
	add_child(_zoom_overlay)

	var dismiss := Button.new()
	dismiss.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiThemeFactory.make_empty_button(dismiss)
	dismiss.pressed.connect(_close_zoom)
	_zoom_overlay.add_child(dismiss)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 60)
	margin.add_theme_constant_override("margin_right", 60)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 26)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zoom_overlay.add_child(margin)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(col)

	var top_bar := HBoxContainer.new()
	top_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(top_bar)

	_zoom_title_label = Label.new()
	_zoom_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_zoom_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zoom_title_label.add_theme_font_size_override("font_size", 18)
	_zoom_title_label.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	top_bar.add_child(_zoom_title_label)

	var close_btn := Button.new()
	close_btn.text = "✕ Close"
	UiThemeFactory.style_secondary_button(close_btn, 10, 14, 6, 13)
	close_btn.pressed.connect(_close_zoom)
	top_bar.add_child(close_btn)

	_zoom_tex_rect = TextureRect.new()
	_zoom_tex_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_zoom_tex_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_zoom_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_zoom_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_zoom_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_zoom_tex_rect)

	_zoom_caption_label = Label.new()
	_zoom_caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zoom_caption_label.add_theme_font_size_override("font_size", 14)
	_zoom_caption_label.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	col.add_child(_zoom_caption_label)


func _open_zoom(stage_idx: int) -> void:
	var clamped: int = clampi(stage_idx, 0, 2)
	var romans := PackedStringArray(["I", "II", "III"])
	var roman: String = romans[clamped]
	_zoom_tex_rect.texture = GameState.get_stage_texture(_level_idx, clamped)
	_zoom_title_label.text = "%s  •  Stage %s: %s" % [
		_level_data.level_title, roman, _level_data.get_stage_title(clamped)
	]
	var cap: String = _level_data.get_stage_caption(clamped)
	_zoom_caption_label.text = ("“%s”" % cap) if not cap.is_empty() else "Click anywhere or press Esc to close"
	_zoom_overlay.visible = true


func _close_zoom() -> void:
	SfxPlayer.play_ui_click()
	_zoom_overlay.visible = false


func _start_level(level_idx: int) -> void:
	_scene_gen += 1
	_level_idx = clampi(level_idx, 0, GameState.get_level_count() - 1)
	GameState.current_level_index = _level_idx
	_level_data = GameState.get_level_data(_level_idx)
	_thresholds = _level_data.get_all_thresholds()
	_accent = _level_data.accent_color

	_score = 0
	_display_score = 0.0
	_moves_left = maxi(5, _level_data.moves_limit)
	_moves_used = 0
	_shuffles_left = maxi(0, _level_data.free_shuffles)
	_passion_mult = 1.0
	_max_combo = 1
	_turn_had_boost = false
	_turn_max_combo = 0
	_newly_unlocked_stages.clear()
	_round_finished = false
	_end_sequence_running = false

	var start_revealed: bool = GameState.pack.start_with_stage_1_revealed if GameState.pack != null else false
	_highest_stage_this_run = 0 if start_revealed else -1

	_end_overlay.visible = false
	_confirm_overlay.visible = false
	_zoom_overlay.visible = false
	_confetti_layer.clear_all()
	_orb_layer.clear_all()

	_backdrop.set_accent(_accent)
	_portrait_panel.configure_level(_level_idx)

	var b_cols: int = GameState.pack.board_columns if GameState.pack != null else 8
	var b_rows: int = GameState.pack.board_rows if GameState.pack != null else 7
	var fav_idx: int = _level_data.get_favorite_gem_index()

	_board.setup_board(
		b_cols,
		b_rows,
		_level_data.get_clamped_gem_count(),
		fav_idx,
		_accent,
		GameState.slide_mode_enabled,
		GameState.auto_hints_enabled
	)
	_board.set_passion_multiplier(_passion_mult)

	_level_badge_label.text = "LV %d  •  %s" % [_level_idx + 1, _level_data.level_title.to_upper()]
	_fav_icon_rect.texture = GemTextureFactory.get_texture(fav_idx)
	_fav_text_label.text = "%s +50%%" % GemTextureFactory.get_gem_name(fav_idx)
	_score_value_label.text = "0"

	_refresh_moves_label(false)
	_refresh_passion_ui()
	_refresh_sound_btn()
	_refresh_mode_ui()
	_refresh_shuffle_btn()


func _on_move_committed() -> void:
	if _round_finished:
		return
	_moves_left = maxi(0, _moves_left - 1)
	_moves_used += 1
	_turn_had_boost = false
	_turn_max_combo = 0
	_refresh_moves_label(false)


func _on_match_resolved(payload: Dictionary) -> void:
	var pts: int = int(payload.get("points", 0))
	var combo_step: int = int(payload.get("combo_step", 1))
	var has_fav: bool = bool(payload.get("has_favorite", false))
	var sent_cnt: int = int(payload.get("sentiment_count", 0))
	var rom_cnt: int = int(payload.get("romance_count", 0))
	var extra_mv: int = int(payload.get("extra_moves", 0))
	var orb_col: Color = payload.get("accent_color", _accent) as Color
	var origins: Array = payload.get("orb_origins", []) as Array

	_score += pts
	_max_combo = maxi(_max_combo, combo_step)
	_turn_max_combo = maxi(_turn_max_combo, combo_step)

	if extra_mv > 0:
		_moves_left += extra_mv
		_refresh_moves_label(true)

	# Grow Passion multiplier (HuniePop Sentiment / Romance + cascade synergy!)
	var gain: float = 0.04 + float(sent_cnt) * 0.065 + float(rom_cnt) * 0.035
	if combo_step >= 2:
		gain += 0.09
		_turn_had_boost = true
	if sent_cnt > 0 or rom_cnt > 0 or extra_mv > 0:
		_turn_had_boost = true
	_passion_mult = clampf(_passion_mult + gain, 1.0, MAX_PASSION_MULT)
	_board.set_passion_multiplier(_passion_mult)
	_refresh_passion_ui()

	# Launch curved energy orbs toward side portrait progress bar
	var target_pos: Vector2 = _portrait_panel.get_meter_target_global_pos()
	for ov in origins:
		_orb_layer.spawn_orb(ov as Vector2, target_pos, orb_col)

	_portrait_panel.set_score(_score)
	if combo_step >= 2:
		_portrait_panel.celebrate_combo(combo_step, has_fav)

	# Live check for Stage 1 / Stage 2 / Stage 3 unlocks!
	var highest_new_stage: int = -1
	var any_fresh_unlock: bool = false
	for s in range(3):
		if s > _highest_stage_this_run and _score >= _thresholds[s]:
			_highest_stage_this_run = s
			highest_new_stage = s
			var fresh_unlock: bool = GameState.unlock_image(_level_idx, s)
			if fresh_unlock:
				any_fresh_unlock = true
				if not _newly_unlocked_stages.has(s):
					_newly_unlocked_stages.append(s)
	if highest_new_stage >= 0:
		_portrait_panel.reveal_stage(highest_new_stage, any_fresh_unlock)
		SfxPlayer.play_stage_unlock(highest_new_stage)


func _on_turn_settled() -> void:
	if _round_finished or _end_sequence_running:
		return

	# Gentle passion decay only on plain single-match turns with no boost gems
	if not _turn_had_boost and _turn_max_combo <= 1 and _passion_mult > 1.0:
		_passion_mult = maxf(1.0, _passion_mult - 0.07)
		_board.set_passion_multiplier(_passion_mult)
		_refresh_passion_ui()

	# Check Stage 3 Victory!
	if _highest_stage_this_run >= 2:
		_begin_victory_sequence()
	elif _moves_left <= 0:
		_begin_out_of_moves()


func _begin_victory_sequence() -> void:
	_end_sequence_running = true
	_round_finished = true
	_board.input_locked = true
	var gen: int = _scene_gen

	var bonus_moves: int = _moves_left
	var bonus_pts: int = 0
	if bonus_moves > 0:
		var flashes: int = mini(bonus_moves, 6)
		@warning_ignore("integer_division")
		var pts_per_flash: int = (bonus_moves * MOVE_BONUS_POINTS) / maxi(1, flashes)
		var rem_pts: int = (bonus_moves * MOVE_BONUS_POINTS) - pts_per_flash * flashes
		for i in range(flashes):
			if not is_inside_tree() or gen != _scene_gen:
				return
			var chunk: int = pts_per_flash + (rem_pts if i == flashes - 1 else 0)
			_score += chunk
			bonus_pts += chunk
			_board.spawn_bonus_firework("+%d MOVE BONUS!" % chunk, UiThemeFactory.ACCENT_GOLD_HOVER)
			_portrait_panel.set_score(_score)
			SfxPlayer.play_match(i + 2, true)
			await get_tree().create_timer(0.11).timeout

	if not is_inside_tree() or gen != _scene_gen:
		return
	var is_new_best: bool = GameState.record_score(_level_idx, _score, true)
	SfxPlayer.play_victory()
	_confetti_layer.launch(_accent, 95)
	await get_tree().create_timer(0.32).timeout
	if not is_inside_tree() or gen != _scene_gen:
		return
	_show_end_modal(true, bonus_moves, bonus_pts, is_new_best)


func _begin_out_of_moves() -> void:
	_end_sequence_running = true
	_round_finished = true
	_board.input_locked = true
	var is_new_best: bool = GameState.record_score(_level_idx, _score, false)
	SfxPlayer.play_out_of_moves()
	_show_end_modal(false, 0, 0, is_new_best)


func _show_end_modal(won: bool, bonus_moves: int, bonus_pts: int, is_new_best: bool) -> void:
	for ch in _end_card_holder.get_children():
		ch.queue_free()

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(610, 0)
	card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#1E1432", 0.98),
		UiThemeFactory.ACCENT_GOLD if won else _accent,
		24, 2, 28, 30, 24
	))
	_end_card_holder.add_child(card)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 14)
	card.add_child(col)

	var kicker := Label.new()
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kicker.text = "✦  LEVEL %d COMPLETE  ✦" % (_level_idx + 1) if won else "OUT OF MOVES  •  LEVEL %d" % (_level_idx + 1)
	kicker.add_theme_font_size_override("font_size", 12)
	kicker.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER if won else _accent.lightened(0.4))
	col.add_child(kicker)

	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = ("%s — Full Bloom!" % _level_data.level_title) if won else ("So Close with %s!" % _level_data.level_title)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	col.add_child(title)

	# 3 Stage Portrait Thumbnails Row
	var thumb_row := HBoxContainer.new()
	thumb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	thumb_row.add_theme_constant_override("separation", 12)
	col.add_child(thumb_row)

	var romans: PackedStringArray = ["I", "II", "III"]
	for s in range(3):
		var reached: bool = s <= _highest_stage_this_run
		var ever_unlocked: bool = GameState.is_image_unlocked(_level_idx, s)
		var is_new: bool = _newly_unlocked_stages.has(s)

		var t_card := PanelContainer.new()
		t_card.custom_minimum_size = Vector2(150, 198)
		t_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
			Color("#120A20"),
			UiThemeFactory.ACCENT_GOLD if (is_new or (won and s == 2)) else (_accent if ever_unlocked else UiThemeFactory.BORDER_SUBTLE),
			14, 2 if ever_unlocked else 1, 8, 5, 5
		))
		thumb_row.add_child(t_card)

		var holder := Control.new()
		holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		holder.clip_contents = true
		t_card.add_child(holder)

		var tr := TextureRect.new()
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.texture = GameState.get_stage_texture(_level_idx, s)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not ever_unlocked:
			tr.modulate = Color(0.14, 0.10, 0.22, 0.45)
		holder.add_child(tr)

		if not ever_unlocked:
			var lock_lbl := Label.new()
			lock_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
			lock_lbl.text = "🔒\n%s pts" % UiThemeFactory.format_points(_thresholds[s])
			lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lock_lbl.add_theme_font_size_override("font_size", 13)
			lock_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
			holder.add_child(lock_lbl)
		else:
			var click := Button.new()
			click.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			UiThemeFactory.make_empty_button(click)
			click.tooltip_text = "Click to view full size"
			var scopy: int = s
			click.pressed.connect(func() -> void:
				SfxPlayer.play_ui_click()
				_open_zoom(scopy)
			)
			holder.add_child(click)

		# Corner label strip
		var cap_bg := ColorRect.new()
		cap_bg.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		cap_bg.custom_minimum_size = Vector2(0, 26)
		cap_bg.color = Color(0.06, 0.03, 0.12, 0.82)
		cap_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(cap_bg)

		var cap_lbl := Label.new()
		cap_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cap_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cap_lbl.text = ("★ NEW! Stage %s" % romans[s]) if is_new else (("♥ Stage %s" % romans[s]) if reached else ("Stage %s" % romans[s]))
		cap_lbl.add_theme_font_size_override("font_size", 11)
		cap_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER if is_new else (UiThemeFactory.TEXT_PRIMARY if ever_unlocked else UiThemeFactory.TEXT_MUTED))
		cap_bg.add_child(cap_lbl)

	# Stats summary box
	var stat_panel := PanelContainer.new()
	stat_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#140C24"), UiThemeFactory.BORDER_SUBTLE, 14, 1, 0, 18, 12
	))
	col.add_child(stat_panel)

	var stat_row := HBoxContainer.new()
	stat_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stat_row.add_theme_constant_override("separation", 26)
	stat_panel.add_child(stat_row)

	_add_stat_chip(stat_row, "FINAL SCORE", UiThemeFactory.format_points(_score), UiThemeFactory.ACCENT_GOLD_HOVER)
	_add_stat_chip(stat_row, "NEW BEST!" if is_new_best else "BEST SCORE", UiThemeFactory.format_points(GameState.get_best_score(_level_idx)), UiThemeFactory.ACCENT_EMERALD if is_new_best else UiThemeFactory.TEXT_PRIMARY)
	_add_stat_chip(stat_row, "MAX COMBO", "%d×" % _max_combo, _accent.lightened(0.35))
	if won and bonus_moves > 0:
		_add_stat_chip(stat_row, "MOVE BONUS", "+%s (%d)" % [UiThemeFactory.format_points(bonus_pts), bonus_moves], UiThemeFactory.ACCENT_CYAN)
	else:
		_add_stat_chip(stat_row, "GALLERY", "%d / 3" % GameState.get_level_unlocked_count(_level_idx), UiThemeFactory.ACCENT_ROSE_HOVER)

	if not _newly_unlocked_stages.is_empty():
		var saved_lbl := Label.new()
		saved_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		saved_lbl.text = "★ %d new portrait%s permanently saved to your Gallery! (%d / %d total)" % [
			_newly_unlocked_stages.size(),
			"s" if _newly_unlocked_stages.size() > 1 else "",
			GameState.get_total_unlocked_images(),
			GameState.get_total_image_count(),
		]
		saved_lbl.add_theme_font_size_override("font_size", 12)
		saved_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_EMERALD)
		col.add_child(saved_lbl)

	# Action buttons
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 10)
	col.add_child(btn_row)

	var has_next: bool = _level_idx + 1 < GameState.get_level_count()
	if won and has_next:
		var next_btn := Button.new()
		next_btn.text = "Next Level (Lv %d) →" % (_level_idx + 2)
		next_btn.custom_minimum_size = Vector2(184, 44)
		UiThemeFactory.style_primary_button(next_btn, 12, 18, 10, 15, _accent)
		next_btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_start_level(_level_idx + 1)
		)
		btn_row.add_child(next_btn)
	else:
		var retry_btn := Button.new()
		retry_btn.text = "Play Again" if won else "Try Again ▶"
		retry_btn.custom_minimum_size = Vector2(150, 44)
		UiThemeFactory.style_primary_button(retry_btn, 12, 18, 10, 15, _accent)
		retry_btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_start_level(_level_idx)
		)
		btn_row.add_child(retry_btn)

	if won and has_next:
		var replay_btn := Button.new()
		replay_btn.text = "Replay"
		replay_btn.custom_minimum_size = Vector2(92, 44)
		UiThemeFactory.style_secondary_button(replay_btn, 12, 14, 10, 14)
		replay_btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_start_level(_level_idx)
		)
		btn_row.add_child(replay_btn)

	var view_gal_btn := Button.new()
	view_gal_btn.text = "Open Gallery"
	view_gal_btn.custom_minimum_size = Vector2(126, 44)
	UiThemeFactory.style_gold_button(view_gal_btn, 12, 14, 10, 14)
	view_gal_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_main_menu(GameState.MenuTab.GALLERY, _level_idx)
	)
	btn_row.add_child(view_gal_btn)

	var lv_btn := Button.new()
	lv_btn.text = "Levels"
	lv_btn.custom_minimum_size = Vector2(92, 44)
	UiThemeFactory.style_secondary_button(lv_btn, 12, 14, 10, 14)
	lv_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_main_menu(GameState.MenuTab.LEVELS)
	)
	btn_row.add_child(lv_btn)

	_end_overlay.visible = true
	_end_overlay.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_end_overlay, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _add_stat_chip(parent: HBoxContainer, label_txt: String, val_txt: String, val_col: Color) -> void:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	parent.add_child(box)

	var l := Label.new()
	l.text = label_txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	box.add_child(l)

	var v := Label.new()
	v.text = val_txt
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_theme_font_size_override("font_size", 18)
	v.add_theme_color_override("font_color", val_col)
	box.add_child(v)


func _on_hint_pressed() -> void:
	if _round_finished:
		return
	_board.show_hint()


func _on_shuffle_pressed() -> void:
	if _round_finished or _board.is_busy():
		return
	if _shuffles_left <= 0:
		SfxPlayer.play_invalid()
		return
	if _board.trigger_manual_shuffle():
		_shuffles_left -= 1
		_refresh_shuffle_btn()


func _on_toggle_mode_pressed() -> void:
	if _round_finished or _board.is_busy():
		return
	SfxPlayer.play_ui_click()
	GameState.set_slide_mode_enabled(not GameState.slide_mode_enabled)
	_board.set_slide_mode(GameState.slide_mode_enabled)
	_refresh_mode_ui()


func _on_restart_pressed() -> void:
	SfxPlayer.play_ui_click()
	if _moves_used == 0 or _round_finished:
		_start_level(_level_idx)
	else:
		_confirm_overlay.visible = true


func _refresh_moves_label(flash_gain: bool) -> void:
	_moves_value_label.text = str(_moves_left)
	var low: bool = _moves_left <= 5
	if flash_gain:
		_moves_value_label.add_theme_color_override("font_color", UiThemeFactory.ACCENT_EMERALD)
		_moves_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
			Color("#112B22"), UiThemeFactory.ACCENT_EMERALD, 12, 2, 0, 12, 4
		))
		var tw := create_tween()
		tw.tween_interval(0.55)
		tw.tween_callback(func() -> void:
			if is_inside_tree():
				_refresh_moves_label(false)
		)
	elif low:
		_moves_value_label.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CORAL)
		_moves_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
			Color("#331220"), UiThemeFactory.ACCENT_CORAL, 12, 2, 0, 12, 4
		))
	else:
		_moves_value_label.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		_moves_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
			Color("#140D22"), _accent.darkened(0.25), 12, 1, 0, 12, 4
		))


func _refresh_passion_ui() -> void:
	_passion_label.text = "🔥 Passion  %.2f×" % _passion_mult
	_passion_bar.value = _passion_mult
	var ratio: float = (_passion_mult - 1.0) / (MAX_PASSION_MULT - 1.0)
	var fill_col: Color = _accent.lerp(UiThemeFactory.ACCENT_GOLD, clampf(ratio, 0.0, 1.0))
	_passion_bar.add_theme_stylebox_override("fill", UiThemeFactory.make_progress_fill(fill_col, 4))


func _refresh_sound_btn() -> void:
	_sound_btn.text = "🔊" if GameState.sound_enabled else "🔇"
	UiThemeFactory.style_secondary_button(_sound_btn, 10, 8, 6, 15, GameState.sound_enabled, _accent)


func _refresh_mode_ui() -> void:
	if GameState.slide_mode_enabled:
		_mode_btn.text = "Slide Mode"
		_mode_tip_label.text = "Drag any row or column (wraps!) • 4-match = +1 move"
	else:
		_mode_btn.text = "Swap Mode"
		_mode_tip_label.text = "Swap adjacent gems (+12% bonus) • 4-match = +1 move"
	UiThemeFactory.style_secondary_button(_mode_btn, 10, 10, 6, 12, GameState.slide_mode_enabled, _accent)


func _refresh_shuffle_btn() -> void:
	_shuffle_btn.text = "⇄ Shuffle (%d)" % _shuffles_left
	_shuffle_btn.disabled = _shuffles_left <= 0


class _GameBackdrop extends Control:
	var _accent: Color = UiThemeFactory.ACCENT_ROSE
	var _time: float = 0.0
	var _orbs: Array[Dictionary] = []

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 2026
		for i in range(18):
			_orbs.append({
				"x": rng.randf(),
				"y": rng.randf(),
				"r": rng.randf_range(26.0, 96.0),
				"spd": rng.randf_range(0.008, 0.022),
				"phase": rng.randf_range(0.0, TAU),
				"a": rng.randf_range(0.03, 0.09),
			})

	func set_accent(col: Color) -> void:
		_accent = col
		queue_redraw()

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var top_col: Color = Color("#110A1D").lerp(_accent.darkened(0.82), 0.38)
		var bot_col: Color = Color("#1D112E").lerp(_accent.darkened(0.68), 0.45)
		var poly := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
		var cols := PackedColorArray([top_col, top_col.lightened(0.04), bot_col, bot_col.darkened(0.06)])
		draw_polygon(poly, cols)

		for o in _orbs:
			var ox: float = (float(o["x"]) + sin(_time * 0.28 + float(o["phase"])) * 0.03) * w
			var oy: float = fposmod(float(o["y"]) - _time * float(o["spd"]), 1.15) * h - 40.0
			var c: Color = _accent.lightened(0.25)
			c.a = float(o["a"])
			draw_circle(Vector2(ox, oy), float(o["r"]), c)


class _FlyingOrbLayer extends Control:
	signal orb_arrived
	var _orbs: Array[Dictionary] = []

	func _ready() -> void:
		set_process(false)

	func clear_all() -> void:
		_orbs.clear()
		set_process(false)
		queue_redraw()

	func spawn_orb(start_global: Vector2, end_global: Vector2, col: Color) -> void:
		var xform: Transform2D = get_global_transform_with_canvas().affine_inverse()
		var p0: Vector2 = xform * start_global
		var p2: Vector2 = xform * end_global
		var mid: Vector2 = (p0 + p2) * 0.5 + Vector2(randf_range(-40.0, 40.0), randf_range(-130.0, -50.0))
		_orbs.append({
			"p0": p0,
			"p1": mid,
			"p2": p2,
			"t": 0.0,
			"dur": randf_range(0.36, 0.54),
			"col": col.lightened(0.28),
			"r": randf_range(5.0, 8.0),
		})
		set_process(true)

	func _process(delta: float) -> void:
		for i in range(_orbs.size() - 1, -1, -1):
			var o: Dictionary = _orbs[i]
			var t: float = float(o["t"]) + delta / float(o["dur"])
			if t >= 1.0:
				_orbs.remove_at(i)
				orb_arrived.emit()
			else:
				o["t"] = t
				_orbs[i] = o
		queue_redraw()
		if _orbs.is_empty():
			set_process(false)

	func _draw() -> void:
		for o in _orbs:
			var t: float = float(o["t"])
			var u: float = 1.0 - pow(1.0 - t, 2.2)
			var p0: Vector2 = o["p0"] as Vector2
			var p1: Vector2 = o["p1"] as Vector2
			var p2: Vector2 = o["p2"] as Vector2
			var pos: Vector2 = (1.0 - u) * (1.0 - u) * p0 + 2.0 * (1.0 - u) * u * p1 + u * u * p2
			var col: Color = o["col"] as Color
			var r: float = float(o["r"]) * (0.65 + 0.5 * sin(t * PI))
			draw_circle(pos, r * 2.1, Color(col.r, col.g, col.b, 0.28))
			draw_circle(pos, r, col)
			draw_circle(pos, r * 0.45, Color("#FFFFFF", 0.92))


class _ConfettiLayer extends Control:
	var _bits: Array[Dictionary] = []

	func _ready() -> void:
		set_process(false)

	func clear_all() -> void:
		_bits.clear()
		set_process(false)
		queue_redraw()

	func launch(accent: Color, count: int) -> void:
		var w: float = maxf(640.0, size.x)
		var palette: Array[Color] = [
			accent,
			accent.lightened(0.35),
			UiThemeFactory.ACCENT_GOLD,
			Color("#FFE89E"),
			Color("#FF7EAE"),
			Color("#64F2E8"),
		]
		for i in range(count):
			_bits.append({
				"pos": Vector2(randf_range(0.0, w), randf_range(-180.0, -10.0)),
				"vel": Vector2(randf_range(-80.0, 80.0), randf_range(120.0, 310.0)),
				"sz": randf_range(5.0, 10.0),
				"rot": randf_range(0.0, TAU),
				"spin": randf_range(-6.0, 6.0),
				"col": palette[i % palette.size()],
				"life": 0.0,
				"dur": randf_range(2.6, 4.4),
			})
		set_process(true)

	func _process(delta: float) -> void:
		for i in range(_bits.size() - 1, -1, -1):
			var b: Dictionary = _bits[i]
			b["life"] = float(b["life"]) + delta
			if float(b["life"]) >= float(b["dur"]) or (b["pos"] as Vector2).y > size.y + 40.0:
				_bits.remove_at(i)
			else:
				var pos: Vector2 = b["pos"] as Vector2
				var vel: Vector2 = b["vel"] as Vector2
				pos += vel * delta
				pos.x += sin(float(b["life"]) * 4.0 + float(b["spin"])) * 32.0 * delta
				b["pos"] = pos
				b["rot"] = float(b["rot"]) + float(b["spin"]) * delta
				_bits[i] = b
		queue_redraw()
		if _bits.is_empty():
			set_process(false)

	func _draw() -> void:
		for b in _bits:
			var t: float = float(b["life"]) / float(b["dur"])
			var c: Color = b["col"] as Color
			c.a = clampf(1.0 - maxf(0.0, t - 0.72) / 0.28, 0.0, 1.0)
			var pos: Vector2 = b["pos"] as Vector2
			var sz: float = float(b["sz"])
			var r: float = float(b["rot"])
			var dx := Vector2(cos(r), sin(r)) * sz
			var dy := Vector2(-sin(r), cos(r)) * (sz * 0.52)
			draw_colored_polygon(PackedVector2Array([pos - dx - dy, pos + dx - dy, pos + dx + dy, pos - dx + dy]), c)
