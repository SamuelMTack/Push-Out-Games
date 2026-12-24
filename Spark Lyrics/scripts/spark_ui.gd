extends Control
## Spark Lyrics — Master Interactive Songwriting Studio Controller.
## Connects PhoneticsEngine, SynonymSpinner, LyricComposer, SongState, and SparkSfx into
## a calm, tactile Midnight Songwriter's Desk with:
##   1. Live Mood Tray + Rhyme Pattern selector + Vibe Presets
##   2. Backward Rhyming Loop (Step A: Context-Aware Rhyme Anchor -> Step B: Coherent Bridges)
##   3. Three Seamless Zoom Levels: Whole-Line Cards, Lockable Phrase Chunks, Rhythmic Word Spinning
##   4. Visual Beat-Dot Meter Matching (· ● · ● · ●) + Audible Cadence Bounce Preview

var phonetics: PhoneticsEngine
var spinner: SynonymSpinner
var composer: LyricComposer
var song: SongState

# Active Workbench State
var active_level: int = 0          # 0 = Line Cards, 1 = Phrase Chunks, 2 = Word Spinning
var editing_line_idx: int = -1     # -1 = composing next line, >=0 = editing existing song line
var selected_anchor: String = ""
var active_nudge: String = ""      # "" | "shorter" | "sadder" | "vivid" | "weirder"
var anchor_shuffle: int = 0
var card_shuffle: int = 0
var chunk_cycle_counts: Array[int] = [0, 0, 0]

# Active Working Line (for Level 2 Phrase Chunks & Level 3 Word Spinning)
var work_chunks: Array[String] = ["", "", ""]
var work_locks: Array[bool] = [false, false, false]
var work_frame: String = "while_pl"
var work_flavor: String = "literal"
var selected_word_idx: int = -1
var _cached_anchors: Array[Dictionary] = []
var _cached_cards: Array[Dictionary] = []
var _cadence_active_syl: int = -1

# UI References
var _title_edit: LineEdit
var _scheme_btns: Dictionary = {}
var _mute_btn: Button
var _undo_btn: Button
var _redo_btn: Button

var _mood_flow: HFlowContainer
var _mood_input: LineEdit

var _section_opt: OptionButton
var _sheet_list: VBoxContainer
var _sheet_scroll: ScrollContainer
var _quick_line_input: LineEdit
var _quick_line_meter_lbl: Label

var _wb_mode_banner: PanelContainer
var _wb_mode_lbl: Label
var _wb_cancel_edit_btn: Button
var _anchor_heading_lbl: Label
var _anchor_partner_lbl: Label
var _anchor_flow: HFlowContainer
var _custom_anchor_input: LineEdit

var _level_btns: Array[Button] = []
var _nudge_btns: Dictionary = {}
var _level_cards_box: VBoxContainer
var _level_chunks_box: VBoxContainer
var _level_words_box: VBoxContainer

var _cards_list: VBoxContainer
var _chunk_preview_lbl: Label
var _chunk_dots_lbl: RichTextLabel
var _chunk_meter_badge: Label
var _chunk_edits: Array[LineEdit] = []
var _chunk_lock_btns: Array[Button] = []
var _chunk_syl_lbls: Array[Label] = []
var _chunk_commit_btn: Button
var _chunk_sync_guard: bool = false

var _words_flow: HFlowContainer
var _word_preview_dots: RichTextLabel
var _word_meter_lbl: Label
var _word_spinner_title: Label
var _word_swaps_flow: HFlowContainer
var _word_custom_input: LineEdit
var _word_commit_btn: Button

var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_timer: float = 0.0
var _active_modal: Control = null


func _ready() -> void:
	phonetics = PhoneticsEngine.new()
	spinner = SynonymSpinner.new(phonetics)
	composer = LyricComposer.new(phonetics)
	song = SongState.new()

	SparkSfx.cadence_tick.connect(_on_cadence_tick)
	SparkSfx.cadence_finished.connect(_on_cadence_finished)

	_build_ui()
	_load_vibe_preset(SongState.VIBE_PRESETS[0], true)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ke: InputEventKey = event as InputEventKey
		if ke.keycode == KEY_ESCAPE and is_instance_valid(_active_modal):
			_close_modal()
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_F11:
			var cur_m: int = DisplayServer.window_get_mode()
			DisplayServer.window_set_mode(
				DisplayServer.WINDOW_MODE_WINDOWED if cur_m == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN
			)
			get_viewport().set_input_as_handled()
		elif (ke.ctrl_pressed or ke.meta_pressed) and ke.keycode == KEY_Z:
			if ke.shift_pressed:
				_do_redo()
			else:
				_do_undo()
			get_viewport().set_input_as_handled()
		elif (ke.ctrl_pressed or ke.meta_pressed) and ke.keycode == KEY_Y:
			_do_redo()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _toast_panel != null and _toast_panel.visible:
		_toast_timer -= delta
		if _toast_timer < 0.45:
			_toast_panel.modulate.a = clampf(_toast_timer / 0.45, 0.0, 1.0)
		if _toast_timer <= 0.0:
			_toast_panel.visible = false


# =============================================================================
# UI CONSTRUCTION (3-ZONE MIDNIGHT SONGWRITER'S DESK)
# =============================================================================
func _build_ui() -> void:
	# 1. Animated Midnight Songwriter's Desk Shader Backdrop
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_mat := ShaderMaterial.new()
	bg_mat.shader = load("res://shaders/spark_bg.gdshader")
	bg.material = bg_mat
	add_child(bg)

	# 2. Main Padded Margin Layout
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	margin.add_child(root_v)

	_build_header_bar(root_v)
	_build_mood_tray_bar(root_v)

	# 3. Main Split Workspace: Left Song Sheet (~43%) | Right 3-Level Picking Workbench (~57%)
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 14)
	root_v.add_child(split)

	_build_song_sheet_panel(split)
	_build_workbench_panel(split)

	# 4. Floating Toast Banner
	var toast_wrap := CenterContainer.new()
	toast_wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	toast_wrap.offset_top = -54
	toast_wrap.offset_bottom = -16
	toast_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_wrap)

	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", SparkTheme.make_box(Color(0.08, 0.085, 0.115, 0.96), SparkTheme.COL_SPARK, 12, 1, 18, 7, 6))
	_toast_panel.visible = false
	toast_wrap.add_child(_toast_panel)
	_toast_lbl = SparkTheme.make_label("", 13, SparkTheme.COL_SPARK, HORIZONTAL_ALIGNMENT_CENTER)
	_toast_panel.add_child(_toast_lbl)


func _build_header_bar(parent: VBoxContainer) -> void:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", SparkTheme.make_box(SparkTheme.BG_PANEL, Color(0.96, 0.74, 0.36, 0.28), 14, 1, 14, 8, 6))
	parent.add_child(bar)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	bar.add_child(h)

	var brand := SparkTheme.make_label("✦ SPARK LYRICS", 17, SparkTheme.COL_SPARK)
	h.add_child(brand)

	h.add_child(_make_vsep())

	_title_edit = LineEdit.new()
	_title_edit.placeholder_text = "Song Title..."
	_title_edit.custom_minimum_size = Vector2(210, 32)
	_title_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SparkTheme.style_input(_title_edit, SparkTheme.COL_SPARK, 14)
	_title_edit.text_changed.connect(func(txt: String) -> void:
		song.song_title = txt.strip_edges() if not txt.strip_edges().is_empty() else "Untitled Spark"
	)
	h.add_child(_title_edit)

	h.add_child(_make_vsep())

	h.add_child(SparkTheme.make_label("Rhyme:", 12, SparkTheme.TEXT_DIM))
	for sc in SongState.RHYME_SCHEMES:
		var sid: String = String(sc["id"])
		var btn := Button.new()
		btn.text = String(sc["label"])
		btn.tooltip_text = String(sc["desc"])
		SparkTheme.style_btn(btn, SparkTheme.COL_CYAN if sid == "SLANT" else SparkTheme.COL_SPARK, sid == "AABB", 12, 8, 9, 5)
		btn.pressed.connect(func() -> void:
			SparkSfx.play("ui_tap")
			song.snapshot_for_undo()
			song.rhyme_scheme = sid
			_refresh_scheme_buttons()
			_rebuild_song_sheet()
			_refresh_anchors_and_cards(true)
			_show_toast("Rhyme pattern: %s" % String(sc["desc"]))
		)
		h.add_child(btn)
		_scheme_btns[sid] = btn

	h.add_child(_make_vsep())

	_undo_btn = Button.new()
	_undo_btn.text = "↶"
	_undo_btn.tooltip_text = "Undo (Ctrl+Z)"
	SparkTheme.style_btn(_undo_btn, SparkTheme.TEXT_SOFT, false, 14, 8, 9, 4)
	_undo_btn.pressed.connect(_do_undo)
	h.add_child(_undo_btn)

	_redo_btn = Button.new()
	_redo_btn.text = "↷"
	_redo_btn.tooltip_text = "Redo (Ctrl+Y)"
	SparkTheme.style_btn(_redo_btn, SparkTheme.TEXT_SOFT, false, 14, 8, 9, 4)
	_redo_btn.pressed.connect(_do_redo)
	h.add_child(_redo_btn)

	var copy_btn := Button.new()
	copy_btn.text = "Copy"
	copy_btn.tooltip_text = "Copy full song lyrics to clipboard"
	SparkTheme.style_btn(copy_btn, SparkTheme.COL_SAGE, false, 12, 8, 10, 5)
	copy_btn.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(song.export_plain_text())
		SparkSfx.play("felt_note", 1.25, 0.75)
		_show_toast("Copied \"%s\" (%d lines) to clipboard!" % [song.song_title, song.lines.size()])
	)
	h.add_child(copy_btn)

	var save_btn := Button.new()
	save_btn.text = "Save"
	SparkTheme.style_btn(save_btn, SparkTheme.COL_SPARK, false, 12, 8, 10, 5)
	save_btn.pressed.connect(func() -> void:
		var total: int = song.save_to_library()
		SparkSfx.play_commit_chord()
		_show_toast("Saved \"%s\" to Library (%d songs)" % [song.song_title, total])
	)
	h.add_child(save_btn)

	var lib_btn := Button.new()
	lib_btn.text = "Library"
	SparkTheme.style_btn(lib_btn, SparkTheme.COL_CYAN, false, 12, 8, 10, 5)
	lib_btn.pressed.connect(func() -> void:
		SparkSfx.play("ui_tap")
		_open_library_modal()
	)
	h.add_child(lib_btn)

	var new_btn := Button.new()
	new_btn.text = "New"
	new_btn.tooltip_text = "Start a blank lyric sheet"
	SparkTheme.style_btn(new_btn, SparkTheme.COL_ROSE, false, 12, 8, 10, 5)
	new_btn.pressed.connect(func() -> void:
		SparkSfx.play("ui_tap")
		_start_blank_song()
	)
	h.add_child(new_btn)

	_mute_btn = Button.new()
	_mute_btn.text = "♪"
	_mute_btn.tooltip_text = "Toggle studio chimes & beat pulse audio"
	SparkTheme.style_btn(_mute_btn, SparkTheme.COL_SPARK, true, 13, 8, 9, 4)
	_mute_btn.pressed.connect(func() -> void:
		SparkSfx.muted = not SparkSfx.muted
		SparkTheme.style_btn(_mute_btn, SparkTheme.COL_SPARK if not SparkSfx.muted else SparkTheme.TEXT_DIM, not SparkSfx.muted, 13, 8, 9, 4)
		_mute_btn.text = "♪" if not SparkSfx.muted else "✕"
		if not SparkSfx.muted:
			SparkSfx.play("ui_tap")
	)
	h.add_child(_mute_btn)


