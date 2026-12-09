extends Control
## Main SandFall Interactive Physics Sandbox & Challenge Gameplay Scene.
## Houses the top control bar, left categorized element palette & tool dock,
## center 16:9 GLSL-bloomed SandCanvas stage, floating Discovery toasts & Challenge
## tracker banner, bottom live Hover Inspector, and Codex/Challenges/Snapshots/Settings modals.

const PRESET_HINTS: Dictionary = {
	"terrarium": "Alchemist Terrarium — Drop Seeds on damp Soil, watch blossoms bloom, or ignite a wildfire!",
	"fireworks_castle": "Fireworks Citadel — Drop Fire or a Spark on the far-left red Fuse to ignite the whole show!",
	"volcano": "Volcano Island — Magma pours into the sea forging Obsidian & Steam rain. Try Lightning on the beach!",
	"oil_rig": "Oil Rig Inferno — Light the left-side red Fuse to ignite the floating Oil slick & Gas dome!",
	"acid_lab": "Acid Laboratory — Right-click to erase the glass flask stoppers (or watch Acid eat through Wood!).",
	"hourglass": "Prism Hourglass — Paint extra obstacles, swap gravity to Zero-G, or blast the glass bulbs!",
	"circuit_cannon": "Tesla Circuit — Select Bolt (Lightning) and zap the Metal pad on the left!",
	"blank": "Blank Obsidian — Press [F] anytime to launch a surprise Firework!",
}

const TOOL_SPECS: Array[Dictionary] = [
	{"id": SandCanvas.Tool.BRUSH, "label": "Paint", "key": "B", "color": UiThemeFactory.ACCENT_GOLD},
	{"id": SandCanvas.Tool.LINE, "label": "Line", "key": "L", "color": UiThemeFactory.ACCENT_CYAN},
	{"id": SandCanvas.Tool.ERASER, "label": "Erase", "key": "E", "color": UiThemeFactory.ACCENT_CORAL},
	{"id": SandCanvas.Tool.WIND, "label": "Wind", "key": "W", "color": Color("#7DD3FC")},
	{"id": SandCanvas.Tool.VORTEX, "label": "Vortex", "key": "V", "color": UiThemeFactory.ACCENT_VIOLET},
	{"id": SandCanvas.Tool.SHOCK, "label": "Blast", "key": "X", "color": UiThemeFactory.ACCENT_ORANGE},
	{"id": SandCanvas.Tool.PICKER, "label": "Pick", "key": "I", "color": UiThemeFactory.ACCENT_EMERALD},
]

const WIND_LEVELS: Array[float] = [-1.0, -0.45, 0.0, 0.45, 1.0]
const WIND_LABELS: Array[String] = ["◀◀ Gale", "◀ Breeze", "• Calm", "▶ Breeze", "▶▶ Gale"]
const GRAV_LABELS: Array[String] = ["⬇ Normal", "☾ Low-G", "✦ Zero-G", "⬆ Reverse"]

var _canvas: SandCanvas
var _active_category: int = Elements.Category.ALL
var _wind_idx: int = 2
var _speed_idx: int = 1 # 0 -> 0.5x, 1 -> 1x, 2 -> 2x
const SPEED_VALUES: Array[float] = [0.5, 1.0, 2.0]

# Cached swatch icons
var _swatch_icons: Dictionary = {}

# UI references — Top bar
var _preset_opt: OptionButton
var _pause_btn: Button
var _step_btn: Button
var _speed_btn: Button
var _undo_btn: Button
var _thermal_btn: Button
var _codex_btn: Button
var _chall_btn: Button

# UI references — Left dock
var _sel_icon: TextureRect
var _sel_name: Label
var _sel_state: Label
var _sel_hint: Label
var _cat_btns: Array[Button] = []
var _elem_grid: GridContainer
var _elem_btns: Dictionary = {} # eid -> Button
var _tool_btns: Dictionary = {} # tool_id -> Button
var _brush_slider: HSlider
var _brush_lbl: Label
var _shape_btns: Array[Button] = []
var _overwrite_btn: Button
var _grav_btn: Button
var _wind_btn: Button
var _wrap_btn: Button
var _sky_btn: Button

# UI references — Stage overlays
var _toast_box: VBoxContainer
var _hint_pill: PanelContainer
var _hint_lbl: Label
var _hint_timer: float = 0.0

var _chall_banner: PanelContainer
var _chall_title: Label
var _chall_prog_bar: ProgressBar
var _chall_prog_lbl: Label
var _chall_tip_lbl: Label
var _active_challenge_id: String = ""
var _challenge_won_this_run: bool = false

# UI references — Bottom inspector bar
var _hover_dot: ColorRect
var _hover_lbl: Label
var _stats_lbl: Label
var _stats_refresh_t: float = 0.0

# Modals
var _codex_modal: CodexModal
var _chall_modal: ChallengesModal
var _snap_modal: SnapshotsModal
var _settings_modal: SettingsModal


func _ready() -> void:
	Elements.ensure_init()
	Reactions.ensure_init()
	_build_swatch_icons()
	_build_layout()
	_build_modals()
	_apply_settings_to_canvas()

	GameState.reaction_discovered.connect(_on_reaction_discovered)
	GameState.challenge_completed.connect(_on_challenge_completed)
	GameState.progress_changed.connect(_refresh_top_badges)
	GameState.settings_changed.connect(_apply_settings_to_canvas)

	_select_element(Elements.Id.SAND)
	_select_tool(SandCanvas.Tool.BRUSH)

	if not GameState.pending_challenge_id.is_empty():
		var cid: String = GameState.pending_challenge_id
		GameState.pending_challenge_id = ""
		_start_challenge(cid)
	else:
		var pid: String = GameState.pending_preset_id if not GameState.pending_preset_id.is_empty() else "terrarium"
		_load_preset(pid, false)

	_refresh_top_badges()
	_refresh_physics_buttons()
	_refresh_playback_buttons()


func _build_swatch_icons() -> void:
	for eid in Elements.PALETTE_ORDER:
		_swatch_icons[eid] = UiThemeFactory.make_swatch_icon(Elements.swatches[eid], Elements.glows[eid], 12)


