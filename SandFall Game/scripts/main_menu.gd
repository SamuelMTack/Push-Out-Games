extends Control
## Main Menu for SandFall: Alchemical Physics Sandbox.
## Runs a LIVE interactive falling-sand diorama (waterfall, blooming plants, golden
## sand cascade, lava vent & periodic multi-pattern fireworks — click the sky to launch more!).

const LOGO_TEX := preload("res://assets/branding/PushOutGames Logo.png")

var _demo_canvas: SandCanvas
var _codex_lbl: Label
var _chall_lbl: Label
var _score_lbl: Label
var _codex_modal: CodexModal
var _chall_modal: ChallengesModal
var _settings_modal: SettingsModal


func _ready() -> void:
	Elements.ensure_init()
	Reactions.ensure_init()
	_build_diorama()
	_build_ui()
	_build_modals()
	_refresh_stats()
	# Launch two welcoming bursts right on entry
	if _demo_canvas != null and _demo_canvas.sim != null:
		_demo_canvas.sim.spawn_firework(float(_demo_canvas.sim.width) * 0.28, float(_demo_canvas.sim.height) * 0.78, 1, 0)
		_demo_canvas.sim.spawn_firework(float(_demo_canvas.sim.width) * 0.72, float(_demo_canvas.sim.height) * 0.78, 2, 2)


func _build_diorama() -> void:
	_demo_canvas = SandCanvas.new()
	_demo_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_demo_canvas.bloom_strength = maxf(1.0, GameState.bloom_strength)
	_demo_canvas.setup(192, 112, true)
	_demo_canvas.sim.load_preset("menu_diorama", false)
	add_child(_demo_canvas)

	# Very subtle radial-like vignette scrim so text stays effortlessly readable
	var scrim := ColorRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.02, 0.03, 0.07, 0.24)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)


func _build_ui() -> void:
	var root := MarginContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("margin_left", 28)
	root.add_theme_constant_override("margin_right", 28)
	root.add_theme_constant_override("margin_top", 18)
	root.add_theme_constant_override("margin_bottom", 16)
	add_child(root)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 12)
	root.add_child(vbox)

	# --- TOP BRAND & PROGRESS STRIP ---
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 10)
	vbox.add_child(top)

	var brand_pill := PanelContainer.new()
	brand_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color(0.05, 0.08, 0.16, 0.78), UiThemeFactory.BORDER_SUBTLE, 10, 1, 6, 10, 5
	))
	top.add_child(brand_pill)

	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 8)
	brand_pill.add_child(bh)

	var logo := TextureRect.new()
	logo.texture = LOGO_TEX
	logo.custom_minimum_size = Vector2(28, 28)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bh.add_child(logo)

	var brand_txt := Label.new()
	brand_txt.text = "PUSH OUT GAMES"
	brand_txt.add_theme_font_size_override("font_size", 12)
	brand_txt.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	bh.add_child(brand_txt)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)

	_codex_lbl = _make_stat_pill(top, UiThemeFactory.ACCENT_GOLD)
	_chall_lbl = _make_stat_pill(top, UiThemeFactory.ACCENT_CYAN)
	_score_lbl = _make_stat_pill(top, UiThemeFactory.ACCENT_EMERALD)

	var gear_btn := Button.new()
	gear_btn.text = "SETTINGS"
	UiThemeFactory.style_secondary_button(gear_btn, 9, 13, 6, 11, UiThemeFactory.BORDER_STRONG, Color(0.06, 0.09, 0.18, 0.84))
	gear_btn.pressed.connect(func() -> void: _settings_modal.open_modal())
	top.add_child(gear_btn)

	# --- CENTER FLOATING HERO CARD ---
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(center)

	var hero := PanelContainer.new()
	hero.custom_minimum_size = Vector2(780, 0)
	hero.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color(0.045, 0.068, 0.135, 0.76), Color(0.96, 0.75, 0.26, 0.58), 18, 2, 26, 30, 24
	))
	center.add_child(hero)

	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 12)
	hero.add_child(hv)

	var kicker := Label.new()
	kicker.text = "✦  ALCHEMICAL PHYSICS SANDBOX  •  32 ELEMENTS  •  20 REACTIONS  ✦"
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kicker.add_theme_font_size_override("font_size", 11)
	kicker.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	hv.add_child(kicker)

	var title := Label.new()
	title.text = "SANDFALL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 58)
	title.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	title.add_theme_color_override("font_shadow_color", Color(0.95, 0.42, 0.08, 0.45))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 4)
	hv.add_child(title)

	var desc := Label.new()
	desc.text = "Pour glowing sand, ignite oil slicks over water, grow blooming forests, fuse fulgurite glass,\nwire electrified Tesla circuits, and launch multi-pattern fireworks in real time."
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.add_theme_font_size_override("font_size", 13)
	desc.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	hv.add_child(desc)

	# CTA buttons row
	var cta_row := HBoxContainer.new()
	cta_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cta_row.add_theme_constant_override("separation", 12)
	hv.add_child(cta_row)

	var play_btn := Button.new()
	play_btn.text = "▶   PLAY SANDBOX"
	play_btn.custom_minimum_size = Vector2(220, 46)
	UiThemeFactory.style_primary_button(play_btn, 11, 24, 10, 16, UiThemeFactory.ACCENT_GOLD, true)
	play_btn.pressed.connect(func() -> void: _launch_preset("terrarium"))
	cta_row.add_child(play_btn)

	var chall_btn := Button.new()
	chall_btn.text = "★  CHALLENGES"
	chall_btn.custom_minimum_size = Vector2(168, 46)
	UiThemeFactory.style_secondary_button(chall_btn, 11, 18, 10, 14, UiThemeFactory.ACCENT_CYAN, Color(0.06, 0.14, 0.25, 0.88))
	chall_btn.pressed.connect(func() -> void: _chall_modal.open_modal(""))
	cta_row.add_child(chall_btn)

	var codex_btn := Button.new()
	codex_btn.text = "⚗  CODEX"
	codex_btn.custom_minimum_size = Vector2(148, 46)
	UiThemeFactory.style_secondary_button(codex_btn, 11, 18, 10, 14, UiThemeFactory.ACCENT_VIOLET, Color(0.11, 0.08, 0.24, 0.88))
	codex_btn.pressed.connect(func() -> void: _codex_modal.open_modal())
	cta_row.add_child(codex_btn)

	# Subtle divider + Instant Playable Scene Presets
	var plbl := Label.new()
	plbl.text = "QUICK-LAUNCH PLAYABLE SCENES"
	plbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plbl.add_theme_font_size_override("font_size", 10)
	plbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	hv.add_child(plbl)

	var pgrid := GridContainer.new()
	pgrid.columns = 4
	pgrid.add_theme_constant_override("h_separation", 8)
	pgrid.add_theme_constant_override("v_separation", 8)
	hv.add_child(pgrid)

	for p in Reactions.presets:
		var pid: String = String(p["id"])
		var pcol: Color = p["color"] as Color
		var pb := Button.new()
		pb.custom_minimum_size = Vector2(170, 44)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.text = "%s\n%s" % [String(p["tag"]), String(p["name"])]
		pb.tooltip_text = String(p["desc"])
		UiThemeFactory.style_secondary_button(
			pb, 9, 10, 5, 11,
			Color(pcol.r, pcol.g, pcol.b, 0.72),
			Color(pcol.r, pcol.g, pcol.b, 0.11)
		)
		pb.pressed.connect(func() -> void: _launch_preset(pid))
		pgrid.add_child(pb)

	# --- BOTTOM INTERACTIVE HINT ---
	var bot := Label.new()
	bot.text = "Tip: Click anywhere on the night sky behind this card to launch live fireworks!"
	bot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot.add_theme_font_size_override("font_size", 11)
	bot.add_theme_color_override("font_color", Color(0.80, 0.88, 1.0, 0.78))
	vbox.add_child(bot)


