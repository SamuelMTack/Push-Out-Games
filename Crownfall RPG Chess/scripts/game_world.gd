extends Control
## Main Split-Stage Tactical RPG Chess Arena for Crownfall RPG Chess.
## Left: Army Strength, Captured Trays & Live Chronicle Log.
## Center: Interactive 4K BoardCanvas with VFX & floating XP popups.
## Right: Selected Hero Inspector (giant portrait, XP/Level bar, Passive, Signature Ability + [Q] Cast).

const ICON_TEX := preload("res://assets/branding/crownfall_icon.png")
const BACKDROP_SHADER := preload("res://shaders/throne_backdrop.gdshader")
const SHIMMER_SHADER := preload("res://shaders/arcane_shimmer.gdshader")
const BOARD_CANVAS_SCRIPT := preload("res://scripts/board_canvas.gd")
const SETTINGS_MODAL_SCRIPT := preload("res://scripts/settings_modal.gd")

var _engine: ChessEngine
var _board: BoardCanvas
var _bg_mat: ShaderMaterial
var _bg_time: float = 0.0
var _tension_pulse: float = 0.0

# AI state
var _vs_ai: bool = true
var _ai_side: int = RpgData.SIDE_BLACK
var _ai_depth: int = 2
var _ai_ability_chance: float = 0.80
var _ai_thinking: bool = false
var _ai_timer: float = 0.0
var _match_recorded: bool = false

# Header widgets
var _turn_lbl: Label
var _mode_lbl: Label
var _undo_btn: Button
var _fullscreen_btn: Button

# Left column widgets
var _left_col: VBoxContainer
var _black_power_lbl: Label
var _black_caps_lbl: Label
var _white_power_lbl: Label
var _white_caps_lbl: Label
var _log_vbox: VBoxContainer
var _log_entries: Array[Dictionary] = []

# Right column Hero Inspector widgets
var _right_col: VBoxContainer
var _insp_portrait: Control
var _insp_piece_data: Dictionary = {}
var _insp_name_lbl: Label
var _insp_class_lbl: Label
var _insp_status_lbl: Label
var _insp_xp_lbl: Label
var _insp_xp_bar: ProgressBar
var _insp_passive_lbl: Label
var _insp_ability_title: Label
var _insp_ability_desc: Label
var _insp_lv3_lbl: Label
var _cast_btn: Button
var _cast_shimmer: ColorRect

# Modals
var _settings_modal: Control = null
var _promo_modal: Control = null
var _codex_modal: Control = null
var _end_modal: Control = null
var _pending_promo_action: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	GameSettings.in_match_scene = true
	_engine = ChessEngine.new()
	_build_layout()
	_start_new_match()
	GameSettings.display_changed.connect(_update_fullscreen_btn)
	resized.connect(_update_side_widths)
	_update_fullscreen_btn()
	_update_side_widths()


func _exit_tree() -> void:
	GameSettings.in_match_scene = false
	GameSettings.match_intense = false
	if GameSettings.display_changed.is_connected(_update_fullscreen_btn):
		GameSettings.display_changed.disconnect(_update_fullscreen_btn)


func _start_new_match() -> void:
	_close_overlays()
	_engine.setup_match(GameSettings.selected_mode_id)
	var mdef: Dictionary = _engine.mode_def
	_vs_ai = bool(mdef.get("vs_ai", true))
	_ai_side = RpgData.SIDE_BLACK
	_ai_depth = int(mdef.get("ai_depth", 2))
	_ai_ability_chance = float(mdef.get("ai_ability_chance", 0.8))
	_ai_thinking = false
	_ai_timer = 0.0
	_match_recorded = false
	_pending_promo_action = {}

	_board.engine = _engine
	_board.selected_sq = Vector2i(-1, -1)
	_board.ability_mode = false
	_board.legal_moves = []
	_board.legal_abilities = []
	_board.flipped = false

	_log_entries.clear()
	_append_log("⚔ Match Begun: %s" % String(mdef["name"]), UiTheme.ACCENT_GOLD)
	_append_log("Tip: Capture enemies for XP & press [Q] to cast Hero Abilities!", UiTheme.ACCENT_CYAN)

	GameSettings.match_intense = bool(mdef.get("boss_shields", false)) or int(mdef.get("white_start_lv", 1)) >= 3
	MusicManager.refresh_music()

	# Pre-inspect White Queen so inspector looks alive immediately
	var q_p: Variant = _engine.get_piece(Vector2i(3, 7))
	if q_p != null:
		_insp_piece_data = q_p
	_refresh_all_ui()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_ESCAPE:
		if is_instance_valid(_codex_modal):
			_codex_modal.queue_free()
			_codex_modal = null
			get_viewport().set_input_as_handled()
			return
		if _board.ability_mode:
			_set_ability_mode(false)
			get_viewport().set_input_as_handled()
			return
		if not is_instance_valid(_settings_modal) and not is_instance_valid(_promo_modal):
			_open_settings()
			get_viewport().set_input_as_handled()
			return

	if is_instance_valid(_settings_modal) or is_instance_valid(_promo_modal) or is_instance_valid(_end_modal):
		return

	if event.keycode == KEY_Q:
		_on_cast_ability_pressed()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_H:
		_toggle_codex_modal()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_bg_time += delta
	if _tension_pulse > 0.0:
		_tension_pulse = maxf(0.0, _tension_pulse - delta * 1.1)
	if _bg_mat != null:
		_bg_mat.set_shader_parameter("time_sec", _bg_time)
		var chk_floor: float = 0.25 if (_engine != null and not _engine.game_over and _engine.is_in_check(_engine.turn)) else 0.0
		_bg_mat.set_shader_parameter("tension_pulse", maxf(_tension_pulse, chk_floor))

	if _insp_portrait != null:
		_insp_portrait.queue_redraw()

	if _ai_thinking and not _engine.game_over:
		_ai_timer -= delta
		if _ai_timer <= 0.0:
			_ai_thinking = false
			_execute_ai_turn()