func _build_layout() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = UiThemeFactory.BG_VOID
	add_child(bg)

	var main_v := VBoxContainer.new()
	main_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_v.add_theme_constant_override("separation", 0)
	add_child(main_v)

	# ==========================================================================
	# 1. TOP CONTROL BAR
	# ==========================================================================
	var top_bar := PanelContainer.new()
	top_bar.custom_minimum_size = Vector2(0, 48)
	var top_sb := StyleBoxFlat.new()
	top_sb.bg_color = Color("#0A1020")
	top_sb.border_color = UiThemeFactory.BORDER_SUBTLE
	top_sb.border_width_bottom = 1
	top_sb.content_margin_left = 10
	top_sb.content_margin_right = 10
	top_sb.content_margin_top = 6
	top_sb.content_margin_bottom = 6
	top_bar.add_theme_stylebox_override("panel", top_sb)
	main_v.add_child(top_bar)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 7)
	top_bar.add_child(th)

	var menu_btn := Button.new()
	menu_btn.text = "◀ MENU"
	UiThemeFactory.style_secondary_button(menu_btn, 7, 10, 5, 11)
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui()
		get_tree().change_scene_to_file(GameState.MAIN_MENU_SCENE)
	)
	th.add_child(menu_btn)

	var brand := Label.new()
	brand.text = "SANDFALL"
	brand.add_theme_font_size_override("font_size", 16)
	brand.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	th.add_child(brand)

	var vsep1 := VSeparator.new()
	th.add_child(vsep1)

	_preset_opt = OptionButton.new()
	_preset_opt.custom_minimum_size = Vector2(168, 30)
	for i in range(Reactions.presets.size()):
		var p: Dictionary = Reactions.presets[i]
		_preset_opt.add_item(String(p["name"]), i)
	UiThemeFactory.style_secondary_button(_preset_opt, 7, 10, 4, 11, UiThemeFactory.BORDER_STRONG)
	_preset_opt.item_selected.connect(func(idx: int) -> void:
		var p: Dictionary = Reactions.presets[idx]
		_active_challenge_id = ""
		_chall_banner.visible = false
		_load_preset(String(p["id"]), true)
	)
	th.add_child(_preset_opt)

	var reload_btn := Button.new()
	reload_btn.text = "↻"
	reload_btn.tooltip_text = "Reload current scene [R]"
	UiThemeFactory.style_secondary_button(reload_btn, 7, 9, 4, 13)
	reload_btn.pressed.connect(_reload_current)
	th.add_child(reload_btn)

	var sp_l := Control.new()
	sp_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(sp_l)

	# Playback controls
	_pause_btn = Button.new()
	_pause_btn.tooltip_text = "Pause / Play [Space]"
	_pause_btn.pressed.connect(_toggle_pause)
	th.add_child(_pause_btn)

	_step_btn = Button.new()
	_step_btn.text = "STEP"
	_step_btn.tooltip_text = "Advance single physics step [.]"
	UiThemeFactory.style_secondary_button(_step_btn, 7, 9, 4, 11)
	_step_btn.pressed.connect(_on_step_once)
	th.add_child(_step_btn)

	_speed_btn = Button.new()
	_speed_btn.tooltip_text = "Cycle simulation speed (0.5x / 1x / 2x)"
	_speed_btn.pressed.connect(_cycle_speed)
	th.add_child(_speed_btn)

	_undo_btn = Button.new()
	_undo_btn.text = "↶ UNDO"
	_undo_btn.tooltip_text = "Undo last stroke [Ctrl+Z]"
	UiThemeFactory.style_secondary_button(_undo_btn, 7, 9, 4, 11)
	_undo_btn.pressed.connect(_on_undo)
	th.add_child(_undo_btn)

	var clear_btn := Button.new()
	clear_btn.text = "CLEAR"
	clear_btn.tooltip_text = "Clear chamber [C]"
	UiThemeFactory.style_secondary_button(clear_btn, 7, 10, 4, 11, UiThemeFactory.ACCENT_CORAL)
	clear_btn.pressed.connect(_on_clear)
	th.add_child(clear_btn)

	var sp_r := Control.new()
	sp_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(sp_r)

	# Right utility & game mode buttons
	_thermal_btn = Button.new()
	_thermal_btn.text = "THERMAL"
	_thermal_btn.tooltip_text = "Toggle Infrared Heat Vision [T]"
	_thermal_btn.pressed.connect(_toggle_thermal)
	th.add_child(_thermal_btn)

	var fw_quick := Button.new()
	fw_quick.text = "✦ SALUTE"
	fw_quick.tooltip_text = "Launch a quick firework salvo! [F]"
	UiThemeFactory.style_secondary_button(fw_quick, 7, 9, 4, 11, UiThemeFactory.ACCENT_ROSE)
	fw_quick.pressed.connect(_launch_salute)
	th.add_child(fw_quick)

	_chall_btn = Button.new()
	_chall_btn.pressed.connect(func() -> void: _chall_modal.open_modal(_active_challenge_id))
	th.add_child(_chall_btn)

	_codex_btn = Button.new()
	_codex_btn.pressed.connect(func() -> void: _codex_modal.open_modal())
	th.add_child(_codex_btn)

	var snap_btn := Button.new()
	snap_btn.text = "SAVES"
	snap_btn.tooltip_text = "Save / Load 4 world snapshots & export PNG"
	UiThemeFactory.style_secondary_button(snap_btn, 7, 10, 4, 11, UiThemeFactory.ACCENT_VIOLET)
	snap_btn.pressed.connect(func() -> void: _snap_modal.open_modal(_canvas))
	th.add_child(snap_btn)

	var set_btn := Button.new()
	set_btn.text = "⚙"
	set_btn.tooltip_text = "Workshop Settings"
	UiThemeFactory.style_secondary_button(set_btn, 7, 9, 4, 13)
	set_btn.pressed.connect(func() -> void: _settings_modal.open_modal())
	th.add_child(set_btn)

	# ==========================================================================
	# 2. MIDDLE AREA: LEFT DOCK + CENTER CANVAS STAGE
	# ==========================================================================
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 0)
	main_v.add_child(mid)

	# --- LEFT ELEMENT & TOOL DOCK ---
	var dock := PanelContainer.new()
	dock.custom_minimum_size = Vector2(256, 0)
	var dock_sb := StyleBoxFlat.new()
	dock_sb.bg_color = Color("#090E1C")
	dock_sb.border_color = UiThemeFactory.BORDER_SUBTLE
	dock_sb.border_width_right = 1
	dock_sb.content_margin_left = 10
	dock_sb.content_margin_right = 10
	dock_sb.content_margin_top = 8
	dock_sb.content_margin_bottom = 8
	dock.add_theme_stylebox_override("panel", dock_sb)
	mid.add_child(dock)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 7)
	dock.add_child(dv)

	# Selected Element Info Card
	var sel_card := PanelContainer.new()
	sel_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#0E162B"), UiThemeFactory.BORDER_STRONG, 9, 1, 0, 10, 7
	))
	dv.add_child(sel_card)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 3)
	sel_card.add_child(sv)

	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 7)
	sv.add_child(sh)

	_sel_icon = TextureRect.new()
	_sel_icon.custom_minimum_size = Vector2(16, 16)
	_sel_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sel_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sh.add_child(_sel_icon)

	_sel_name = Label.new()
	_sel_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sel_name.add_theme_font_size_override("font_size", 14)
	_sel_name.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	sh.add_child(_sel_name)

	_sel_state = Label.new()
	_sel_state.add_theme_font_size_override("font_size", 10)
	_sel_state.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	sh.add_child(_sel_state)

	_sel_hint = Label.new()
	_sel_hint.custom_minimum_size = Vector2(0, 28)
	_sel_hint.add_theme_font_size_override("font_size", 10)
	_sel_hint.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	_sel_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(_sel_hint)

	# Category filter pills (2 rows of 3)
	var cat_grid := GridContainer.new()
	cat_grid.columns = 3
	cat_grid.add_theme_constant_override("h_separation", 4)
	cat_grid.add_theme_constant_override("v_separation", 4)
	dv.add_child(cat_grid)

	for ci in range(Elements.CATEGORY_LABELS.size()):
		var cb := Button.new()
		cb.text = Elements.CATEGORY_LABELS[ci]
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cat_idx: int = ci
		cb.pressed.connect(func() -> void:
			SfxPlayer.play_ui()
			_set_category(cat_idx)
		)
		cat_grid.add_child(cb)
		_cat_btns.append(cb)

	# Scrollable 2-column Element Chips grid
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dv.add_child(scroll)

	_elem_grid = GridContainer.new()
	_elem_grid.columns = 2
	_elem_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_elem_grid.add_theme_constant_override("h_separation", 5)
	_elem_grid.add_theme_constant_override("v_separation", 5)
	scroll.add_child(_elem_grid)

	_rebuild_element_chips()

	# Divider before tools
	var dsep := HSeparator.new()
	dv.add_child(dsep)

	# Interactive Tools Grid
	var t_lbl := Label.new()
	t_lbl.text = "TOOLS & FORCES"
	t_lbl.add_theme_font_size_override("font_size", 10)
	t_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	dv.add_child(t_lbl)

	var t_grid := GridContainer.new()
	t_grid.columns = 4
	t_grid.add_theme_constant_override("h_separation", 4)
	t_grid.add_theme_constant_override("v_separation", 4)
	dv.add_child(t_grid)

	for ts in TOOL_SPECS:
		var tid: int = int(ts["id"])
		var tb := Button.new()
		tb.text = String(ts["label"])
		tb.tooltip_text = "%s tool [%s]" % [String(ts["label"]), String(ts["key"])]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(func() -> void:
			SfxPlayer.play_ui()
			_select_tool(tid)
		)
		t_grid.add_child(tb)
		_tool_btns[tid] = tb

	# Brush Size + Shape row
	var b_row := HBoxContainer.new()
	b_row.add_theme_constant_override("separation", 6)
	dv.add_child(b_row)

	_brush_lbl = Label.new()
	_brush_lbl.text = "Size %d" % GameState.config.default_brush_radius
	_brush_lbl.custom_minimum_size = Vector2(46, 0)
	_brush_lbl.add_theme_font_size_override("font_size", 11)
	_brush_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	b_row.add_child(_brush_lbl)

	_brush_slider = HSlider.new()
	_brush_slider.min_value = 1
	_brush_slider.max_value = 24
	_brush_slider.step = 1
	_brush_slider.value = GameState.config.default_brush_radius
	_brush_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_brush_slider.value_changed.connect(func(v: float) -> void:
		var iv: int = int(round(v))
		if _canvas != null:
			_canvas.brush_radius = iv
		_brush_lbl.text = "Size %d" % iv
	)
	b_row.add_child(_brush_slider)

	var shape_row := HBoxContainer.new()
	shape_row.add_theme_constant_override("separation", 4)
	dv.add_child(shape_row)

	var shape_glyphs: Array[String] = ["● Circle", "■ Block", "∴ Spray"]
	for si in range(3):
		var sb_btn := Button.new()
		sb_btn.text = shape_glyphs[si]
		sb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sidx: int = si
		sb_btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui()
			_set_brush_shape(sidx)
		)
		shape_row.add_child(sb_btn)
		_shape_btns.append(sb_btn)

	_overwrite_btn = Button.new()
	_overwrite_btn.text = "OVW"
	_overwrite_btn.tooltip_text = "Overwrite existing particles when painting"
	_overwrite_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui()
		_canvas.overwrite_mode = not _canvas.overwrite_mode
		_refresh_brush_buttons()
	)
	shape_row.add_child(_overwrite_btn)

	# World Physics controls (Gravity, Wind, Wrap, Open Sky)
	var p_lbl := Label.new()
	p_lbl.text = "CHAMBER PHYSICS"
	p_lbl.add_theme_font_size_override("font_size", 10)
	p_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	dv.add_child(p_lbl)

	var p_row := HBoxContainer.new()
	p_row.add_theme_constant_override("separation", 4)
	dv.add_child(p_row)

	_grav_btn = Button.new()
	_grav_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grav_btn.tooltip_text = "Cycle Gravity (Normal / Low-G / Zero-G / Reverse)"
	_grav_btn.pressed.connect(_cycle_gravity)
	p_row.add_child(_grav_btn)

	_wind_btn = Button.new()
	_wind_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wind_btn.tooltip_text = "Cycle Ambient Wind Breeze"
	_wind_btn.pressed.connect(_cycle_wind)
	p_row.add_child(_wind_btn)

	_wrap_btn = Button.new()
	_wrap_btn.text = "↔"
	_wrap_btn.tooltip_text = "Toggle horizontal wrap-around edges"
	_wrap_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui()
		_canvas.sim.side_wrap = not _canvas.sim.side_wrap
		_refresh_physics_buttons()
	)
	p_row.add_child(_wrap_btn)

	_sky_btn = Button.new()
	_sky_btn.text = "☁"
	_sky_btn.tooltip_text = "Toggle open ceiling (gases escape vs condense into rain)"
	_sky_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui()
		_canvas.sim.ceiling_solid = not _canvas.sim.ceiling_solid
		_refresh_physics_buttons()
	)
	p_row.add_child(_sky_btn)

	# --- CENTER SIMULATION STAGE ---
	var stage_bg := Control.new()
	stage_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_child(stage_bg)

	var stage_margin := MarginContainer.new()
	stage_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_margin.add_theme_constant_override("margin_left", 8)
	stage_margin.add_theme_constant_override("margin_right", 8)
	stage_margin.add_theme_constant_override("margin_top", 8)
	stage_margin.add_theme_constant_override("margin_bottom", 8)
	stage_bg.add_child(stage_margin)

	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#04060D"), UiThemeFactory.BORDER_STRONG, 10, 2, 12, 2, 2
	))
	stage_margin.add_child(frame)

	var aspect := AspectRatioContainer.new()
	aspect.ratio = 16.0 / 9.0
	aspect.stretch_mode = AspectRatioContainer.STRETCH_FIT
	aspect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aspect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(aspect)

	var gsz: Vector2i = GameState.get_active_grid_size()
	_canvas = SandCanvas.new()
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.brush_radius = GameState.config.default_brush_radius
	_canvas.setup(gsz.x, gsz.y, false)
	_canvas.sim.max_free_pixels = GameState.config.max_free_pixels
	_canvas.sim.max_fx_sparks = GameState.config.max_fx_sparks
	_canvas.sim.max_active_rockets = GameState.config.max_active_rockets
	_canvas.reaction_triggered.connect(_on_sim_reaction)
	_canvas.sfx_triggered.connect(_on_sim_sfx)
	_canvas.hover_changed.connect(_on_hover_changed)
	_canvas.element_picked.connect(_on_element_picked)
	_canvas.brush_radius_changed.connect(_on_brush_radius_from_wheel)
	_canvas.stroke_committed.connect(_refresh_playback_buttons)
	aspect.add_child(_canvas)

	# Floating Challenge Tracker Banner (top-center of stage)
	_chall_banner = PanelContainer.new()
	_chall_banner.visible = false
	_chall_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_chall_banner.offset_left = 180
	_chall_banner.offset_right = -180
	_chall_banner.offset_top = 18
	_chall_banner.offset_bottom = 80
	_chall_banner.mouse_filter = Control.MOUSE_FILTER_STOP
	_chall_banner.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color(0.05, 0.09, 0.19, 0.90), UiThemeFactory.ACCENT_CYAN, 11, 2, 12, 14, 8
	))
	stage_bg.add_child(_chall_banner)

	var cb_v := VBoxContainer.new()
	cb_v.add_theme_constant_override("separation", 4)
	_chall_banner.add_child(cb_v)

	var cb_top := HBoxContainer.new()
	cb_top.add_theme_constant_override("separation", 8)
	cb_v.add_child(cb_top)

	_chall_title = Label.new()
	_chall_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chall_title.add_theme_font_size_override("font_size", 13)
	_chall_title.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	cb_top.add_child(_chall_title)

	_chall_prog_lbl = Label.new()
	_chall_prog_lbl.add_theme_font_size_override("font_size", 12)
	_chall_prog_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	cb_top.add_child(_chall_prog_lbl)

	var cb_exit := Button.new()
	cb_exit.text = "✕"
	UiThemeFactory.style_secondary_button(cb_exit, 6, 7, 1, 10)
	cb_exit.pressed.connect(func() -> void:
		SfxPlayer.play_ui()
		_active_challenge_id = ""
		_chall_banner.visible = false
	)
	cb_top.add_child(cb_exit)

	_chall_prog_bar = ProgressBar.new()
	_chall_prog_bar.custom_minimum_size = Vector2(0, 8)
	_chall_prog_bar.show_percentage = false
	_chall_prog_bar.add_theme_stylebox_override("background", UiThemeFactory.make_panel(Color("#070B16"), UiThemeFactory.BORDER_SUBTLE, 4, 0, 0, 0, 0))
	_chall_prog_bar.add_theme_stylebox_override("fill", UiThemeFactory.make_panel(UiThemeFactory.ACCENT_EMERALD, UiThemeFactory.ACCENT_EMERALD, 4, 0, 0, 0, 0))
	cb_v.add_child(_chall_prog_bar)

	_chall_tip_lbl = Label.new()
	_chall_tip_lbl.add_theme_font_size_override("font_size", 10)
	_chall_tip_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	cb_v.add_child(_chall_tip_lbl)

	# Floating Discovery Toast Stack (top-right of stage)
	_toast_box = VBoxContainer.new()
	_toast_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_toast_box.offset_left = -336
	_toast_box.offset_right = -18
	_toast_box.offset_top = 18
	_toast_box.offset_bottom = 260
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_box.add_theme_constant_override("separation", 6)
	stage_bg.add_child(_toast_box)

	# Auto-fading Scene Hint Pill (bottom-center of stage)
	_hint_pill = PanelContainer.new()
	_hint_pill.visible = false
	_hint_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_pill.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_pill.offset_left = -310
	_hint_pill.offset_right = 310
	_hint_pill.offset_top = -48
	_hint_pill.offset_bottom = -16
	_hint_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color(0.05, 0.08, 0.16, 0.88), Color(0.96, 0.75, 0.26, 0.55), 14, 1, 8, 16, 6
	))
	stage_bg.add_child(_hint_pill)

	_hint_lbl = Label.new()
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_size_override("font_size", 11)
	_hint_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	_hint_pill.add_child(_hint_lbl)

	# ==========================================================================
	# 3. BOTTOM INSPECTOR & STATUS BAR
	# ==========================================================================
	var bot_bar := PanelContainer.new()
	bot_bar.custom_minimum_size = Vector2(0, 30)
	var bot_sb := StyleBoxFlat.new()
	bot_sb.bg_color = Color("#080D1A")
	bot_sb.border_color = UiThemeFactory.BORDER_SUBTLE
	bot_sb.border_width_top = 1
	bot_sb.content_margin_left = 12
	bot_sb.content_margin_right = 12
	bot_sb.content_margin_top = 4
	bot_sb.content_margin_bottom = 4
	bot_bar.add_theme_stylebox_override("panel", bot_sb)
	main_v.add_child(bot_bar)

	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 8)
	bot_bar.add_child(bh)

	_hover_dot = ColorRect.new()
	_hover_dot.custom_minimum_size = Vector2(10, 10)
	_hover_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hover_dot.color = Color(0.3, 0.35, 0.45, 0.4)
	bh.add_child(_hover_dot)

	_hover_lbl = Label.new()
	_hover_lbl.text = "Hover canvas to inspect particle physics & temperature"
	_hover_lbl.custom_minimum_size = Vector2(360, 0)
	_hover_lbl.add_theme_font_size_override("font_size", 11)
	_hover_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	bh.add_child(_hover_lbl)

	var mid_hint := Label.new()
	mid_hint.text = "LMB: Paint  •  RMB: Erase  •  Shift+Drag: Line  •  Alt+Click: Pick  •  Scroll: Size"
	mid_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid_hint.add_theme_font_size_override("font_size", 10)
	mid_hint.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	bh.add_child(mid_hint)

	_stats_lbl = Label.new()
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats_lbl.add_theme_font_size_override("font_size", 11)
	_stats_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	bh.add_child(_stats_lbl)

	_set_category(Elements.Category.ALL)
	_refresh_brush_buttons()