func _build_mood_tray_bar(parent: VBoxContainer) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", SparkTheme.make_box(SparkTheme.BG_PANEL, SparkTheme.BORDER_SUBTLE, 13, 1, 14, 8, 4))
	parent.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)

	# Row 1: Mood Tray chips + Add Spark Word input
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	v.add_child(row1)

	row1.add_child(SparkTheme.make_label("MOOD TRAY", 11, SparkTheme.COL_SPARK))

	_mood_flow = HFlowContainer.new()
	_mood_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mood_flow.add_theme_constant_override("h_separation", 6)
	_mood_flow.add_theme_constant_override("v_separation", 4)
	row1.add_child(_mood_flow)

	_mood_input = LineEdit.new()
	_mood_input.placeholder_text = "+ Add seed word (e.g. rain, neon, letting go)..."
	_mood_input.custom_minimum_size = Vector2(260, 30)
	SparkTheme.style_input(_mood_input, SparkTheme.COL_SPARK, 12)
	_mood_input.text_submitted.connect(_on_mood_word_submitted)
	row1.add_child(_mood_input)

	var add_m_btn := Button.new()
	add_m_btn.text = "+ Add"
	SparkTheme.style_btn(add_m_btn, SparkTheme.COL_SPARK, false, 12, 8, 10, 4)
	add_m_btn.pressed.connect(func() -> void:
		_on_mood_word_submitted(_mood_input.text)
	)
	row1.add_child(add_m_btn)

	# Row 2: One-click Starter Vibe Compass presets
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	v.add_child(row2)
	row2.add_child(SparkTheme.make_label("Quick Sparks:", 11, SparkTheme.TEXT_DIM))
	for vp in SongState.VIBE_PRESETS:
		var vb := Button.new()
		vb.text = String(vp["label"])
		SparkTheme.style_btn(vb, SparkTheme.COL_VIOLET, false, 11, 99, 10, 3)
		var captured_vp: Dictionary = vp
		vb.pressed.connect(func() -> void:
			SparkSfx.play_spark_pick()
			_load_vibe_preset(captured_vp, false)
		)
		row2.add_child(vb)

	var hint_sp := SparkTheme.make_label("Add or remove words anytime to steer rhymes & imagery", 11, SparkTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	hint_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(hint_sp)


func _build_song_sheet_panel(parent: HBoxContainer) -> void:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 0.44
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", SparkTheme.make_box(SparkTheme.BG_PANEL, SparkTheme.BORDER_SUBTLE, 14, 1, 14, 12, 6))
	parent.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)

	# Song Sheet Header + Active Section selector
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)

	var title_lbl := SparkTheme.make_label("YOUR SONG SHEET", 12, SparkTheme.COL_SPARK)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_lbl)

	head.add_child(SparkTheme.make_label("Section:", 12, SparkTheme.TEXT_DIM))
	_section_opt = OptionButton.new()
	_section_opt.custom_minimum_size = Vector2(116, 28)
	for sn in SongState.SECTION_NAMES:
		_section_opt.add_item(sn)
	SparkTheme.style_btn(_section_opt, SparkTheme.COL_CYAN, false, 12, 7, 8, 4)
	_section_opt.item_selected.connect(func(idx: int) -> void:
		song.active_section = SongState.SECTION_NAMES[idx]
		SparkSfx.play("ui_tap")
		_rebuild_song_sheet()
		_refresh_anchors_and_cards(true)
	)
	head.add_child(_section_opt)

	# Scrollable Lyric Lines
	_sheet_scroll = ScrollContainer.new()
	_sheet_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sheet_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_sheet_scroll)

	_sheet_list = VBoxContainer.new()
	_sheet_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheet_list.add_theme_constant_override("separation", 7)
	_sheet_scroll.add_child(_sheet_list)

	# Bottom Direct Custom Line Composer (type your own line anytime with live beat dots!)
	var direct_box := PanelContainer.new()
	direct_box.add_theme_stylebox_override("panel", SparkTheme.make_box(SparkTheme.BG_CARD, Color(0.96, 0.74, 0.36, 0.25), 11, 1, 10, 8))
	v.add_child(direct_box)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 5)
	direct_box.add_child(dv)

	var d_row := HBoxContainer.new()
	d_row.add_theme_constant_override("separation", 6)
	dv.add_child(d_row)

	_quick_line_input = LineEdit.new()
	_quick_line_input.placeholder_text = "Write your own line here (or pick from the Workbench →)..."
	_quick_line_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SparkTheme.style_input(_quick_line_input, SparkTheme.COL_SPARK, 13)
	_quick_line_input.text_changed.connect(_on_quick_line_text_changed)
	_quick_line_input.text_submitted.connect(func(_t: String) -> void: _commit_quick_line(false))
	d_row.add_child(_quick_line_input)

	var to_wb_btn := Button.new()
	to_wb_btn.text = "Workbench"
	to_wb_btn.tooltip_text = "Split your typed line into chunks & word-spinner"
	SparkTheme.style_btn(to_wb_btn, SparkTheme.COL_CYAN, false, 12, 8, 9, 5)
	to_wb_btn.pressed.connect(func() -> void: _commit_quick_line(true))
	d_row.add_child(to_wb_btn)

	var add_l_btn := Button.new()
	add_l_btn.text = "+ Add"
	SparkTheme.style_btn(add_l_btn, SparkTheme.COL_SPARK, true, 12, 8, 10, 5)
	add_l_btn.pressed.connect(func() -> void: _commit_quick_line(false))
	d_row.add_child(add_l_btn)

	_quick_line_meter_lbl = SparkTheme.make_label("Type a line to see its live syllable rhythm & beat dots (· ● · ●)", 11, SparkTheme.TEXT_DIM)
	dv.add_child(_quick_line_meter_lbl)