# ==============================================================================
# 3-PANEL TACTICAL LAYOUT
# ==============================================================================

func _build_layout() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_mat = ShaderMaterial.new()
	_bg_mat.shader = BACKDROP_SHADER
	bg.material = _bg_mat
	add_child(bg)

	var root_v := VBoxContainer.new()
	root_v.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_v.add_theme_constant_override("separation", 0)
	add_child(root_v)

	_build_top_header(root_v)

	var pad := MarginContainer.new()
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 12)
	pad.add_theme_constant_override("margin_right", 12)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 10)
	root_v.add_child(pad)

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 12)
	pad.add_child(split)

	_build_left_chronicle(split)

	_board = BOARD_CANVAS_SCRIPT.new() as BoardCanvas
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board.tile_clicked.connect(_on_tile_clicked)
	_board.tile_hovered.connect(_on_tile_hovered)
	split.add_child(_board)

	_build_right_inspector(split)


func _build_top_header(parent: VBoxContainer) -> void:
	var bar := PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, 52)
	bar.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.08, 0.06, 0.13, 0.94), UiTheme.BORDER_BRONZE, 0, 1, 0, 14, 5
	))
	parent.add_child(bar)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 9)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(h)

	var ico := TextureRect.new()
	ico.texture = ICON_TEX
	ico.custom_minimum_size = Vector2(34, 34)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(ico)

	h.add_child(UiTheme.make_label("CROWNFALL RPG CHESS", 15, UiTheme.ACCENT_GOLD, true))

	_mode_lbl = UiTheme.make_label("", 12, UiTheme.TEXT_SOFT)
	h.add_child(_mode_lbl)

	var sp1 := Control.new()
	sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp1)

	var turn_panel := PanelContainer.new()
	turn_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_CARD, UiTheme.BORDER_GOLD, 8, 1, 0, 14, 4
	))
	h.add_child(turn_panel)
	_turn_lbl = UiTheme.make_label("Ivory Order's Turn — Turn 1", 14, UiTheme.ACCENT_GOLD, true)
	turn_panel.add_child(_turn_lbl)

	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp2)

	var codex_btn := Button.new()
	codex_btn.text = "CODEX [H]"
	UiTheme.style_button(codex_btn, UiTheme.BORDER_PURPLE, 12, false, 7, 9, 4)
	codex_btn.pressed.connect(_toggle_codex_modal)
	h.add_child(codex_btn)

	_undo_btn = Button.new()
	_undo_btn.text = "UNDO"
	UiTheme.style_button(_undo_btn, UiTheme.BORDER_CYAN, 12, false, 7, 9, 4)
	_undo_btn.pressed.connect(_on_undo_pressed)
	h.add_child(_undo_btn)

	var flip_btn := Button.new()
	flip_btn.text = "FLIP"
	UiTheme.style_button(flip_btn, UiTheme.BORDER_SLATE, 12, false, 7, 9, 4)
	flip_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_board.flipped = not _board.flipped
	)
	h.add_child(flip_btn)

	var new_btn := Button.new()
	new_btn.text = "RESTART"
	UiTheme.style_button(new_btn, UiTheme.BORDER_EMERALD, 12, false, 7, 9, 4)
	new_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_start_new_match()
	)
	h.add_child(new_btn)

	_fullscreen_btn = Button.new()
	_fullscreen_btn.text = "FULLSCREEN"
	UiTheme.style_button(_fullscreen_btn, UiTheme.BORDER_SLATE, 12, false, 7, 9, 4)
	_fullscreen_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameSettings.toggle_fullscreen()
	)
	h.add_child(_fullscreen_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS"
	UiTheme.style_button(set_btn, UiTheme.BORDER_SLATE, 12, false, 7, 9, 4)
	set_btn.pressed.connect(_open_settings)
	h.add_child(set_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MENU"
	UiTheme.style_button(menu_btn, UiTheme.BORDER_SLATE, 12, false, 7, 9, 4)
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	h.add_child(menu_btn)


func _build_left_chronicle(parent: HBoxContainer) -> void:
	_left_col = VBoxContainer.new()
	_left_col.custom_minimum_size = Vector2(280, 0)
	_left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left_col.add_theme_constant_override("separation", 9)
	parent.add_child(_left_col)

	# Obsidian Court Army Card
	var b_panel := PanelContainer.new()
	b_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.12, 0.08, 0.16, 0.90), UiTheme.BORDER_CRIMSON, 10, 1, 0, 12, 9
	))
	_left_col.add_child(b_panel)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 4)
	b_panel.add_child(bv)
	bv.add_child(UiTheme.make_label("OBSIDIAN COURT (BLACK)", 12, UiTheme.ACCENT_CRIMSON, true))
	_black_power_lbl = UiTheme.make_label("Material: 39  •  Total Hero Lv: 16", 12, UiTheme.TEXT_IVORY)
	bv.add_child(_black_power_lbl)
	_black_caps_lbl = UiTheme.make_label("Captured Ivory: None", 11, UiTheme.TEXT_MUTED)
	_black_caps_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bv.add_child(_black_caps_lbl)

	# Ivory Order Army Card
	var w_panel := PanelContainer.new()
	w_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.12, 0.10, 0.17, 0.90), UiTheme.BORDER_GOLD, 10, 1, 0, 12, 9
	))
	_left_col.add_child(w_panel)
	var wv := VBoxContainer.new()
	wv.add_theme_constant_override("separation", 4)
	w_panel.add_child(wv)
	wv.add_child(UiTheme.make_label("IVORY ORDER (WHITE)", 12, UiTheme.ACCENT_GOLD, true))
	_white_power_lbl = UiTheme.make_label("Material: 39  •  Total Hero Lv: 16", 12, UiTheme.TEXT_IVORY)
	wv.add_child(_white_power_lbl)
	_white_caps_lbl = UiTheme.make_label("Captured Obsidian: None", 11, UiTheme.TEXT_MUTED)
	_white_caps_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wv.add_child(_white_caps_lbl)

	# Live Battle Chronicle Log
	var log_panel := PanelContainer.new()
	log_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.09, 0.07, 0.14, 0.90), UiTheme.BORDER_SLATE, 10, 1, 0, 12, 10
	))
	_left_col.add_child(log_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	log_panel.add_child(lv)
	lv.add_child(UiTheme.make_label("BATTLE CHRONICLE", 12, UiTheme.ACCENT_GOLD, true))

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(sc)

	_log_vbox = VBoxContainer.new()
	_log_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_vbox.add_theme_constant_override("separation", 4)
	sc.add_child(_log_vbox)


func _build_right_inspector(parent: HBoxContainer) -> void:
	_right_col = VBoxContainer.new()
	_right_col.custom_minimum_size = Vector2(315, 0)
	_right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_col.add_theme_constant_override("separation", 9)
	parent.add_child(_right_col)

	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.10, 0.08, 0.16, 0.92), UiTheme.BORDER_BRONZE, 12, 2, 10, 14, 12
	))
	_right_col.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)

	v.add_child(UiTheme.make_label("SELECTED HERO INSPECTOR", 11, UiTheme.ACCENT_GOLD, true))

	# Portrait + Identity Row
	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 10)
	v.add_child(top_h)

	var port_frame := PanelContainer.new()
	port_frame.custom_minimum_size = Vector2(88, 88)
	port_frame.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_CARD, UiTheme.BORDER_GOLD, 10, 1, 0, 4, 4
	))
	top_h.add_child(port_frame)

	_insp_portrait = Control.new()
	_insp_portrait.custom_minimum_size = Vector2(78, 78)
	_insp_portrait.draw.connect(_draw_inspector_portrait)
	port_frame.add_child(_insp_portrait)

	var id_v := VBoxContainer.new()
	id_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	id_v.alignment = BoxContainer.ALIGNMENT_CENTER
	id_v.add_theme_constant_override("separation", 3)
	top_h.add_child(id_v)

	_insp_name_lbl = UiTheme.make_label("Select a Piece", 17, UiTheme.TEXT_IVORY, true)
	_insp_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	id_v.add_child(_insp_name_lbl)

	_insp_class_lbl = UiTheme.make_label("Click any hero on the board", 12, UiTheme.ACCENT_CYAN)
	_insp_class_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	id_v.add_child(_insp_class_lbl)

	_insp_status_lbl = UiTheme.make_label("", 11, UiTheme.ACCENT_EMERALD)
	_insp_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	id_v.add_child(_insp_status_lbl)

	# XP Progress Bar
	_insp_xp_lbl = UiTheme.make_label("Level 1 Initiate  •  XP: 0 / 40", 12, UiTheme.ACCENT_GOLD)
	v.add_child(_insp_xp_lbl)

	_insp_xp_bar = ProgressBar.new()
	_insp_xp_bar.min_value = 0.0
	_insp_xp_bar.max_value = 1.0
	_insp_xp_bar.value = 0.0
	_insp_xp_bar.show_percentage = false
	_insp_xp_bar.custom_minimum_size = Vector2(0, 11)
	UiTheme.style_progress_bar(_insp_xp_bar, UiTheme.ACCENT_GOLD, 5)
	v.add_child(_insp_xp_bar)

	v.add_child(HSeparator.new())

	# Class Passive Box
	var pas_panel := PanelContainer.new()
	pas_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_CARD, UiTheme.BORDER_SLATE, 9, 1, 0, 10, 8
	))
	v.add_child(pas_panel)
	_insp_passive_lbl = UiTheme.make_label("", 12, UiTheme.TEXT_SOFT)
	_insp_passive_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pas_panel.add_child(_insp_passive_lbl)

	# Signature Active Ability Box
	var ab_panel := PanelContainer.new()
	ab_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ab_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_CARD_ALT, UiTheme.BORDER_PURPLE, 10, 1, 0, 11, 9
	))
	v.add_child(ab_panel)

	var ab_v := VBoxContainer.new()
	ab_v.add_theme_constant_override("separation", 6)
	ab_panel.add_child(ab_v)

	_insp_ability_title = UiTheme.make_label("SIGNATURE ABILITY", 13, UiTheme.ACCENT_PURPLE, true)
	ab_v.add_child(_insp_ability_title)

	_insp_ability_desc = UiTheme.make_label("", 12, UiTheme.TEXT_IVORY)
	_insp_ability_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ab_v.add_child(_insp_ability_desc)

	_insp_lv3_lbl = UiTheme.make_label("", 11, UiTheme.ACCENT_CYAN)
	_insp_lv3_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_lv3_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ab_v.add_child(_insp_lv3_lbl)

	# Glowing [Q] Cast Ability Button
	_cast_btn = Button.new()
	_cast_btn.text = "SELECT A HERO"
	_cast_btn.custom_minimum_size = Vector2(0, 48)
	_cast_btn.clip_contents = true
	UiTheme.style_button(_cast_btn, UiTheme.BORDER_PURPLE, 14, true, 9, 12, 8)
	_cast_btn.pressed.connect(_on_cast_ability_pressed)
	ab_v.add_child(_cast_btn)

	var smat := ShaderMaterial.new()
	smat.shader = SHIMMER_SHADER
	smat.set_shader_parameter("sheen_color", Color(0.82, 0.56, 1.0, 1.0))
	smat.set_shader_parameter("intensity", 0.28)
	_cast_shimmer = ColorRect.new()
	_cast_shimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cast_shimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cast_shimmer.color = Color.WHITE
	_cast_shimmer.material = smat
	_cast_shimmer.visible = false
	_cast_btn.add_child(_cast_shimmer)

	var tips := UiTheme.make_label("Left-Click: Select/Move  •  [Q] or Right-Click: Cast Ability  •  [H]: Ability Codex", 11, UiTheme.TEXT_MUTED)
	tips.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tips.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(tips)


