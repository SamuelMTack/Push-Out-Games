extends Control
## Entry scene for Dance Dance Game (Neon Step).
## Features a live beat-reactive background showcase displaying each level's custom
## background image, optional live music preview, studio branding, Home Hero with
## a 10-stage strip, full 5x2 10-Level Select grid with per-level Customize & Preview
## controls, arrow-key navigation, Settings modal, and Level Customizer modal.

## Optional: assign a duplicated `DancePackConfig` `.tres` here to swap branding & levels.
@export var custom_pack: DancePackConfig

const LOGO_PATH := "res://assets/branding/PushOutGames Logo.png"
const STAGE_SHADER_PATH := "res://shaders/stage_fx.gdshader"

var _bg_tex: TextureRect
var _bg_fx: ColorRect
var _bg_shader_mat: ShaderMaterial
var _preview_player: AudioStreamPlayer

var _settings_modal: SettingsModal
var _customizer_modal: LevelCustomizerModal

var _home_view: Control
var _levels_view: Control
var _nav_home_btn: Button
var _nav_levels_btn: Button
var _preview_toggle_btn: Button

# Top bar summary stats
var _stat_clears_lbl: Label
var _stat_fc_lbl: Label
var _stat_score_lbl: Label

# Home hero elements
var _hero_title: Label
var _hero_subtitle: Label
var _hero_arrow_caps: Array[PanelContainer] = []
var _hero_play_btn: Button
var _hero_speed_btn: Button
var _hero_mode_btn: Button
var _hero_scroll_btn: Button
var _hero_auto_btn: Button
var _hero_feat_thumb: TextureRect
var _hero_feat_num: Label
var _hero_feat_title: Label
var _hero_feat_meta: Label
var _hero_feat_record: Label
var _hero_feat_badges: HBoxContainer
var _strip_cards: Array[Dictionary] = []

# Level select 5x2 grid elements
var _level_grid: GridContainer
var _level_cards: Array[Dictionary] = []
var _sel_thumb: TextureRect
var _sel_title: Label
var _sel_meta: Label
var _sel_record: Label
var _sel_badges: HBoxContainer
var _sel_speed_btn: Button
var _sel_mode_btn: Button
var _sel_play_btn: Button
var _sel_preview_btn: Button

var _selected_level: int = 0
var _active_tab: int = GameState.MenuTab.HOME
var _previewing_level: int = -1
var _preview_fade: float = 0.0
var _bg_pulse_clock: float = 0.0
var _beat_pulse: float = 0.0
var _last_beat_int: int = -1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if custom_pack != null:
		GameState.apply_custom_pack(custom_pack)

	_selected_level = clampi(GameState.current_level_index, 0, GameState.get_level_count() - 1)
	_active_tab = GameState.pending_menu_tab
	GameState.pending_menu_tab = GameState.MenuTab.HOME

	_preview_player = AudioStreamPlayer.new()
	_preview_player.bus = &"Master"
	_preview_player.finished.connect(func() -> void:
		if _previewing_level >= 0 and GameState.menu_music_preview and not _customizer_modal.visible:
			_start_music_preview(_previewing_level, true)
	)
	add_child(_preview_player)

	_build_ui()
	_apply_bg_pivot()
	resized.connect(_apply_bg_pivot)

	GameState.settings_changed.connect(_on_settings_changed)
	GameState.progress_changed.connect(_refresh_all)
	GameState.level_customized.connect(_on_level_customized)

	_switch_tab(_active_tab)
	_refresh_all()
	_update_showcase_background()

	if GameState.menu_music_preview and _active_tab == GameState.MenuTab.LEVELS:
		_start_music_preview(_selected_level)


func _process(delta: float) -> void:
	_bg_pulse_clock += delta
	var bpm: float = GameState.get_effective_bpm(_selected_level)
	var spb: float = 60.0 / maxf(60.0, bpm)
	var beat_f: float = _bg_pulse_clock / spb
	var beat_i: int = int(floor(beat_f))
	if beat_i != _last_beat_int:
		_last_beat_int = beat_i
		_beat_pulse = 1.0
		_pulse_hero_arrow_cap(beat_i % 4)
	_beat_pulse = maxf(0.0, _beat_pulse - delta * 4.2)

	if _bg_tex != null:
		var z: float = 1.02 + (_beat_pulse * 0.016 if GameState.screen_pulse_enabled else 0.0)
		_bg_tex.scale = Vector2(z, z)

	if _bg_shader_mat != null:
		_bg_shader_mat.set_shader_parameter("beat_pulse", _beat_pulse * 0.7)
		_bg_shader_mat.set_shader_parameter("time_sec", _bg_pulse_clock)

	# Smooth fade-in for music preview
	if _preview_player.playing and _previewing_level >= 0 and not _customizer_modal.visible:
		_preview_fade = minf(1.0, _preview_fade + delta * 1.8)
		var target_lin: float = clampf(GameState.music_volume * 0.62, 0.0, 1.0) * _preview_fade
		if target_lin <= 0.002:
			_preview_player.volume_db = -80.0
		else:
			_preview_player.volume_db = linear_to_db(target_lin)


func _unhandled_input(event: InputEvent) -> void:
	if _settings_modal.visible or _customizer_modal.visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		var total: int = GameState.get_level_count()
		match k.keycode:
			KEY_LEFT:
				SfxPlayer.play_nav()
				_select_level((_selected_level - 1 + total) % total, GameState.menu_music_preview)
				get_viewport().set_input_as_handled()
			KEY_RIGHT:
				SfxPlayer.play_nav()
				_select_level((_selected_level + 1) % total, GameState.menu_music_preview)
				get_viewport().set_input_as_handled()
			KEY_UP:
				if _active_tab == GameState.MenuTab.LEVELS:
					SfxPlayer.play_nav()
					_select_level((_selected_level - 5 + total) % total, GameState.menu_music_preview)
					get_viewport().set_input_as_handled()
			KEY_DOWN:
				if _active_tab == GameState.MenuTab.LEVELS:
					SfxPlayer.play_nav()
					_select_level((_selected_level + 5) % total, GameState.menu_music_preview)
					get_viewport().set_input_as_handled()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_launch_selected_level()
				get_viewport().set_input_as_handled()
			KEY_L:
				SfxPlayer.play_ui_click()
				_switch_tab(GameState.MenuTab.LEVELS if _active_tab == GameState.MenuTab.HOME else GameState.MenuTab.HOME)
				get_viewport().set_input_as_handled()
			KEY_C:
				SfxPlayer.play_ui_click()
				_open_customizer(_selected_level)
				get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				if _active_tab == GameState.MenuTab.LEVELS:
					SfxPlayer.play_ui_click()
					_switch_tab(GameState.MenuTab.HOME)
					get_viewport().set_input_as_handled()


