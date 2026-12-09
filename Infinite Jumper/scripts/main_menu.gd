extends Control
## Main Menu for Sky Ascend (Infinite Evolution Jumper).
## Features a LIVE animated JumperArena bouncing diorama behind the UI,
## 3 tabs (HOME, CHARACTERS, EVOLUTION ALBUM), clickable 6-stage live morph preview,
## unlockable character shop (Points Bank OR skill platform milestone), full-screen
## Stage Lightbox viewer, Live Character Image Customizer, and Settings Modal.

const SKY_SHADER := preload("res://shaders/sky_altitude.gdshader")
const CHAR_SHADER := preload("res://shaders/character_sprite.gdshader")
const LOGO_TEX := preload("res://assets/branding/PushOutGames Logo.png")

var _active_tab: int = GameState.MenuTab.HOME
var _preview_stage_idx: int = 0
var _album_char_idx: int = 0
var _auto_cycle_preview: bool = true
var _time_sec: float = 0.0

# Animated backdrop
var _sky_mat: ShaderMaterial
var _demo_arena: JumperArena

# Top navigation
var _tab_btns: Array[Button] = []
var _bank_pill_lbl: Label

# Tab panes
var _home_pane: Control
var _chars_pane: Control
var _album_pane: Control

# Home controls
var _home_portrait: TextureRect
var _home_portrait_mat: ShaderMaterial
var _home_char_name: Label
var _home_char_sub: Label
var _home_perk_lbl: Label
var _home_stats_lbl: Label
var _home_stage_btns: Array[Button] = []
var _home_stage_thumbs: Array[TextureRect] = []
var _home_stage_lbls: Array[Label] = []
var _home_preview_banner: Label
var _home_auto_btn: Button
var _home_evo_rule_btn: Button

# Characters grid container
var _chars_grid: GridContainer

# Album controls
var _album_char_btns: Array[Button] = []
var _album_grid: GridContainer
var _album_header_lbl: Label

# Modals
var _customizer_modal: CharacterCustomizerModal
var _lightbox_modal: StageLightboxModal
var _settings_modal: SettingsModal


func _ready() -> void:
	_active_tab = GameState.pending_menu_tab
	GameState.pending_menu_tab = GameState.MenuTab.HOME
	_album_char_idx = GameState.selected_character_index

	_build_animated_backdrop()
	_build_ui()

	_customizer_modal = CharacterCustomizerModal.new()
	_customizer_modal.characters_updated.connect(_on_characters_updated)
	_customizer_modal.closed.connect(_on_characters_updated)
	add_child(_customizer_modal)

	_lightbox_modal = StageLightboxModal.new()
	_lightbox_modal.customize_requested.connect(func(ci: int, si: int) -> void:
		_customizer_modal.open_modal(ci, si)
	)
	add_child(_lightbox_modal)

	_settings_modal = SettingsModal.new()
	_settings_modal.closed.connect(_refresh_all)
	_settings_modal.progress_reset.connect(_refresh_all)
	add_child(_settings_modal)

	GameState.progress_changed.connect(_refresh_all)
	GameState.settings_changed.connect(_refresh_all)

	_demo_arena.set_demo_character_and_stage(GameState.selected_character_index, -1, false)
	_switch_tab(_active_tab)
	_refresh_all()


func _process(delta: float) -> void:
	_time_sec += delta
	if _sky_mat != null and _demo_arena != null:
		var stage_frac: float = float(_demo_arena.get_current_stage_index())
		_sky_mat.set_shader_parameter("altitude_progress", lerpf(0.25, 4.75, stage_frac / 5.0))
		_sky_mat.set_shader_parameter("scroll_y", _demo_arena.get_scroll_y())
		_sky_mat.set_shader_parameter("time_sec", _time_sec)
		_sky_mat.set_shader_parameter("evolve_flash", _demo_arena.get_evolve_flash())
		_sky_mat.set_shader_parameter("flash_color", _demo_arena.get_evolve_flash_color())

		if _auto_cycle_preview and _demo_arena.get_current_stage_index() != _preview_stage_idx:
			_preview_stage_idx = _demo_arena.get_current_stage_index()
			_refresh_home_stage_highlight()