func _draw_inspector_portrait() -> void:
	if _insp_piece_data.is_empty():
		return
	var s: float = minf(_insp_portrait.size.x, _insp_portrait.size.y)
	PieceRenderer.draw_piece(_insp_portrait, _insp_portrait.size * 0.5, s * 0.92, _insp_piece_data, _bg_time, false, 1.0)


func _update_side_widths() -> void:
	if _left_col == null or _right_col == null:
		return
	var w: float = size.x
	if w <= 10.0:
		return
	var lw: float = clampf(w * 0.22, 240.0, 340.0)
	var rw: float = clampf(w * 0.25, 280.0, 380.0)
	_left_col.custom_minimum_size = Vector2(lw, 0.0)
	_right_col.custom_minimum_size = Vector2(rw, 0.0)


# ==============================================================================
# BOARD INTERACTION & TURN EXECUTION
# ==============================================================================

func _is_human_turn() -> bool:
	if _engine.game_over or _ai_thinking or is_instance_valid(_promo_modal):
		return false
	if _vs_ai and _engine.turn == _ai_side:
		return false
	return true


func _on_tile_hovered(sq: Vector2i) -> void:
	# If nothing is selected yet, hovering previews any piece on the board!
	if _board.selected_sq.x < 0 and ChessEngine.in_bounds(sq):
		var p: Variant = _engine.get_piece(sq)
		if p != null:
			_insp_piece_data = p
			_refresh_inspector()


