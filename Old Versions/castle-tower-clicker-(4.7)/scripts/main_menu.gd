extends Control
## Main Menu for Castle Tower Clicker (Skyward Citadel).
## Displays a live animated 2.5D castle tower rising brick-by-brick behind a sleek
## medieval-gold glassmorphic hero card with PushOutGames branding & career telemetry.

var _demo_tower: TowerRenderer
var _play_btn: Button
var _stats_lbl: Label
var _chronicles_modal: ChroniclesModal
var _blueprints_modal: BlueprintsModal
var _settings_modal: SettingsModal


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	GameState.set_simulation_active(false)
	SfxPlayer.set_altitude_ambience(false, 0.0)
	_build_ui()
	GameState.state_changed.connect(_refresh_stats)
	GameState.settings_changed.connect(_refresh_stats)
	_refresh_stats()


func _unhandled_input(event: InputEvent) -> void:
	if _chronicles_modal.visible or _blueprints_modal.visible or _settings_modal.visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and (k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER or k.keycode == KEY_SPACE):
			SfxPlayer.play_ui_click()
			get_tree().change_scene_to_file("res://scenes/tower_game.tscn")
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	# 1. Live Animated Castle Tower Diorama filling the background!
	_demo_tower = TowerRenderer.new()
	_demo_tower.demo_mode = true
	_demo_tower.tower_center_x_ratio = 0.74
	add_child(_demo_tower)

	# Subtle left-side scrim gradient panel so title typography pops over sunlit skies
	var left_scrim := ColorRect.new()
	left_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	left_scrim.color = Color(0.03, 0.05, 0.11, 0.34)
	left_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(left_scrim)

	# 2. Foreground Hero Layout (Left Column over open sky; Right showcases live animated Tower!)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 42)
	margin.add_theme_constant_override("margin_right", 42)
	margin.add_theme_constant_override("margin_top", 32)
	margin.add_theme_constant_override("margin_bottom", 28)
	add_child(margin)

	var root_h := HBoxContainer.new()
	root_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(root_h)

	var hero_card := PanelContainer.new()
	hero_card.custom_minimum_size = Vector2(610.0, 0.0)
	hero_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.055, 0.075, 0.135, 0.90), UiThemeFactory.BORDER_GOLD, 18, 2, 24, 26, 24))
	root_h.add_child(hero_card)

	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 14)
	hero_card.add_child(hv)

	# PushOutGames Studio Branding Row
	var brand_h := HBoxContainer.new()
	brand_h.add_theme_constant_override("separation", 14)
	hv.add_child(brand_h)

	var logo_tex: Texture2D = TowerArtBuilder.load_brand_logo()
	if logo_tex != null:
		var logo_frame := PanelContainer.new()
		logo_frame.custom_minimum_size = Vector2(58.0, 58.0)
		logo_frame.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#FFFFFF"), UiThemeFactory.ACCENT_GOLD, 12, 2, 6, 4, 4))
		brand_h.add_child(logo_frame)
		var l_tr := TextureRect.new()
		l_tr.texture = logo_tex
		l_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		l_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		l_tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l_tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
		logo_frame.add_child(l_tr)

	var b_titles := VBoxContainer.new()
	b_titles.add_theme_constant_override("separation", 2)
	brand_h.add_child(b_titles)
	b_titles.add_child(UiThemeFactory.make_label("PUSH OUT GAMES PRESENTS", 11, UiThemeFactory.ACCENT_SKY, true))
	b_titles.add_child(UiThemeFactory.make_label("SKYWARD CITADEL", 34, UiThemeFactory.ACCENT_GOLD, true))
	b_titles.add_child(UiThemeFactory.make_label("Endless Brick-by-Brick Castle Tower Clicker", 14, UiThemeFactory.TEXT_SECONDARY))

	# Feature Highlights Card
	var feat_card := PanelContainer.new()
	feat_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, UiThemeFactory.BORDER_SUBTLE, 12, 1, 6, 16, 12))
	hv.add_child(feat_card)

	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 6)
	feat_card.add_child(fv)
	fv.add_child(UiThemeFactory.make_label("BUILD INTO THE ENDLESS SKY", 11, UiThemeFactory.ACCENT_GOLD, true))
	var f1 := UiThemeFactory.make_label("• Lay hand-chiselled stone bricks one by one as your castle rises row by row.", 12, UiThemeFactory.TEXT_PRIMARY)
	f1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fv.add_child(f1)
	var f2 := UiThemeFactory.make_label("• Ascend through 12 richly detailed architectural eras — from Mossy Fieldstone & Candlelit Keeps to Glacial Alabaster, Aurora Aetherium & Deep Nebula Prismstone.", 12, UiThemeFactory.TEXT_PRIMARY)
	f2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fv.add_child(f2)
	var f3 := UiThemeFactory.make_label("• Command living Masons, Treadwheel Cranes, Steam Hoists, Stone Golems, Sky-Griffins, Arcane Architects & Celestial Dragons.", 12, UiThemeFactory.TEXT_PRIMARY)
	f3.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fv.add_child(f3)
	var f4 := UiThemeFactory.make_label("• Loops endlessly! Pierce the Celestial Sky Veil every 6,000 m to unlock Floating Sky-Island Realms & infinite escalating multipliers!", 12, UiThemeFactory.ACCENT_MINT)
	f4.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fv.add_child(f4)

	# Primary Play CTA
	_play_btn = Button.new()
	_play_btn.text = "START BUILDING  ▶"
	_play_btn.custom_minimum_size = Vector2(0.0, 56.0)
	UiThemeFactory.style_primary_button(_play_btn, 12, 22, 12, 18, UiThemeFactory.ACCENT_GOLD, true)
	_play_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		get_tree().change_scene_to_file("res://scenes/tower_game.tscn")
	)
	hv.add_child(_play_btn)

	# Secondary Action Buttons
	var sub_h := HBoxContainer.new()
	sub_h.add_theme_constant_override("separation", 10)
	hv.add_child(sub_h)

	var bp_btn := Button.new()
	bp_btn.text = "BLUEPRINTS"
	bp_btn.custom_minimum_size = Vector2(0.0, 44.0)
	bp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(bp_btn, 10, 12, 8, 13, UiThemeFactory.ACCENT_SKY)
	bp_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_blueprints_modal.open_modal()
	)
	sub_h.add_child(bp_btn)

	var ch_btn := Button.new()
	ch_btn.text = "CHRONICLES & SPIRES"
	ch_btn.custom_minimum_size = Vector2(0.0, 44.0)
	ch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(ch_btn, 10, 12, 8, 13, UiThemeFactory.ACCENT_VIOLET)
	ch_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_chronicles_modal.open_modal(0)
	)
	sub_h.add_child(ch_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS"
	set_btn.custom_minimum_size = Vector2(124.0, 44.0)
	UiThemeFactory.style_secondary_button(set_btn, 10, 12, 8, 13)
	set_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_settings_modal.open_modal()
	)
	sub_h.add_child(set_btn)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hv.add_child(spacer)

	# Career Telemetry Strip
	var stats_panel := PanelContainer.new()
	stats_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.045, 0.062, 0.115, 0.92), UiThemeFactory.BORDER_SUBTLE, 10, 1, 4, 14, 10))
	hv.add_child(stats_panel)

	_stats_lbl = UiThemeFactory.make_label("", 12, UiThemeFactory.TEXT_SECONDARY)
	_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_panel.add_child(_stats_lbl)

	var hint_lbl := UiThemeFactory.make_label("Tip: Click anywhere on the live tower on the right to toss a preview brick! • Press [Space] or [Enter] to Play.", 11, UiThemeFactory.TEXT_MUTED)
	hv.add_child(hint_lbl)

	# Right open viewport spacer so the live animated Castle Tower shines clearly!
	var right_space := Control.new()
	right_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_h.add_child(right_space)

	# Modals
	_blueprints_modal = BlueprintsModal.new()
	add_child(_blueprints_modal)

	_chronicles_modal = ChroniclesModal.new()
	add_child(_chronicles_modal)

	_settings_modal = SettingsModal.new()
	add_child(_settings_modal)


func _refresh_stats() -> void:
	if GameState.total_bricks > 0 or GameState.lifetime_bricks > 0:
		_play_btn.text = "CONTINUE BUILDING  (%s)  ▶" % NumberFormatter.format_altitude(GameState.get_altitude_m())
	else:
		_play_btn.text = "BEGIN YOUR CASTLE SPIRE  ▶"

	var era: Dictionary = GameState.get_current_era()
	_stats_lbl.text = "ALTITUDE: %s   •   REALM %s   •   ERA: %s\nGOLD: %s G   •   BRICKS LAID: %s   •   CROWNS: %d ♛   •   CHRONICLES: %d/%d" % [
		NumberFormatter.format_altitude(GameState.get_altitude_m()),
		NumberFormatter.to_roman(GameState.current_realm_loop),
		String(era["name"]),
		NumberFormatter.compact(GameState.gold),
		NumberFormatter.compact(float(GameState.lifetime_bricks)),
		GameState.royal_crowns,
		GameState.unlocked_chronicles.size(),
		GameState.CHRONICLES.size(),
	]