func _build_workbench_panel(parent: HBoxContainer) -> void:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 0.56
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", SparkTheme.make_box(SparkTheme.BG_PANEL, Color(0.46, 0.82, 0.92, 0.22), 14, 1, 14, 12, 6))
	parent.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	# Editing existing line banner (hidden when adding next line)
	_wb_mode_banner = PanelContainer.new()
	_wb_mode_banner.add_theme_stylebox_override("panel", SparkTheme.make_box(Color(0.20, 0.16, 0.10, 0.92), SparkTheme.COL_SPARK, 9, 1, 10, 5))
	_wb_mode_banner.visible = false
	v.add_child(_wb_mode_banner)

	var bh := HBoxContainer.new()
	_wb_mode_banner.add_child(bh)
	_wb_mode_lbl = SparkTheme.make_label("Editing Line 1", 12, SparkTheme.COL_SPARK)
	_wb_mode_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bh.add_child(_wb_mode_lbl)
	_wb_cancel_edit_btn = Button.new()
	_wb_cancel_edit_btn.text = "✕ Back to Next Line"
	SparkTheme.style_btn(_wb_cancel_edit_btn, SparkTheme.COL_SPARK, false, 11, 6, 8, 3)
	_wb_cancel_edit_btn.pressed.connect(func() -> void:
		editing_line_idx = -1
		_wb_mode_banner.visible = false
		_refresh_anchors_and_cards(true)
		_set_active_level(0)
	)
	bh.add_child(_wb_cancel_edit_btn)

	# =========================================================================
	# STEP A: CONTEXT-AWARE RHYME ANCHOR BAR
	# =========================================================================
	var step_a := PanelContainer.new()
	step_a.add_theme_stylebox_override("panel", SparkTheme.make_box(SparkTheme.BG_CARD, Color(0.96, 0.74, 0.36, 0.32), 12, 1, 12, 9))
	v.add_child(step_a)

	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 6)
	step_a.add_child(av)

	var a_head := HBoxContainer.new()
	a_head.add_theme_constant_override("separation", 8)
	av.add_child(a_head)

	_anchor_heading_lbl = SparkTheme.make_label("STEP A · PICK YOUR RHYME ANCHOR", 12, SparkTheme.COL_SPARK)
	a_head.add_child(_anchor_heading_lbl)

	_anchor_partner_lbl = SparkTheme.make_label("", 12, SparkTheme.COL_CYAN)
	_anchor_partner_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_anchor_partner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	a_head.add_child(_anchor_partner_lbl)

	var a_row := HBoxContainer.new()
	a_row.add_theme_constant_override("separation", 8)
	av.add_child(a_row)

	_anchor_flow = HFlowContainer.new()
	_anchor_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_anchor_flow.add_theme_constant_override("h_separation", 6)
	_anchor_flow.add_theme_constant_override("v_separation", 6)
	a_row.add_child(_anchor_flow)

	var custom_a_box := HBoxContainer.new()
	custom_a_box.add_theme_constant_override("separation", 5)
	av.add_child(custom_a_box)

	_custom_anchor_input = LineEdit.new()
	_custom_anchor_input.placeholder_text = "Or type your own end-word anchor (e.g. ask, midnight, gold)..."
	_custom_anchor_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SparkTheme.style_input(_custom_anchor_input, SparkTheme.COL_CYAN, 12)
	_custom_anchor_input.text_submitted.connect(_on_custom_anchor_submitted)
	custom_a_box.add_child(_custom_anchor_input)

	var use_a_btn := Button.new()
	use_a_btn.text = "Use Word"
	SparkTheme.style_btn(use_a_btn, SparkTheme.COL_CYAN, false, 12, 8, 10, 4)
	use_a_btn.pressed.connect(func() -> void: _on_custom_anchor_submitted(_custom_anchor_input.text))
	custom_a_box.add_child(use_a_btn)

	var more_a_btn := Button.new()
	more_a_btn.text = "↻ More Rhymes"
	SparkTheme.style_btn(more_a_btn, SparkTheme.COL_SPARK, false, 12, 8, 10, 4)
	more_a_btn.pressed.connect(func() -> void:
		anchor_shuffle += 1
		SparkSfx.play("ui_tap")
		_refresh_anchors_and_cards(false)
	)
	custom_a_box.add_child(more_a_btn)

	# =========================================================================
	# THREE LEVELS OF PICKING — ZOOM SWITCHER TABS
	# =========================================================================
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	v.add_child(tab_row)

	var tab_specs := [
		{"idx": 0, "text": "1 · Line Cards (Whole Line)", "col": SparkTheme.COL_SPARK},
		{"idx": 1, "text": "2 · Phrase Chunks (Lock & Swap)", "col": SparkTheme.COL_SAGE},
		{"idx": 2, "text": "3 · Word Spin (Fine-Tune)", "col": SparkTheme.COL_CYAN},
	]
	for ts in tab_specs:
		var tb := Button.new()
		tb.text = String(ts["text"])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tidx: int = int(ts["idx"])
		SparkTheme.style_btn(tb, ts["col"], tidx == 0, 12, 9, 10, 7)
		tb.pressed.connect(func() -> void:
			SparkSfx.play("ui_tap")
			_set_active_level(tidx)
		)
		tab_row.add_child(tb)
		_level_btns.append(tb)

	# Scrollable Workbench Body holding the 3 zoom-level views
	var wb_scroll := ScrollContainer.new()
	wb_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wb_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(wb_scroll)

	var wb_stack := VBoxContainer.new()
	wb_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wb_stack.add_theme_constant_override("separation", 10)
	wb_scroll.add_child(wb_stack)

	_build_level_cards_view(wb_stack)
	_build_level_chunks_view(wb_stack)
	_build_level_words_view(wb_stack)


func _build_level_cards_view(parent: VBoxContainer) -> void:
	_level_cards_box = VBoxContainer.new()
	_level_cards_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level_cards_box.add_theme_constant_override("separation", 8)
	parent.add_child(_level_cards_box)

	# Nudge Bar (Shorter / Sadder / More Vivid / Weirder + Fresh Cards)
	var nudge_row := HBoxContainer.new()
	nudge_row.add_theme_constant_override("separation", 6)
	_level_cards_box.add_child(nudge_row)

	nudge_row.add_child(SparkTheme.make_label("STEP B · NUDGE:", 11, SparkTheme.TEXT_DIM))
	var nudges := [
		{"id": "shorter", "label": "Shorter", "col": SparkTheme.COL_CYAN},
		{"id": "sadder", "label": "Sadder", "col": SparkTheme.COL_ROSE},
		{"id": "vivid", "label": "More Vivid", "col": SparkTheme.COL_SPARK},
		{"id": "weirder", "label": "Weirder", "col": SparkTheme.COL_VIOLET},
	]
	for n_item in nudges:
		var nid: String = String(n_item["id"])
		var nb := Button.new()
		nb.text = String(n_item["label"])
		SparkTheme.style_btn(nb, n_item["col"], false, 12, 99, 11, 4)
		nb.pressed.connect(func() -> void:
			SparkSfx.play("ui_tap")
			active_nudge = "" if active_nudge == nid else nid
			card_shuffle += 1
			_refresh_nudge_buttons()
			_refresh_anchors_and_cards(false)
		)
		nudge_row.add_child(nb)
		_nudge_btns[nid] = {"btn": nb, "col": n_item["col"]}

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nudge_row.add_child(spacer)

	var fresh_btn := Button.new()
	fresh_btn.text = "↻ Fresh Cards"
	SparkTheme.style_btn(fresh_btn, SparkTheme.COL_SPARK, false, 12, 8, 11, 4)
	fresh_btn.pressed.connect(func() -> void:
		card_shuffle += 1
		SparkSfx.play_spark_pick()
		_rebuild_candidate_cards()
	)
	nudge_row.add_child(fresh_btn)

	_cards_list = VBoxContainer.new()
	_cards_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_list.add_theme_constant_override("separation", 8)
	_level_cards_box.add_child(_cards_list)