func _build_modals() -> void:
	_codex_modal = CodexModal.new()
	add_child(_codex_modal)

	_chall_modal = ChallengesModal.new()
	_chall_modal.challenge_selected.connect(_start_challenge)
	_chall_modal.sandbox_requested.connect(func() -> void:
		_active_challenge_id = ""
		_chall_banner.visible = false
	)
	add_child(_chall_modal)

	_snap_modal = SnapshotsModal.new()
	_snap_modal.snapshot_loaded.connect(func(slot: int) -> void:
		_active_challenge_id = ""
		_chall_banner.visible = false
		_show_hint("Loaded saved world from Slot %d!" % (slot + 1), 3.0)
	)
	add_child(_snap_modal)

	_settings_modal = SettingsModal.new()
	_settings_modal.resolution_changed.connect(func() -> void:
		var gsz: Vector2i = GameState.get_active_grid_size()
		_canvas.resize_simulation(gsz.x, gsz.y)
		_show_hint("Switched grid to %dx%d." % [gsz.x, gsz.y], 2.8)
	)
	_settings_modal.progress_reset.connect(_refresh_top_badges)
	add_child(_settings_modal)


func _set_category(cat: int) -> void:
	_active_category = cat
	for i in range(_cat_btns.size()):
		UiThemeFactory.style_pill_toggle(_cat_btns[i], i == cat, Elements.CATEGORY_COLORS[i], 10, 4, 3)
	_rebuild_element_chips()


