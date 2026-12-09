extends Control
## Active Infinite Jumper Gameplay Scene Controller.
## Connects JumperArena to the 6-biome sky shader, Left Stats/Power-Ups HUD,
## Right Live Evolution Monitor (dual Points & Platforms bars + 6-stage strip),
## Celebration Toast Banner, Pause Menu, Game Over Summary (with instant character
## unlock!), Live Image Customizer, and Settings Modal.

const SKY_SHADER := preload("res://shaders/sky_altitude.gdshader")
const CHAR_SHADER := preload("res://shaders/character_sprite.gdshader")

var _sky_rect: ColorRect
var _sky_mat: ShaderMaterial
var _arena: JumperArena
var _time_sec: float = 0.0
var _smooth_alt: float = 0.0

# Left HUD labels
var _pts_lbl: Label
var _best_pts_lbl: Label
var _bank_lbl: Label
var _plats_lbl: Label
var _best_plats_lbl: Label
var _biome_lbl: Label
var _combo_lbl: Label
var _air_hop_lbl: Label
var _power_jet_lbl: Label
var _power_boots_lbl: Label
var _power_mag_lbl: Label
var _power_shield_lbl: Label

# Right HUD — Live Evolution Monitor
var _evo_rule_btn: Button
var _evo_portrait_panel: PanelContainer
var _evo_portrait: TextureRect
var _evo_portrait_mat: ShaderMaterial
var _evo_char_name: Label
var _evo_stage_badge: Label
var _evo_next_lbl: Label
var _evo_pts_row_lbl: Label
var _evo_pts_bar: ProgressBar
var _evo_plat_row_lbl: Label
var _evo_plat_bar: ProgressBar
var _evo_stage_tiles: Array[PanelContainer] = []
var _evo_stage_thumbs: Array[TextureRect] = []
var _evo_stage_labels: Array[Label] = []
var _portrait_flash: float = 0.0

# Top celebration toast
var _toast_panel: PanelContainer
var _toast_title: Label
var _toast_sub: Label
var _toast_timer: float = 0.0

# Overlays & Modals
var _pause_overlay: Control
var _gameover_overlay: Control
var _go_portrait: TextureRect
var _go_portrait_mat: ShaderMaterial
var _go_title_lbl: Label
var _go_pts_lbl: Label
var _go_plats_lbl: Label
var _go_form_lbl: Label
var _go_bank_lbl: Label
var _go_unlock_panel: PanelContainer
var _go_unlock_lbl: Label
var _go_unlock_bar: ProgressBar
var _go_unlock_btn: Button
var _go_unlock_target_idx: int = -1
var _go_auto_unlocked_lbl: Label

var _customizer_modal: CharacterCustomizerModal
var _settings_modal: SettingsModal


func _ready() -> void:
	_build_background()
	_build_hud_and_arena()
	_build_toast()
	_build_pause_overlay()
	_build_gameover_overlay()

	_customizer_modal = CharacterCustomizerModal.new()
	_customizer_modal.characters_updated.connect(_on_live_characters_updated)
	_customizer_modal.closed.connect(_on_modal_closed)
	add_child(_customizer_modal)

	_settings_modal = SettingsModal.new()
	_settings_modal.closed.connect(_on_modal_closed)
	_settings_modal.progress_reset.connect(_on_progress_reset)
	add_child(_settings_modal)

	_arena.stats_updated.connect(_on_arena_stats_updated)
	_arena.stage_evolved.connect(_on_arena_stage_evolved)
	_arena.run_ended.connect(_on_arena_run_ended)

	GameState.settings_changed.connect(_on_settings_changed)
	GameState.progress_changed.connect(_refresh_bank_and_bests)

	_start_run(GameState.selected_character_index)


func _process(delta: float) -> void:
	_time_sec += delta
	if _arena != null and _sky_mat != null:
		_smooth_alt = lerpf(_smooth_alt, _arena.get_altitude_progress(), minf(1.0, delta * 3.5))
		_sky_mat.set_shader_parameter("altitude_progress", _smooth_alt)
		_sky_mat.set_shader_parameter("scroll_y", _arena.get_scroll_y())
		_sky_mat.set_shader_parameter("time_sec", _time_sec)
		_sky_mat.set_shader_parameter("evolve_flash", _arena.get_evolve_flash())
		_sky_mat.set_shader_parameter("flash_color", _arena.get_evolve_flash_color())

	if _portrait_flash > 0.0:
		_portrait_flash = maxf(0.0, _portrait_flash - delta * 1.8)
		_evo_portrait_mat.set_shader_parameter("flash_amount", _portrait_flash)

	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		_toast_panel.visible = true
		var alpha: float = clampf(_toast_timer * 2.2, 0.0, 1.0)
		_toast_panel.modulate.a = alpha
	else:
		_toast_panel.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if _customizer_modal.visible or _settings_modal.visible:
		return
	if event.is_action_pressed("pause_game"):
		if _gameover_overlay.visible:
			return
		_toggle_pause()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		if k.keycode == KEY_R:
			SfxPlayer.play_ui_click()
			_start_run(GameState.selected_character_index)
			get_viewport().set_input_as_handled()
		elif _gameover_overlay.visible and (k.keycode == KEY_SPACE or k.keycode == KEY_ENTER):
			SfxPlayer.play_ui_click()
			_start_run(GameState.selected_character_index)
			get_viewport().set_input_as_handled()