func _unhandled_input(event: InputEvent) -> void:
	if _customizer_modal.visible or _lightbox_modal.visible or _settings_modal.visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		if k.keycode == KEY_SPACE or k.keycode == KEY_ENTER:
			if _active_tab == GameState.MenuTab.HOME:
				_launch_game()
				get_viewport().set_input_as_handled()
		elif k.keycode == KEY_E:
			SfxPlayer.play_ui_click()
			_customizer_modal.open_modal(GameState.selected_character_index, _preview_stage_idx)
			get_viewport().set_input_as_handled()


func _launch_game() -> void:
	SfxPlayer.play_ui_click()
	get_tree().change_scene_to_file(GameState.JUMPER_GAME_SCENE)


func _on_characters_updated() -> void:
	_demo_arena.refresh_live_character_assets()
	_refresh_all()


# ============================ BACKDROP & UI BUILD ============================

func _build_animated_backdrop() -> void:
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = SKY_SHADER
	var sky := ColorRect.new()
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.material = _sky_mat
	add_child(sky)

	# Live bouncing character showcase positioned cleanly on the right half of the screen
	var demo_holder := Control.new()
	demo_holder.anchor_left = 0.44
	demo_holder.anchor_right = 0.99
	demo_holder.anchor_top = 0.08
	demo_holder.anchor_bottom = 0.98
	demo_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(demo_holder)

	_demo_arena = JumperArena.new()
	_demo_arena.demo_mode = true
	_demo_arena.set_anchors_preset(Control.PRESET_FULL_RECT)
	_demo_arena.mouse_filter = Control.MOUSE_FILTER_IGNORE
	demo_holder.add_child(_demo_arena)

	# Soft left-side scrim so glass UI cards pop sharply
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.02, 0.04, 0.10, 0.34)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)


func _build_ui() -> void:
	var root_margin := MarginContainer.new()
	root_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_margin.add_theme_constant_override("margin_left", 22)
	root_margin.add_theme_constant_override("margin_right", 22)
	root_margin.add_theme_constant_override("margin_top", 16)
	root_margin.add_theme_constant_override("margin_bottom", 16)
	add_child(root_margin)

	var main_vb := VBoxContainer.new()
	main_vb.add_theme_constant_override("separation", 14)
	root_margin.add_child(main_vb)

	# ---------------- TOP NAV BAR ----------------
	var nav_panel := PanelContainer.new()
	nav_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.05, 0.085, 0.19, 0.88), UiThemeFactory.BORDER_SUBTLE, 14, 1, 12, 16, 9))
	main_vb.add_child(nav_panel)

	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	nav_panel.add_child(nav)

	var logo_rect := TextureRect.new()
	logo_rect.texture = LOGO_TEX
	logo_rect.custom_minimum_size = Vector2(34.0, 34.0)
	logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	nav.add_child(logo_rect)

	var brand_vb := VBoxContainer.new()
	brand_vb.add_theme_constant_override("separation", 0)
	nav.add_child(brand_vb)

	var title_lbl := Label.new()
	title_lbl.text = "SKY ASCEND"
	title_lbl.add_theme_font_size_override("font_size", 19)
	title_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	brand_vb.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "INFINITE EVOLUTION JUMPER"
	sub_lbl.add_theme_font_size_override("font_size", 9)
	sub_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	brand_vb.add_child(sub_lbl)

	var sp1 := Control.new()
	sp1.custom_minimum_size = Vector2(12.0, 0.0)
	nav.add_child(sp1)

	var tab_names := ["HOME", "CHARACTERS", "EVOLUTION ALBUM"]
	for i in range(tab_names.size()):
		var tb := Button.new()
		tb.text = tab_names[i]
		var idx: int = i
		tb.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_switch_tab(idx)
		)
		nav.add_child(tb)
		_tab_btns.append(tb)

	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(sp2)

	var bank_pill := PanelContainer.new()
	bank_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.11, 0.16, 0.08, 0.90), UiThemeFactory.ACCENT_GOLD, 999, 1, 0, 14, 5))
	nav.add_child(bank_pill)
	_bank_pill_lbl = Label.new()
	_bank_pill_lbl.text = "★ 0 PTS"
	_bank_pill_lbl.add_theme_font_size_override("font_size", 13)
	_bank_pill_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	bank_pill.add_child(_bank_pill_lbl)

	var upload_btn := Button.new()
	upload_btn.text = "UPLOAD IMAGES (E)"
	UiThemeFactory.style_secondary_button(upload_btn, 10, 12, 7, 11, UiThemeFactory.ACCENT_CYAN)
	upload_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_customizer_modal.open_modal(GameState.selected_character_index, _preview_stage_idx)
	)
	nav.add_child(upload_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS"
	UiThemeFactory.style_secondary_button(set_btn, 10, 12, 7, 11)
	set_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_settings_modal.open_modal()
	)
	nav.add_child(set_btn)

	# ---------------- BODY STACK ----------------
	var body_stack := Control.new()
	body_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vb.add_child(body_stack)

	_home_pane = _build_home_pane()
	_chars_pane = _build_chars_pane()
	_album_pane = _build_album_pane()
	body_stack.add_child(_home_pane)
	body_stack.add_child(_chars_pane)
	body_stack.add_child(_album_pane)