func _build_level_chunks_view(parent: VBoxContainer) -> void:
	_level_chunks_box = VBoxContainer.new()
	_level_chunks_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level_chunks_box.add_theme_constant_override("separation", 10)
	_level_chunks_box.visible = false
	parent.add_child(_level_chunks_box)

	# Live Combined Line Preview + Beat Dots + Audible Bounce button
	var prev_card := PanelContainer.new()
	prev_card.add_theme_stylebox_override("panel", SparkTheme.make_box(SparkTheme.BG_CARD, Color(0.48, 0.84, 0.62, 0.42), 12, 1, 14, 12))
	_level_chunks_box.add_child(prev_card)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 6)
	prev_card.add_child(pv)

	var ptop := HBoxContainer.new()
	pv.add_child(ptop)
	var p_hdr := SparkTheme.make_label("LIVE WORKING LINE", 11, SparkTheme.COL_SAGE)
	p_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ptop.add_child(p_hdr)

	_chunk_meter_badge = SparkTheme.make_label("9 syl · Smooth Match", 12, SparkTheme.COL_SAGE, HORIZONTAL_ALIGNMENT_RIGHT)
	ptop.add_child(_chunk_meter_badge)

	_chunk_preview_lbl = SparkTheme.make_label("", 19, SparkTheme.TEXT_MAIN)
	_chunk_preview_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pv.add_child(_chunk_preview_lbl)

	var dot_row := HBoxContainer.new()
	dot_row.add_theme_constant_override("separation", 10)
	pv.add_child(dot_row)

	_chunk_dots_lbl = RichTextLabel.new()
	_chunk_dots_lbl.bbcode_enabled = true
	_chunk_dots_lbl.fit_content = true
	_chunk_dots_lbl.scroll_active = false
	_chunk_dots_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chunk_dots_lbl.add_theme_font_size_override("normal_font_size", 15)
	dot_row.add_child(_chunk_dots_lbl)

	var bounce_btn := Button.new()
	bounce_btn.text = "♪ Hear Bounce"
	SparkTheme.style_btn(bounce_btn, SparkTheme.COL_CYAN, false, 12, 8, 10, 4)
	bounce_btn.pressed.connect(_play_work_cadence)
	dot_row.add_child(bounce_btn)

	# 3 Swappable & Lockable Chunk Cards
	var tip := SparkTheme.make_label("Lock the phrases you love, type over any slot in your own words, and cycle only the unlocked pieces:", 12, SparkTheme.TEXT_DIM)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_level_chunks_box.add_child(tip)

	var chunk_row := HBoxContainer.new()
	chunk_row.add_theme_constant_override("separation", 8)
	_level_chunks_box.add_child(chunk_row)

	var slot_titles := ["CHUNK 1 · OPENING", "CHUNK 2 · BRIDGE", "CHUNK 3 · RHYME TAIL"]
	var slot_cols := [SparkTheme.COL_SPARK, SparkTheme.COL_CYAN, SparkTheme.COL_ROSE]
	for ci in range(3):
		var c_card := PanelContainer.new()
		c_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c_card.add_theme_stylebox_override("panel", SparkTheme.make_box(SparkTheme.BG_CARD, Color(slot_cols[ci].r, slot_cols[ci].g, slot_cols[ci].b, 0.35), 11, 1, 10, 10))
		chunk_row.add_child(c_card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 7)
		c_card.add_child(cv)

		var ch_top := HBoxContainer.new()
		cv.add_child(ch_top)
		var c_lbl := SparkTheme.make_label(slot_titles[ci], 10, slot_cols[ci])
		c_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ch_top.add_child(c_lbl)

		var syl_l := SparkTheme.make_label("0 syl", 10, SparkTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		ch_top.add_child(syl_l)
		_chunk_syl_lbls.append(syl_l)

		var le := LineEdit.new()
		le.placeholder_text = "Type phrase..."
		SparkTheme.style_input(le, slot_cols[ci], 14)
		var cap_ci: int = ci
		le.text_changed.connect(func(new_txt: String) -> void:
			if _chunk_sync_guard:
				return
			work_chunks[cap_ci] = new_txt
			_update_chunk_live_preview()
		)
		cv.add_child(le)
		_chunk_edits.append(le)

		var act_h := HBoxContainer.new()
		act_h.add_theme_constant_override("separation", 6)
		cv.add_child(act_h)

		var lk_btn := Button.new()
		lk_btn.text = "🔓 Open"
		lk_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		SparkTheme.style_btn(lk_btn, SparkTheme.COL_SAGE, false, 11, 7, 8, 4)
		lk_btn.pressed.connect(func() -> void:
			work_locks[cap_ci] = not work_locks[cap_ci]
			SparkSfx.play("lock_click", 1.12 if work_locks[cap_ci] else 0.88, 0.85)
			_refresh_chunk_lock_styles()
		)
		act_h.add_child(lk_btn)
		_chunk_lock_btns.append(lk_btn)

		var cyc_btn := Button.new()
		cyc_btn.text = "↻ Swap"
		cyc_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		SparkTheme.style_btn(cyc_btn, slot_cols[ci], false, 11, 7, 8, 4)
		cyc_btn.pressed.connect(func() -> void: _cycle_single_chunk(cap_ci))
		act_h.add_child(cyc_btn)

	# Chunk Workbench Action Row
	var c_act := HBoxContainer.new()
	c_act.add_theme_constant_override("separation", 8)
	_level_chunks_box.add_child(c_act)

	var cyc_all := Button.new()
	cyc_all.text = "↻ Cycle All Unlocked Chunks"
	SparkTheme.style_btn(cyc_all, SparkTheme.COL_CYAN, false, 13, 9, 14, 7)
	cyc_all.pressed.connect(_cycle_all_unlocked_chunks)
	c_act.add_child(cyc_all)

	var spin_jump := Button.new()
	spin_jump.text = "Spin Single Words →"
	SparkTheme.style_btn(spin_jump, SparkTheme.COL_VIOLET, false, 13, 9, 12, 7)
	spin_jump.pressed.connect(func() -> void:
		SparkSfx.play("ui_tap")
		_set_active_level(2)
	)
	c_act.add_child(spin_jump)

	var sp_c := Control.new()
	sp_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_act.add_child(sp_c)

	_chunk_commit_btn = Button.new()
	_chunk_commit_btn.text = "+ Lock Line Into Song"
	SparkTheme.style_btn(_chunk_commit_btn, SparkTheme.COL_SPARK, true, 13, 9, 16, 7)
	_chunk_commit_btn.pressed.connect(_commit_working_line)
	c_act.add_child(_chunk_commit_btn)


func _build_level_words_view(parent: VBoxContainer) -> void:
	_level_words_box = VBoxContainer.new()
	_level_words_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level_words_box.add_theme_constant_override("separation", 10)
	_level_words_box.visible = false
	parent.add_child(_level_words_box)

	var w_card := PanelContainer.new()
	w_card.add_theme_stylebox_override("panel", SparkTheme.make_box(SparkTheme.BG_CARD, Color(0.46, 0.82, 0.92, 0.40), 12, 1, 14, 12))
	_level_words_box.add_child(w_card)

	var wv := VBoxContainer.new()
	wv.add_theme_constant_override("separation", 8)
	w_card.add_child(wv)

	var wtop := HBoxContainer.new()
	wv.add_child(wtop)
	var wt := SparkTheme.make_label("CLICK ANY WORD TO SPIN RHYTHMIC SYNONYMS OR SLANT SWAPS", 11, SparkTheme.COL_CYAN)
	wt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wtop.add_child(wt)

	_word_meter_lbl = SparkTheme.make_label("", 12, SparkTheme.COL_SAGE, HORIZONTAL_ALIGNMENT_RIGHT)
	wtop.add_child(_word_meter_lbl)

	_words_flow = HFlowContainer.new()
	_words_flow.add_theme_constant_override("h_separation", 7)
	_words_flow.add_theme_constant_override("v_separation", 7)
	wv.add_child(_words_flow)

	var wdot_row := HBoxContainer.new()
	wdot_row.add_theme_constant_override("separation", 10)
	wv.add_child(wdot_row)

	_word_preview_dots = RichTextLabel.new()
	_word_preview_dots.bbcode_enabled = true
	_word_preview_dots.fit_content = true
	_word_preview_dots.scroll_active = false
	_word_preview_dots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_word_preview_dots.add_theme_font_size_override("normal_font_size", 15)
	wdot_row.add_child(_word_preview_dots)

	var w_bounce := Button.new()
	w_bounce.text = "♪ Hear Bounce"
	SparkTheme.style_btn(w_bounce, SparkTheme.COL_CYAN, false, 12, 8, 10, 4)
	w_bounce.pressed.connect(_play_work_cadence)
	wdot_row.add_child(w_bounce)

	# Word Spinner Swaps Tray
	var tray_card := PanelContainer.new()
	tray_card.add_theme_stylebox_override("panel", SparkTheme.make_box(SparkTheme.BG_CARD, SparkTheme.BORDER_SUBTLE, 12, 1, 12, 10))
	_level_words_box.add_child(tray_card)

	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 8)
	tray_card.add_child(tv)

	_word_spinner_title = SparkTheme.make_label("Select a word above to see meter-matched swaps", 12, SparkTheme.COL_SPARK)
	tv.add_child(_word_spinner_title)

	_word_swaps_flow = HFlowContainer.new()
	_word_swaps_flow.add_theme_constant_override("h_separation", 6)
	_word_swaps_flow.add_theme_constant_override("v_separation", 6)
	tv.add_child(_word_swaps_flow)

	var custom_w_row := HBoxContainer.new()
	custom_w_row.add_theme_constant_override("separation", 6)
	tv.add_child(custom_w_row)

	_word_custom_input = LineEdit.new()
	_word_custom_input.placeholder_text = "Or type a custom replacement word..."
	_word_custom_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SparkTheme.style_input(_word_custom_input, SparkTheme.COL_CYAN, 12)
	_word_custom_input.text_submitted.connect(_apply_custom_word_swap)
	custom_w_row.add_child(_word_custom_input)

	var apply_w_btn := Button.new()
	apply_w_btn.text = "Replace Word"
	SparkTheme.style_btn(apply_w_btn, SparkTheme.COL_CYAN, false, 12, 8, 10, 4)
	apply_w_btn.pressed.connect(func() -> void: _apply_custom_word_swap(_word_custom_input.text))
	custom_w_row.add_child(apply_w_btn)

	# Bottom Row for Level 3
	var w_act := HBoxContainer.new()
	w_act.add_theme_constant_override("separation", 8)
	_level_words_box.add_child(w_act)

	var back_ch := Button.new()
	back_ch.text = "← Back to Phrase Chunks"
	SparkTheme.style_btn(back_ch, SparkTheme.COL_SAGE, false, 12, 9, 12, 6)
	back_ch.pressed.connect(func() -> void:
		SparkSfx.play("ui_tap")
		_set_active_level(1)
	)
	w_act.add_child(back_ch)

	var sp_w := Control.new()
	sp_w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w_act.add_child(sp_w)

	_word_commit_btn = Button.new()
	_word_commit_btn.text = "+ Lock Line Into Song"
	SparkTheme.style_btn(_word_commit_btn, SparkTheme.COL_SPARK, true, 13, 9, 16, 7)
	_word_commit_btn.pressed.connect(_commit_working_line)
	w_act.add_child(_word_commit_btn)


# =============================================================================
# STATE SYNCHRONIZATION & RENDERING
# =============================================================================
func _load_vibe_preset(vp: Dictionary, is_boot: bool) -> void:
	if not is_boot:
		song.snapshot_for_undo()
	song.song_title = String(vp["title"])
	song.mood_tray.clear()
	for m in vp["tray"]:
		song.mood_tray.append(String(m))
	song.rhyme_scheme = String(vp["scheme"])
	song.active_section = "Verse 1"
	song.lines.clear()
	editing_line_idx = -1
	_wb_mode_banner.visible = false
	active_nudge = ""
	anchor_shuffle = 0
	card_shuffle = 0

	var starter: String = String(vp.get("starter_line", ""))
	if not starter.is_empty():
		var split_c: Array[String] = composer.split_line_into_chunks(starter)
		song.lines.append({
			"chunks": split_c,
			"locks": [false, false, false],
			"text": starter,
			"anchor": phonetics.extract_last_word(starter),
			"frame": "custom",
			"flavor": "literal",
			"section": "Verse 1",
		})

	_sync_all_ui(true)
	_set_active_level(0)
	if not is_boot:
		_show_toast("Loaded \"%s\" spark — pick a rhyme anchor for Line 2!" % String(vp["label"]))


func _start_blank_song() -> void:
	song.snapshot_for_undo()
	song.song_title = "Untitled Spark"
	song.mood_tray.clear()
	song.mood_tray.append("late night")
	song.mood_tray.append("quiet")
	song.rhyme_scheme = "AABB"
	song.active_section = "Verse 1"
	song.lines.clear()
	editing_line_idx = -1
	_wb_mode_banner.visible = false
	active_nudge = ""
	anchor_shuffle = 0
	card_shuffle = 0
	_sync_all_ui(true)
	_set_active_level(0)
	_show_toast("Blank sheet ready — toss words into the Mood Tray or type Line 1!")


func _sync_all_ui(reset_anchor: bool) -> void:
	_title_edit.text = song.song_title
	_refresh_scheme_buttons()
	_refresh_nudge_buttons()
	_refresh_undo_redo_buttons()
	_rebuild_mood_tray()
	var sec_i: int = SongState.SECTION_NAMES.find(song.active_section)
	if sec_i >= 0:
		_section_opt.selected = sec_i
	_rebuild_song_sheet()
	_refresh_anchors_and_cards(reset_anchor)


func _refresh_scheme_buttons() -> void:
	for sid in _scheme_btns.keys():
		var col: Color = SparkTheme.COL_CYAN if String(sid) == "SLANT" else SparkTheme.COL_SPARK
		SparkTheme.style_btn(_scheme_btns[sid], col, String(sid) == song.rhyme_scheme, 12, 8, 9, 5)


func _refresh_nudge_buttons() -> void:
	for nid in _nudge_btns.keys():
		var info: Dictionary = _nudge_btns[nid]
		SparkTheme.style_btn(info["btn"], info["col"], String(nid) == active_nudge, 12, 99, 11, 4)


func _refresh_undo_redo_buttons() -> void:
	_undo_btn.disabled = not song.can_undo()
	_redo_btn.disabled = not song.can_redo()


func _rebuild_mood_tray() -> void:
	for ch in _mood_flow.get_children():
		ch.queue_free()
	if song.mood_tray.is_empty():
		_mood_flow.add_child(SparkTheme.make_label("Empty tray — add 2–4 seed words to set your compass", 12, SparkTheme.TEXT_DIM))
		return
	for i in range(song.mood_tray.size()):
		var word: String = song.mood_tray[i]
		var chip := Button.new()
		chip.text = "%s  ×" % word
		chip.tooltip_text = "Click to remove \"%s\" from Mood Tray" % word
		SparkTheme.style_btn(chip, SparkTheme.COL_SPARK, true, 12, 99, 11, 4)
		var cap_i: int = i
		chip.pressed.connect(func() -> void:
			SparkSfx.play("ui_tap", 0.88)
			song.remove_mood_word(cap_i)
			_refresh_undo_redo_buttons()
			_rebuild_mood_tray()
			_refresh_anchors_and_cards(false)
		)
		_mood_flow.add_child(chip)