func _start_run(char_index: int) -> void:
	_pause_overlay.visible = false
	_gameover_overlay.visible = false
	_toast_timer = 0.0
	_smooth_alt = 0.0
	_arena.start_new_run(char_index)
	_rebuild_evo_stage_strip()
	_refresh_bank_and_bests()
	_refresh_evo_panel(0, 0, 0, 0)


func _toggle_pause() -> void:
	var will_pause: bool = not _pause_overlay.visible
	_pause_overlay.visible = will_pause
	_arena.set_paused(will_pause)
	SfxPlayer.play_ui_click()


func _open_live_customizer() -> void:
	_pause_overlay.visible = true
	_arena.set_paused(true)
	_customizer_modal.open_modal(_arena.get_active_character_index(), _arena.get_current_stage_index())


func _on_live_characters_updated() -> void:
	_arena.refresh_live_character_assets()
	_rebuild_evo_stage_strip()
	_refresh_evo_panel(
		_arena.get_run_points(),
		_arena.get_platforms_passed(),
		_arena.get_current_stage_index(),
		0
	)


func _on_modal_closed() -> void:
	# Keep pause overlay open if paused so player cleanly clicks Resume when ready
	_refresh_bank_and_bests()
	_on_settings_changed()


func _on_settings_changed() -> void:
	if _evo_rule_btn != null:
		_evo_rule_btn.text = GameState.get_evolution_mode_short_label()
		UiThemeFactory.style_pill_toggle(_evo_rule_btn, true, UiThemeFactory.ACCENT_GOLD, 10, 10, 3)
	if _arena != null:
		_arena.refresh_live_character_assets()


func _on_progress_reset() -> void:
	_start_run(0)


# ============================ UI CONSTRUCTION ============================

func _build_background() -> void:
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = SKY_SHADER
	_sky_rect = ColorRect.new()
	_sky_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sky_rect.material = _sky_mat
	add_child(_sky_rect)