func _rebuild_element_chips() -> void:
	for ch in _elem_grid.get_children():
		ch.queue_free()
	_elem_btns.clear()

	var items: Array[int] = Elements.get_elements_in_category(_active_category)
	var cur_eid: int = _canvas.selected_element if _canvas != null else Elements.Id.SAND
	for eid in items:
		var b := Button.new()
		var hk: String = Elements.hotkeys[eid]
		b.text = Elements.short_names[eid] if hk.is_empty() else ("%s [%s]" % [Elements.short_names[eid], hk])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.icon = _swatch_icons.get(eid, null)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 27)
		b.tooltip_text = "%s (%s)\n%s\n%s" % [
			Elements.names[eid],
			Elements.get_state_label(eid),
			Elements.descriptions[eid],
			Elements.hints[eid],
		]
		UiThemeFactory.style_element_chip(b, Elements.swatches[eid], eid == cur_eid)
		var cap_id: int = eid
		b.pressed.connect(func() -> void:
			SfxPlayer.play_ui()
			_select_element(cap_id)
			if _canvas.active_tool != SandCanvas.Tool.BRUSH and _canvas.active_tool != SandCanvas.Tool.LINE:
				_select_tool(SandCanvas.Tool.BRUSH)
		)
		_elem_grid.add_child(b)
		_elem_btns[eid] = b