func _on_mood_word_submitted(raw: String) -> void:
	var txt: String = raw.strip_edges()
	if txt.is_empty():
		return
	# Allow comma-separated entry (e.g. "rain, quiet, letting go")
	var added_any: bool = false
	for part in txt.split(",", false):
		if song.add_mood_word(part):
			added_any = true
	_mood_input.text = ""
	if added_any:
		SparkSfx.play_spark_pick()
		_refresh_undo_redo_buttons()
		_rebuild_mood_tray()
		_refresh_anchors_and_cards(false)


func _rebuild_song_sheet() -> void:
	for ch in _sheet_list.get_children():
		ch.queue_free()

	if song.lines.is_empty():
		var empty_c := PanelContainer.new()
		empty_c.add_theme_stylebox_override("panel", SparkTheme.make_box(SparkTheme.BG_CARD, SparkTheme.BORDER_SUBTLE, 11, 1, 14, 18))
		_sheet_list.add_child(empty_c)
		var ev := VBoxContainer.new()
		ev.add_theme_constant_override("separation", 6)
		empty_c.add_child(ev)
		ev.add_child(SparkTheme.make_label("Your song sheet is open.", 15, SparkTheme.TEXT_MAIN))
		var sub := SparkTheme.make_label("Type your own opening line below, or pick one of the Opening Spark cards on the right →", 12, SparkTheme.TEXT_DIM)
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ev.add_child(sub)
		return

	var last_sec: String = ""
	for i in range(song.lines.size()):
		var l: Dictionary = song.lines[i]
		var sec: String = String(l.get("section", "Verse 1"))
		if sec != last_sec:
			var sh := HBoxContainer.new()
			sh.add_theme_constant_override("separation", 6)
			sh.add_child(SparkTheme.make_pill_tag(sec.to_upper(), SparkTheme.COL_CYAN, 10))
			_sheet_list.add_child(sh)
			last_sec = sec

		var badge: String = song.get_rhyme_badge_for_line(i)
		var b_col: Color = SparkTheme.badge_color(badge)
		var is_editing: bool = (i == editing_line_idx)
		var meter: Dictionary = phonetics.analyze_line_meter(String(l["text"]))

		var row_card := PanelContainer.new()
		row_card.add_theme_stylebox_override("panel", SparkTheme.make_box(
			Color(0.18, 0.16, 0.12, 0.96) if is_editing else SparkTheme.BG_CARD,
			SparkTheme.COL_SPARK if is_editing else SparkTheme.BORDER_SUBTLE,
			10, 2 if is_editing else 1, 10, 8
		))
		_sheet_list.add_child(row_card)

		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 8)
		row_card.add_child(rh)

		# Rhyme Group Pill (A / B) + Line Number
		var b_box := VBoxContainer.new()
		b_box.alignment = BoxContainer.ALIGNMENT_CENTER
		b_box.custom_minimum_size = Vector2(30, 0)
		b_box.add_child(SparkTheme.make_pill_tag(badge, b_col, 11))
		b_box.add_child(SparkTheme.make_label("%d" % (i + 1), 10, SparkTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER))
		rh.add_child(b_box)

		# Line Text + Tiny Beat Dots underneath
		var lv := VBoxContainer.new()
		lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lv.add_theme_constant_override("separation", 2)
		rh.add_child(lv)

		var line_btn := Button.new()
		line_btn.text = String(l["text"])
		line_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		line_btn.flat = true
		line_btn.focus_mode = Control.FOCUS_NONE
		line_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		line_btn.add_theme_font_size_override("font_size", 15)
		line_btn.add_theme_color_override("font_color", SparkTheme.TEXT_MAIN)
		line_btn.add_theme_color_override("font_hover_color", SparkTheme.COL_SPARK)
		line_btn.tooltip_text = "Click to refine chunks or spin words in the Workbench"
		var cap_i: int = i
		line_btn.pressed.connect(func() -> void: _open_existing_line_in_workbench(cap_i))
		lv.add_child(line_btn)

		var meta_h := HBoxContainer.new()
		meta_h.add_theme_constant_override("separation", 10)
		lv.add_child(meta_h)
		meta_h.add_child(SparkTheme.make_label(String(meter["dots"]), 12, Color(0.96, 0.74, 0.36, 0.76)))
		meta_h.add_child(SparkTheme.make_label("%d syl · %d beats" % [int(meter["syllables"]), int(meter["beats"])], 10, SparkTheme.TEXT_DIM))

		# Row Micro-Actions (Play bounce, Move Up/Down, Delete)
		var acts := HBoxContainer.new()
		acts.add_theme_constant_override("separation", 3)
		rh.add_child(acts)

		var play_b := Button.new()
		play_b.text = "♪"
		play_b.tooltip_text = "Hear this line's syllable cadence"
		SparkTheme.style_btn(play_b, SparkTheme.COL_CYAN, false, 11, 6, 7, 3)
		var cap_st: String = String(meter["stress"])
		play_b.pressed.connect(func() -> void: SparkSfx.play_cadence(cap_st))
		acts.add_child(play_b)

		var edit_b := Button.new()
		edit_b.text = "✎"
		edit_b.tooltip_text = "Edit chunks & spin words"
		SparkTheme.style_btn(edit_b, SparkTheme.COL_SAGE, is_editing, 11, 6, 7, 3)
		edit_b.pressed.connect(func() -> void: _open_existing_line_in_workbench(cap_i))
		acts.add_child(edit_b)

		var del_b := Button.new()
		del_b.text = "×"
		del_b.tooltip_text = "Remove line"
		SparkTheme.style_btn(del_b, SparkTheme.COL_CORAL, false, 12, 6, 7, 2)
		del_b.pressed.connect(func() -> void:
			SparkSfx.play("ui_tap", 0.78)
			if editing_line_idx == cap_i:
				editing_line_idx = -1
				_wb_mode_banner.visible = false
			elif editing_line_idx > cap_i:
				editing_line_idx -= 1
			song.delete_line(cap_i)
			_refresh_undo_redo_buttons()
			_rebuild_song_sheet()
			_refresh_anchors_and_cards(true)
		)
		acts.add_child(del_b)

	# Next Line Slot Ghost Indicator at bottom of Song Sheet
	if editing_line_idx < 0:
		var info: Dictionary = song.get_rhyme_partner_info(-1, phonetics)
		var next_c := PanelContainer.new()
		next_c.add_theme_stylebox_override("panel", SparkTheme.make_box(Color(0.11, 0.125, 0.155, 0.65), Color(0.46, 0.82, 0.92, 0.35), 10, 1, 10, 8))
		_sheet_list.add_child(next_c)
		var nh := HBoxContainer.new()
		nh.add_theme_constant_override("separation", 8)
		next_c.add_child(nh)
		nh.add_child(SparkTheme.make_pill_tag(String(info["badge"]), SparkTheme.badge_color(String(info["badge"])), 11))
		var msg: String = (
			"Next Line #%d · Rhyming with \"%s\" · Target ~%d syl" % [song.lines.size() + 1, String(info["partner_word"]), int(info["target_syl"])]
			if bool(info["needs_rhyme"])
			else "Next Line #%d · Fresh rhyme group (%s) · Target ~%d syl" % [song.lines.size() + 1, String(info["badge"]), int(info["target_syl"])]
		)
		var nlbl := SparkTheme.make_label(msg, 12, SparkTheme.COL_CYAN)
		nlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nh.add_child(nlbl)


# =============================================================================
# STEP A (RHYME ANCHOR) + STEP B (BRIDGE CARDS) ENGINE HOOKUP
# =============================================================================
func _refresh_anchors_and_cards(reset_selected: bool) -> void:
	var target_idx: int = editing_line_idx if editing_line_idx >= 0 else -1
	var p_info: Dictionary = song.get_rhyme_partner_info(target_idx, phonetics)
	var needs_rhyme: bool = bool(p_info["needs_rhyme"])
	var partner_word: String = String(p_info["partner_word"])
	var used_words: Array[String] = song.get_used_end_words()

	if needs_rhyme:
		_anchor_heading_lbl.text = "STEP A · PICK A RHYME ANCHOR"
		_anchor_partner_lbl.text = "Rhyming with Line %d: \"%s\" · Target ~%d syl" % [
			int(p_info["partner_idx"]) + 1, partner_word, int(p_info["target_syl"])
		]
		_cached_anchors = phonetics.get_rhyme_anchors(
			partner_word, song.mood_tray, song.rhyme_scheme, used_words, active_nudge, 6, anchor_shuffle
		)
	else:
		_anchor_heading_lbl.text = "STEP A · PICK AN END-WORD SPARK (OR OPENING CARD)"
		_anchor_partner_lbl.text = "Fresh group %s · Mood-guided anchors · ~%d syl" % [
			String(p_info["badge"]), int(p_info["target_syl"])
		]
		_cached_anchors = phonetics.get_fresh_mood_anchors(
			song.mood_tray, used_words, active_nudge, 6, anchor_shuffle
		)

	if reset_selected or selected_anchor.is_empty():
		if not _cached_anchors.is_empty() and (needs_rhyme or not song.lines.is_empty()):
			selected_anchor = String(_cached_anchors[0]["word"])
		else:
			selected_anchor = ""

	_rebuild_anchor_pills()
	_rebuild_candidate_cards()