func _build_hud_and_arena() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	margin.add_child(hbox)

	# ---------------- LEFT HUD COLUMN ----------------
	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(296.0, 0.0)
	left_vb.add_theme_constant_override("separation", 10)
	hbox.add_child(left_vb)

	# Score card
	var score_card := PanelContainer.new()
	score_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_SUBTLE, 14, 1, 12, 16, 12))
	left_vb.add_child(score_card)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 3)
	score_card.add_child(svb)

	var sc_tag := Label.new()
	sc_tag.text = "RUN POINTS"
	sc_tag.add_theme_font_size_override("font_size", 11)
	sc_tag.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	svb.add_child(sc_tag)

	_pts_lbl = Label.new()
	_pts_lbl.text = "0"
	_pts_lbl.add_theme_font_size_override("font_size", 36)
	_pts_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	svb.add_child(_pts_lbl)

	var sub_row := HBoxContainer.new()
	svb.add_child(sub_row)
	_best_pts_lbl = Label.new()
	_best_pts_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_best_pts_lbl.add_theme_font_size_override("font_size", 11)
	_best_pts_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	sub_row.add_child(_best_pts_lbl)

	_bank_lbl = Label.new()
	_bank_lbl.add_theme_font_size_override("font_size", 11)
	_bank_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_EMERALD)
	sub_row.add_child(_bank_lbl)

	# Climb & Platforms card
	var plat_card := PanelContainer.new()
	plat_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_SUBTLE, 14, 1, 12, 16, 12))
	left_vb.add_child(plat_card)
	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 4)
	plat_card.add_child(pvb)

	var pl_head := HBoxContainer.new()
	pvb.add_child(pl_head)
	var pl_tag := Label.new()
	pl_tag.text = "PLATFORMS PASSED"
	pl_tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pl_tag.add_theme_font_size_override("font_size", 11)
	pl_tag.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	pl_head.add_child(pl_tag)

	_combo_lbl = Label.new()
	_combo_lbl.text = "COMBO x1"
	_combo_lbl.add_theme_font_size_override("font_size", 11)
	_combo_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_PINK)
	pl_head.add_child(_combo_lbl)

	_plats_lbl = Label.new()
	_plats_lbl.text = "0"
	_plats_lbl.add_theme_font_size_override("font_size", 32)
	_plats_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	pvb.add_child(_plats_lbl)

	_best_plats_lbl = Label.new()
	_best_plats_lbl.add_theme_font_size_override("font_size", 11)
	_best_plats_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	pvb.add_child(_best_plats_lbl)

	_biome_lbl = Label.new()
	_biome_lbl.text = "Sky: Sunlit Meadow Sky"
	_biome_lbl.add_theme_font_size_override("font_size", 12)
	_biome_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_VIOLET)
	pvb.add_child(_biome_lbl)

	# Air-Hop & Active Power-Ups card
	var pwr_card := PanelContainer.new()
	pwr_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_SUBTLE, 14, 1, 10, 16, 12))
	left_vb.add_child(pwr_card)
	var pwvb := VBoxContainer.new()
	pwvb.add_theme_constant_override("separation", 6)
	pwr_card.add_child(pwvb)

	var pw_title := Label.new()
	pw_title.text = "BOOSTS & ACTIVE POWER-UPS"
	pw_title.add_theme_font_size_override("font_size", 11)
	pw_title.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	pwvb.add_child(pw_title)

	_air_hop_lbl = Label.new()
	_air_hop_lbl.add_theme_font_size_override("font_size", 13)
	_air_hop_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_EMERALD)
	pwvb.add_child(_air_hop_lbl)

	_power_jet_lbl = _make_power_lbl(pwvb, Color("#FFB84D"))
	_power_boots_lbl = _make_power_lbl(pwvb, UiThemeFactory.ACCENT_EMERALD)
	_power_mag_lbl = _make_power_lbl(pwvb, UiThemeFactory.ACCENT_PINK)
	_power_shield_lbl = _make_power_lbl(pwvb, UiThemeFactory.ACCENT_CYAN)

	var left_sp := Control.new()
	left_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vb.add_child(left_sp)

	# Controls cheat sheet card
	var ctrl_card := PanelContainer.new()
	ctrl_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.045, 0.075, 0.16, 0.78), UiThemeFactory.BORDER_SUBTLE, 12, 1, 0, 14, 10))
	left_vb.add_child(ctrl_card)
	var ctrl_lbl := Label.new()
	ctrl_lbl.text = "A / D  or  ← / →   Move (Wraps Edges!)\nSPACE / W / ↑   Air-Hop Boost\nS / ↓   Fast-Drop  •  R  Quick Restart\nP / ESC   Pause & Live Image Swap"
	ctrl_lbl.add_theme_font_size_override("font_size", 11)
	ctrl_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	ctrl_card.add_child(ctrl_lbl)

	# ---------------- CENTER PLAY TOWER ----------------
	_arena = JumperArena.new()
	_arena.demo_mode = false
	_arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_arena.custom_minimum_size = Vector2(540.0, 0.0)
	hbox.add_child(_arena)

	# ---------------- RIGHT HUD COLUMN: LIVE EVOLUTION MONITOR ----------------
	var right_vb := VBoxContainer.new()
	right_vb.custom_minimum_size = Vector2(326.0, 0.0)
	right_vb.add_theme_constant_override("separation", 10)
	hbox.add_child(right_vb)

	var evo_card := PanelContainer.new()
	evo_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	evo_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_STRONG, 16, 1, 14, 15, 13))
	right_vb.add_child(evo_card)

	var evb := VBoxContainer.new()
	evb.add_theme_constant_override("separation", 8)
	evo_card.add_child(evb)

	var ev_head := HBoxContainer.new()
	evb.add_child(ev_head)
	var ev_title := Label.new()
	ev_title.text = "LIVE EVOLUTION"
	ev_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ev_title.add_theme_font_size_override("font_size", 12)
	ev_title.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	ev_head.add_child(ev_title)

	_evo_rule_btn = Button.new()
	_evo_rule_btn.tooltip_text = "Click to switch how Points & Platforms evolve your character image!"
	_evo_rule_btn.pressed.connect(func() -> void:
		GameState.cycle_evolution_mode()
		SfxPlayer.play_ui_click()
	)
	ev_head.add_child(_evo_rule_btn)

	# Live morphing character portrait
	_evo_portrait_panel = PanelContainer.new()
	_evo_portrait_panel.custom_minimum_size = Vector2(156.0, 156.0)
	_evo_portrait_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	evb.add_child(_evo_portrait_panel)

	_evo_portrait_mat = ShaderMaterial.new()
	_evo_portrait_mat.shader = CHAR_SHADER

	_evo_portrait = TextureRect.new()
	_evo_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_evo_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_evo_portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_evo_portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_evo_portrait.material = _evo_portrait_mat
	_evo_portrait_panel.add_child(_evo_portrait)

	_evo_char_name = Label.new()
	_evo_char_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_evo_char_name.add_theme_font_size_override("font_size", 18)
	_evo_char_name.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	evb.add_child(_evo_char_name)

	_evo_stage_badge = Label.new()
	_evo_stage_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_evo_stage_badge.add_theme_font_size_override("font_size", 12)
	evb.add_child(_evo_stage_badge)

	var sep := HSeparator.new()
	sep.modulate = UiThemeFactory.BORDER_SUBTLE
	evb.add_child(sep)

	_evo_next_lbl = Label.new()
	_evo_next_lbl.add_theme_font_size_override("font_size", 11)
	_evo_next_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	evb.add_child(_evo_next_lbl)

	# Dual progress bar 1: Points
	_evo_pts_row_lbl = Label.new()
	_evo_pts_row_lbl.add_theme_font_size_override("font_size", 11)
	evb.add_child(_evo_pts_row_lbl)

	_evo_pts_bar = ProgressBar.new()
	_evo_pts_bar.custom_minimum_size = Vector2(0.0, 12.0)
	UiThemeFactory.style_progress_bar(_evo_pts_bar, UiThemeFactory.ACCENT_GOLD)
	evb.add_child(_evo_pts_bar)

	# Dual progress bar 2: Platforms Passed
	_evo_plat_row_lbl = Label.new()
	_evo_plat_row_lbl.add_theme_font_size_override("font_size", 11)
	evb.add_child(_evo_plat_row_lbl)

	_evo_plat_bar = ProgressBar.new()
	_evo_plat_bar.custom_minimum_size = Vector2(0.0, 12.0)
	UiThemeFactory.style_progress_bar(_evo_plat_bar, UiThemeFactory.ACCENT_CYAN)
	evb.add_child(_evo_plat_bar)

	# 3x2 Evolution Stage Thumbnail Strip
	var strip_title := Label.new()
	strip_title.text = "ALL EVOLUTION FORMS"
	strip_title.add_theme_font_size_override("font_size", 10)
	strip_title.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	evb.add_child(strip_title)

	var stage_grid := GridContainer.new()
	stage_grid.name = "EvoStageGrid"
	stage_grid.columns = 3
	stage_grid.add_theme_constant_override("h_separation", 6)
	stage_grid.add_theme_constant_override("v_separation", 6)
	stage_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	evb.add_child(stage_grid)

	# Bottom quick action buttons
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 6)
	right_vb.add_child(btn_row)

	var swap_btn := Button.new()
	swap_btn.text = "SWAP IMAGES"
	swap_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(swap_btn, 10, 10, 8, 11, UiThemeFactory.ACCENT_CYAN)
	swap_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_open_live_customizer()
	)
	btn_row.add_child(swap_btn)

	var pause_btn := Button.new()
	pause_btn.text = "PAUSE"
	UiThemeFactory.style_secondary_button(pause_btn, 10, 12, 8, 11)
	pause_btn.pressed.connect(_toggle_pause)
	btn_row.add_child(pause_btn)

	var rst_btn := Button.new()
	rst_btn.text = "RESTART"
	UiThemeFactory.style_secondary_button(rst_btn, 10, 12, 8, 11, UiThemeFactory.ACCENT_GOLD)
	rst_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_start_run(GameState.selected_character_index)
	)
	btn_row.add_child(rst_btn)

	_on_settings_changed()