func _build_home_pane() -> Control:
	var pane := HBoxContainer.new()
	pane.set_anchors_preset(Control.PRESET_FULL_RECT)
	pane.add_theme_constant_override("separation", 20)

	# Left Hero Card
	var left_card := PanelContainer.new()
	left_card.custom_minimum_size = Vector2(545.0, 0.0)
	left_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.055, 0.095, 0.21, 0.90), UiThemeFactory.BORDER_STRONG, 18, 1, 18, 22, 18))
	pane.add_child(left_card)

	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 12)
	left_card.add_child(lvb)

	# Character Spotlight Row
	var hero := HBoxContainer.new()
	hero.add_theme_constant_override("separation", 16)
	lvb.add_child(hero)

	var pbox := PanelContainer.new()
	pbox.custom_minimum_size = Vector2(124.0, 124.0)
	pbox.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.05, 0.09, 0.22, 0.95), UiThemeFactory.ACCENT_CYAN, 16, 2, 10, 8, 8))
	hero.add_child(pbox)

	_home_portrait_mat = ShaderMaterial.new()
	_home_portrait_mat.shader = CHAR_SHADER

	_home_portrait = TextureRect.new()
	_home_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_home_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_home_portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_home_portrait.material = _home_portrait_mat
	pbox.add_child(_home_portrait)

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	info_vb.add_theme_constant_override("separation", 4)
	hero.add_child(info_vb)

	_home_char_name = Label.new()
	_home_char_name.add_theme_font_size_override("font_size", 28)
	_home_char_name.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	info_vb.add_child(_home_char_name)

	_home_char_sub = Label.new()
	_home_char_sub.add_theme_font_size_override("font_size", 13)
	_home_char_sub.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	info_vb.add_child(_home_char_sub)

	_home_perk_lbl = Label.new()
	_home_perk_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_home_perk_lbl.add_theme_font_size_override("font_size", 12)
	_home_perk_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	info_vb.add_child(_home_perk_lbl)

	# Big Primary CTA row
	var cta_row := HBoxContainer.new()
	cta_row.add_theme_constant_override("separation", 10)
	lvb.add_child(cta_row)

	var play_btn := Button.new()
	play_btn.text = "▶  PLAY INFINITE CLIMB (SPACE)"
	play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play_btn.custom_minimum_size = Vector2(0.0, 50.0)
	UiThemeFactory.style_primary_button(play_btn, 13, 20, 12, 16, UiThemeFactory.ACCENT_EMERALD)
	play_btn.pressed.connect(_launch_game)
	cta_row.add_child(play_btn)

	var switch_btn := Button.new()
	switch_btn.text = "CHARACTERS"
	switch_btn.custom_minimum_size = Vector2(128.0, 50.0)
	UiThemeFactory.style_secondary_button(switch_btn, 13, 12, 12, 13, UiThemeFactory.ACCENT_VIOLET)
	switch_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_switch_tab(GameState.MenuTab.CHARACTERS)
	)
	cta_row.add_child(switch_btn)

	# Stats summary pill
	var stat_pc := PanelContainer.new()
	stat_pc.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.04, 0.075, 0.17, 0.88), UiThemeFactory.BORDER_SUBTLE, 11, 1, 0, 12, 8))
	lvb.add_child(stat_pc)
	_home_stats_lbl = Label.new()
	_home_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_home_stats_lbl.add_theme_font_size_override("font_size", 12)
	_home_stats_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	stat_pc.add_child(_home_stats_lbl)

	# Interactive 6-Stage Evolution Preview Strip
	var evo_head := HBoxContainer.new()
	lvb.add_child(evo_head)

	var evo_lbl := Label.new()
	evo_lbl.text = "CLIMB EVOLUTION IMAGES (CLICK TO PREVIEW LIVE!)"
	evo_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	evo_lbl.add_theme_font_size_override("font_size", 11)
	evo_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	evo_head.add_child(evo_lbl)

	_home_evo_rule_btn = Button.new()
	_home_evo_rule_btn.pressed.connect(func() -> void:
		GameState.cycle_evolution_mode()
		SfxPlayer.play_ui_click()
	)
	evo_head.add_child(_home_evo_rule_btn)

	var st_grid := GridContainer.new()
	st_grid.name = "HomeStageGrid"
	st_grid.columns = 3
	st_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	st_grid.add_theme_constant_override("h_separation", 8)
	st_grid.add_theme_constant_override("v_separation", 8)
	lvb.add_child(st_grid)

	var how_lbl := Label.new()
	how_lbl.text = "Climb higher & earn Points + Platforms Passed to morph your character through 6 stages! Upload custom PNG/JPG/WEBP images anytime."
	how_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how_lbl.add_theme_font_size_override("font_size", 11)
	how_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	lvb.add_child(how_lbl)

	# Right Transparent Area Floating Live Preview Pill (so the bouncing jumper shines!)
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pane.add_child(right_vb)

	var r_sp := Control.new()
	r_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_vb.add_child(r_sp)

	var live_bar := PanelContainer.new()
	live_bar.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.05, 0.085, 0.19, 0.86), UiThemeFactory.BORDER_STRONG, 14, 1, 10, 14, 9))
	right_vb.add_child(live_bar)

	var lb_hb := HBoxContainer.new()
	lb_hb.add_theme_constant_override("separation", 8)
	live_bar.add_child(lb_hb)

	_home_preview_banner = Label.new()
	_home_preview_banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_preview_banner.add_theme_font_size_override("font_size", 12)
	_home_preview_banner.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	lb_hb.add_child(_home_preview_banner)

	_home_auto_btn = Button.new()
	_home_auto_btn.pressed.connect(func() -> void:
		_auto_cycle_preview = not _auto_cycle_preview
		SfxPlayer.play_ui_click()
		_demo_arena.set_demo_character_and_stage(
			GameState.selected_character_index,
			-1 if _auto_cycle_preview else _preview_stage_idx,
			false
		)
		_refresh_home_stage_highlight()
	)
	lb_hb.add_child(_home_auto_btn)

	return pane