func _rebuild_anchor_pills() -> void:
	for ch in _anchor_flow.get_children():
		ch.queue_free()

	for anc in _cached_anchors:
		var w: String = String(anc["word"])
		var kind: String = String(anc["kind"])
		var is_sel: bool = (w == selected_anchor)
		var col: Color = SparkTheme.COL_SPARK if kind == "exact" else (SparkTheme.COL_CYAN if kind == "slant" else SparkTheme.COL_VIOLET)
		var tag_txt: String = "exact" if kind == "exact" else ("slant" if kind == "slant" else "spark")

		var btn := Button.new()
		btn.text = "%s  · %s" % [w, tag_txt]
		var hint_m: String = String(anc.get("mood_hint", ""))
		btn.tooltip_text = "%s (%d syl %s)%s" % [w, int(anc["syl"]), String(anc["dots"]), (" · mood: " + hint_m) if not hint_m.is_empty() else ""]
		SparkTheme.style_btn(btn, col, is_sel, 13, 99, 13, 6)
		var cap_w: String = w
		btn.pressed.connect(func() -> void:
			selected_anchor = cap_w
			card_shuffle = 0
			SparkSfx.play_spark_pick()
			_rebuild_anchor_pills()
			_rebuild_candidate_cards()
		)
		_anchor_flow.add_child(btn)

	# Show custom anchor pill if the user typed a word not in the 6 suggestions
	if not selected_anchor.is_empty():
		var in_list: bool = false
		for anc2 in _cached_anchors:
			if String(anc2["word"]) == selected_anchor:
				in_list = true
				break
		if not in_list:
			var cb := Button.new()
			cb.text = "%s  · custom" % selected_anchor
			SparkTheme.style_btn(cb, SparkTheme.COL_SAGE, true, 13, 99, 13, 6)
			_anchor_flow.add_child(cb)


func _on_custom_anchor_submitted(raw: String) -> void:
	var cw: String = phonetics.clean_word(raw)
	if cw.is_empty():
		return
	selected_anchor = cw
	_custom_anchor_input.text = ""
	card_shuffle = 0
	SparkSfx.play_spark_pick()
	_rebuild_anchor_pills()
	_rebuild_candidate_cards()
	_set_active_level(0)
	_show_toast("Building bridges landing on \"%s\"" % cw)


func _rebuild_candidate_cards() -> void:
	for ch in _cards_list.get_children():
		ch.queue_free()

	var target_idx: int = editing_line_idx if editing_line_idx >= 0 else -1
	var p_info: Dictionary = song.get_rhyme_partner_info(target_idx, phonetics)
	var existing_texts: Array[String] = song.get_all_line_texts()

	if song.lines.is_empty() and selected_anchor.is_empty():
		_cached_cards = composer.generate_opening_sparks(song.mood_tray, active_nudge, card_shuffle)
	else:
		_cached_cards = composer.generate_bridge_cards(
			selected_anchor,
			song.mood_tray,
			int(p_info["target_syl"]),
			int(p_info["target_beats"]),
			active_nudge,
			existing_texts,
			card_shuffle
		)

	# Keep working line primed if it's currently blank
	if _is_working_line_empty() and not _cached_cards.is_empty():
		_load_card_into_workbench(_cached_cards[0], false)

	for ci in range(_cached_cards.size()):
		var card_data: Dictionary = _cached_cards[ci]
		var fl: String = String(card_data["flavor"])
		var fl_col: Color = SparkTheme.flavor_color(fl)
		var meter: Dictionary = card_data["meter"]
		var chunks: Array = card_data["chunks"]

		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", SparkTheme.make_box(SparkTheme.BG_CARD, Color(fl_col.r, fl_col.g, fl_col.b, 0.36), 12, 1, 13, 10, 3))
		_cards_list.add_child(pc)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		pc.add_child(cv)

		# Card Header: Flavor Pill + Meter Match Pill
		var top_h := HBoxContainer.new()
		top_h.add_theme_constant_override("separation", 8)
		cv.add_child(top_h)

		top_h.add_child(SparkTheme.make_pill_tag(String(card_data["flavor_label"]), fl_col, 10))

		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_h.add_child(sp)

		var tier: String = String(meter["match_tier"])
		var m_col: Color = SparkTheme.COL_SAGE if tier == "good" else (SparkTheme.COL_CYAN if tier == "close" else SparkTheme.COL_CORAL)
		top_h.add_child(SparkTheme.make_label("%d syl · %s" % [int(meter["syllables"]), String(meter["match_label"])], 11, m_col))

		# Line Text with Subtle Chunk Dividers ([Humming low] · [while the headlights] · [drift on past])
		var chunk_rich := RichTextLabel.new()
		chunk_rich.bbcode_enabled = true
		chunk_rich.fit_content = true
		chunk_rich.scroll_active = false
		chunk_rich.add_theme_font_size_override("normal_font_size", 16)
		var c_parts := PackedStringArray()
		for k in range(chunks.size()):
			var txt_c: String = String(chunks[k]).strip_edges()
			if not txt_c.is_empty():
				if k == chunks.size() - 1:
					c_parts.append("[color=#%s]%s[/color]" % [SparkTheme.COL_SPARK.to_html(false), txt_c])
				else:
					c_parts.append("[color=#%s]%s[/color]" % [SparkTheme.TEXT_MAIN.to_html(false), txt_c])
		chunk_rich.text = "  [color=#666b78]·[/color]  ".join(c_parts)
		cv.add_child(chunk_rich)

		# Bottom Row: Subtle Beat Dots (· ● · ● · ●) + Cadence Play + Refine + Pick
		var bot_h := HBoxContainer.new()
		bot_h.add_theme_constant_override("separation", 8)
		cv.add_child(bot_h)

		var dots_lbl := SparkTheme.make_label(String(meter["dots"]), 13, Color(0.96, 0.74, 0.36, 0.80))
		dots_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bot_h.add_child(dots_lbl)

		var cap_card: Dictionary = card_data
		var cap_st: String = String(meter["stress"])

		var play_c := Button.new()
		play_c.text = "♪"
		play_c.tooltip_text = "Hear this line's syllable cadence"
		SparkTheme.style_btn(play_c, SparkTheme.COL_CYAN, false, 11, 7, 8, 4)
		play_c.pressed.connect(func() -> void: SparkSfx.play_cadence(cap_st))
		bot_h.add_child(play_c)

		var refine_btn := Button.new()
		refine_btn.text = "Chunks / Spin"
		SparkTheme.style_btn(refine_btn, SparkTheme.COL_SAGE, false, 12, 8, 10, 5)
		refine_btn.pressed.connect(func() -> void:
			SparkSfx.play("ui_tap")
			_load_card_into_workbench(cap_card, true)
		)
		bot_h.add_child(refine_btn)

		var pick_btn := Button.new()
		pick_btn.text = "✓ Use Line" if editing_line_idx >= 0 else "+ Pick Line"
		SparkTheme.style_btn(pick_btn, fl_col, true, 12, 8, 12, 5)
		pick_btn.pressed.connect(func() -> void:
			_load_card_into_workbench(cap_card, false)
			_commit_working_line()
		)
		bot_h.add_child(pick_btn)


# =============================================================================
# LEVEL 2 (PHRASE CHUNKS) & LEVEL 3 (WORD SPINNING) WORKBENCH
# =============================================================================
func _set_active_level(lvl: int) -> void:
	active_level = clampi(lvl, 0, 2)
	var tab_cols := [SparkTheme.COL_SPARK, SparkTheme.COL_SAGE, SparkTheme.COL_CYAN]
	for i in range(_level_btns.size()):
		SparkTheme.style_btn(_level_btns[i], tab_cols[i], i == active_level, 12, 9, 10, 7)

	_level_cards_box.visible = (active_level == 0)
	_level_chunks_box.visible = (active_level == 1)
	_level_words_box.visible = (active_level == 2)

	if active_level == 1:
		if _is_working_line_empty() and not _cached_cards.is_empty():
			_load_card_into_workbench(_cached_cards[0], false)
		_sync_chunks_ui()
	elif active_level == 2:
		if _is_working_line_empty() and not _cached_cards.is_empty():
			_load_card_into_workbench(_cached_cards[0], false)
		_rebuild_word_spinner_ui()


func _is_working_line_empty() -> bool:
	return LyricComposer._join_chunks(work_chunks).is_empty()


func _load_card_into_workbench(card_data: Dictionary, switch_to_chunks: bool) -> void:
	work_chunks.clear()
	for c in card_data["chunks"]:
		work_chunks.append(String(c))
	while work_chunks.size() < 3:
		work_chunks.append("")
	work_locks.assign([false, false, false])
	work_frame = String(card_data.get("frame", "while_pl"))
	work_flavor = String(card_data.get("flavor", "literal"))
	chunk_cycle_counts.assign([0, 0, 0])
	selected_word_idx = -1
	_sync_chunks_ui()
	if switch_to_chunks:
		_set_active_level(1)


func _open_existing_line_in_workbench(line_idx: int) -> void:
	if line_idx < 0 or line_idx >= song.lines.size():
		return
	SparkSfx.play("ui_tap")
	editing_line_idx = line_idx
	var l: Dictionary = song.lines[line_idx]
	work_chunks.clear()
	for c in l["chunks"]:
		work_chunks.append(String(c))
	work_locks.clear()
	for b in l["locks"]:
		work_locks.append(bool(b))
	work_frame = String(l.get("frame", "custom"))
	work_flavor = String(l.get("flavor", "literal"))
	selected_anchor = String(l.get("anchor", ""))
	selected_word_idx = -1

	_wb_mode_lbl.text = "Editing Line #%d (%s) — Lock chunks, spin words, or pick a fresh card" % [
		line_idx + 1, String(l.get("section", "Verse 1"))
	]
	_wb_mode_banner.visible = true
	_rebuild_song_sheet()
	_refresh_anchors_and_cards(false)
	_sync_chunks_ui()
	_set_active_level(1)


func _sync_chunks_ui() -> void:
	_chunk_sync_guard = true
	for i in range(3):
		_chunk_edits[i].text = work_chunks[i]
	_chunk_sync_guard = false
	_refresh_chunk_lock_styles()
	_update_chunk_live_preview()
	var commit_txt: String = "✓ Save Line #%d" % (editing_line_idx + 1) if editing_line_idx >= 0 else "+ Lock Line Into Song"
	_chunk_commit_btn.text = commit_txt
	_word_commit_btn.text = commit_txt