func _make_power_lbl(parent: Control, col: Color) -> Label:
	var l := Label.new()
	l.visible = false
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


func _rebuild_evo_stage_strip() -> void:
	var grid: GridContainer = find_child("EvoStageGrid", true, false) as GridContainer
	if grid == null:
		return
	for c in grid.get_children():
		c.queue_free()
	_evo_stage_tiles.clear()
	_evo_stage_thumbs.clear()
	_evo_stage_labels.clear()

	var ci: int = _arena.get_active_character_index()
	var n: int = mini(6, GameState.get_stage_count(ci))
	for s in range(n):
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size = Vector2(0.0, 68.0)
		grid.add_child(tile)
		_evo_stage_tiles.append(tile)

		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 1)
		tile.add_child(vb)

		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(44.0, 44.0)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tr.texture = GameState.get_stage_texture(ci, s)
		vb.add_child(tr)
		_evo_stage_thumbs.append(tr)

		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 9)
		vb.add_child(lbl)
		_evo_stage_labels.append(lbl)


func _build_toast() -> void:
	var anchor := Control.new()
	anchor.set_anchors_preset(Control.PRESET_TOP_WIDE)
	anchor.offset_top = 18.0
	anchor.offset_bottom = 104.0
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(anchor)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor.add_child(center)

	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.06, 0.10, 0.24, 0.94), UiThemeFactory.ACCENT_GOLD, 16, 2, 18, 26, 10)
	)
	center.add_child(_toast_panel)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 2)
	_toast_panel.add_child(vb)

	_toast_title = Label.new()
	_toast_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_title.add_theme_font_size_override("font_size", 20)
	_toast_title.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	vb.add_child(_toast_title)

	_toast_sub = Label.new()
	_toast_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_sub.add_theme_font_size_override("font_size", 12)
	_toast_sub.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	vb.add_child(_toast_sub)