func _build_chars_pane() -> Control:
	var pc := PanelContainer.new()
	pc.set_anchors_preset(Control.PRESET_FULL_RECT)
	pc.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.05, 0.085, 0.19, 0.90), UiThemeFactory.BORDER_STRONG, 18, 1, 16, 18, 14))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pc.add_child(vb)

	var head := HBoxContainer.new()
	vb.add_child(head)
	var lbl := Label.new()
	lbl.text = "UNLOCKABLE CHARACTERS — EARN POINTS OR HIT CLIMB MILESTONES TO UNLOCK!"
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	head.add_child(lbl)

	var play_now := Button.new()
	play_now.text = "PLAY SELECTED ▶"
	UiThemeFactory.style_primary_button(play_now, 10, 16, 7, 13, UiThemeFactory.ACCENT_EMERALD)
	play_now.pressed.connect(_launch_game)
	head.add_child(play_now)

	_chars_grid = GridContainer.new()
	_chars_grid.columns = 3
	_chars_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chars_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chars_grid.add_theme_constant_override("h_separation", 12)
	_chars_grid.add_theme_constant_override("v_separation", 12)
	vb.add_child(_chars_grid)

	return pc


func _build_album_pane() -> Control:
	var pc := PanelContainer.new()
	pc.set_anchors_preset(Control.PRESET_FULL_RECT)
	pc.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.05, 0.085, 0.19, 0.90), UiThemeFactory.BORDER_STRONG, 18, 1, 16, 18, 14))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pc.add_child(vb)

	var char_row := HBoxContainer.new()
	char_row.add_theme_constant_override("separation", 8)
	vb.add_child(char_row)

	for i in range(GameState.get_character_count()):
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ci: int = i
		b.pressed.connect(func() -> void:
			_album_char_idx = ci
			SfxPlayer.play_ui_click()
			_rebuild_album_grid()
		)
		char_row.add_child(b)
		_album_char_btns.append(b)

	var head := HBoxContainer.new()
	vb.add_child(head)

	_album_header_lbl = Label.new()
	_album_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_album_header_lbl.add_theme_font_size_override("font_size", 13)
	_album_header_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	head.add_child(_album_header_lbl)

	var custom_char_btn := Button.new()
	custom_char_btn.text = "CUSTOMIZE THIS CHARACTER'S IMAGES..."
	UiThemeFactory.style_secondary_button(custom_char_btn, 9, 12, 6, 11, UiThemeFactory.ACCENT_CYAN)
	custom_char_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_customizer_modal.open_modal(_album_char_idx, 0)
	)
	head.add_child(custom_char_btn)

	_album_grid = GridContainer.new()
	_album_grid.columns = 3
	_album_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_album_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_album_grid.add_theme_constant_override("h_separation", 12)
	_album_grid.add_theme_constant_override("v_separation", 12)
	vb.add_child(_album_grid)

	return pc