func _apply_bg_pivot() -> void:
	if _bg_tex != null:
		_bg_tex.pivot_offset = size * 0.5


func _build_ui() -> void:
	# Full-screen showcase of active level's custom background image
	var bg_clip := Control.new()
	bg_clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_clip.clip_contents = true
	bg_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_clip)

	var bg_base := ColorRect.new()
	bg_base.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_base.color = UiThemeFactory.BG_VOID
	bg_clip.add_child(bg_base)

	_bg_tex = TextureRect.new()
	_bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_clip.add_child(_bg_tex)

	# Reactive spotlight / vignette shader scrim
	_bg_fx = ColorRect.new()
	_bg_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(STAGE_SHADER_PATH):
		var sh: Resource = ResourceLoader.load(STAGE_SHADER_PATH)
		if sh is Shader:
			_bg_shader_mat = ShaderMaterial.new()
			_bg_shader_mat.shader = sh as Shader
			_bg_shader_mat.set_shader_parameter("dim_amount", 0.52)
			_bg_fx.material = _bg_shader_mat
	else:
		_bg_fx.color = Color(0.02, 0.03, 0.08, 0.56)
	add_child(_bg_fx)

	# Main layout margin container
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	# ---- TOP NAVIGATION & BRANDING BAR ----
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	root.add_child(top)

	var brand_pill := PanelContainer.new()
	brand_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.05, 0.07, 0.16, 0.90), UiThemeFactory.BORDER_SUBTLE, 12, 1, 8, 12, 6))
	top.add_child(brand_pill)

	var bhb := HBoxContainer.new()
	bhb.add_theme_constant_override("separation", 9)
	brand_pill.add_child(bhb)

	if ResourceLoader.exists(LOGO_PATH):
		var logo_box := PanelContainer.new()
		logo_box.custom_minimum_size = Vector2(28.0, 28.0)
		logo_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color.WHITE, Color("#DCE5F8"), 6, 1, 0, 2, 2))
		var ltex := TextureRect.new()
		ltex.set_anchors_preset(Control.PRESET_FULL_RECT)
		ltex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ltex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ltex.texture = ResourceLoader.load(LOGO_PATH) as Texture2D
		logo_box.add_child(ltex)
		bhb.add_child(logo_box)

	var studio_lbl := Label.new()
	studio_lbl.text = "PUSH OUT GAMES  •  RHYTHM ARCADE"
	studio_lbl.add_theme_font_size_override("font_size", 11)
	studio_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	bhb.add_child(studio_lbl)

	# Summary stat pill
	var stats_pill := PanelContainer.new()
	stats_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.05, 0.07, 0.16, 0.84), UiThemeFactory.BORDER_SUBTLE, 12, 1, 6, 14, 6))
	top.add_child(stats_pill)

	var shb := HBoxContainer.new()
	shb.add_theme_constant_override("separation", 14)
	stats_pill.add_child(shb)

	_stat_clears_lbl = _make_inline_stat(shb, UiThemeFactory.ACCENT_LIME)
	_stat_fc_lbl = _make_inline_stat(shb, UiThemeFactory.ACCENT_GOLD)
	_stat_score_lbl = _make_inline_stat(shb, UiThemeFactory.ACCENT_CYAN)

	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(top_spacer)

	_nav_home_btn = Button.new()
	_nav_home_btn.text = "HOME"
	_nav_home_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_switch_tab(GameState.MenuTab.HOME)
	)
	top.add_child(_nav_home_btn)

	_nav_levels_btn = Button.new()
	_nav_levels_btn.text = "10 LEVELS"
	_nav_levels_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_switch_tab(GameState.MenuTab.LEVELS)
	)
	top.add_child(_nav_levels_btn)

	_preview_toggle_btn = Button.new()
	_preview_toggle_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.menu_music_preview = not GameState.menu_music_preview
		GameState.notify_settings_changed()
		if GameState.menu_music_preview:
			_start_music_preview(_selected_level)
		else:
			_stop_music_preview()
	)
	top.add_child(_preview_toggle_btn)

	var settings_btn := Button.new()
	settings_btn.text = "SETTINGS"
	UiThemeFactory.style_secondary_button(settings_btn, 999, 14, 6, 11, UiThemeFactory.BORDER_STRONG)
	settings_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_settings_modal.open_modal()
	)
	top.add_child(settings_btn)

	# ---- CONTENT STACK ----
	var body := Control.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	_build_home_view(body)
	_build_levels_view(body)

	# ---- SHARED MODALS ----
	_settings_modal = SettingsModal.new()
	_settings_modal.progress_reset.connect(_refresh_all)
	add_child(_settings_modal)

	_customizer_modal = LevelCustomizerModal.new()
	_customizer_modal.saved.connect(func(idx: int) -> void:
		_selected_level = idx
		_refresh_all()
		_update_showcase_background()
	)
	_customizer_modal.closed.connect(func() -> void:
		if GameState.menu_music_preview and _active_tab == GameState.MenuTab.LEVELS:
			_start_music_preview(_selected_level)
	)
	add_child(_customizer_modal)