func _select_element(eid: int) -> void:
	if _canvas == null:
		return
	_canvas.selected_element = eid
	_sel_icon.texture = _swatch_icons.get(eid, null)
	_sel_name.text = Elements.names[eid]
	_sel_state.text = Elements.get_state_label(eid).to_upper()
	_sel_hint.text = Elements.hints[eid] if not Elements.hints[eid].is_empty() else Elements.descriptions[eid]

	for k in _elem_btns.keys():
		var id_k: int = int(k)
		var btn: Button = _elem_btns[id_k] as Button
		if is_instance_valid(btn):
			UiThemeFactory.style_element_chip(btn, Elements.swatches[id_k], id_k == eid)


func _select_tool(tid: int) -> void:
	_canvas.active_tool = tid
	for ts in TOOL_SPECS:
		var id_t: int = int(ts["id"])
		var btn: Button = _tool_btns[id_t] as Button
		UiThemeFactory.style_pill_toggle(btn, id_t == tid, ts["color"] as Color, 10, 4, 4)


func _set_brush_shape(shape_idx: int) -> void:
	_canvas.brush_shape = shape_idx
	_refresh_brush_buttons()


func _refresh_brush_buttons() -> void:
	if _canvas == null:
		return
	for i in range(_shape_btns.size()):
		UiThemeFactory.style_pill_toggle(_shape_btns[i], i == _canvas.brush_shape, UiThemeFactory.ACCENT_GOLD, 10, 4, 3)
	UiThemeFactory.style_pill_toggle(_overwrite_btn, _canvas.overwrite_mode, UiThemeFactory.ACCENT_ORANGE, 10, 6, 3)