# ============================ REFRESH LOGIC ============================

func _switch_tab(tab_idx: int) -> void:
	_active_tab = clampi(tab_idx, 0, 2)
	_home_pane.visible = (_active_tab == GameState.MenuTab.HOME)
	_chars_pane.visible = (_active_tab == GameState.MenuTab.CHARACTERS)
	_album_pane.visible = (_active_tab == GameState.MenuTab.ALBUM)
	_refresh_nav_tabs()
	if _active_tab == GameState.MenuTab.CHARACTERS:
		_rebuild_chars_grid()
	elif _active_tab == GameState.MenuTab.ALBUM:
		_rebuild_album_grid()


func _refresh_nav_tabs() -> void:
	var labels := [
		"HOME",
		"CHARACTERS (%d/%d)" % [GameState.get_unlocked_character_count(), GameState.get_character_count()],
		"EVOLUTION ALBUM (%d/%d)" % [GameState.get_discovered_stage_count(), GameState.get_total_stage_count()],
	]
	for i in range(_tab_btns.size()):
		_tab_btns[i].text = labels[i]
		UiThemeFactory.style_pill_toggle(_tab_btns[i], i == _active_tab, UiThemeFactory.ACCENT_CYAN, 12, 14, 7)


func _refresh_all() -> void:
	_bank_pill_lbl.text = "★ BANK: %s PTS" % UiThemeFactory.format_int(GameState.bank_points)
	_refresh_nav_tabs()
	_refresh_home_panel()
	if _chars_pane.visible:
		_rebuild_chars_grid()
	if _album_pane.visible:
		_rebuild_album_grid()