func _build_home_view(parent: Control) -> void:
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 18)
	parent.add_child(vb)
	_home_view = vb

	var top_pad := Control.new()
	top_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_pad.size_flags_stretch_ratio = 0.55
	vb.add_child(top_pad)

	# Hero two-column band
	var hero_hb := HBoxContainer.new()
	hero_hb.add_theme_constant_override("separation", 28)
	vb.add_child(hero_hb)

	# Left Hero Typography & CTAs
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left.add_theme_constant_override("separation", 12)
	hero_hb.add_child(left)

	# Pulsing 4-arrow DDR keycap badge strip
	var cap_row := HBoxContainer.new()
	cap_row.add_theme_constant_override("separation", 8)
	left.add_child(cap_row)
	_hero_arrow_caps.clear()
	for i in range(4):
		var pc := PanelContainer.new()
		pc.custom_minimum_size = Vector2(36.0, 34.0)
		var lc: Color = UiThemeFactory.LANE_COLORS[i]
		pc.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(lc.r, lc.g, lc.b, 0.22), lc, 8, 1, 6, 4, 2))
		var gl := Label.new()
		gl.text = UiThemeFactory.LANE_GLYPHS[i]
		gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		gl.add_theme_font_size_override("font_size", 18)
		gl.add_theme_color_override("font_color", Color.WHITE)
		pc.add_child(gl)
		cap_row.add_child(pc)
		_hero_arrow_caps.append(pc)

	var hint_chip := Label.new()
	hint_chip.text = "  ARROW KEY DANCE RHYTHM"
	hint_chip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_chip.add_theme_font_size_override("font_size", 12)
	hint_chip.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	cap_row.add_child(hint_chip)

	_hero_title = Label.new()
	_hero_title.add_theme_font_size_override("font_size", 66)
	_hero_title.add_theme_color_override("font_color", Color("#FFFFFF"))
	_hero_title.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.08, 0.85))
	_hero_title.add_theme_constant_override("shadow_offset_x", 0)
	_hero_title.add_theme_constant_override("shadow_offset_y", 5)
	left.add_child(_hero_title)

	_hero_subtitle = Label.new()
	_hero_subtitle.add_theme_font_size_override("font_size", 16)
	_hero_subtitle.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	left.add_child(_hero_subtitle)

	# Primary Action Row
	var cta_row := HBoxContainer.new()
	cta_row.add_theme_constant_override("separation", 12)
	left.add_child(cta_row)

	_hero_play_btn = Button.new()
	_hero_play_btn.custom_minimum_size = Vector2(270.0, 50.0)
	_hero_play_btn.pressed.connect(_launch_selected_level)
	cta_row.add_child(_hero_play_btn)

	var pick_btn := Button.new()
	pick_btn.text = "SELECT LEVEL (10)"
	pick_btn.custom_minimum_size = Vector2(168.0, 50.0)
	UiThemeFactory.style_secondary_button(pick_btn, 12, 18, 10, 13, UiThemeFactory.ACCENT_CYAN)
	pick_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_switch_tab(GameState.MenuTab.LEVELS)
	)
	cta_row.add_child(pick_btn)

	var cust_btn := Button.new()
	cust_btn.text = "CUSTOMIZE STAGE"
	cust_btn.custom_minimum_size = Vector2(158.0, 50.0)
	UiThemeFactory.style_secondary_button(cust_btn, 12, 16, 10, 12, UiThemeFactory.ACCENT_GOLD)
	cust_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_open_customizer(_selected_level)
	)
	cta_row.add_child(cust_btn)

	# Quick Modifier Pills
	var mod_row := HBoxContainer.new()
	mod_row.add_theme_constant_override("separation", 8)
	left.add_child(mod_row)

	_hero_speed_btn = Button.new()
	_hero_speed_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.cycle_speed_multiplier()
	)
	mod_row.add_child(_hero_speed_btn)

	_hero_mode_btn = Button.new()
	_hero_mode_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.cycle_difficulty_mode()
	)
	mod_row.add_child(_hero_mode_btn)

	_hero_scroll_btn = Button.new()
	_hero_scroll_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.up_scroll = not GameState.up_scroll
		GameState.notify_settings_changed()
	)
	mod_row.add_child(_hero_scroll_btn)

	_hero_auto_btn = Button.new()
	_hero_auto_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.auto_play_mode = not GameState.auto_play_mode
		GameState.notify_settings_changed()
	)
	mod_row.add_child(_hero_auto_btn)

	# Right Featured Stage Showcase Card
	var feat_card := PanelContainer.new()
	feat_card.custom_minimum_size = Vector2(400.0, 0.0)
	feat_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	feat_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.055, 0.08, 0.17, 0.90), UiThemeFactory.BORDER_STRONG, 16, 1, 22, 14, 14))
	hero_hb.add_child(feat_card)

	var fvb := VBoxContainer.new()
	fvb.add_theme_constant_override("separation", 9)
	feat_card.add_child(fvb)

	var f_img_panel := PanelContainer.new()
	f_img_panel.custom_minimum_size = Vector2(372.0, 209.0)
	f_img_panel.clip_contents = true
	f_img_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#050711"), UiThemeFactory.BORDER_SUBTLE, 11, 1, 0, 0, 0))
	fvb.add_child(f_img_panel)

	var f_holder := Control.new()
	f_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	f_holder.clip_contents = true
	f_img_panel.add_child(f_holder)

	_hero_feat_thumb = TextureRect.new()
	_hero_feat_thumb.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hero_feat_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_feat_thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	f_holder.add_child(_hero_feat_thumb)

	var f_top := HBoxContainer.new()
	f_top.anchor_left = 0.0
	f_top.anchor_right = 1.0
	f_top.offset_left = 10.0
	f_top.offset_right = -10.0
	f_top.offset_top = 8.0
	f_holder.add_child(f_top)

	var num_pill := PanelContainer.new()
	num_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.03, 0.05, 0.12, 0.85), Color(1.0, 1.0, 1.0, 0.35), 999, 1, 0, 10, 3))
	_hero_feat_num = Label.new()
	_hero_feat_num.add_theme_font_size_override("font_size", 11)
	_hero_feat_num.add_theme_color_override("font_color", Color.WHITE)
	num_pill.add_child(_hero_feat_num)
	f_top.add_child(num_pill)

	var f_sp := Control.new()
	f_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f_top.add_child(f_sp)

	_hero_feat_badges = HBoxContainer.new()
	_hero_feat_badges.add_theme_constant_override("separation", 5)
	f_top.add_child(_hero_feat_badges)

	_hero_feat_title = Label.new()
	_hero_feat_title.add_theme_font_size_override("font_size", 19)
	_hero_feat_title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	fvb.add_child(_hero_feat_title)

	_hero_feat_meta = Label.new()
	_hero_feat_meta.add_theme_font_size_override("font_size", 12)
	_hero_feat_meta.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	fvb.add_child(_hero_feat_meta)

	var f_foot := HBoxContainer.new()
	f_foot.add_theme_constant_override("separation", 8)
	fvb.add_child(f_foot)

	_hero_feat_record = Label.new()
	_hero_feat_record.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_feat_record.add_theme_font_size_override("font_size", 11)
	_hero_feat_record.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	f_foot.add_child(_hero_feat_record)

	var f_prev := Button.new()
	f_prev.text = "▶ ♪ Preview"
	UiThemeFactory.style_secondary_button(f_prev, 8, 10, 4, 11, UiThemeFactory.ACCENT_LIME)
	f_prev.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		if _previewing_level == _selected_level and _preview_player.playing:
			_stop_music_preview()
		else:
			_start_music_preview(_selected_level, true)
	)
	f_foot.add_child(f_prev)

	var f_edit := Button.new()
	f_edit.text = "✎ Swap BG/Song"
	UiThemeFactory.style_secondary_button(f_edit, 8, 10, 4, 11, UiThemeFactory.ACCENT_GOLD)
	f_edit.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_open_customizer(_selected_level)
	)
	f_foot.add_child(f_edit)

	var mid_pad := Control.new()
	mid_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_pad.size_flags_stretch_ratio = 0.75
	vb.add_child(mid_pad)

	# Bottom 10-Stage Custom Background Preview Strip
	var strip_hdr := HBoxContainer.new()
	vb.add_child(strip_hdr)

	var sh_lbl := Label.new()
	sh_lbl.text = "ALL 10 STAGES  •  CLICK TO PREVIEW CUSTOM BACKGROUND & MUSIC  •  ← / → TO BROWSE  •  ENTER TO DANCE"
	sh_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh_lbl.add_theme_font_size_override("font_size", 11)
	sh_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	strip_hdr.add_child(sh_lbl)

	var strip_box := HBoxContainer.new()
	strip_box.add_theme_constant_override("separation", 8)
	strip_box.custom_minimum_size = Vector2(0.0, 96.0)
	vb.add_child(strip_box)

	_strip_cards.clear()
	for i in range(GameState.get_level_count()):
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.clip_contents = true
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var idx: int = i
		card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton:
				var mb := ev as InputEventMouseButton
				if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
					if mb.double_click or _selected_level == idx:
						_selected_level = idx
						_launch_selected_level()
					else:
						SfxPlayer.play_nav()
						_select_level(idx, GameState.menu_music_preview)
		)
		strip_box.add_child(card)

		var ch := Control.new()
		ch.set_anchors_preset(Control.PRESET_FULL_RECT)
		ch.clip_contents = true
		ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(ch)

		var tex := TextureRect.new()
		tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ch.add_child(tex)

		var scrim := ColorRect.new()
		scrim.anchor_left = 0.0
		scrim.anchor_right = 1.0
		scrim.anchor_top = 0.45
		scrim.anchor_bottom = 1.0
		scrim.color = Color(0.02, 0.03, 0.08, 0.78)
		scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ch.add_child(scrim)

		var num_lbl := Label.new()
		num_lbl.text = "%02d" % (i + 1)
		num_lbl.offset_left = 6.0
		num_lbl.offset_top = 4.0
		num_lbl.add_theme_font_size_override("font_size", 11)
		num_lbl.add_theme_color_override("font_color", Color.WHITE)
		num_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		ch.add_child(num_lbl)

		var rank_lbl := Label.new()
		rank_lbl.anchor_left = 1.0
		rank_lbl.anchor_right = 1.0
		rank_lbl.offset_left = -36.0
		rank_lbl.offset_right = -5.0
		rank_lbl.offset_top = 4.0
		rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		rank_lbl.add_theme_font_size_override("font_size", 11)
		ch.add_child(rank_lbl)

		var name_lbl := Label.new()
		name_lbl.anchor_left = 0.0
		name_lbl.anchor_right = 1.0
		name_lbl.anchor_top = 1.0
		name_lbl.anchor_bottom = 1.0
		name_lbl.offset_left = 5.0
		name_lbl.offset_right = -5.0
		name_lbl.offset_top = -34.0
		name_lbl.offset_bottom = -16.0
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_lbl.add_theme_font_size_override("font_size", 10)
		name_lbl.add_theme_color_override("font_color", Color.WHITE)
		ch.add_child(name_lbl)

		var sub_lbl := Label.new()
		sub_lbl.anchor_left = 0.0
		sub_lbl.anchor_right = 1.0
		sub_lbl.anchor_top = 1.0
		sub_lbl.anchor_bottom = 1.0
		sub_lbl.offset_left = 5.0
		sub_lbl.offset_right = -5.0
		sub_lbl.offset_top = -17.0
		sub_lbl.offset_bottom = -3.0
		sub_lbl.add_theme_font_size_override("font_size", 9)
		sub_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
		ch.add_child(sub_lbl)

		_strip_cards.append({
			"panel": card,
			"tex": tex,
			"rank": rank_lbl,
			"name": name_lbl,
			"sub": sub_lbl,
		})


