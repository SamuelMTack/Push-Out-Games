extends Control
## Main Menu for Click Battler.
## Live animated dueling showcase featuring cycling Random Villains standing behind
## the translucent Foreground Hero (updates in real time as you swap Enemy Images or
## adjust Foreground Hero Opacity!), plus Difficulty presets and lifetime records.

var _bg_rect: ColorRect
var _bg_mat: ShaderMaterial
var _showcase_box: Control
var _showcase_villain: TextureRect
var _showcase_villain_mat: ShaderMaterial
var _showcase_name_lbl: Label
var _showcase_hero: HeroFighterView

var _diff_btns: Array[Button] = []
var _stats_lbl: Label
var _roster_mode_lbl: Label

var _enemy_modal: EnemyCustomizerModal
var _settings_modal: SettingsModal

var _time: float = 0.0
var _showcase_idx: int = 0
var _cycle_timer: float = 0.0
var _demo_pose_timer: float = 1.6


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_showcase_idx = GameState.pinned_villain_index if GameState.pinned_villain_index >= 0 else 0

	# Animated Arena Shader Backdrop
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg_sh: Shader = load("res://shaders/battle_arena.gdshader") as Shader
	if bg_sh != null:
		_bg_mat = ShaderMaterial.new()
		_bg_mat.shader = bg_sh
		_bg_rect.material = _bg_mat
	add_child(_bg_rect)

	_build_layout()

	_enemy_modal = EnemyCustomizerModal.new()
	_enemy_modal.closed.connect(_refresh_all)
	add_child(_enemy_modal)

	_settings_modal = SettingsModal.new()
	_settings_modal.closed.connect(_refresh_all)
	add_child(_settings_modal)

	GameState.enemies_updated.connect(_refresh_all)
	GameState.settings_changed.connect(_refresh_all)
	_refresh_all()


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_time += dt
	if _bg_mat != null:
		_bg_mat.set_shader_parameter("time_sec", _time)
		_bg_mat.set_shader_parameter("combo_energy", 0.35 + 0.15 * sin(_time * 1.4))
	if _showcase_villain_mat != null:
		_showcase_villain_mat.set_shader_parameter("time_sec", _time)

	# Gently cycle showcase Villain every 4.2s unless player pinned a specific Villain or modal is open
	if not _enemy_modal.visible and not _settings_modal.visible:
		if GameState.pinned_villain_index < 0:
			_cycle_timer += dt
			if _cycle_timer >= 4.2:
				_cycle_timer = 0.0
				_showcase_idx = (_showcase_idx + 1) % maxi(1, GameState.get_villain_count())
				_refresh_showcase_villain()
		# Play subtle periodic combat poses on the foreground translucent Hero so the menu feels alive!
		_demo_pose_timer -= dt
		if _demo_pose_timer <= 0.0:
			_demo_pose_timer = randf_range(2.2, 3.6)
			var pick: int = randi() % 3
			if pick == 0:
				_showcase_hero.trigger_attack(Vector2(randf_range(-0.6, 0.6), -0.3), true)
			elif pick == 1:
				_showcase_hero.trigger_block(Vector2(randf_range(-0.5, 0.5), 0.0), true)
			else:
				_showcase_hero.trigger_counter(Vector2(0.0, -0.4), true)