func _refresh_playback_buttons() -> void:
	if _canvas == null:
		return
	_pause_btn.text = "▶ PLAY" if _canvas.paused else "❚❚ PAUSE"
	UiThemeFactory.style_pill_toggle(_pause_btn, _canvas.paused, UiThemeFactory.ACCENT_GOLD, 11, 10, 5)
	_speed_btn.text = ("0.5×" if _speed_idx == 0 else ("1×" if _speed_idx == 1 else "2×"))
	UiThemeFactory.style_pill_toggle(_speed_btn, _speed_idx != 1, UiThemeFactory.ACCENT_CYAN, 11, 9, 5)
	_undo_btn.disabled = not _canvas.sim.can_undo()
	UiThemeFactory.style_pill_toggle(_thermal_btn, _canvas.thermal_mode, UiThemeFactory.ACCENT_ORANGE, 11, 9, 5)


func _refresh_physics_buttons() -> void:
	if _canvas == null or _canvas.sim == null:
		return
	var gm: int = _canvas.sim.gravity_mode
	_grav_btn.text = GRAV_LABELS[gm]
	UiThemeFactory.style_pill_toggle(_grav_btn, gm != SandSim.GravityMode.NORMAL, UiThemeFactory.ACCENT_VIOLET, 10, 6, 4)
	_wind_btn.text = WIND_LABELS[_wind_idx]
	UiThemeFactory.style_pill_toggle(_wind_btn, _wind_idx != 2, UiThemeFactory.ACCENT_CYAN, 10, 6, 4)
	UiThemeFactory.style_pill_toggle(_wrap_btn, _canvas.sim.side_wrap, UiThemeFactory.ACCENT_EMERALD, 11, 7, 3)
	UiThemeFactory.style_pill_toggle(_sky_btn, not _canvas.sim.ceiling_solid, UiThemeFactory.ACCENT_CYAN, 11, 7, 3)


func _refresh_top_badges() -> void:
	_codex_btn.text = "⚗ %d/%d" % [GameState.get_discovered_count(), GameState.get_total_reactions()]
	_codex_btn.tooltip_text = "Alchemy Reaction Codex (%s pts)" % UiThemeFactory.format_int(GameState.alchemy_score)
	UiThemeFactory.style_secondary_button(_codex_btn, 7, 10, 4, 11, UiThemeFactory.ACCENT_GOLD)

	_chall_btn.text = "★ %d/%d" % [GameState.get_completed_challenge_count(), GameState.get_total_challenges()]
	_chall_btn.tooltip_text = "Physics Challenges"
	UiThemeFactory.style_secondary_button(_chall_btn, 7, 10, 4, 11, UiThemeFactory.ACCENT_CYAN)


func _apply_settings_to_canvas() -> void:
	if _canvas == null:
		return
	_canvas.bloom_strength = GameState.bloom_strength
	_canvas.show_grid = GameState.show_grid
	_canvas.show_chunks = GameState.show_chunks
	_canvas.screen_shake_enabled = GameState.screen_shake_enabled


func _load_preset(preset_id: String, save_undo: bool) -> void:
	_canvas.sim.load_preset(preset_id, save_undo)
	_canvas.paused = false
	_wind_idx = 2
	_canvas.sim.wind_strength = 0.0
	for i in range(Reactions.presets.size()):
		if String(Reactions.presets[i]["id"]) == preset_id:
			_preset_opt.select(i)
			break
	# Auto-select best starter element for certain presets for instant delight!
	if preset_id == "circuit_cannon":
		_select_element(Elements.Id.LIGHTNING)
	elif preset_id == "fireworks_castle" or preset_id == "oil_rig":
		_select_element(Elements.Id.FIRE)
	elif preset_id == "terrarium":
		_select_element(Elements.Id.SEED)
	elif preset_id == "volcano":
		_select_element(Elements.Id.WATER)
	_refresh_physics_buttons()
	_refresh_playback_buttons()
	var htxt: String = String(PRESET_HINTS.get(preset_id, ""))
	if not htxt.is_empty():
		_show_hint(htxt, 5.5)


func _reload_current() -> void:
	SfxPlayer.play_ui()
	if not _active_challenge_id.is_empty():
		_start_challenge(_active_challenge_id)
	else:
		_load_preset(_canvas.sim.current_preset_id, true)


func _start_challenge(challenge_id: String) -> void:
	var c: Dictionary = Reactions.get_challenge(challenge_id)
	if c.is_empty():
		return
	_active_challenge_id = challenge_id
	_challenge_won_this_run = false
	_load_preset(String(c["preset"]), false)
	_canvas.sim.reset_challenge_stats()
	_chall_banner.visible = true
	_chall_title.text = "CHALLENGE:  " + String(c["title"]).to_upper()
	_chall_tip_lbl.text = "Goal: %s   •   Tip: %s" % [String(c["summary"]), String(c["tip"])]
	_chall_prog_bar.max_value = float(maxi(1, int(c["target"])))
	_chall_prog_bar.value = 0.0
	_update_challenge_progress()