func _build_levels_view(parent: Control) -> void:
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 12)
	vb.visible = false
	parent.add_child(vb)
	_levels_view = vb

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)

	var h_title := Label.new()
	h_title.text = "SELECT STAGE  (10 LEVELS)"
	h_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_title.add_theme_font_size_override("font_size", 21)
	h_title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	hdr.add_child(h_title)

	var h_tip := Label.new()
	h_tip.text = "Click ✎ on any level to swap its custom background image & music track  •  Double-click card to dance"
	h_tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h_tip.add_theme_font_size_override("font_size", 11)
	h_tip.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	hdr.add_child(h_tip)

	# 5 x 2 Stage Grid (all 10 levels cleanly visible!)
	_level_grid = GridContainer.new()
	_level_grid.columns = 5
	_level_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_level_grid.add_theme_constant_override("h_separation", 11)
	_level_grid.add_theme_constant_override("v_separation", 11)
	vb.add_child(_level_grid)

	_level_cards.clear()
	for i in range(GameState.get_level_count()):
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.clip_contents = true
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var idx: int = i
		card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton:
				var mb := ev as InputEventMouseButton
				if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
					if mb.double_click:
						_selected_level = idx
						_launch_selected_level()
					else:
						SfxPlayer.play_nav()
						_select_level(idx, GameState.menu_music_preview)
		)
		_level_grid.add_child(card)

		var holder := Control.new()
		holder.set_anchors_preset(Control.PRESET_FULL_RECT)
		holder.clip_contents = true
		holder.mouse_filter = Control.MOUSE_FILTER_PASS
		card.add_child(holder)

		var tex := TextureRect.new()
		tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(tex)

		var top_scrim := ColorRect.new()
		top_scrim.anchor_left = 0.0
		top_scrim.anchor_right = 1.0
		top_scrim.anchor_top = 0.0
		top_scrim.anchor_bottom = 0.32
		top_scrim.color = Color(0.02, 0.03, 0.08, 0.56)
		top_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(top_scrim)

		var bot_scrim := ColorRect.new()
		bot_scrim.anchor_left = 0.0
		bot_scrim.anchor_right = 1.0
		bot_scrim.anchor_top = 0.44
		bot_scrim.anchor_bottom = 1.0
		bot_scrim.color = Color(0.02, 0.03, 0.09, 0.84)
		bot_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(bot_scrim)

		var lock_veil := ColorRect.new()
		lock_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
		lock_veil.color = Color(0.02, 0.02, 0.06, 0.62)
		lock_veil.visible = false
		lock_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(lock_veil)

		# Inner overlay margin layout
		var ov_m := MarginContainer.new()
		ov_m.set_anchors_preset(Control.PRESET_FULL_RECT)
		ov_m.add_theme_constant_override("margin_left", 9)
		ov_m.add_theme_constant_override("margin_right", 9)
		ov_m.add_theme_constant_override("margin_top", 8)
		ov_m.add_theme_constant_override("margin_bottom", 8)
		ov_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(ov_m)

		var ov_vb := VBoxContainer.new()
		ov_vb.add_theme_constant_override("separation", 3)
		ov_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ov_m.add_child(ov_vb)

		var top_r := HBoxContainer.new()
		top_r.add_theme_constant_override("separation", 5)
		top_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ov_vb.add_child(top_r)

		var lv_badge := PanelContainer.new()
		lv_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lv_lbl := Label.new()
		lv_lbl.text = "LV %02d" % (i + 1)
		lv_lbl.add_theme_font_size_override("font_size", 10)
		lv_lbl.add_theme_color_override("font_color", Color("#070C19"))
		lv_badge.add_child(lv_lbl)
		top_r.add_child(lv_badge)

		var cust_tag := Label.new()
		cust_tag.add_theme_font_size_override("font_size", 9)
		cust_tag.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
		top_r.add_child(cust_tag)

		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_r.add_child(sp)

		var rank_lbl := Label.new()
		rank_lbl.add_theme_font_size_override("font_size", 13)
		top_r.add_child(rank_lbl)

		var mid_sp := Control.new()
		mid_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		mid_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ov_vb.add_child(mid_sp)

		var title_lbl := Label.new()
		title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title_lbl.add_theme_font_size_override("font_size", 14)
		title_lbl.add_theme_color_override("font_color", Color.WHITE)
		ov_vb.add_child(title_lbl)

		var meta_lbl := Label.new()
		meta_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		meta_lbl.add_theme_font_size_override("font_size", 10)
		meta_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
		ov_vb.add_child(meta_lbl)

		var foot_r := HBoxContainer.new()
		foot_r.add_theme_constant_override("separation", 4)
		ov_vb.add_child(foot_r)

		var score_lbl := Label.new()
		score_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		score_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		score_lbl.add_theme_font_size_override("font_size", 10)
		score_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
		foot_r.add_child(score_lbl)

		var prev_btn := Button.new()
		prev_btn.text = "♪"
		prev_btn.focus_mode = Control.FOCUS_NONE
		prev_btn.tooltip_text = "Preview this level's custom music"
		prev_btn.custom_minimum_size = Vector2(26.0, 22.0)
		UiThemeFactory.style_secondary_button(prev_btn, 6, 5, 1, 11, UiThemeFactory.ACCENT_LIME)
		prev_btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_selected_level = idx
			_refresh_selection_ui()
			_update_showcase_background()
			if _previewing_level == idx and _preview_player.playing:
				_stop_music_preview()
			else:
				_start_music_preview(idx, true)
		)
		foot_r.add_child(prev_btn)

		var edit_btn := Button.new()
		edit_btn.text = "✎"
		edit_btn.focus_mode = Control.FOCUS_NONE
		edit_btn.tooltip_text = "Customize background image & music"
		edit_btn.custom_minimum_size = Vector2(26.0, 22.0)
		UiThemeFactory.style_secondary_button(edit_btn, 6, 5, 1, 11, UiThemeFactory.ACCENT_GOLD)
		edit_btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_open_customizer(idx)
		)
		foot_r.add_child(edit_btn)

		_level_cards.append({
			"panel": card,
			"tex": tex,
			"lock": lock_veil,
			"lv_badge": lv_badge,
			"cust_tag": cust_tag,
			"rank": rank_lbl,
			"title": title_lbl,
			"meta": meta_lbl,
			"score": score_lbl,
			"prev_btn": prev_btn,
		})

	# Bottom Selected Stage Detail & Launch Bar
	var bar := PanelContainer.new()
	bar.custom_minimum_size = Vector2(0.0, 86.0)
	bar.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.055, 0.08, 0.175, 0.94), UiThemeFactory.BORDER_STRONG, 15, 1, 18, 14, 10))
	vb.add_child(bar)

	var bhb := HBoxContainer.new()
	bhb.add_theme_constant_override("separation", 14)
	bar.add_child(bhb)

	var t_box := PanelContainer.new()
	t_box.custom_minimum_size = Vector2(118.0, 66.0)
	t_box.clip_contents = true
	t_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#050711"), UiThemeFactory.BORDER_SUBTLE, 9, 1, 0, 0, 0))
	_sel_thumb = TextureRect.new()
	_sel_thumb.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sel_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sel_thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t_box.add_child(_sel_thumb)
	bhb.add_child(t_box)

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_vb.add_theme_constant_override("separation", 2)
	bhb.add_child(info_vb)

	var title_r := HBoxContainer.new()
	title_r.add_theme_constant_override("separation", 8)
	info_vb.add_child(title_r)

	_sel_title = Label.new()
	_sel_title.add_theme_font_size_override("font_size", 18)
	_sel_title.add_theme_color_override("font_color", Color.WHITE)
	title_r.add_child(_sel_title)

	_sel_badges = HBoxContainer.new()
	_sel_badges.add_theme_constant_override("separation", 5)
	title_r.add_child(_sel_badges)

	_sel_meta = Label.new()
	_sel_meta.add_theme_font_size_override("font_size", 12)
	_sel_meta.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	info_vb.add_child(_sel_meta)

	_sel_record = Label.new()
	_sel_record.add_theme_font_size_override("font_size", 11)
	_sel_record.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	info_vb.add_child(_sel_record)

	# Quick modifiers + buttons
	var mod_vb := VBoxContainer.new()
	mod_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mod_vb.add_theme_constant_override("separation", 6)
	bhb.add_child(mod_vb)

	var m_top := HBoxContainer.new()
	m_top.add_theme_constant_override("separation", 6)
	mod_vb.add_child(m_top)

	_sel_speed_btn = Button.new()
	_sel_speed_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.cycle_speed_multiplier()
	)
	m_top.add_child(_sel_speed_btn)

	_sel_mode_btn = Button.new()
	_sel_mode_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.cycle_difficulty_mode()
	)
	m_top.add_child(_sel_mode_btn)

	var m_bot := HBoxContainer.new()
	m_bot.add_theme_constant_override("separation", 6)
	mod_vb.add_child(m_bot)

	_sel_preview_btn = Button.new()
	_sel_preview_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		if _previewing_level == _selected_level and _preview_player.playing:
			_stop_music_preview()
		else:
			_start_music_preview(_selected_level, true)
	)
	m_bot.add_child(_sel_preview_btn)

	var sel_cust_btn := Button.new()
	sel_cust_btn.text = "✎ CUSTOMIZE"
	UiThemeFactory.style_secondary_button(sel_cust_btn, 8, 11, 4, 11, UiThemeFactory.ACCENT_GOLD)
	sel_cust_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_open_customizer(_selected_level)
	)
	m_bot.add_child(sel_cust_btn)

	_sel_play_btn = Button.new()
	_sel_play_btn.custom_minimum_size = Vector2(205.0, 56.0)
	_sel_play_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sel_play_btn.pressed.connect(_launch_selected_level)
	bhb.add_child(_sel_play_btn)