func _make_stat_pill(parent: HBoxContainer, accent: Color) -> Label:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color(0.05, 0.08, 0.16, 0.80), Color(accent.r, accent.g, accent.b, 0.55), 9, 1, 4, 11, 5
	))
	parent.add_child(pc)
	var lbl := Label.new()
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", accent.lightened(0.18))
	pc.add_child(lbl)
	return lbl


func _build_modals() -> void:
	_codex_modal = CodexModal.new()
	_codex_modal.closed.connect(_refresh_stats)
	add_child(_codex_modal)

	_chall_modal = ChallengesModal.new()
	_chall_modal.challenge_selected.connect(_launch_challenge)
	_chall_modal.closed.connect(_refresh_stats)
	add_child(_chall_modal)

	_settings_modal = SettingsModal.new()
	_settings_modal.closed.connect(_on_settings_closed)
	_settings_modal.progress_reset.connect(_refresh_stats)
	add_child(_settings_modal)


func _refresh_stats() -> void:
	_codex_lbl.text = "CODEX  %d / %d" % [GameState.get_discovered_count(), GameState.get_total_reactions()]
	_chall_lbl.text = "CHALLENGES  %d / %d" % [GameState.get_completed_challenge_count(), GameState.get_total_challenges()]
	_score_lbl.text = "SCORE  %s pts" % UiThemeFactory.format_int(GameState.alchemy_score)


func _on_settings_closed() -> void:
	if _demo_canvas != null:
		_demo_canvas.bloom_strength = maxf(0.2, GameState.bloom_strength)
	_refresh_stats()


func _launch_preset(preset_id: String) -> void:
	SfxPlayer.play_ui()
	GameState.pending_preset_id = preset_id
	GameState.pending_challenge_id = ""
	get_tree().change_scene_to_file(GameState.GAME_SCENE)


func _launch_challenge(challenge_id: String) -> void:
	SfxPlayer.play_ui()
	var c: Dictionary = Reactions.get_challenge(challenge_id)
	GameState.pending_challenge_id = challenge_id
	GameState.pending_preset_id = String(c.get("preset", "blank"))
	get_tree().change_scene_to_file(GameState.GAME_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ek: InputEventKey = event as InputEventKey
		if ek.pressed and not ek.echo and ek.keycode == KEY_ESCAPE:
			if _codex_modal.visible:
				_codex_modal.close_modal()
			elif _chall_modal.visible:
				_chall_modal.close_modal()
			elif _settings_modal.visible:
				_settings_modal.close_modal()