func _build_pause_overlay() -> void:
	_pause_overlay = Control.new()
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_overlay.visible = false
	add_child(_pause_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.015, 0.03, 0.08, 0.72)
	_pause_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(390.0, 0.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#0E1832"), UiThemeFactory.BORDER_STRONG, 18, 1, 24, 24, 22))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	vb.add_child(title)

	var resume_btn := Button.new()
	resume_btn.text = "RESUME CLIMB (ESC)"
	UiThemeFactory.style_primary_button(resume_btn, 11, 16, 11, 15, UiThemeFactory.ACCENT_EMERALD)
	resume_btn.pressed.connect(_toggle_pause)
	vb.add_child(resume_btn)

	var custom_btn := Button.new()
	custom_btn.text = "CUSTOMIZE CHARACTER IMAGES (LIVE!)"
	UiThemeFactory.style_primary_button(custom_btn, 11, 16, 10, 13, UiThemeFactory.ACCENT_CYAN)
	custom_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_customizer_modal.open_modal(_arena.get_active_character_index(), _arena.get_current_stage_index())
	)
	vb.add_child(custom_btn)

	var restart_btn := Button.new()
	restart_btn.text = "RESTART RUN (R)"
	UiThemeFactory.style_secondary_button(restart_btn, 10, 14, 9, 13, UiThemeFactory.ACCENT_GOLD)
	restart_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_start_run(GameState.selected_character_index)
	)
	vb.add_child(restart_btn)

	var chars_btn := Button.new()
	chars_btn.text = "SWITCH CHARACTER"
	UiThemeFactory.style_secondary_button(chars_btn, 10, 14, 9, 13, UiThemeFactory.ACCENT_VIOLET)
	chars_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.pending_menu_tab = GameState.MenuTab.CHARACTERS
		get_tree().change_scene_to_file(GameState.MAIN_MENU_SCENE)
	)
	vb.add_child(chars_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS"
	UiThemeFactory.style_secondary_button(set_btn, 10, 14, 9, 13)
	set_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_settings_modal.open_modal()
	)
	vb.add_child(set_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MAIN MENU"
	UiThemeFactory.style_secondary_button(menu_btn, 10, 14, 9, 13, Color("#6A3A4F"), Color("#22121C"))
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.pending_menu_tab = GameState.MenuTab.HOME
		get_tree().change_scene_to_file(GameState.MAIN_MENU_SCENE)
	)
	vb.add_child(menu_btn)


func _build_gameover_overlay() -> void:
	_gameover_overlay = Control.new()
	_gameover_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gameover_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_gameover_overlay.visible = false
	add_child(_gameover_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.015, 0.025, 0.07, 0.80)
	_gameover_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gameover_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(510.0, 0.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#0D1732"), UiThemeFactory.ACCENT_CYAN, 20, 2, 28, 26, 22))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 11)
	panel.add_child(vb)

	_go_title_lbl = Label.new()
	_go_title_lbl.text = "CLIMB COMPLETE!"
	_go_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_go_title_lbl.add_theme_font_size_override("font_size", 28)
	_go_title_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	vb.add_child(_go_title_lbl)

	# Peak form portrait + run stats row
	var hero := HBoxContainer.new()
	hero.add_theme_constant_override("separation", 16)
	hero.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(hero)

	var pbox := PanelContainer.new()
	pbox.custom_minimum_size = Vector2(138.0, 138.0)
	pbox.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.05, 0.09, 0.21, 0.94), UiThemeFactory.BORDER_STRONG, 14, 1, 8, 10, 10))
	hero.add_child(pbox)

	_go_portrait_mat = ShaderMaterial.new()
	_go_portrait_mat.shader = CHAR_SHADER

	_go_portrait = TextureRect.new()
	_go_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_go_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_go_portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_go_portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_go_portrait.material = _go_portrait_mat
	pbox.add_child(_go_portrait)

	var svb := VBoxContainer.new()
	svb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svb.alignment = BoxContainer.ALIGNMENT_CENTER
	svb.add_theme_constant_override("separation", 4)
	hero.add_child(svb)

	_go_pts_lbl = Label.new()
	_go_pts_lbl.add_theme_font_size_override("font_size", 22)
	_go_pts_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	svb.add_child(_go_pts_lbl)

	_go_plats_lbl = Label.new()
	_go_plats_lbl.add_theme_font_size_override("font_size", 16)
	_go_plats_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	svb.add_child(_go_plats_lbl)

	_go_form_lbl = Label.new()
	_go_form_lbl.add_theme_font_size_override("font_size", 13)
	_go_form_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_VIOLET)
	svb.add_child(_go_form_lbl)

	_go_bank_lbl = Label.new()
	_go_bank_lbl.add_theme_font_size_override("font_size", 12)
	_go_bank_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_EMERALD)
	svb.add_child(_go_bank_lbl)

	_go_auto_unlocked_lbl = Label.new()
	_go_auto_unlocked_lbl.visible = false
	_go_auto_unlocked_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_go_auto_unlocked_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_go_auto_unlocked_lbl.add_theme_font_size_override("font_size", 13)
	_go_auto_unlocked_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	vb.add_child(_go_auto_unlocked_lbl)

	# Next character unlock progress card (with instant UNLOCK NOW button!)
	_go_unlock_panel = PanelContainer.new()
	_go_unlock_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.08, 0.13, 0.27, 0.92), UiThemeFactory.BORDER_SUBTLE, 12, 1, 0, 14, 10))
	vb.add_child(_go_unlock_panel)

	var uvb := VBoxContainer.new()
	uvb.add_theme_constant_override("separation", 6)
	_go_unlock_panel.add_child(uvb)

	_go_unlock_lbl = Label.new()
	_go_unlock_lbl.add_theme_font_size_override("font_size", 12)
	_go_unlock_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	uvb.add_child(_go_unlock_lbl)

	_go_unlock_bar = ProgressBar.new()
	_go_unlock_bar.custom_minimum_size = Vector2(0.0, 12.0)
	UiThemeFactory.style_progress_bar(_go_unlock_bar, UiThemeFactory.ACCENT_GOLD)
	uvb.add_child(_go_unlock_bar)

	_go_unlock_btn = Button.new()
	_go_unlock_btn.visible = false
	_go_unlock_btn.pressed.connect(_on_go_instant_unlock)
	uvb.add_child(_go_unlock_btn)

	# Action buttons
	var play_btn := Button.new()
	play_btn.text = "PLAY AGAIN (SPACE / R)"
	UiThemeFactory.style_primary_button(play_btn, 12, 18, 12, 16, UiThemeFactory.ACCENT_EMERALD)
	play_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_start_run(GameState.selected_character_index)
	)
	vb.add_child(play_btn)

	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 10)
	vb.add_child(brow)

	var ch_btn := Button.new()
	ch_btn.text = "CHARACTERS"
	ch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(ch_btn, 10, 14, 9, 13, UiThemeFactory.ACCENT_VIOLET)
	ch_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.pending_menu_tab = GameState.MenuTab.CHARACTERS
		get_tree().change_scene_to_file(GameState.MAIN_MENU_SCENE)
	)
	brow.add_child(ch_btn)

	var mm_btn := Button.new()
	mm_btn.text = "MAIN MENU"
	mm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(mm_btn, 10, 14, 9, 13)
	mm_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.pending_menu_tab = GameState.MenuTab.HOME
		get_tree().change_scene_to_file(GameState.MAIN_MENU_SCENE)
	)
	brow.add_child(mm_btn)