func _refresh_chunk_lock_styles() -> void:
	for i in range(3):
		var locked: bool = work_locks[i]
		_chunk_lock_btns[i].text = "🔒 Locked" if locked else "🔓 Open"
		SparkTheme.style_btn(_chunk_lock_btns[i], SparkTheme.COL_SAGE if locked else SparkTheme.TEXT_SOFT, locked, 11, 7, 8, 4)


func _update_chunk_live_preview() -> void:
	var full: String = LyricComposer._join_chunks(work_chunks)
	_chunk_preview_lbl.text = full if not full.is_empty() else "(Type phrases below to compose a line)"
	var target_idx: int = editing_line_idx if editing_line_idx >= 0 else -1
	var p_info: Dictionary = song.get_rhyme_partner_info(target_idx, phonetics)
	var meter: Dictionary = phonetics.analyze_line_meter(full, int(p_info["target_syl"]), int(p_info["target_beats"]))

	for i in range(3):
		var cm: Dictionary = phonetics.analyze_line_meter(work_chunks[i])
		_chunk_syl_lbls[i].text = "%d syl" % int(cm["syllables"])

	var tier: String = String(meter["match_tier"])
	var m_col: Color = SparkTheme.COL_SAGE if tier == "good" else (SparkTheme.COL_CYAN if tier == "close" else SparkTheme.COL_CORAL)
	_chunk_meter_badge.text = "%d syl · %d beats · %s" % [int(meter["syllables"]), int(meter["beats"]), String(meter["match_label"])]
	_chunk_meter_badge.add_theme_color_override("font_color", m_col)
	_chunk_dots_lbl.text = _format_beat_dots_bbcode(String(meter["stress"]), _cadence_active_syl)


func _cycle_single_chunk(ci: int) -> void:
	if work_locks[ci]:
		SparkSfx.play("lock_click", 0.72, 0.7)
		_show_toast("Chunk %d is locked — unlock it first to cycle" % (ci + 1))
		return
	chunk_cycle_counts[ci] += 1
	var target_idx: int = editing_line_idx if editing_line_idx >= 0 else -1
	var p_info: Dictionary = song.get_rhyme_partner_info(target_idx, phonetics)
	var use_anchor: String = selected_anchor if not selected_anchor.is_empty() else phonetics.extract_last_word(work_chunks[2])
	var next_txt: String = composer.cycle_chunk(
		work_chunks,
		work_locks,
		ci,
		work_frame,
		use_anchor,
		song.mood_tray,
		int(p_info["target_syl"]),
		active_nudge,
		chunk_cycle_counts[ci]
	)
	work_chunks[ci] = next_txt
	SparkSfx.play("spin_tick", 0.96 + float(ci) * 0.12, 0.75)
	_sync_chunks_ui()


func _cycle_all_unlocked_chunks() -> void:
	var cycled_any: bool = false
	var target_idx: int = editing_line_idx if editing_line_idx >= 0 else -1
	var p_info: Dictionary = song.get_rhyme_partner_info(target_idx, phonetics)
	var use_anchor: String = selected_anchor if not selected_anchor.is_empty() else phonetics.extract_last_word(work_chunks[2])
	for ci in range(3):
		if not work_locks[ci]:
			chunk_cycle_counts[ci] += 1
			work_chunks[ci] = composer.cycle_chunk(
				work_chunks,
				work_locks,
				ci,
				work_frame,
				use_anchor,
				song.mood_tray,
				int(p_info["target_syl"]),
				active_nudge,
				chunk_cycle_counts[ci]
			)
			cycled_any = true
	if cycled_any:
		SparkSfx.play_spark_pick()
		_sync_chunks_ui()
	else:
		_show_toast("All 3 chunks are locked! Unlock one to swap.")


# =============================================================================
# LEVEL 3: SINGLE-WORD SPINNING (PRESERVES CHUNK BOUNDARIES & METER!)
# =============================================================================
func _get_indexed_words_from_chunks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for ci in range(3):
		var parts: PackedStringArray = work_chunks[ci].strip_edges().split(" ", false)
		for wi in range(parts.size()):
			var raw_w: String = parts[wi]
			var info: Dictionary = phonetics.analyze_word(raw_w)
			var st: String = String(info["st"])
			if PhoneticsEngine.FUNCTION_WORDS.has(String(info["word"])):
				st = "0".repeat(maxi(1, st.length()))
			out.append({
				"chunk_idx": ci,
				"word_in_chunk": wi,
				"raw": raw_w,
				"clean": String(info["word"]),
				"syl": st.length(),
				"dots": PhoneticsEngine.stress_to_dots(st),
			})
	return out


func _rebuild_word_spinner_ui() -> void:
	for ch in _words_flow.get_children():
		ch.queue_free()

	var full: String = LyricComposer._join_chunks(work_chunks)
	var target_idx: int = editing_line_idx if editing_line_idx >= 0 else -1
	var p_info: Dictionary = song.get_rhyme_partner_info(target_idx, phonetics)
	var meter: Dictionary = phonetics.analyze_line_meter(full, int(p_info["target_syl"]), int(p_info["target_beats"]))

	var tier: String = String(meter["match_tier"])
	var m_col: Color = SparkTheme.COL_SAGE if tier == "good" else (SparkTheme.COL_CYAN if tier == "close" else SparkTheme.COL_CORAL)
	_word_meter_lbl.text = "%d syl · %d beats · %s" % [int(meter["syllables"]), int(meter["beats"]), String(meter["match_label"])]
	_word_meter_lbl.add_theme_color_override("font_color", m_col)
	_word_preview_dots.text = _format_beat_dots_bbcode(String(meter["stress"]), _cadence_active_syl)

	var w_list: Array[Dictionary] = _get_indexed_words_from_chunks()
	if w_list.is_empty():
		_words_flow.add_child(SparkTheme.make_label("Pick a card or type a line first to spin individual words.", 13, SparkTheme.TEXT_DIM))
		var empty_wl: Array[Dictionary] = []
		_rebuild_word_swaps_tray(empty_wl)
		return

	if selected_word_idx < 0 or selected_word_idx >= w_list.size():
		# Default select an evocative content word (or the end-word)
		selected_word_idx = w_list.size() - 1
		for k in range(w_list.size()):
			if not PhoneticsEngine.FUNCTION_WORDS.has(String(w_list[k]["clean"])):
				selected_word_idx = k
				break

	for idx in range(w_list.size()):
		var wi: Dictionary = w_list[idx]
		var is_sel: bool = (idx == selected_word_idx)
		var is_end: bool = (idx == w_list.size() - 1)
		var col: Color = SparkTheme.COL_SPARK if is_end else SparkTheme.COL_CYAN

		var w_btn := Button.new()
		w_btn.text = "%s\n%s" % [String(wi["raw"]), String(wi["dots"])]
		SparkTheme.style_btn(w_btn, col, is_sel, 14, 9, 12, 6)
		var cap_idx: int = idx
		w_btn.pressed.connect(func() -> void:
			selected_word_idx = cap_idx
			SparkSfx.play("ui_tap", 1.05)
			_rebuild_word_spinner_ui()
		)
		_words_flow.add_child(w_btn)

	_rebuild_word_swaps_tray(w_list)


func _rebuild_word_swaps_tray(w_list: Array[Dictionary]) -> void:
	for ch in _word_swaps_flow.get_children():
		ch.queue_free()

	if w_list.is_empty() or selected_word_idx < 0 or selected_word_idx >= w_list.size():
		_word_spinner_title.text = "Select any word above to flip through rhythmic swaps"
		return

	var target_w: Dictionary = w_list[selected_word_idx]
	var is_end: bool = (selected_word_idx == w_list.size() - 1)
	var target_idx: int = editing_line_idx if editing_line_idx >= 0 else -1
	var p_info: Dictionary = song.get_rhyme_partner_info(target_idx, phonetics)
	var partner_w: String = String(p_info["partner_word"]) if bool(p_info["needs_rhyme"]) else ""

	if is_end and not partner_w.is_empty():
		_word_spinner_title.text = "Rhyme-preserving swaps for \"%s\" (%d syl %s · rhymes with \"%s\"):" % [
			String(target_w["raw"]), int(target_w["syl"]), String(target_w["dots"]), partner_w
		]
	else:
		_word_spinner_title.text = "Rhythmic synonyms & imagery swaps for \"%s\" (%d syl %s):" % [
			String(target_w["raw"]), int(target_w["syl"]), String(target_w["dots"])
		]

	var swaps: Array[Dictionary] = spinner.get_word_swaps(
		String(target_w["raw"]),
		is_end,
		partner_w,
		song.mood_tray,
		song.rhyme_scheme,
		active_nudge,
		12
	)
	if swaps.is_empty():
		_word_swaps_flow.add_child(SparkTheme.make_label("No automatic swaps for this word — type a custom replacement below!", 12, SparkTheme.TEXT_DIM))
		return

	for sw in swaps:
		var sw_word: String = String(sw["word"])
		var fit: bool = bool(sw["meter_fit"])
		var col: Color = SparkTheme.COL_SAGE if fit else SparkTheme.COL_CYAN
		var sb := Button.new()
		sb.text = "%s  (%s · %s)" % [sw_word, String(sw["dots"]), String(sw["tag"])]
		SparkTheme.style_btn(sb, col, false, 12, 99, 12, 5)
		var cap_sw: String = sw_word
		sb.pressed.connect(func() -> void: _replace_selected_word(cap_sw))
		_word_swaps_flow.add_child(sb)


func _apply_custom_word_swap(raw: String) -> void:
	var txt: String = raw.strip_edges()
	if txt.is_empty():
		return
	_word_custom_input.text = ""
	_replace_selected_word(txt)


func _replace_selected_word(replacement: String) -> void:
	var w_list: Array[Dictionary] = _get_indexed_words_from_chunks()
	if selected_word_idx < 0 or selected_word_idx >= w_list.size():
		return
	var target: Dictionary = w_list[selected_word_idx]
	var ci: int = int(target["chunk_idx"])
	var wi: int = int(target["word_in_chunk"])
	var parts: PackedStringArray = work_chunks[ci].strip_edges().split(" ", false)
	if wi >= 0 and wi < parts.size():
		parts[wi] = replacement
		work_chunks[ci] = " ".join(parts)
		if selected_word_idx == w_list.size() - 1:
			selected_anchor = phonetics.clean_word(replacement)
		SparkSfx.play("spin_tick", 1.15, 0.80)
		_sync_chunks_ui()
		_rebuild_word_spinner_ui()