func _make_inline_stat(parent: HBoxContainer, col: Color) -> Label:
	var lbl := Label.new()
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", col)
	parent.add_child(lbl)
	return lbl


func _switch_tab(tab: int) -> void:
	_active_tab = tab
	_home_view.visible = (tab == GameState.MenuTab.HOME)
	_levels_view.visible = (tab == GameState.MenuTab.LEVELS)
	UiThemeFactory.style_pill_toggle(_nav_home_btn, tab == GameState.MenuTab.HOME, UiThemeFactory.ACCENT_PINK, 11, 14, 6)
	UiThemeFactory.style_pill_toggle(_nav_levels_btn, tab == GameState.MenuTab.LEVELS, UiThemeFactory.ACCENT_CYAN, 11, 14, 6)
	if tab == GameState.MenuTab.LEVELS and GameState.menu_music_preview and not _preview_player.playing:
		_start_music_preview(_selected_level)


func _select_level(index: int, trigger_preview: bool) -> void:
	_selected_level = clampi(index, 0, GameState.get_level_count() - 1)
	GameState.current_level_index = _selected_level
	_refresh_selection_ui()
	_update_showcase_background()
	if trigger_preview:
		_start_music_preview(_selected_level)


func _open_customizer(index: int) -> void:
	_stop_music_preview()
	_customizer_modal.open_for_level(index)