func _update_challenge_progress() -> void:
	if _active_challenge_id.is_empty() or _canvas == null or _canvas.sim == null:
		return
	var c: Dictionary = Reactions.get_challenge(_active_challenge_id)
	if c.is_empty():
		return
	var metric: String = String(c["metric"])
	var target: int = int(c["target"])
	var cur: int = 0
	var done: bool = false

	match metric:
		"flora":
			cur = _canvas.sim.count_flora
			done = cur >= target
			_chall_prog_lbl.text = "%d / %d flora" % [cur, target]
		"glass_forged":
			cur = _canvas.sim.stat_glass_forged
			done = cur >= target
			_chall_prog_lbl.text = "%d / %d glass" % [cur, target]
		"fireworks_burst":
			cur = _canvas.sim.stat_fireworks_burst
			done = cur >= target
			_chall_prog_lbl.text = "%d / %d bursts" % [cur, target]
		"oil_cleared":
			var oil_left: int = _canvas.sim.count_oil
			var water_ok: bool = _canvas.sim.count_water >= 900
			done = (oil_left < 40 and water_ok)
			var pct: float = clampf(1.0 - float(oil_left) / 2400.0, 0.0, 1.0)
			_chall_prog_bar.max_value = 100.0
			_chall_prog_bar.value = 100.0 if done else pct * 100.0
			_chall_prog_lbl.text = "Oil left: %d  •  Water: %d" % [oil_left, _canvas.sim.count_water]
		"obsidian_forged":
			cur = _canvas.sim.stat_obsidian_forged
			done = cur >= target
			_chall_prog_lbl.text = "%d / %d obsidian" % [cur, target]
		"rain_condensed":
			cur = _canvas.sim.stat_rain_condensed
			done = cur >= target
			_chall_prog_lbl.text = "%d / %d rain" % [cur, target]

	if metric != "oil_cleared":
		_chall_prog_bar.max_value = float(maxi(1, target))
		_chall_prog_bar.value = float(mini(cur, target))

	if done and not _challenge_won_this_run:
		_challenge_won_this_run = true
		_chall_title.text = "✓  CLEARED:  " + String(c["title"]).to_upper()
		var first_time: bool = GameState.complete_challenge(_active_challenge_id)
		SfxPlayer.play_victory()
		_launch_salute()
		if not first_time:
			_push_toast("CHALLENGE RE-CLEARED!", String(c["title"]), UiThemeFactory.ACCENT_EMERALD)


func _toggle_pause() -> void:
	SfxPlayer.play_ui()
	_canvas.paused = not _canvas.paused
	_refresh_playback_buttons()


func _on_step_once() -> void:
	SfxPlayer.play_ui()
	_canvas.paused = true
	_canvas.step_once()
	_refresh_playback_buttons()


func _cycle_speed() -> void:
	SfxPlayer.play_ui()
	_speed_idx = (_speed_idx + 1) % SPEED_VALUES.size()
	_canvas.sim_speed = SPEED_VALUES[_speed_idx]
	_refresh_playback_buttons()


func _on_undo() -> void:
	if _canvas.sim.pop_undo():
		SfxPlayer.play_ui()
		_refresh_playback_buttons()


func _on_clear() -> void:
	SfxPlayer.play_ui()
	_canvas.sim.clear(true)
	_refresh_playback_buttons()


func _toggle_thermal() -> void:
	SfxPlayer.play_ui()
	_canvas.thermal_mode = not _canvas.thermal_mode
	_refresh_playback_buttons()


func _cycle_gravity() -> void:
	SfxPlayer.play_ui()
	_canvas.sim.gravity_mode = (_canvas.sim.gravity_mode + 1) % 4
	_canvas.sim.wake_all()
	_refresh_physics_buttons()


func _cycle_wind() -> void:
	SfxPlayer.play_ui()
	_wind_idx = (_wind_idx + 1) % WIND_LEVELS.size()
	_canvas.sim.wind_strength = WIND_LEVELS[_wind_idx]
	if absf(_canvas.sim.wind_strength) > 0.05:
		_canvas.sim.wake_all()
	_refresh_physics_buttons()


func _launch_salute() -> void:
	var w: float = float(_canvas.sim.width)
	var h: float = float(_canvas.sim.height)
	for frac in [0.24, 0.50, 0.76]:
		_canvas.sim.spawn_firework(w * frac + randf_range(-10.0, 10.0), h - 8.0)


func _on_sim_reaction(rid: String) -> void:
	GameState.record_reaction(rid)


func _on_sim_sfx(kind: String, intensity: float) -> void:
	SfxPlayer.play_sim_event(kind, intensity)


func _on_reaction_discovered(rid: String, pts: int) -> void:
	var info: Dictionary = Reactions.get_reaction(rid)
	if info.is_empty():
		return
	SfxPlayer.play_discover()
	_push_toast(
		"★ NEW REACTION!  +%d pts" % pts,
		"%s  (%s → %s)" % [String(info["title"]), String(info["formula"]), String(info["result"])],
		info["color"] as Color
	)


func _on_challenge_completed(cid: String, reward: int) -> void:
	var info: Dictionary = Reactions.get_challenge(cid)
	if info.is_empty():
		return
	_push_toast(
		"🏆 CHALLENGE CLEARED!  +%d pts" % reward,
		String(info["title"]),
		UiThemeFactory.ACCENT_EMERALD
	)


func _push_toast(headline: String, subtext: String, accent: Color) -> void:
	if _toast_box.get_child_count() >= 4:
		_toast_box.get_child(0).queue_free()

	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color(0.055, 0.088, 0.18, 0.94), accent, 10, 2, 14, 12, 8
	))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	card.add_child(v)

	var h := Label.new()
	h.text = headline
	h.add_theme_font_size_override("font_size", 12)
	h.add_theme_color_override("font_color", accent.lightened(0.22))
	v.add_child(h)

	var s := Label.new()
	s.text = subtext
	s.add_theme_font_size_override("font_size", 11)
	s.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	v.add_child(s)

	_toast_box.add_child(card)
	card.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.18)
	tw.tween_interval(3.4)
	tw.tween_property(card, "modulate:a", 0.0, 0.45)
	tw.tween_callback(card.queue_free)


func _show_hint(msg: String, duration: float = 4.2) -> void:
	_hint_lbl.text = msg
	_hint_pill.visible = true
	_hint_pill.modulate.a = 1.0
	_hint_timer = duration