# =============================================================================
# COMMITTING LINES, QUICK CUSTOM INPUT, UNDO/REDO & CADENCE PLAYBACK
# =============================================================================
func _commit_working_line() -> void:
	var full: String = LyricComposer._join_chunks(work_chunks)
	if full.is_empty():
		_show_toast("Pick a card or type a phrase first!")
		return
	if editing_line_idx >= 0:
		song.update_line(editing_line_idx, work_chunks, work_locks, work_frame, work_flavor, phonetics)
		var saved_num: int = editing_line_idx + 1
		editing_line_idx = -1
		_wb_mode_banner.visible = false
		_show_toast("Updated Line #%d" % saved_num)
	else:
		song.add_line(work_chunks, work_locks, work_frame, work_flavor, phonetics)
		_show_toast("Locked Line #%d into %s" % [song.lines.size(), song.active_section])

	SparkSfx.play_commit_chord()
	work_chunks.assign(["", "", ""])
	work_locks.assign([false, false, false])
	selected_anchor = ""
	selected_word_idx = -1
	anchor_shuffle = 0
	card_shuffle = 0
	_refresh_undo_redo_buttons()
	_rebuild_song_sheet()
	_refresh_anchors_and_cards(true)
	_set_active_level(0)
	call_deferred("_scroll_sheet_to_bottom")


func _scroll_sheet_to_bottom() -> void:
	if _sheet_scroll != null:
		_sheet_scroll.scroll_vertical = int(_sheet_scroll.get_v_scroll_bar().max_value)


func _on_quick_line_text_changed(txt: String) -> void:
	var trimmed: String = txt.strip_edges()
	if trimmed.is_empty():
		_quick_line_meter_lbl.text = "Type a line to see its live syllable rhythm & beat dots (· ● · ●)"
		_quick_line_meter_lbl.add_theme_color_override("font_color", SparkTheme.TEXT_DIM)
		return
	var p_info: Dictionary = song.get_rhyme_partner_info(-1, phonetics)
	var m: Dictionary = phonetics.analyze_line_meter(trimmed, int(p_info["target_syl"]), int(p_info["target_beats"]))
	var end_w: String = phonetics.extract_last_word(trimmed)
	var rhyme_note: String = ""
	if bool(p_info["needs_rhyme"]) and not end_w.is_empty():
		var r_eval: Dictionary = phonetics.evaluate_rhyme_pair(String(p_info["partner_word"]), end_w)
		var rk: String = String(r_eval["kind"])
		if rk == "exact":
			rhyme_note = " · Exact rhyme!"
		elif rk == "slant":
			rhyme_note = " · Slant rhyme!"
	_quick_line_meter_lbl.text = "%s   (%d syl · %s%s)" % [String(m["dots"]), int(m["syllables"]), String(m["match_label"]), rhyme_note]
	_quick_line_meter_lbl.add_theme_color_override("font_color", SparkTheme.COL_SPARK)


func _commit_quick_line(send_to_workbench: bool) -> void:
	var txt: String = _quick_line_input.text.strip_edges()
	if txt.is_empty():
		return
	var chunks: Array[String] = composer.split_line_into_chunks(txt)
	_quick_line_input.text = ""
	_on_quick_line_text_changed("")
	if send_to_workbench:
		editing_line_idx = -1
		_wb_mode_banner.visible = false
		work_chunks = chunks
		work_locks.assign([false, false, false])
		work_frame = "custom"
		work_flavor = "literal"
		selected_anchor = phonetics.extract_last_word(txt)
		SparkSfx.play("ui_tap")
		_sync_chunks_ui()
		_set_active_level(1)
		_show_toast("Loaded your line into the Chunk & Word Workbench!")
	else:
		var open_locks: Array[bool] = [false, false, false]
		song.add_line(chunks, open_locks, "custom", "literal", phonetics)
		SparkSfx.play_commit_chord()
		editing_line_idx = -1
		_wb_mode_banner.visible = false
		selected_anchor = ""
		anchor_shuffle = 0
		card_shuffle = 0
		_refresh_undo_redo_buttons()
		_rebuild_song_sheet()
		_refresh_anchors_and_cards(true)
		_set_active_level(0)
		call_deferred("_scroll_sheet_to_bottom")
		_show_toast("Added your line — pick a rhyme anchor for the next line!")


func _do_undo() -> void:
	if song.undo():
		SparkSfx.play("ui_tap", 0.85)
		editing_line_idx = -1
		_wb_mode_banner.visible = false
		_sync_all_ui(true)
		_show_toast("Undid last change")


func _do_redo() -> void:
	if song.redo():
		SparkSfx.play("ui_tap", 1.12)
		editing_line_idx = -1
		_wb_mode_banner.visible = false
		_sync_all_ui(true)
		_show_toast("Redid change")


func _play_work_cadence() -> void:
	var full: String = LyricComposer._join_chunks(work_chunks)
	if full.is_empty():
		return
	var m: Dictionary = phonetics.analyze_line_meter(full)
	SparkSfx.play_cadence(String(m["stress"]))


func _on_cadence_tick(syl_idx: int, _is_stressed: bool) -> void:
	_cadence_active_syl = syl_idx
	var full: String = LyricComposer._join_chunks(work_chunks)
	var m: Dictionary = phonetics.analyze_line_meter(full)
	var bb: String = _format_beat_dots_bbcode(String(m["stress"]), syl_idx)
	_chunk_dots_lbl.text = bb
	_word_preview_dots.text = bb


func _on_cadence_finished() -> void:
	_cadence_active_syl = -1
	var full: String = LyricComposer._join_chunks(work_chunks)
	var m: Dictionary = phonetics.analyze_line_meter(full)
	var bb: String = _format_beat_dots_bbcode(String(m["stress"]), -1)
	_chunk_dots_lbl.text = bb
	_word_preview_dots.text = bb


static func _format_beat_dots_bbcode(stress: String, highlight_idx: int) -> String:
	var parts := PackedStringArray()
	for i in range(stress.length()):
		var is_s: bool = stress.substr(i, 1) == "1"
		var sym: String = "●" if is_s else "·"
		if i == highlight_idx:
			parts.append("[color=#ffffff][b]%s[/b][/color]" % sym)
		elif is_s:
			parts.append("[color=#%s]%s[/color]" % [SparkTheme.COL_SPARK.to_html(false), sym])
		else:
			parts.append("[color=#%s]%s[/color]" % [SparkTheme.COL_CYAN.to_html(false), sym])
	return "  ".join(parts)


# =============================================================================
# SAVED SONGS LIBRARY MODAL & HELPERS
# =============================================================================
func _open_library_modal() -> void:
	_close_modal()
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.04, 0.74)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	_active_modal = dim

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(600, 460)
	card.add_theme_stylebox_override("panel", SparkTheme.make_box(Color(0.09, 0.095, 0.125, 0.98), SparkTheme.COL_SPARK, 16, 2, 22, 18, 12))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var top := HBoxContainer.new()
	v.add_child(top)
	var ttl := SparkTheme.make_label("Saved Spark Lyrics Library", 20, SparkTheme.COL_SPARK)
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(ttl)
	var cls := Button.new()
	cls.text = "Close"
	SparkTheme.style_btn(cls, SparkTheme.TEXT_SOFT, false, 12, 8, 12, 5)
	cls.pressed.connect(_close_modal)
	top.add_child(cls)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	var lib: Array[Dictionary] = SongState.load_library()
	if lib.is_empty():
		list.add_child(SparkTheme.make_label("No saved songs yet — click Save in the top bar to store your current draft!", 13, SparkTheme.TEXT_DIM))
		return

	for entry in lib:
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", SparkTheme.make_box(SparkTheme.BG_CARD, SparkTheme.BORDER_SUBTLE, 10, 1, 12, 9))
		list.add_child(row)

		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 10)
		row.add_child(rh)

		var iv := VBoxContainer.new()
		iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rh.add_child(iv)
		var stitle: String = String(entry.get("title", "Untitled"))
		var lcnt: int = (entry.get("lines", []) as Array).size()
		var sch: String = String(entry.get("rhyme_scheme", "AABB"))
		iv.add_child(SparkTheme.make_label(stitle, 15, SparkTheme.TEXT_MAIN))
		var chips_arr := PackedStringArray()
		for m in entry.get("mood_tray", []):
			chips_arr.append(String(m))
		iv.add_child(SparkTheme.make_label("%d lines · %s · %s" % [lcnt, sch, " · ".join(chips_arr)], 11, SparkTheme.TEXT_DIM))

		var cap_e: Dictionary = entry
		var open_b := Button.new()
		open_b.text = "Open"
		SparkTheme.style_btn(open_b, SparkTheme.COL_SAGE, true, 12, 8, 12, 5)
		open_b.pressed.connect(func() -> void:
			song.snapshot_for_undo()
			song.from_dict(cap_e)
			editing_line_idx = -1
			_wb_mode_banner.visible = false
			_close_modal()
			SparkSfx.play_spark_pick()
			_sync_all_ui(true)
			_set_active_level(0)
			_show_toast("Loaded \"%s\"" % song.song_title)
		)
		rh.add_child(open_b)

		var del_b := Button.new()
		del_b.text = "Delete"
		SparkTheme.style_btn(del_b, SparkTheme.COL_CORAL, false, 12, 8, 10, 5)
		del_b.pressed.connect(func() -> void:
			SongState.delete_from_library(stitle)
			SparkSfx.play("ui_tap", 0.78)
			_open_library_modal()
		)
		rh.add_child(del_b)


func _close_modal() -> void:
	if is_instance_valid(_active_modal):
		_active_modal.queue_free()
		_active_modal = null


func _show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	_toast_timer = 2.8


static func _make_vsep() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0.96, 0.74, 0.36, 0.22)
	r.custom_minimum_size = Vector2(1, 22)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