func _on_tile_clicked(sq: Vector2i, right_click: bool) -> void:
	if not ChessEngine.in_bounds(sq):
		return
	if right_click:
		if _board.selected_sq.x >= 0 and _is_human_turn():
			_on_cast_ability_pressed()
		return

	var clicked_piece: Variant = _engine.get_piece(sq)

	# Allow inspecting any piece even while AI thinks
	if not _is_human_turn():
		if clicked_piece != null:
			_insp_piece_data = clicked_piece
			_refresh_inspector()
		return

	# 1. If Ability Targeting Mode is active, check if clicked square is a legal Ability target!
	if _board.ability_mode and _board.selected_sq.x >= 0:
		for ab in _board.legal_abilities:
			if ab["to"] == sq:
				_commit_player_action(ab)
				return
		# Clicking elsewhere exits ability mode cleanly
		_set_ability_mode(false)
		if clicked_piece != null and int(clicked_piece["side"]) == _engine.turn:
			_select_square(sq)
		return

	# 2. If a piece is already selected, check if clicked square is a legal Standard Move!
	if _board.selected_sq.x >= 0:
		for mv in _board.legal_moves:
			if mv["to"] == sq:
				_commit_player_action(mv)
				return

	# 3. Otherwise select clicked allied piece (or inspect enemy piece)
	if clicked_piece != null:
		_insp_piece_data = clicked_piece
		if int(clicked_piece["side"]) == _engine.turn:
			if int(clicked_piece["stunned"]) > 0:
				SfxPlayer.play_error()
				_append_log("❄ %s is STUNNED and cannot act this turn!" % String(clicked_piece["name"]), UiTheme.ACCENT_CYAN)
				_board.selected_sq = sq
				_board.legal_moves = []
				_board.legal_abilities = []
				_board.ability_mode = false
				_refresh_inspector()
			else:
				SfxPlayer.play_ui_click()
				_select_square(sq)
		else:
			_board.selected_sq = Vector2i(-1, -1)
			_board.legal_moves = []
			_board.legal_abilities = []
			_board.ability_mode = false
			_refresh_inspector()
	else:
		_board.selected_sq = Vector2i(-1, -1)
		_board.legal_moves = []
		_board.legal_abilities = []
		_board.ability_mode = false
		_refresh_inspector()


func _select_square(sq: Vector2i) -> void:
	_board.selected_sq = sq
	_board.ability_mode = false
	_board.legal_moves = _engine.get_legal_moves(sq)
	_board.legal_abilities = _engine.get_legal_abilities(sq)
	var p: Variant = _engine.get_piece(sq)
	if p != null:
		_insp_piece_data = p
	_refresh_inspector()


func _set_ability_mode(on: bool) -> void:
	_board.ability_mode = on
	_refresh_inspector()


func _on_cast_ability_pressed() -> void:
	if not _is_human_turn() or _board.selected_sq.x < 0:
		return
	var p: Variant = _engine.get_piece(_board.selected_sq)
	if p == null or int(p["side"]) != _engine.turn:
		return
	if _board.ability_mode:
		SfxPlayer.play_ui_click()
		_set_ability_mode(false)
		return
	if _board.legal_abilities.is_empty():
		SfxPlayer.play_error()
		return
	# King's Royal Rally has a single self-target -> cast immediately!
	if _board.legal_abilities.size() == 1 and String(_board.legal_abilities[0]["ability"]) == "king_rally":
		_commit_player_action(_board.legal_abilities[0])
		return
	SfxPlayer.play_ui_click()
	_set_ability_mode(true)