# ============================ HUD UPDATE CALLBACKS ============================

func _on_arena_stats_updated(
	points: int,
	platforms_passed: int,
	stage_index: int,
	combo: int,
	_altitude_progress: float,
	air_hops: int,
	max_air_hops: int,
	active_powers: Dictionary
) -> void:
	if _pts_lbl == null or _arena == null:
		return
	_pts_lbl.text = UiThemeFactory.format_int(points)
	_plats_lbl.text = UiThemeFactory.format_int(platforms_passed)
	_biome_lbl.text = "Sky: %s" % _arena.get_current_biome_name()
	_combo_lbl.text = "COMBO x%d" % combo
	_combo_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD if combo >= 4 else UiThemeFactory.ACCENT_PINK)

	var pips: String = ""
	for i in range(max_air_hops):
		pips += "● " if i < air_hops else "○ "
	_air_hop_lbl.text = "AIR-HOP [SPACE]:  %s" % pips.strip_edges()
	_air_hop_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_EMERALD if air_hops > 0 else UiThemeFactory.TEXT_MUTED)

	var jet_t: float = float(active_powers.get("jetpack", 0.0))
	_power_jet_lbl.visible = jet_t > 0.0
	if jet_t > 0.0:
		_power_jet_lbl.text = "▲ ROCKET JETPACK  %.1fs" % jet_t

	var boots_n: int = int(active_powers.get("boots", 0))
	_power_boots_lbl.visible = boots_n > 0
	if boots_n > 0:
		_power_boots_lbl.text = "▲ SPRING BOOTS  x%d jumps" % boots_n

	var mag_t: float = float(active_powers.get("magnet", 0.0))
	_power_mag_lbl.visible = mag_t > 0.0
	if mag_t > 0.0:
		_power_mag_lbl.text = "★ STAR MAGNET  %.1fs" % mag_t

	var shd: bool = bool(active_powers.get("shield", false))
	_power_shield_lbl.visible = shd
	if shd:
		_power_shield_lbl.text = "◆ CLOUD SHIELD  READY (Fall-Save!)"

	var asc: int = int(active_powers.get("ascension", 0))
	_refresh_evo_panel(points, platforms_passed, stage_index, asc)


func _refresh_bank_and_bests() -> void:
	if _best_pts_lbl != null:
		_best_pts_lbl.text = "BEST: %s" % UiThemeFactory.format_int(GameState.best_run_points)
	if _bank_lbl != null:
		_bank_lbl.text = "BANK: %s" % UiThemeFactory.format_int(GameState.bank_points)
	if _best_plats_lbl != null:
		_best_plats_lbl.text = "Best Climb: %s platforms" % UiThemeFactory.format_int(GameState.best_run_platforms)