func _refresh_home_panel() -> void:
	var ci: int = GameState.selected_character_index
	var c: CharacterData = GameState.get_character(ci)
	var st_count: int = GameState.get_stage_count(ci)
	_preview_stage_idx = clampi(_preview_stage_idx, 0, st_count - 1)

	_home_char_name.text = GameState.get_character_display_name(ci)
	_home_char_sub.text = "%s  •  %s  •  %d/%d Forms Discovered" % [
		c.subtitle,
		c.rarity_tag,
		GameState.get_discovered_stage_count(ci),
		st_count,
	]
	_home_char_sub.add_theme_color_override("font_color", c.accent_color.lightened(0.18))
	_home_perk_lbl.text = "Perk — %s: %s" % [c.perk_title, c.perk_description]

	_home_stats_lbl.text = "Best Points: %s   •   Best Platforms: %s   •   Runs: %d" % [
		UiThemeFactory.format_int(GameState.best_run_points),
		UiThemeFactory.format_int(GameState.best_run_platforms),
		GameState.total_runs,
	]

	_home_evo_rule_btn.text = "Rule: %s" % GameState.get_evolution_mode_short_label()
	UiThemeFactory.style_pill_toggle(_home_evo_rule_btn, true, UiThemeFactory.ACCENT_GOLD, 10, 10, 3)

	# Rebuild interactive 6-stage grid on Home
	var grid: GridContainer = find_child("HomeStageGrid", true, false) as GridContainer
	if grid != null:
		for ch in grid.get_children():
			ch.queue_free()
		_home_stage_btns.clear()
		_home_stage_thumbs.clear()
		_home_stage_lbls.clear()
		for s in range(mini(6, st_count)):
			var btn := Button.new()
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(0.0, 96.0)
			var si: int = s
			btn.pressed.connect(func() -> void:
				_auto_cycle_preview = false
				_preview_stage_idx = si
				SfxPlayer.play_ui_click()
				_demo_arena.set_demo_character_and_stage(ci, si, true)
				_refresh_home_stage_highlight()
			)
			grid.add_child(btn)
			_home_stage_btns.append(btn)

			var vb := VBoxContainer.new()
			vb.set_anchors_preset(Control.PRESET_FULL_RECT)
			vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vb.alignment = BoxContainer.ALIGNMENT_CENTER
			vb.add_theme_constant_override("separation", 2)
			btn.add_child(vb)

			var tr := TextureRect.new()
			tr.custom_minimum_size = Vector2(56.0, 56.0)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tr.texture = GameState.get_stage_texture(ci, s)
			vb.add_child(tr)
			_home_stage_thumbs.append(tr)

			var lbl := Label.new()
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.add_theme_font_size_override("font_size", 10)
			lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vb.add_child(lbl)
			_home_stage_lbls.append(lbl)

	_refresh_home_stage_highlight()


func _refresh_home_stage_highlight() -> void:
	var ci: int = GameState.selected_character_index
	var st: CharacterStageData = GameState.get_stage_data(ci, _preview_stage_idx)
	var st_name: String = GameState.get_stage_name(ci, _preview_stage_idx)
	var req_pts: int = GameState.get_stage_min_points(ci, _preview_stage_idx)
	var req_plat: int = GameState.get_stage_min_platforms(ci, _preview_stage_idx)

	_home_portrait.texture = GameState.get_stage_texture(ci, _preview_stage_idx)
	_home_portrait_mat.set_shader_parameter("frame_style", GameState.get_character_frame_style(ci))
	_home_portrait_mat.set_shader_parameter("aura_color", st.aura_color)

	_home_preview_banner.text = "LIVE PREVIEW  •  STAGE %d: %s  (%s PTS • %s PLATS)" % [
		_preview_stage_idx + 1,
		st_name.to_upper(),
		UiThemeFactory.format_int(req_pts),
		UiThemeFactory.format_int(req_plat),
	]
	_home_auto_btn.text = "AUTO-CYCLE: ON" if _auto_cycle_preview else "AUTO-CYCLE: OFF"
	UiThemeFactory.style_pill_toggle(_home_auto_btn, _auto_cycle_preview, UiThemeFactory.ACCENT_CYAN, 10, 10, 4)

	for s in range(_home_stage_btns.size()):
		var sd: CharacterStageData = GameState.get_stage_data(ci, s)
		var is_sel: bool = (s == _preview_stage_idx)
		var disc: bool = GameState.is_stage_discovered(ci, s)
		UiThemeFactory.style_secondary_button(
			_home_stage_btns[s],
			11,
			4,
			4,
			10,
			sd.aura_color if is_sel else (UiThemeFactory.ACCENT_EMERALD if disc else UiThemeFactory.BORDER_SUBTLE),
			Color(0.14, 0.23, 0.44, 0.96) if is_sel else Color(0.065, 0.11, 0.23, 0.88)
		)
		var p_req: int = GameState.get_stage_min_platforms(ci, s)
		var pt_req: int = GameState.get_stage_min_points(ci, s)
		_home_stage_lbls[s].text = ("S%d • START" % (s + 1)) if s == 0 else ("S%d • %dp / %d" % [s + 1, p_req, pt_req])
		_home_stage_lbls[s].add_theme_color_override("font_color", sd.aura_color.lightened(0.25) if is_sel else UiThemeFactory.TEXT_SECONDARY)