func _commit_player_action(act: Dictionary) -> void:
	if bool(act.get("promo", false)):
		_pending_promo_action = act
		_show_promotion_modal()
		return
	_finalize_action(act, RpgData.TYPE_QUEEN, true)


func _finalize_action(act: Dictionary, promote_to: String, record_undo: bool) -> void:
	var actor_before: Variant = _engine.get_piece(act["from"])
	var actor_type: String = String(actor_before["type"]) if actor_before != null else RpgData.TYPE_PAWN
	var res: Dictionary = _engine.execute_action(act, promote_to, record_undo)
	if not bool(res.get("ok", false)):
		return

	_board.selected_sq = Vector2i(-1, -1)
	_board.ability_mode = false
	_board.legal_moves = []
	_board.legal_abilities = []

	var events: Array[Dictionary] = res["events"]
	_board.trigger_action_vfx(events)
	_play_event_audio(act, actor_type, events)

	var log_txt: String = String(res.get("log", ""))
	if not log_txt.is_empty():
		var col: Color = UiTheme.ACCENT_PURPLE if String(act["kind"]) == "ability" else UiTheme.TEXT_IVORY
		_append_log(log_txt, col)

	for ev in events:
		if String(ev["type"]) == "level_up":
			_append_log("★ LEVEL UP! %s reached Level %d!" % [String(ev["name"]), int(ev["level"])], UiTheme.ACCENT_GOLD)
		elif String(ev["type"]) == "check":
			_append_log("⚠ CHECK on %s!" % RpgData.side_name(_engine.turn), UiTheme.ACCENT_CRIMSON)
			_tension_pulse = 1.0

	if String(act["kind"]) == "ability":
		_tension_pulse = maxf(_tension_pulse, 0.65)

	# Keep inspector synced to the piece that just moved/acted
	var moved_p: Variant = _engine.get_piece(act["to"])
	if moved_p == null:
		moved_p = _engine.get_piece(act["from"])
	if moved_p != null:
		_insp_piece_data = moved_p

	# Escalate adaptive music when champions hit Lv3+ or King is in Check
	if _engine.peak_hero_level >= 3 or bool(res.get("in_check", false)):
		if not GameSettings.match_intense:
			GameSettings.match_intense = true
			MusicManager.refresh_music()

	_refresh_all_ui()

	if _engine.game_over:
		_handle_match_over()
	elif _vs_ai and _engine.turn == _ai_side:
		_ai_thinking = true
		_ai_timer = 0.44
		_refresh_header()


func _execute_ai_turn() -> void:
	if _engine.game_over or _engine.turn != _ai_side:
		return
	var act: Dictionary = _engine.choose_ai_action(_ai_side, _ai_depth, _ai_ability_chance)
	if act.is_empty():
		return
	# Do not push an extra undo snapshot on AI reply so Undo rewinds the player's full turn!
	_finalize_action(act, RpgData.TYPE_QUEEN, false)


func _play_event_audio(act: Dictionary, actor_type: String, events: Array[Dictionary]) -> void:
	var has_cap: bool = false
	var has_shield_break: bool = false
	var has_shield_gain: bool = false
	var has_lvl: bool = false
	var has_chk: bool = false
	for ev in events:
		match String(ev["type"]):
			"move":
				if bool(ev.get("capture", false)):
					has_cap = true
			"shield_break":
				has_shield_break = true
			"shield_gain":
				has_shield_gain = true
			"level_up":
				has_lvl = true
			"check":
				has_chk = true

	if String(act["kind"]) == "ability":
		SfxPlayer.play_ability(actor_type)
	elif has_shield_break:
		SfxPlayer.play_shield_block()
	elif has_cap:
		SfxPlayer.play_capture()
	else:
		SfxPlayer.play_move()

	if has_shield_gain and String(act["kind"]) != "ability":
		SfxPlayer.play_shield_grant()
	if has_lvl:
		SfxPlayer.play_level_up()
	if has_chk and not _engine.game_over:
		SfxPlayer.play_check()


func _on_undo_pressed() -> void:
	if _ai_thinking or not _engine.can_undo():
		SfxPlayer.play_error()
		return
	SfxPlayer.play_ui_click()
	_engine.undo_last_turn()
	_board.selected_sq = Vector2i(-1, -1)
	_board.ability_mode = false
	_board.legal_moves = []
	_board.legal_abilities = []
	_append_log("↩ Rewound last turn.", UiTheme.ACCENT_CYAN)
	_refresh_all_ui()


# ==============================================================================
# UI SYNCHRONIZATION
# ==============================================================================

func _refresh_all_ui() -> void:
	_refresh_header()
	_refresh_armies()
	_refresh_inspector()


func _refresh_header() -> void:
	if _mode_lbl != null:
		_mode_lbl.text = "— %s" % String(_engine.mode_def.get("name", ""))
	if _undo_btn != null:
		_undo_btn.disabled = _ai_thinking or (not _engine.can_undo()) or _engine.game_over

	if _turn_lbl == null:
		return
	if _engine.game_over:
		_turn_lbl.text = _engine.game_over_reason
		_turn_lbl.add_theme_color_override("font_color", UiTheme.ACCENT_GOLD)
	elif _ai_thinking:
		_turn_lbl.text = "Obsidian AI Thinking… (Turn %d)" % _engine.turn_number
		_turn_lbl.add_theme_color_override("font_color", UiTheme.ACCENT_CRIMSON)
	elif _engine.is_in_check(_engine.turn):
		_turn_lbl.text = "⚠ CHECK! %s to Respond (Turn %d)" % [RpgData.side_name(_engine.turn), _engine.turn_number]
		_turn_lbl.add_theme_color_override("font_color", UiTheme.ACCENT_CRIMSON)
	else:
		var side_col: Color = UiTheme.ACCENT_GOLD if _engine.turn == RpgData.SIDE_WHITE else UiTheme.ACCENT_CRIMSON
		_turn_lbl.text = "%s's Turn — Turn %d" % [RpgData.side_name(_engine.turn), _engine.turn_number]
		_turn_lbl.add_theme_color_override("font_color", side_col)