func _build_layout() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 42)
	margin.add_theme_constant_override("margin_right", 42)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	add_child(margin)

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 34)
	margin.add_child(split)

	# ---- LEFT COLUMN: TITLE, DIFFICULTY, CTA BUTTONS & HOW-TO-PLAY ----
	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(490.0, 0.0)
	left_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	left_vb.add_theme_constant_override("separation", 14)
	split.add_child(left_vb)

	var badge_lbl := UiThemeFactory.make_label("OSU!-STYLE TIMED REFLEX DUELER  •  GODOT 4.7", 12, UiThemeFactory.ACCENT_BLOCK, true)
	left_vb.add_child(badge_lbl)

	var title_lbl := UiThemeFactory.make_label("CLICK BATTLER", 54, UiThemeFactory.TEXT_PRIMARY, true)
	left_vb.add_child(title_lbl)

	var sub_lbl := UiThemeFactory.make_label(
		"Click timed approach rings to Strike, Parry-Block incoming blows, and unleash devastating Riposte Counters — with your translucent Hero standing front-and-center!",
		14,
		UiThemeFactory.TEXT_SECONDARY
	)
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_vb.add_child(sub_lbl)

	# Compact How-To-Play 3-Spot Card
	var guide_panel := PanelContainer.new()
	guide_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_SUBTLE, 13, 1, 8, 16, 12))
	left_vb.add_child(guide_panel)

	var g_vb := VBoxContainer.new()
	g_vb.add_theme_constant_override("separation", 6)
	guide_panel.add_child(g_vb)
	g_vb.add_child(UiThemeFactory.make_label("● RED ATTACK SPOTS — Click on ring lock to slash the Villain & build combo.", 12, UiThemeFactory.ACCENT_ATTACK))
	g_vb.add_child(UiThemeFactory.make_label("● CYAN BLOCK SPOTS — Parry enemy strikes! Perfect Block triggers a Counter!", 12, UiThemeFactory.ACCENT_BLOCK))
	g_vb.add_child(UiThemeFactory.make_label("★ GOLD COUNTER SPOTS — Unleash massive riposte crits & Overdrive Barrages!", 12, UiThemeFactory.ACCENT_COUNTER))

	# Difficulty Picker
	var diff_vb := VBoxContainer.new()
	diff_vb.add_theme_constant_override("separation", 6)
	left_vb.add_child(diff_vb)
	diff_vb.add_child(UiThemeFactory.make_label("SELECT DIFFICULTY", 11, UiThemeFactory.TEXT_MUTED))

	var d_row := HBoxContainer.new()
	d_row.add_theme_constant_override("separation", 8)
	diff_vb.add_child(d_row)
	for i in range(GameState.DIFFICULTY_NAMES.size()):
		var db := Button.new()
		db.text = GameState.DIFFICULTY_NAMES[i]
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx_copy: int = i
		db.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			GameState.set_difficulty(idx_copy)
			_refresh_diff_buttons()
		)
		d_row.add_child(db)
		_diff_btns.append(db)

	# Primary Play CTA
	var play_btn := Button.new()
	play_btn.text = "ENTER ARENA"
	play_btn.custom_minimum_size = Vector2(0.0, 56.0)
	UiThemeFactory.style_primary_button(play_btn, 13, 24, 14, 20, UiThemeFactory.ACCENT_ATTACK, false)
	play_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		get_tree().change_scene_to_file("res://scenes/battle_game.tscn")
	)
	left_vb.add_child(play_btn)

	# Enemy Image Studio & Settings Row
	var sub_btns := HBoxContainer.new()
	sub_btns.add_theme_constant_override("separation", 10)
	left_vb.add_child(sub_btns)

	var enemy_btn := Button.new()
	enemy_btn.text = "CHANGE ENEMY IMAGE"
	enemy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemy_btn.custom_minimum_size = Vector2(0.0, 44.0)
	UiThemeFactory.style_primary_button(enemy_btn, 11, 16, 10, 14, UiThemeFactory.ACCENT_COUNTER, true)
	enemy_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_enemy_modal.open_modal(_showcase_idx, false)
	)
	sub_btns.add_child(enemy_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS"
	set_btn.custom_minimum_size = Vector2(140.0, 44.0)
	UiThemeFactory.style_secondary_button(set_btn, 11, 16, 10, 14, UiThemeFactory.BORDER_STRONG)
	set_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_settings_modal.open_modal()
	)
	sub_btns.add_child(set_btn)

	# Lifetime Stats & Active Roster Mode Footer
	var stat_panel := PanelContainer.new()
	stat_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_SUBTLE, 11, 1, 6, 14, 9))
	left_vb.add_child(stat_panel)

	var st_vb := VBoxContainer.new()
	st_vb.add_theme_constant_override("separation", 3)
	stat_panel.add_child(st_vb)
	_stats_lbl = UiThemeFactory.make_label("", 12, UiThemeFactory.TEXT_PRIMARY)
	st_vb.add_child(_stats_lbl)
	_roster_mode_lbl = UiThemeFactory.make_label("", 11, UiThemeFactory.TEXT_MUTED)
	st_vb.add_child(_roster_mode_lbl)

	# ---- RIGHT COLUMN: LIVE VILLAIN + TRANSLUCENT FOREGROUND HERO SHOWCASE ----
	var stage_card := PanelContainer.new()
	stage_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_card.clip_contents = true
	stage_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.03, 0.04, 0.09, 0.45), UiThemeFactory.BORDER_STRONG, 20, 2, 24, 0, 0))
	split.add_child(stage_card)

	_showcase_box = Control.new()
	_showcase_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_showcase_box.clip_contents = true
	stage_card.add_child(_showcase_box)

	_showcase_villain = TextureRect.new()
	_showcase_villain.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_showcase_villain.stretch_mode = TextureRect.STRETCH_SCALE
	var v_sh: Shader = load("res://shaders/enemy_portrait.gdshader") as Shader
	if v_sh != null:
		_showcase_villain_mat = ShaderMaterial.new()
		_showcase_villain_mat.shader = v_sh
		_showcase_villain.material = _showcase_villain_mat
	_showcase_box.add_child(_showcase_villain)
	_showcase_box.resized.connect(_layout_showcase)

	# Translucent Foreground Hero directly in front of the Villain!
	_showcase_hero = HeroFighterView.new()
	_showcase_hero.anchor_left = 0.16
	_showcase_hero.anchor_right = 0.84
	_showcase_hero.anchor_top = 0.36
	_showcase_hero.anchor_bottom = 1.06
	_showcase_box.add_child(_showcase_hero)

	# Villain Name Banner at top of Showcase
	var banner := PanelContainer.new()
	banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	banner.offset_left = 18.0
	banner.offset_right = -18.0
	banner.offset_top = 14.0
	banner.offset_bottom = 56.0
	banner.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.04, 0.05, 0.11, 0.78), UiThemeFactory.BORDER_SUBTLE, 10, 1, 0, 14, 6))
	_showcase_box.add_child(banner)

	var b_hb := HBoxContainer.new()
	banner.add_child(b_hb)

	_showcase_name_lbl = UiThemeFactory.make_label("", 14, UiThemeFactory.ACCENT_COUNTER, true)
	_showcase_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_hb.add_child(_showcase_name_lbl)

	var next_v_btn := Button.new()
	next_v_btn.text = "Next Villain ▶"
	UiThemeFactory.style_secondary_button(next_v_btn, 7, 10, 3, 11)
	next_v_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_cycle_timer = 0.0
		_showcase_idx = (_showcase_idx + 1) % maxi(1, GameState.get_villain_count())
		_refresh_showcase_villain()
	)
	b_hb.add_child(next_v_btn)