func _on_hover_changed(gx: int, gy: int, eid: int, temp_b: int, aux_b: int) -> void:
	if gx < 0:
		_hover_dot.color = Color(0.3, 0.35, 0.45, 0.4)
		_hover_lbl.text = "Hover canvas to inspect particle physics & temperature"
		return
	var sw: Color = Elements.swatches[eid]
	_hover_dot.color = sw if eid != Elements.Id.EMPTY else Color(0.22, 0.28, 0.42, 0.7)
	var c_deg: int = Elements.temp_byte_to_celsius(temp_b)
	var extra: String = ""
	if eid == Elements.Id.SOIL and aux_b >= 128:
		extra = "  •  Damp"
	elif eid == Elements.Id.CLONER and aux_b > 0 and aux_b < Elements.Id.COUNT:
		extra = "  •  Cloning %s" % Elements.names[aux_b]
	elif (eid == Elements.Id.METAL or eid == Elements.Id.WATER) and aux_b >= 5:
		extra = "  •  LIVE VOLTAGE"
	elif eid == Elements.Id.FUSE and aux_b == 1:
		extra = "  •  LIT"
	_hover_lbl.text = "[%3d, %3d]  %s  •  %s  •  %d°C%s" % [
		gx, gy, Elements.names[eid].to_upper(), Elements.get_state_label(eid), c_deg, extra
	]


func _on_element_picked(eid: int) -> void:
	SfxPlayer.play_ui()
	_select_element(eid)
	_select_tool(SandCanvas.Tool.BRUSH)
	_show_hint("Sampled element: %s" % Elements.names[eid], 1.8)


func _on_brush_radius_from_wheel(new_r: int) -> void:
	_brush_slider.set_value_no_signal(float(new_r))
	_brush_lbl.text = "Size %d" % new_r


func _process(delta: float) -> void:
	if _hint_pill.visible:
		_hint_timer -= delta
		if _hint_timer <= 0.6 and _hint_timer > 0.0:
			_hint_pill.modulate.a = clampf(_hint_timer / 0.6, 0.0, 1.0)
		elif _hint_timer <= 0.0:
			_hint_pill.visible = false

	_stats_refresh_t -= delta
	if _stats_refresh_t <= 0.0:
		_stats_refresh_t = 0.22
		if _canvas != null and _canvas.sim != null:
			var fps: int = int(Engine.get_frames_per_second())
			var p_str: String = UiThemeFactory.format_int(_canvas.sim.total_particles)
			var r_cnt: int = _canvas.sim.rockets.size()
			var r_txt: String = ("  •  ROCKETS: %d" % r_cnt) if r_cnt > 0 else ""
			var s_str: String = UiThemeFactory.format_int(GameState.alchemy_score)
			_stats_lbl.text = "PARTICLES: %s%s  •  SCORE: %s  •  %d FPS" % [p_str, r_txt, s_str, fps]
			_update_challenge_progress()


func _any_modal_open() -> bool:
	return _codex_modal.visible or _chall_modal.visible or _snap_modal.visible or _settings_modal.visible


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ek: InputEventKey = event as InputEventKey
	if not ek.pressed or ek.echo:
		return

	if ek.keycode == KEY_ESCAPE:
		if _codex_modal.visible:
			_codex_modal.close_modal()
		elif _chall_modal.visible:
			_chall_modal.close_modal()
		elif _snap_modal.visible:
			_snap_modal.close_modal()
		elif _settings_modal.visible:
			_settings_modal.close_modal()
		else:
			_select_tool(SandCanvas.Tool.BRUSH)
		return

	if _any_modal_open():
		return

	if (ek.ctrl_pressed or ek.meta_pressed) and ek.keycode == KEY_Z:
		_on_undo()
		return

	match ek.keycode:
		KEY_SPACE:
			_toggle_pause()
		KEY_PERIOD:
			_on_step_once()
		KEY_BRACKETLEFT:
			_canvas.brush_radius = clampi(_canvas.brush_radius - 1, 1, 24)
			_on_brush_radius_from_wheel(_canvas.brush_radius)
		KEY_BRACKETRIGHT:
			_canvas.brush_radius = clampi(_canvas.brush_radius + 1, 1, 24)
			_on_brush_radius_from_wheel(_canvas.brush_radius)
		KEY_C:
			_on_clear()
		KEY_R:
			_reload_current()
		KEY_T:
			_toggle_thermal()
		KEY_G:
			GameState.show_grid = not GameState.show_grid
			GameState.save_settings()
		KEY_F:
			_launch_salute()
		KEY_B:
			_select_tool(SandCanvas.Tool.BRUSH)
		KEY_L:
			_select_tool(SandCanvas.Tool.LINE)
		KEY_E:
			_select_tool(SandCanvas.Tool.ERASER)
		KEY_W:
			_select_tool(SandCanvas.Tool.WIND)
		KEY_V:
			_select_tool(SandCanvas.Tool.VORTEX)
		KEY_X:
			_select_tool(SandCanvas.Tool.SHOCK)
		KEY_I:
			_select_tool(SandCanvas.Tool.PICKER)
		KEY_1:
			_quick_pick(Elements.Id.SAND)
		KEY_2:
			_quick_pick(Elements.Id.WATER)
		KEY_3:
			_quick_pick(Elements.Id.OIL)
		KEY_4:
			_quick_pick(Elements.Id.FIRE)
		KEY_5:
			_quick_pick(Elements.Id.LAVA)
		KEY_6:
			_quick_pick(Elements.Id.ACID)
		KEY_7:
			_quick_pick(Elements.Id.STONE)
		KEY_8:
			_quick_pick(Elements.Id.GUNPOWDER)
		KEY_9:
			_quick_pick(Elements.Id.PLANT)
		KEY_0:
			_quick_pick(Elements.Id.FIREWORK)


func _quick_pick(eid: int) -> void:
	SfxPlayer.play_ui()
	_select_element(eid)
	if _canvas.active_tool != SandCanvas.Tool.BRUSH and _canvas.active_tool != SandCanvas.Tool.LINE:
		_select_tool(SandCanvas.Tool.BRUSH)