func _refresh_armies() -> void:
	var bp: Dictionary = _engine.get_army_power(RpgData.SIDE_BLACK)
	var wp: Dictionary = _engine.get_army_power(RpgData.SIDE_WHITE)
	_black_power_lbl.text = "Material: %d  •  Army Lv: %d  •  Units: %d" % [int(bp["material"]), int(bp["levels"]), int(bp["count"])]
	_white_power_lbl.text = "Material: %d  •  Army Lv: %d  •  Units: %d" % [int(wp["material"]), int(wp["levels"]), int(wp["count"])]
	_black_caps_lbl.text = "Captured: " + _format_captured_list(_engine.captured_by_black)
	_white_caps_lbl.text = "Captured: " + _format_captured_list(_engine.captured_by_white)


func _format_captured_list(arr: Array[Dictionary]) -> String:
	if arr.is_empty():
		return "None yet"
	var parts: Array[String] = []
	for p in arr:
		parts.append("%s(L%d)" % [String(RpgData.get_class_def(String(p["type"]))["short"]), int(p["level"])])
	return ", ".join(parts)


func _refresh_inspector() -> void:
	if _insp_piece_data.is_empty():
		_insp_name_lbl.text = "Select a Piece"
		_insp_class_lbl.text = "Click any piece to view RPG stats"
		_insp_status_lbl.text = ""
		_insp_xp_lbl.text = "Level 1  •  0 / 40 XP"
		_insp_xp_bar.value = 0.0
		_insp_passive_lbl.text = "Capture pieces for XP to level up from Lv.1 to Lv.5, unlocking stronger abilities and Shields!"
		_insp_ability_title.text = "SIGNATURE CLASS ABILITY"
		_insp_ability_desc.text = "Every chess class wields a unique tactical active ability."
		_insp_lv3_lbl.text = ""
		_cast_btn.text = "SELECT A HERO"
		_cast_btn.disabled = true
		_cast_shimmer.visible = false
		return

	var p: Dictionary = _insp_piece_data
	var ptype: String = String(p["type"])
	var cdef: Dictionary = RpgData.get_class_def(ptype)
	var lv: int = int(p["level"])
	var prog: Dictionary = RpgData.xp_progress(int(p["xp"]))
	var col: Color = cdef["color"]

	_insp_name_lbl.text = String(p["name"])
	_insp_name_lbl.add_theme_color_override("font_color", UiTheme.ACCENT_GOLD if int(p["side"]) == RpgData.SIDE_WHITE else UiTheme.ACCENT_CRIMSON)
	_insp_class_lbl.text = "%s  •  %s  •  Kills: %d" % [String(cdef["name"]), RpgData.side_name(int(p["side"])), int(p["kills"])]

	var tags: Array[String] = []
	if bool(p["shielded"]):
		tags.append("🛡 SHIELDED (1-Hit Ward)")
	if int(p["stunned"]) > 0:
		tags.append("❄ STUNNED (%dt)" % int(p["stunned"]))
	if tags.is_empty():
		tags.append("Ready for Battle")
	_insp_status_lbl.text = "  •  ".join(tags)
	_insp_status_lbl.add_theme_color_override("font_color", UiTheme.ACCENT_CYAN if bool(p["shielded"]) or int(p["stunned"]) > 0 else UiTheme.ACCENT_EMERALD)

	var lv_title: String = RpgData.LEVEL_TITLES[clampi(lv, 1, RpgData.MAX_LEVEL)]
	if bool(prog["maxed"]):
		_insp_xp_lbl.text = "Lv.%d %s  •  MAX PARAGON (%d XP)" % [lv, lv_title, int(p["xp"])]
	else:
		_insp_xp_lbl.text = "Lv.%d %s  •  XP: %d / %d" % [lv, lv_title, int(prog["cur"]), int(prog["need"])]
	_insp_xp_bar.value = float(prog["ratio"])

	_insp_passive_lbl.text = "PASSIVE — %s:\n%s" % [String(cdef["passive_name"]), String(cdef["passive_desc"])]

	var cd_now: int = int(p["cd"])
	var max_cd: int = RpgData.get_ability_cooldown(ptype, lv)
	_insp_ability_title.text = "ABILITY — %s (CD: %dt)" % [String(cdef["ability_name"]).to_upper(), max_cd]
	_insp_ability_title.add_theme_color_override("font_color", col)
	_insp_ability_desc.text = String(cdef["ability_desc"])
	_insp_lv3_lbl.text = ("★ UNLOCKED: " if lv >= 3 else "🔒 ") + String(cdef["lv3_desc"])
	_insp_lv3_lbl.add_theme_color_override("font_color", UiTheme.ACCENT_GOLD if lv >= 3 else UiTheme.TEXT_MUTED)

	# Update [Q] Cast Ability Button state
	var is_selected_ally: bool = (_board.selected_sq.x >= 0 and _is_human_turn() and _engine.get_piece(_board.selected_sq) != null and int(_engine.get_piece(_board.selected_sq)["id"]) == int(p["id"]))
	if not is_selected_ally:
		_cast_btn.text = "SELECT YOUR PIECE TO CAST"
		_cast_btn.disabled = true
		_cast_shimmer.visible = false
		UiTheme.style_button(_cast_btn, UiTheme.BORDER_SLATE, 13, false, 9, 10, 8)
	elif _board.ability_mode:
		_cast_btn.text = "CLICK HIGHLIGHTED TARGET (CANCEL [Q])"
		_cast_btn.disabled = false
		_cast_shimmer.visible = true
		UiTheme.style_button(_cast_btn, UiTheme.ACCENT_GOLD, 13, true, 9, 10, 8)
	elif int(p["stunned"]) > 0:
		_cast_btn.text = "STUNNED (%d TURN)" % int(p["stunned"])
		_cast_btn.disabled = true
		_cast_shimmer.visible = false
		UiTheme.style_button(_cast_btn, UiTheme.BORDER_SLATE, 13, false, 9, 10, 8)
	elif cd_now > 0:
		_cast_btn.text = "ON COOLDOWN (%d TURN%s)" % [cd_now, "S" if cd_now > 1 else ""]
		_cast_btn.disabled = true
		_cast_shimmer.visible = false
		UiTheme.style_button(_cast_btn, UiTheme.BORDER_SLATE, 13, false, 9, 10, 8)
	elif _board.legal_abilities.is_empty():
		_cast_btn.text = "NO VALID TARGETS IN RANGE"
		_cast_btn.disabled = true
		_cast_shimmer.visible = false
		UiTheme.style_button(_cast_btn, UiTheme.BORDER_SLATE, 13, false, 9, 10, 8)
	else:
		_cast_btn.text = "CAST: %s [Q]" % String(cdef["ability_name"]).to_upper()
		_cast_btn.disabled = false
		_cast_shimmer.visible = true
		UiTheme.style_button(_cast_btn, col, 14, true, 9, 10, 8)