func _refresh_all() -> void:
	if GameState.pinned_villain_index >= 0:
		_showcase_idx = GameState.pinned_villain_index
	_refresh_diff_buttons()
	_refresh_showcase_villain()
	_stats_lbl.text = "BEST SCORE: %s   •   BEST WAVE: %d   •   MAX COMBO: %dx   •   KOs: %d" % [
		NumberFormatter.format_int(GameState.best_score),
		GameState.best_wave,
		GameState.best_combo,
		GameState.total_kos,
	]
	var mode_txt: String = "Opponents: Random Villain each wave (8 Roster Slots)"
	if GameState.pinned_villain_index >= 0:
		mode_txt = "Opponent Pinned: %s" % GameState.get_effective_villain_name(GameState.pinned_villain_index)
	_roster_mode_lbl.text = "%s  •  Hero Opacity: %d%%" % [mode_txt, int(round(GameState.hero_opacity * 100.0))]


func _refresh_diff_buttons() -> void:
	var tints: Array[Color] = [UiThemeFactory.ACCENT_MINT, UiThemeFactory.ACCENT_COUNTER, UiThemeFactory.ACCENT_ATTACK]
	for i in range(_diff_btns.size()):
		if i == GameState.difficulty:
			UiThemeFactory.style_primary_button(_diff_btns[i], 9, 12, 8, 13, tints[i], i != 2)
		else:
			UiThemeFactory.style_secondary_button(_diff_btns[i], 9, 12, 8, 13)


func _refresh_showcase_villain() -> void:
	var vd: VillainData = GameState.get_villain_data(_showcase_idx)
	var tex: Texture2D = GameState.get_villain_texture(_showcase_idx)
	_showcase_villain.texture = tex
	var custom_tag: String = " [CUSTOM]" if GameState.is_villain_customized(_showcase_idx) else ""
	_showcase_name_lbl.text = "%s — %s%s" % [
		GameState.get_effective_villain_name(_showcase_idx).to_upper(),
		GameState.get_effective_villain_title(_showcase_idx),
		custom_tag,
	]
	if _showcase_villain_mat != null:
		var aspect: float = 1.0
		if tex != null and tex.get_height() > 0:
			aspect = float(tex.get_width()) / float(tex.get_height())
		_showcase_villain_mat.set_shader_parameter("frame_mode", GameState.get_villain_frame_mode(_showcase_idx))
		_showcase_villain_mat.set_shader_parameter("tex_aspect", aspect)
		_showcase_villain_mat.set_shader_parameter("flip_h", GameState.get_villain_flip_h(_showcase_idx))
		_showcase_villain_mat.set_shader_parameter("rim_color", vd.primary_color)
		_showcase_villain_mat.set_shader_parameter("secondary_color", vd.secondary_color)
	if _bg_mat != null:
		_bg_mat.set_shader_parameter("top_color", vd.arena_tint_top)
		_bg_mat.set_shader_parameter("bottom_color", vd.arena_tint_bottom)
		_bg_mat.set_shader_parameter("accent_color", vd.primary_color)
		_bg_mat.set_shader_parameter("secondary_color", vd.secondary_color)
	_layout_showcase()


func _layout_showcase() -> void:
	if _showcase_box == null or _showcase_villain == null:
		return
	var sz: Vector2 = _showcase_box.size
	if sz.x < 40.0 or sz.y < 40.0:
		sz = Vector2(640.0, 620.0)
	var sc: float = GameState.get_villain_scale(_showcase_idx)
	var yoff: float = GameState.get_villain_y_offset(_showcase_idx) * 0.75
	var dim: float = minf(sz.x * 0.84, sz.y * 0.76) * sc
	_showcase_villain.size = Vector2(dim, dim)
	_showcase_villain.position = Vector2((sz.x - dim) * 0.5, sz.y * 0.48 - dim * 0.50 + yoff)