func _launch_selected_level() -> void:
	if not GameState.is_level_unlocked(_selected_level):
		SfxPlayer.play_miss()
		return
	SfxPlayer.play_ui_click()
	_stop_music_preview()
	GameState.start_level(_selected_level)


func _start_music_preview(index: int, force: bool = false) -> void:
	if not force and not GameState.menu_music_preview:
		return
	var stream: AudioStream = GameState.get_effective_music(index)
	if stream == null:
		_stop_music_preview()
		return
	_previewing_level = index
	_preview_fade = 0.0
	_preview_player.stop()
	_preview_player.stream = stream
	_preview_player.volume_db = -40.0
	var start_pos: float = 0.0
	if not GameState.has_custom_music(index):
		start_pos = clampf(GameState.get_level_data(index).preview_start_sec, 0.0, maxf(0.0, stream.get_length() - 8.0))
	elif stream.get_length() > 30.0:
		start_pos = stream.get_length() * 0.22
	_preview_player.play(start_pos)
	_refresh_preview_buttons()


func _stop_music_preview() -> void:
	_previewing_level = -1
	_preview_fade = 0.0
	if _preview_player != null:
		_preview_player.stop()
	_refresh_preview_buttons()


func _refresh_preview_buttons() -> void:
	var on: bool = GameState.menu_music_preview
	_preview_toggle_btn.text = "♪ PREVIEW: ON" if on else "♪ PREVIEW: OFF"
	UiThemeFactory.style_pill_toggle(_preview_toggle_btn, on, UiThemeFactory.ACCENT_LIME, 11, 12, 6)

	var sel_playing: bool = (_previewing_level == _selected_level and _preview_player.playing)
	if _sel_preview_btn != null:
		_sel_preview_btn.text = "■ STOP ♪" if sel_playing else "▶ PREVIEW ♪"
		UiThemeFactory.style_pill_toggle(_sel_preview_btn, sel_playing, UiThemeFactory.ACCENT_LIME, 11, 10, 4)

	for i in range(_level_cards.size()):
		var btn: Button = _level_cards[i]["prev_btn"] as Button
		var active: bool = (_previewing_level == i and _preview_player.playing)
		btn.text = "■" if active else "♪"
		if active:
			UiThemeFactory.style_primary_button(btn, 6, 5, 1, 10, UiThemeFactory.ACCENT_LIME, true)
		else:
			UiThemeFactory.style_secondary_button(btn, 6, 5, 1, 11, UiThemeFactory.ACCENT_LIME)