func _refresh_evo_panel(points: int, plats: int, stage_idx: int, asc_tier: int) -> void:
	if _evo_portrait == null or _arena == null:
		return
	var ci: int = _arena.get_active_character_index()
	var total_stages: int = GameState.get_stage_count(ci)
	var st: CharacterStageData = GameState.get_stage_data(ci, stage_idx)
	var st_name: String = GameState.get_stage_name(ci, stage_idx)

	_evo_portrait.texture = GameState.get_stage_texture(ci, stage_idx)
	_evo_portrait_mat.set_shader_parameter("frame_style", GameState.get_character_frame_style(ci))
	_evo_portrait_mat.set_shader_parameter("aura_color", st.aura_color)
	_evo_portrait_panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.05, 0.09, 0.22, 0.94), st.aura_color, 16, 2, 10, 10, 10)
	)

	_evo_char_name.text = GameState.get_character_display_name(ci)
	var asc_suffix: String = ("  +%d" % asc_tier) if asc_tier > 0 else ""
	_evo_stage_badge.text = "STAGE %d / %d  •  %s%s" % [stage_idx + 1, total_stages, st_name.to_upper(), asc_suffix]
	_evo_stage_badge.add_theme_color_override("font_color", st.aura_color.lightened(0.22))

	# Dual progress bars toward NEXT image transformation (or Ascension Overdrive if maxed)
	if stage_idx + 1 < total_stages:
		var next_s: int = stage_idx + 1
		var next_name: String = GameState.get_stage_name(ci, next_s)
		var req_pts: int = maxi(1, GameState.get_stage_min_points(ci, next_s))
		var req_plat: int = maxi(1, GameState.get_stage_min_platforms(ci, next_s))
		var pts_ok: bool = points >= req_pts
		var plat_ok: bool = plats >= req_plat
		_evo_next_lbl.text = "NEXT IMAGE → STAGE %d: %s" % [next_s + 1, next_name.to_upper()]

		_evo_pts_row_lbl.text = ("✓ " if pts_ok else "") + "Points: %s / %s" % [UiThemeFactory.format_int(points), UiThemeFactory.format_int(req_pts)]
		_evo_pts_row_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_EMERALD if pts_ok else UiThemeFactory.TEXT_SECONDARY)
		_evo_pts_bar.max_value = float(req_pts)
		_evo_pts_bar.value = minf(float(points), float(req_pts))

		_evo_plat_row_lbl.text = ("✓ " if plat_ok else "") + "Platforms: %s / %s" % [UiThemeFactory.format_int(plats), UiThemeFactory.format_int(req_plat)]
		_evo_plat_row_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_EMERALD if plat_ok else UiThemeFactory.TEXT_SECONDARY)
		_evo_plat_bar.max_value = float(req_plat)
		_evo_plat_bar.value = minf(float(plats), float(req_plat))
	else:
		var last_pts: int = GameState.get_stage_min_points(ci, total_stages - 1)
		var last_plats: int = GameState.get_stage_min_platforms(ci, total_stages - 1)
		var target_pts: int = last_pts + (asc_tier + 1) * 1000
		var target_plats: int = last_plats + (asc_tier + 1) * 45
		_evo_next_lbl.text = "★ MAX FORM! NEXT ASCENSION +%d ★" % (asc_tier + 1)
		_evo_pts_row_lbl.text = "Points: %s / %s" % [UiThemeFactory.format_int(points), UiThemeFactory.format_int(target_pts)]
		_evo_pts_row_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
		_evo_pts_bar.max_value = float(target_pts)
		_evo_pts_bar.value = minf(float(points), float(target_pts))

		_evo_plat_row_lbl.text = "Platforms: %s / %s" % [UiThemeFactory.format_int(plats), UiThemeFactory.format_int(target_plats)]
		_evo_plat_row_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
		_evo_plat_bar.max_value = float(target_plats)
		_evo_plat_bar.value = minf(float(plats), float(target_plats))

	# Highlight stage thumbnails
	for s in range(_evo_stage_tiles.size()):
		var tile: PanelContainer = _evo_stage_tiles[s]
		var sdata: CharacterStageData = GameState.get_stage_data(ci, s)
		var is_cur: bool = (s == stage_idx)
		var reached: bool = (s <= stage_idx)
		tile.add_theme_stylebox_override(
			"panel",
			UiThemeFactory.make_panel(
				Color(0.14, 0.22, 0.42, 0.96) if is_cur else Color(0.06, 0.10, 0.22, 0.86),
				sdata.aura_color if is_cur else (UiThemeFactory.ACCENT_EMERALD if reached else UiThemeFactory.BORDER_SUBTLE),
				10,
				2 if is_cur else 1,
				6 if is_cur else 0,
				4,
				3
			)
		)
		_evo_stage_thumbs[s].modulate = Color(1, 1, 1, 1) if reached else Color(0.70, 0.76, 0.90, 0.62)
		_evo_stage_labels[s].text = ("★ S%d" % (s + 1)) if is_cur else (("✓ S%d" % (s + 1)) if reached else ("S%d" % (s + 1)))
		_evo_stage_labels[s].add_theme_color_override(
			"font_color",
			sdata.aura_color.lightened(0.25) if is_cur else (UiThemeFactory.ACCENT_EMERALD if reached else UiThemeFactory.TEXT_MUTED)
		)