func _rebuild_chars_grid() -> void:
	for ch in _chars_grid.get_children():
		ch.queue_free()

	for i in range(GameState.get_character_count()):
		var ci: int = i
		var c: CharacterData = GameState.get_character(ci)
		var cname: String = GameState.get_character_display_name(ci)
		var unlocked: bool = GameState.is_character_unlocked(ci)
		var selected: bool = (ci == GameState.selected_character_index)
		var affordable: bool = GameState.can_afford_character(ci)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override(
			"panel",
			UiThemeFactory.make_panel(
				Color(0.10, 0.16, 0.34, 0.95) if selected else Color(0.065, 0.105, 0.23, 0.90),
				c.accent_color if selected else (UiThemeFactory.ACCENT_GOLD if affordable else UiThemeFactory.BORDER_SUBTLE),
				15,
				2 if (selected or affordable) else 1,
				10 if selected else 4,
				14,
				12
			)
		)
		_chars_grid.add_child(card)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		card.add_child(vb)

		# Header row: Name + Rarity badge + Customize icon
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 6)
		vb.add_child(head)

		var n_lbl := Label.new()
		n_lbl.text = cname
		n_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n_lbl.add_theme_font_size_override("font_size", 17)
		n_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		head.add_child(n_lbl)

		var rar := UiThemeFactory.make_badge(c.rarity_tag, UiThemeFactory.get_rarity_color(c.rarity_tag).darkened(0.35), Color.WHITE, 9, 8, 2)
		head.add_child(rar)

		var img_btn := Button.new()
		img_btn.text = "EDIT"
		UiThemeFactory.style_secondary_button(img_btn, 7, 8, 3, 10, UiThemeFactory.ACCENT_CYAN)
		img_btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_customizer_modal.open_modal(ci, 0)
		)
		head.add_child(img_btn)

		# Evolution mini showcase: Stage 1 -> Stage 3 -> Stage 6!
		var prev_row := HBoxContainer.new()
		prev_row.alignment = BoxContainer.ALIGNMENT_CENTER
		prev_row.add_theme_constant_override("separation", 8)
		vb.add_child(prev_row)

		var sample_stages := [0, mini(2, GameState.get_stage_count(ci) - 1), GameState.get_stage_count(ci) - 1]
		for k in range(sample_stages.size()):
			var s_idx: int = sample_stages[k]
			var tr := TextureRect.new()
			var sz: float = 78.0 if k == 2 else (64.0 if k == 1 else 54.0)
			tr.custom_minimum_size = Vector2(sz, sz)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.texture = GameState.get_stage_texture(ci, s_idx)
			tr.modulate = Color(1, 1, 1, 1) if unlocked else Color(0.55, 0.62, 0.78, 0.72)
			prev_row.add_child(tr)
			if k < 2:
				var arr := Label.new()
				arr.text = "→"
				arr.add_theme_font_size_override("font_size", 14)
				arr.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
				prev_row.add_child(arr)

		var perk := Label.new()
		perk.text = "%s: %s" % [c.perk_title, c.perk_description]
		perk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		perk.add_theme_font_size_override("font_size", 11)
		perk.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
		vb.add_child(perk)

		var sp := Control.new()
		sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(sp)

		var forms_lbl := Label.new()
		forms_lbl.text = "Evolution Forms Discovered: %d / %d" % [GameState.get_discovered_stage_count(ci), GameState.get_stage_count(ci)]
		forms_lbl.add_theme_font_size_override("font_size", 10)
		forms_lbl.add_theme_color_override("font_color", c.accent_color.lightened(0.2))
		vb.add_child(forms_lbl)

		var act_btn := Button.new()
		if selected:
			act_btn.text = "✓ EQUIPPED  •  PLAY NOW"
			UiThemeFactory.style_primary_button(act_btn, 10, 14, 8, 12, UiThemeFactory.ACCENT_EMERALD)
			act_btn.pressed.connect(_launch_game)
		elif unlocked:
			act_btn.text = "SELECT CHARACTER"
			UiThemeFactory.style_primary_button(act_btn, 10, 14, 8, 12, c.accent_color)
			act_btn.pressed.connect(func() -> void:
				GameState.select_character(ci)
				SfxPlayer.play_ui_click()
				_demo_arena.set_demo_character_and_stage(ci, -1 if _auto_cycle_preview else 0, true)
				_refresh_all()
			)
		elif affordable:
			act_btn.text = "★ UNLOCK NOW (%s PTS) ★" % UiThemeFactory.format_int(c.unlock_cost_points)
			UiThemeFactory.style_primary_button(act_btn, 10, 14, 8, 12, UiThemeFactory.ACCENT_GOLD, true)
			act_btn.pressed.connect(func() -> void:
				if GameState.try_unlock_character(ci):
					SfxPlayer.play_unlock()
					_demo_arena.set_demo_character_and_stage(ci, -1 if _auto_cycle_preview else 0, true)
					_refresh_all()
			)
		else:
			var alt_txt: String = ("  OR  %d Plats" % c.unlock_alt_platforms) if c.unlock_alt_platforms > 0 else ""
			act_btn.text = "LOCKED  •  %s PTS%s" % [UiThemeFactory.format_int(c.unlock_cost_points), alt_txt]
			UiThemeFactory.style_secondary_button(act_btn, 10, 12, 8, 11, UiThemeFactory.BORDER_SUBTLE)
			act_btn.pressed.connect(func() -> void:
				SfxPlayer.play_cant_afford()
			)
		vb.add_child(act_btn)