func _pulse_hero_arrow_cap(lane: int) -> void:
	if _hero_arrow_caps.size() != 4:
		return
	for i in range(4):
		var lc: Color = UiThemeFactory.LANE_COLORS[i]
		var lit: bool = (i == lane)
		var bg: Color = Color(lc.r, lc.g, lc.b, 0.72 if lit else 0.20)
		var bd: Color = Color.WHITE if lit else lc
		_hero_arrow_caps[i].add_theme_stylebox_override("panel", UiThemeFactory.make_panel(bg, bd, 8, 2 if lit else 1, 10 if lit else 4, 4, 2))


func _update_showcase_background() -> void:
	var data: DanceLevelData = GameState.get_level_data(_selected_level)
	_bg_tex.texture = GameState.get_effective_background(_selected_level)
	_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if GameState.get_effective_crop_to_fill(_selected_level) else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if _bg_shader_mat != null:
		_bg_shader_mat.set_shader_parameter("primary_color", data.accent_color)
		_bg_shader_mat.set_shader_parameter("secondary_color", data.secondary_color)
		_bg_shader_mat.set_shader_parameter("dim_amount", 0.50 if _active_tab == GameState.MenuTab.HOME else 0.58)


func _on_settings_changed() -> void:
	if not GameState.menu_music_preview and _preview_player.playing:
		_stop_music_preview()
	_refresh_all()


func _on_level_customized(idx: int) -> void:
	_refresh_all()
	if idx == _selected_level:
		_update_showcase_background()


func _refresh_all() -> void:
	if _hero_title == null:
		return
	var total: int = GameState.get_level_count()
	_hero_title.text = GameState.pack.game_title if GameState.pack != null else "NEON STEP"
	_hero_subtitle.text = GameState.pack.game_subtitle if GameState.pack != null else "10-Level Arrow-Key Dance Game"

	_stat_clears_lbl.text = "CLEARED: %d / %d" % [GameState.get_cleared_count(), total]
	_stat_fc_lbl.text = "FULL COMBOS: %d" % GameState.get_full_combo_count()
	_stat_score_lbl.text = "TOTAL BEST: %s" % UiThemeFactory.format_score(GameState.get_total_best_score())

	# Modifier pills
	var spd_txt: String = "SPEED %.2g×" % GameState.speed_multiplier
	var mode_txt: String = "MODE: %s" % GameState.get_difficulty_mode_label()
	_hero_speed_btn.text = spd_txt
	_sel_speed_btn.text = spd_txt
	UiThemeFactory.style_pill_toggle(_hero_speed_btn, absf(GameState.speed_multiplier - 1.0) > 0.05, UiThemeFactory.ACCENT_CYAN, 11, 12, 5)
	UiThemeFactory.style_pill_toggle(_sel_speed_btn, absf(GameState.speed_multiplier - 1.0) > 0.05, UiThemeFactory.ACCENT_CYAN, 10, 10, 4)

	var mode_col: Color = UiThemeFactory.ACCENT_LIME if GameState.difficulty_mode == 0 else (UiThemeFactory.ACCENT_CORAL if GameState.difficulty_mode == 2 else UiThemeFactory.ACCENT_VIOLET)
	_hero_mode_btn.text = mode_txt
	_sel_mode_btn.text = mode_txt
	UiThemeFactory.style_pill_toggle(_hero_mode_btn, GameState.difficulty_mode != 1, mode_col, 11, 12, 5)
	UiThemeFactory.style_pill_toggle(_sel_mode_btn, GameState.difficulty_mode != 1, mode_col, 10, 10, 4)

	_hero_scroll_btn.text = "SCROLL: UP ↑" if GameState.up_scroll else "SCROLL: DOWN ↓"
	UiThemeFactory.style_pill_toggle(_hero_scroll_btn, false, UiThemeFactory.ACCENT_CYAN, 11, 12, 5)

	_hero_auto_btn.text = "AUTO-PLAY: ON" if GameState.auto_play_mode else "AUTO-PLAY: OFF"
	UiThemeFactory.style_pill_toggle(_hero_auto_btn, GameState.auto_play_mode, UiThemeFactory.ACCENT_GOLD, 11, 12, 5)

	# Refresh every card in bottom strip AND 5x2 grid
	for i in range(total):
		var data: DanceLevelData = GameState.get_level_data(i)
		var title_s: String = GameState.get_effective_title(i)
		var bpm_v: float = GameState.get_effective_bpm(i)
		var bg: Texture2D = GameState.get_effective_background(i)
		var rec: Dictionary = GameState.get_level_record(i)
		var unlocked: bool = GameState.is_level_unlocked(i)
		var has_bg: bool = GameState.has_custom_background(i)
		var has_mus: bool = GameState.has_custom_music(i)
		var rank_s: String = String(rec["rank"])

		# Strip card
		if i < _strip_cards.size():
			var sc: Dictionary = _strip_cards[i]
			(sc["tex"] as TextureRect).texture = bg
			(sc["name"] as Label).text = title_s
			var tag: String = "%d BPM" % int(round(bpm_v))
			if has_bg or has_mus:
				tag += " ★"
			(sc["sub"] as Label).text = tag
			var rl: Label = sc["rank"] as Label
			if not unlocked:
				rl.text = "LOCK"
				rl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
			elif not rank_s.is_empty():
				rl.text = rank_s
				rl.add_theme_color_override("font_color", UiThemeFactory.get_rank_color(rank_s))
			else:
				rl.text = ""

		# 5x2 Grid card
		if i < _level_cards.size():
			var gc: Dictionary = _level_cards[i]
			(gc["tex"] as TextureRect).texture = bg
			(gc["lock"] as ColorRect).visible = not unlocked
			(gc["lv_badge"] as PanelContainer).add_theme_stylebox_override("panel", UiThemeFactory.make_panel(data.accent_color, Color.WHITE, 999, 1, 0, 7, 2))
			var ctag: String = ""
			if has_bg and has_mus:
				ctag = "CUSTOM BG+♪"
			elif has_bg:
				ctag = "CUSTOM BG"
			elif has_mus:
				ctag = "CUSTOM ♪"
			(gc["cust_tag"] as Label).text = ctag

			var gr: Label = gc["rank"] as Label
			if not unlocked:
				gr.text = "LOCKED"
				gr.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
			elif not rank_s.is_empty():
				gr.text = ("%s FC" % rank_s) if bool(rec["full_combo"]) else rank_s
				gr.add_theme_color_override("font_color", UiThemeFactory.get_rank_color(rank_s))
			else:
				gr.text = data.difficulty_name
				gr.add_theme_color_override("font_color", data.secondary_color)

			(gc["title"] as Label).text = title_s
			(gc["meta"] as Label).text = "%d BPM  •  %d★  •  %s" % [int(round(bpm_v)), data.star_rating, data.genre_label]
			var score_l: Label = gc["score"] as Label
			if int(rec["score"]) > 0:
				score_l.text = "Best %s (%.1f%%)" % [UiThemeFactory.format_score(int(rec["score"])), float(rec["accuracy"])]
				score_l.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
			else:
				score_l.text = "Not played yet" if unlocked else "Clear LV %02d first" % i
				score_l.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)

	_refresh_selection_ui()
	_refresh_preview_buttons()