func _on_arena_stage_evolved(
	new_stage_index: int,
	stage_name: String,
	aura_color: Color,
	is_first_discovery: bool,
	ascension_tier: int
) -> void:
	if _toast_panel == null:
		return
	_portrait_flash = 1.0
	_toast_timer = 3.2
	_toast_panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.06, 0.10, 0.24, 0.95), aura_color, 16, 2, 20, 26, 10)
	)
	if ascension_tier > 0:
		_toast_title.text = "★ ASCENSION OVERDRIVE +%d ★" % ascension_tier
		_toast_sub.text = "%s shines brighter! (+150 Bonus Points & Air-Hop Refilled)" % stage_name
	else:
		_toast_title.text = "★ IMAGE EVOLVED! STAGE %d — %s ★" % [new_stage_index + 1, stage_name.to_upper()]
		_toast_sub.text = "NEW FORM ADDED TO EVOLUTION ALBUM!" if is_first_discovery else "Keep climbing to unlock the next form!"
	_toast_title.add_theme_color_override("font_color", aura_color.lightened(0.25))


func _on_arena_run_ended(final_points: int, final_platforms: int, max_stage_index: int, ascension_tier: int) -> void:
	var ci: int = _arena.get_active_character_index()
	var res: Dictionary = GameState.record_completed_run(ci, final_points, final_platforms, max_stage_index)
	_refresh_bank_and_bests()

	var new_pts: bool = bool(res.get("new_best_points", false))
	var new_plat: bool = bool(res.get("new_best_platforms", false))
	var auto_list: Array = res.get("auto_unlocked", [])

	_go_title_lbl.text = "★ NEW HIGH SCORE! ★" if (new_pts or new_plat) else "CLIMB COMPLETE!"
	_go_title_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD if (new_pts or new_plat) else UiThemeFactory.TEXT_PRIMARY)

	var peak_st: CharacterStageData = GameState.get_stage_data(ci, max_stage_index)
	var peak_name: String = GameState.get_stage_name(ci, max_stage_index)
	_go_portrait.texture = GameState.get_stage_texture(ci, max_stage_index)
	_go_portrait_mat.set_shader_parameter("frame_style", GameState.get_character_frame_style(ci))
	_go_portrait_mat.set_shader_parameter("aura_color", peak_st.aura_color)

	_go_pts_lbl.text = "%s POINTS" % UiThemeFactory.format_int(final_points) + ("  (BEST!)" if new_pts else "")
	_go_plats_lbl.text = "%s Platforms Passed" % UiThemeFactory.format_int(final_platforms) + ("  (BEST!)" if new_plat else "")
	var asc_s: String = (" +%d" % ascension_tier) if ascension_tier > 0 else ""
	_go_form_lbl.text = "Peak Image: Stage %d — %s%s" % [max_stage_index + 1, peak_name, asc_s]
	_go_bank_lbl.text = "+%s banked  •  Total Bank: %s PTS" % [
		UiThemeFactory.format_int(final_points),
		UiThemeFactory.format_int(GameState.bank_points),
	]

	if not auto_list.is_empty():
		var names: PackedStringArray = PackedStringArray()
		for u_idx in auto_list:
			names.append(GameState.get_character_display_name(int(u_idx)))
		_go_auto_unlocked_lbl.text = "★ MILESTONE UNLOCK! You unlocked: %s! ★" % ", ".join(names)
		_go_auto_unlocked_lbl.visible = true
		SfxPlayer.play_unlock()
	else:
		_go_auto_unlocked_lbl.visible = false

	_refresh_gameover_unlock_box()
	_gameover_overlay.visible = true


func _refresh_gameover_unlock_box() -> void:
	_go_unlock_target_idx = GameState.get_next_locked_character_index()
	if _go_unlock_target_idx < 0:
		_go_unlock_panel.visible = false
		return
	_go_unlock_panel.visible = true
	var c: CharacterData = GameState.get_character(_go_unlock_target_idx)
	var cname: String = GameState.get_character_display_name(_go_unlock_target_idx)
	var cost: int = maxi(1, c.unlock_cost_points)
	var affordable: bool = GameState.bank_points >= cost
	_go_unlock_lbl.text = "Next Character: %s (%s)  •  %s / %s PTS" % [
		cname,
		c.subtitle,
		UiThemeFactory.format_int(GameState.bank_points),
		UiThemeFactory.format_int(cost),
	]
	_go_unlock_bar.max_value = float(cost)
	_go_unlock_bar.value = minf(float(GameState.bank_points), float(cost))
	_go_unlock_btn.visible = affordable
	if affordable:
		_go_unlock_btn.text = "★ UNLOCK & PLAY %s NOW (%s PTS) ★" % [cname.to_upper(), UiThemeFactory.format_int(cost)]
		UiThemeFactory.style_primary_button(_go_unlock_btn, 10, 14, 9, 13, UiThemeFactory.ACCENT_GOLD, true)


func _on_go_instant_unlock() -> void:
	if _go_unlock_target_idx < 0:
		return
	if GameState.try_unlock_character(_go_unlock_target_idx):
		SfxPlayer.play_unlock()
		_start_run(_go_unlock_target_idx)
	else:
		SfxPlayer.play_cant_afford()