func _rebuild_album_grid() -> void:
	for i in range(_album_char_btns.size()):
		var c: CharacterData = GameState.get_character(i)
		_album_char_btns[i].text = "%s (%d/%d)" % [
			GameState.get_character_display_name(i),
			GameState.get_discovered_stage_count(i),
			GameState.get_stage_count(i),
		]
		UiThemeFactory.style_pill_toggle(_album_char_btns[i], i == _album_char_idx, c.accent_color, 11, 10, 6)

	for ch in _album_grid.get_children():
		ch.queue_free()

	var ci: int = _album_char_idx
	var st_count: int = GameState.get_stage_count(ci)
	_album_header_lbl.text = "%s Evolution Showcase — Click any form to inspect full-screen, animate evolution, or upload a custom image!" % GameState.get_character_display_name(ci)

	for s in range(st_count):
		var si: int = s
		var st: CharacterStageData = GameState.get_stage_data(ci, si)
		var st_name: String = GameState.get_stage_name(ci, si)
		var disc: bool = GameState.is_stage_discovered(ci, si)
		var req_pts: int = GameState.get_stage_min_points(ci, si)
		var req_plat: int = GameState.get_stage_min_platforms(ci, si)

		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		UiThemeFactory.style_secondary_button(
			btn,
			14,
			12,
			10,
			12,
			st.aura_color if disc else UiThemeFactory.BORDER_SUBTLE,
			Color(0.08, 0.13, 0.28, 0.94) if disc else Color(0.055, 0.09, 0.19, 0.86)
		)
		btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_lightbox_modal.open_stage(ci, si)
		)
		_album_grid.add_child(btn)

		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 4)
		btn.add_child(vb)

		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(118.0, 118.0)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.texture = GameState.get_stage_texture(ci, si)
		tr.modulate = Color(1, 1, 1, 1) if disc else Color(0.68, 0.75, 0.90, 0.78)
		vb.add_child(tr)

		var t_lbl := Label.new()
		t_lbl.text = "STAGE %d  •  %s" % [si + 1, st_name]
		t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t_lbl.add_theme_font_size_override("font_size", 13)
		t_lbl.add_theme_color_override("font_color", st.aura_color.lightened(0.25) if disc else UiThemeFactory.TEXT_PRIMARY)
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(t_lbl)

		var r_lbl := Label.new()
		r_lbl.text = ("Start Form (0 Pts • 0 Plats)") if si == 0 else ("%s Pts  •  %s Platforms" % [UiThemeFactory.format_int(req_pts), UiThemeFactory.format_int(req_plat)])
		r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r_lbl.add_theme_font_size_override("font_size", 11)
		r_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
		r_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(r_lbl)

		var d_lbl := Label.new()
		d_lbl.text = "✓ DISCOVERED" if disc else "CLICK TO PREVIEW / SWAP IMAGE"
		d_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		d_lbl.add_theme_font_size_override("font_size", 10)
		d_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_EMERALD if disc else UiThemeFactory.TEXT_MUTED)
		d_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(d_lbl)