func _append_log(text: String, col: Color) -> void:
	_log_entries.append({"text": text, "col": col})
	while _log_entries.size() > 26:
		_log_entries.remove_at(0)
	if _log_vbox == null:
		return
	for c in _log_vbox.get_children():
		c.queue_free()
	for i in range(_log_entries.size() - 1, -1, -1):
		var e: Dictionary = _log_entries[i]
		var lbl := UiTheme.make_label(String(e["text"]), 12, e["col"])
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_log_vbox.add_child(lbl)


func _update_fullscreen_btn() -> void:
	if _fullscreen_btn == null:
		return
	var is_fs: bool = (GameSettings.get_synced_display_mode() != GameSettings.DisplayMode.WINDOWED)
	_fullscreen_btn.text = "WINDOWED" if is_fs else "FULLSCREEN"


# ==============================================================================
# MODALS: PROMOTION, ABILITY CODEX, SETTINGS & MATCH OVER
# ==============================================================================

func _show_promotion_modal() -> void:
	if is_instance_valid(_promo_modal):
		_promo_modal.queue_free()
	var ov := ColorRect.new()
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.color = Color(0.02, 0.01, 0.05, 0.80)
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(ov)
	_promo_modal = ov

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(460, 0)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_PANEL, UiTheme.BORDER_GOLD, 16, 2, 20, 24, 20
	))
	cc.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var t := UiTheme.make_label("PAWN ASCENSION — CHOOSE CLASS", 20, UiTheme.ACCENT_GOLD, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sub := UiTheme.make_label("Promoted Hero keeps all earned XP & Level (+45 Bonus XP!)", 12, UiTheme.ACCENT_CYAN)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)

	for pt in [RpgData.TYPE_QUEEN, RpgData.TYPE_ROOK, RpgData.TYPE_BISHOP, RpgData.TYPE_KNIGHT]:
		var cdef: Dictionary = RpgData.get_class_def(pt)
		var b := Button.new()
		b.text = "%s — Ability: %s" % [String(cdef["name"]), String(cdef["ability_name"])]
		b.custom_minimum_size = Vector2(0, 46)
		UiTheme.style_button(b, cdef["color"], 14, true, 9, 12, 8)
		b.pressed.connect(func() -> void:
			var act: Dictionary = _pending_promo_action
			_pending_promo_action = {}
			ov.queue_free()
			_promo_modal = null
			_finalize_action(act, pt, true)
		)
		v.add_child(b)


func _toggle_codex_modal() -> void:
	SfxPlayer.play_ui_click()
	if is_instance_valid(_codex_modal):
		_codex_modal.queue_free()
		_codex_modal = null
		return

	var ov := ColorRect.new()
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.color = Color(0.02, 0.01, 0.05, 0.82)
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(ov)
	_codex_modal = ov

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(720, 560)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_PANEL, UiTheme.BORDER_PURPLE, 16, 2, 22, 24, 20
	))
	cc.add_child(card)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	card.add_child(root_v)

	var t := UiTheme.make_label("CROWNFALL RPG CHESS — HERO CODEX", 22, UiTheme.ACCENT_GOLD, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_v.add_child(t)

	var rules := UiTheme.make_label(
		"XP & Leveling: Capture foes for 35–120+ XP (+15 XP per enemy level). Levels 1–5 lower Ability Cooldowns, unlock Lv.3 Upgraded Abilities, and grant a 1-Hit Shield at Lv.5! Attacking a Shielded piece breaks its Shield (+15 XP) instead of killing it. Kings can never be Shielded or Stunned.",
		12, UiTheme.TEXT_SOFT
	)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_v.add_child(rules)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(sc)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(grid)

	for pt in [RpgData.TYPE_PAWN, RpgData.TYPE_KNIGHT, RpgData.TYPE_BISHOP, RpgData.TYPE_ROOK, RpgData.TYPE_QUEEN, RpgData.TYPE_KING]:
		var cdef: Dictionary = RpgData.get_class_def(pt)
		var item_p := PanelContainer.new()
		item_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_p.add_theme_stylebox_override("panel", UiTheme.make_panel(
			UiTheme.BG_CARD, cdef["color"].darkened(0.25), 10, 1, 0, 12, 9
		))
		grid.add_child(item_p)

		var iv := VBoxContainer.new()
		iv.add_theme_constant_override("separation", 4)
		item_p.add_child(iv)
		iv.add_child(UiTheme.make_label("%s  •  %s (CD %dt)" % [String(cdef["name"]), String(cdef["ability_name"]), int(cdef["base_cd"])], 13, cdef["color"], true))
		var p_l := UiTheme.make_label("Passive (%s): %s" % [String(cdef["passive_name"]), String(cdef["passive_desc"])], 11, UiTheme.TEXT_SOFT)
		p_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		iv.add_child(p_l)
		var a_l := UiTheme.make_label("Active: %s" % String(cdef["ability_desc"]), 11, UiTheme.TEXT_IVORY)
		a_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		iv.add_child(a_l)
		var u_l := UiTheme.make_label(String(cdef["lv3_desc"]), 11, UiTheme.ACCENT_CYAN)
		u_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		iv.add_child(u_l)

	var close_b := Button.new()
	close_b.text = "CLOSE CODEX"
	close_b.custom_minimum_size = Vector2(0, 42)
	UiTheme.style_button(close_b, UiTheme.BORDER_GOLD, 14, true, 9, 14, 8)
	close_b.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		ov.queue_free()
		_codex_modal = null
	)
	root_v.add_child(close_b)