func _refresh_selection_ui() -> void:
	var total: int = GameState.get_level_count()
	for i in range(total):
		var data: DanceLevelData = GameState.get_level_data(i)
		var is_sel: bool = (i == _selected_level)
		if i < _strip_cards.size():
			var sp: PanelContainer = _strip_cards[i]["panel"] as PanelContainer
			sp.add_theme_stylebox_override(
				"panel",
				UiThemeFactory.make_panel(
					Color("#050711"),
					data.accent_color.lightened(0.25) if is_sel else UiThemeFactory.BORDER_SUBTLE,
					10,
					3 if is_sel else 1,
					14 if is_sel else 4,
					0,
					0
				)
			)
		if i < _level_cards.size():
			var gp: PanelContainer = _level_cards[i]["panel"] as PanelContainer
			gp.add_theme_stylebox_override(
				"panel",
				UiThemeFactory.make_panel(
					Color("#050711"),
					data.accent_color.lightened(0.22) if is_sel else UiThemeFactory.BORDER_SUBTLE,
					13,
					3 if is_sel else 1,
					18 if is_sel else 6,
					0,
					0
				)
			)

	var d: DanceLevelData = GameState.get_level_data(_selected_level)
	var title_s: String = GameState.get_effective_title(_selected_level)
	var bpm_v: float = GameState.get_effective_bpm(_selected_level)
	var bg: Texture2D = GameState.get_effective_background(_selected_level)
	var rec: Dictionary = GameState.get_level_record(_selected_level)
	var unlocked: bool = GameState.is_level_unlocked(_selected_level)

	# Music length string
	var stream: AudioStream = GameState.get_effective_music(_selected_level)
	var dur_s: String = "0:58"
	if stream != null and stream.get_length() > 1.0:
		var l_sec: int = int(round(stream.get_length()))
		dur_s = "%d:%02d" % [l_sec / 60, l_sec % 60]

	var meta_str: String = "%s  •  %.0f BPM  •  %s  •  %s (%d★)" % [d.genre_label, bpm_v, dur_s, d.difficulty_name, d.star_rating]
	var rec_str: String = "No record yet — press Enter to set your first score!"
	if int(rec["score"]) > 0:
		var fc_txt: String = "  •  ★ FULL COMBO" if bool(rec["full_combo"]) else ""
		rec_str = "BEST: %s  •  %.1f%%  •  MAX COMBO %d  •  RANK %s%s" % [
			UiThemeFactory.format_score(int(rec["score"])),
			float(rec["accuracy"]),
			int(rec["max_combo"]),
			String(rec["rank"]) if not String(rec["rank"]).is_empty() else "—",
			fc_txt,
		]

	# Populate Home featured panel
	_hero_feat_thumb.texture = bg
	_hero_feat_num.text = "STAGE %02d / %02d" % [_selected_level + 1, total]
	_hero_feat_title.text = title_s
	_hero_feat_meta.text = meta_str
	_hero_feat_record.text = rec_str
	_populate_custom_badges(_hero_feat_badges, _selected_level, d)

	# Populate Level Select bottom bar
	_sel_thumb.texture = bg
	_sel_title.text = "LV %02d — %s" % [_selected_level + 1, title_s]
	_sel_meta.text = "%s  •  %s" % [d.artist_label, meta_str]
	_sel_record.text = rec_str
	_populate_custom_badges(_sel_badges, _selected_level, d)

	# Play CTAs
	if unlocked:
		_hero_play_btn.disabled = false
		_hero_play_btn.text = "▶  PLAY LV %02d — %s" % [_selected_level + 1, title_s.to_upper()]
		UiThemeFactory.style_primary_button(_hero_play_btn, 12, 22, 12, 14, d.accent_color)
		_sel_play_btn.disabled = false
		_sel_play_btn.text = "▶  DANCE LV %02d" % (_selected_level + 1)
		UiThemeFactory.style_primary_button(_sel_play_btn, 12, 20, 12, 15, d.accent_color)
	else:
		_hero_play_btn.disabled = true
		_hero_play_btn.text = "LOCKED (CLEAR LV %02d)" % _selected_level
		UiThemeFactory.style_primary_button(_hero_play_btn, 12, 22, 12, 13, d.accent_color)
		_sel_play_btn.disabled = true
		_sel_play_btn.text = "LOCKED"
		UiThemeFactory.style_primary_button(_sel_play_btn, 12, 20, 12, 14, d.accent_color)

	_refresh_preview_buttons()


func _populate_custom_badges(box: HBoxContainer, idx: int, data: DanceLevelData) -> void:
	for child in box.get_children():
		child.queue_free()
	box.add_child(UiThemeFactory.make_badge(data.difficulty_name, data.accent_color.darkened(0.25), Color.WHITE, 9, 7, 2))
	if GameState.has_custom_background(idx):
		box.add_child(UiThemeFactory.make_badge("CUSTOM BG", UiThemeFactory.ACCENT_CYAN.darkened(0.35), Color.WHITE, 9, 7, 2))
	if GameState.has_custom_music(idx):
		box.add_child(UiThemeFactory.make_badge("CUSTOM ♪", UiThemeFactory.ACCENT_PINK.darkened(0.25), Color.WHITE, 9, 7, 2))