func _handle_match_over() -> void:
	if not _match_recorded:
		_match_recorded = true
		var outcome := "draw"
		if _engine.winner_side == RpgData.SIDE_WHITE:
			outcome = "win"
			SfxPlayer.play_victory()
		elif _engine.winner_side == RpgData.SIDE_BLACK:
			outcome = "loss" if _vs_ai else "win"
			if _vs_ai:
				SfxPlayer.play_defeat()
			else:
				SfxPlayer.play_victory()
		else:
			SfxPlayer.play_check()
		GameSettings.record_match_result(
			outcome,
			_engine.captured_by_white.size() + _engine.captured_by_black.size(),
			_engine.total_abilities_cast,
			_engine.peak_hero_level
		)

	var ov := ColorRect.new()
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.color = Color(0.02, 0.01, 0.05, 0.80)
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(ov)
	_end_modal = ov

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(480, 0)
	var border_col: Color = UiTheme.ACCENT_GOLD if _engine.winner_side == RpgData.SIDE_WHITE else (UiTheme.ACCENT_CRIMSON if _engine.winner_side == RpgData.SIDE_BLACK else UiTheme.ACCENT_CYAN)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_PANEL, border_col, 16, 2, 22, 28, 22
	))
	cc.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 11)
	card.add_child(v)

	var headline: String = "VICTORY!" if (_engine.winner_side == RpgData.SIDE_WHITE or (not _vs_ai and _engine.winner_side == RpgData.SIDE_BLACK)) else ("DEFEAT" if _engine.winner_side == RpgData.SIDE_BLACK else "DRAW")
	var t := UiTheme.make_label(headline, 32, border_col, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)

	var reason := UiTheme.make_label(_engine.game_over_reason, 14, UiTheme.TEXT_IVORY)
	reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(reason)

	var mvp: Dictionary = _engine.get_mvp_hero()
	if not mvp.is_empty():
		var mvp_p := PanelContainer.new()
		mvp_p.add_theme_stylebox_override("panel", UiTheme.make_panel(
			UiTheme.BG_CARD, UiTheme.BORDER_GOLD, 10, 1, 0, 14, 10
		))
		v.add_child(mvp_p)
		var ml := UiTheme.make_label(
			"★ MATCH MVP: %s (%s)\nLv.%d %s  •  %d XP  •  %d Kills" % [
				String(mvp["name"]),
				RpgData.side_name(int(mvp["side"])),
				int(mvp["level"]),
				String(RpgData.get_class_def(String(mvp["type"]))["name"]),
				int(mvp["xp"]),
				int(mvp["kills"]),
			],
			13, UiTheme.ACCENT_GOLD
		)
		ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mvp_p.add_child(ml)

	var st := UiTheme.make_label(
		"Turns: %d  •  Abilities Cast: %d  •  Peak Hero Level: Lv.%d" % [
			_engine.turn_number,
			_engine.total_abilities_cast,
			_engine.peak_hero_level,
		],
		12, UiTheme.TEXT_SOFT
	)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)

	var again := Button.new()
	again.text = "PLAY AGAIN"
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	again.custom_minimum_size = Vector2(0, 44)
	UiTheme.style_button(again, UiTheme.BORDER_EMERALD, 14, true, 9, 12, 8)
	again.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_start_new_match()
	)
	row.add_child(again)

	var menu := Button.new()
	menu.text = "MAIN MENU"
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.custom_minimum_size = Vector2(0, 44)
	UiTheme.style_button(menu, UiTheme.BORDER_SLATE, 14, false, 9, 12, 8)
	menu.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	row.add_child(menu)


func _open_settings() -> void:
	SfxPlayer.play_ui_click()
	if is_instance_valid(_settings_modal):
		return
	var modal: SettingsModal = SETTINGS_MODAL_SCRIPT.new() as SettingsModal
	modal.closed.connect(func() -> void: _settings_modal = null)
	add_child(modal)
	_settings_modal = modal


func _close_overlays() -> void:
	for m in [_settings_modal, _promo_modal, _codex_modal, _end_modal]:
		if is_instance_valid(m):
			m.queue_free()
	_settings_modal = null
	_promo_modal = null
	_codex_modal = null
	_end_modal = null
