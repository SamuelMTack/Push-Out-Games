extends Control
## Entry scene for Excel Spreadsheet Champion.
## Features a live choreographed cubicle demo behind the hero UI, Push-Out-Games studio branding,
## 3 Difficulty Presets, Career Rank & Telemetry, quick visual How-to-Play guide,
## Desk Upgrades Workshop, and Office Settings modal.

const LOGO_PATH := "res://assets/branding/PushOutGames Logo.png"

var _demo_arena: OfficeArena
var _upgrades_modal: UpgradesModal
var _settings_modal: SettingsModal

var _cash_lbl: Label
var _rank_lbl: Label
var _diff_btns: Array[Button] = []
var _diff_desc_lbl: Label
var _stat_score: Label
var _stat_wpm: Label
var _stat_insults: Label
var _stat_bosses: Label
var _play_btn: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh()

	GameState.cash_changed.connect(func(_c: int, _l: int) -> void: _refresh())
	GameState.settings_changed.connect(_refresh)
	GameState.stats_changed.connect(_refresh)


func _unhandled_input(event: InputEvent) -> void:
	if _upgrades_modal.visible or _settings_modal.visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		match k.keycode:
			KEY_ENTER, KEY_KP_ENTER:
				SfxPlayer.play_ui_click()
				GameState.go_to_game()
				get_viewport().set_input_as_handled()
			KEY_U:
				SfxPlayer.play_ui_click()
				_upgrades_modal.open_modal()
				get_viewport().set_input_as_handled()
			KEY_S:
				SfxPlayer.play_ui_click()
				_settings_modal.open_modal()
				get_viewport().set_input_as_handled()


func _build_ui() -> void:
	# 1) Live choreographed Office Cubicle / Esports / Boss background showcase!
	_demo_arena = OfficeArena.new()
	_demo_arena.demo_mode = true
	_demo_arena.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_demo_arena)

	# Dark atmospheric scrim so foreground hero cards pop cleanly while live demo shines through
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.035, 0.05, 0.08, 0.72)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)

	# 2) Foreground Margin Layout
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var vroot := VBoxContainer.new()
	vroot.add_theme_constant_override("separation", 18)
	margin.add_child(vroot)

	# Top Bar: Studio Brand + Cash + Rank + Upgrades + Settings
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	vroot.add_child(top_bar)

	var brand_pill := PanelContainer.new()
	brand_pill.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.08, 0.11, 0.16, 0.92), UiThemeFactory.BORDER_SUBTLE, 12, 1, 8, 12, 6)
	)
	top_bar.add_child(brand_pill)

	var bhb := HBoxContainer.new()
	bhb.add_theme_constant_override("separation", 9)
	brand_pill.add_child(bhb)

	if ResourceLoader.exists(LOGO_PATH):
		var logo_bg := PanelContainer.new()
		logo_bg.custom_minimum_size = Vector2(30.0, 30.0)
		logo_bg.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#FFFFFF"), Color("#D6E0EA"), 6, 1, 0, 2, 2))
		var logo_tex := TextureRect.new()
		logo_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		logo_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo_tex.texture = ResourceLoader.load(LOGO_PATH)
		logo_bg.add_child(logo_tex)
		bhb.add_child(logo_bg)

	var studio_lbl := Label.new()
	studio_lbl.text = "PUSH OUT GAMES  •  OFFICE STEALTH TYPING"
	studio_lbl.add_theme_font_size_override("font_size", 11)
	studio_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	bhb.add_child(studio_lbl)

	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(top_spacer)

	var rank_pill := PanelContainer.new()
	rank_pill.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.10, 0.13, 0.20, 0.92), UiThemeFactory.BORDER_STRONG, 10, 1, 6, 12, 6)
	)
	top_bar.add_child(rank_pill)
	_rank_lbl = Label.new()
	_rank_lbl.text = "RANK: UNPAID INTERN"
	_rank_lbl.add_theme_font_size_override("font_size", 12)
	_rank_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	rank_pill.add_child(_rank_lbl)

	var cash_pill := PanelContainer.new()
	cash_pill.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color("#10241C"), UiThemeFactory.EXCEL_MINT, 10, 1, 6, 12, 6)
	)
	top_bar.add_child(cash_pill)
	_cash_lbl = Label.new()
	_cash_lbl.text = "$0"
	_cash_lbl.add_theme_font_size_override("font_size", 13)
	_cash_lbl.add_theme_color_override("font_color", UiThemeFactory.EXCEL_MINT)
	cash_pill.add_child(_cash_lbl)

	var upg_top_btn := Button.new()
	upg_top_btn.text = "UPGRADES [U]"
	upg_top_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(upg_top_btn, 10, 13, 6, 12, UiThemeFactory.ACCENT_GOLD, UiThemeFactory.BG_PANEL)
	upg_top_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_upgrades_modal.open_modal()
	)
	top_bar.add_child(upg_top_btn)

	var set_top_btn := Button.new()
	set_top_btn.text = "SETTINGS [S]"
	set_top_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(set_top_btn, 10, 13, 6, 12, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_PANEL)
	set_top_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_settings_modal.open_modal()
	)
	top_bar.add_child(set_top_btn)

	# Main Center Two-Column Hero Content
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 24)
	vroot.add_child(body)

	# LEFT HERO CARD
	var left_wrap := VBoxContainer.new()
	left_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_wrap.size_flags_stretch_ratio = 1.12
	left_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(left_wrap)

	var hero_card := PanelContainer.new()
	hero_card.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.085, 0.115, 0.165, 0.92), UiThemeFactory.EXCEL_MINT.lerp(UiThemeFactory.BORDER_STRONG, 0.45), 18, 2, 20, 28, 26)
	)
	left_wrap.add_child(hero_card)

	var hvb := VBoxContainer.new()
	hvb.add_theme_constant_override("separation", 12)
	hero_card.add_child(hvb)

	var tag_row := HBoxContainer.new()
	tag_row.add_theme_constant_override("separation", 8)
	hvb.add_child(tag_row)
	tag_row.add_child(UiThemeFactory.make_badge("EXCEL 365 + ESPORTS", Color("#174D31"), UiThemeFactory.EXCEL_MINT, 10, 10, 3))
	tag_row.add_child(UiThemeFactory.make_badge("GODOT 4.8", Color("#211A4A"), UiThemeFactory.GAMER_CYAN, 10, 10, 3))

	var title_1 := Label.new()
	title_1.text = "EXCEL SPREADSHEET"
	title_1.add_theme_font_size_override("font_size", 36)
	title_1.add_theme_color_override("font_color", UiThemeFactory.EXCEL_MINT)
	hvb.add_child(title_1)

	var title_2 := Label.new()
	title_2.text = "CHAMPION"
	title_2.add_theme_font_size_override("font_size", 46)
	title_2.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	hvb.add_child(title_2)

	var pitch := Label.new()
	pitch.text = "You're an office analyst moonlighting in the Esports Grand Finals. Hold [SPACE] to roast the enemy team in All-Chat — then instantly release [SPACE] when Mr. Henderson walks past your cubicle and furiously type Excel work!"
	pitch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pitch.add_theme_font_size_override("font_size", 14)
	pitch.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	hvb.add_child(pitch)

	# Difficulty Picker inside Hero Card
	var d_lbl := Label.new()
	d_lbl.text = "SELECT SHIFT DIFFICULTY"
	d_lbl.add_theme_font_size_override("font_size", 11)
	d_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	hvb.add_child(d_lbl)

	var d_row := HBoxContainer.new()
	d_row.add_theme_constant_override("separation", 8)
	hvb.add_child(d_row)

	_diff_btns.clear()
	for i in range(GameState.DIFFICULTIES.size()):
		var d: Dictionary = GameState.DIFFICULTIES[i]
		var btn := Button.new()
		btn.text = str(d["name"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			GameState.set_difficulty(i)
		)
		d_row.add_child(btn)
		_diff_btns.append(btn)

	_diff_desc_lbl = Label.new()
	_diff_desc_lbl.text = ""
	_diff_desc_lbl.add_theme_font_size_override("font_size", 12)
	_diff_desc_lbl.add_theme_color_override("font_color", UiThemeFactory.GAMER_CYAN)
	hvb.add_child(_diff_desc_lbl)

	# Primary CTA Row
	var cta_row := HBoxContainer.new()
	cta_row.add_theme_constant_override("separation", 12)
	hvb.add_child(cta_row)

	_play_btn = Button.new()
	_play_btn.text = "CLOCK IN & PLAY  [ENTER]"
	_play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_play_btn.custom_minimum_size = Vector2(0.0, 50.0)
	_play_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_primary_button(_play_btn, 12, 22, 12, 17, UiThemeFactory.EXCEL_MINT, true)
	_play_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_game()
	)
	cta_row.add_child(_play_btn)

	var shop_btn := Button.new()
	shop_btn.text = "DESK SHOP"
	shop_btn.custom_minimum_size = Vector2(142.0, 50.0)
	shop_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(shop_btn, 12, 16, 12, 14, UiThemeFactory.ACCENT_GOLD, UiThemeFactory.BG_CARD)
	shop_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_upgrades_modal.open_modal()
	)
	cta_row.add_child(shop_btn)

	# RIGHT COLUMN: HOW TO PLAY + CAREER STATS
	var right_wrap := VBoxContainer.new()
	right_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_wrap.size_flags_stretch_ratio = 0.88
	right_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	right_wrap.add_theme_constant_override("separation", 14)
	body.add_child(right_wrap)

	var guide_card := PanelContainer.new()
	guide_card.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.085, 0.115, 0.165, 0.90), UiThemeFactory.BORDER_STRONG, 16, 1, 16, 20, 18)
	)
	right_wrap.add_child(guide_card)

	var gvb := VBoxContainer.new()
	gvb.add_theme_constant_override("separation", 10)
	guide_card.add_child(gvb)

	var g_head := Label.new()
	g_head.text = "HOW TO BECOME CHAMPION"
	g_head.add_theme_font_size_override("font_size", 15)
	g_head.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	gvb.add_child(g_head)

	_add_guide_step(
		gvb,
		"1. HOLD [SPACE] + TYPE INSULTS",
		"Holding SPACE snaps into the Esports Finals. Keep holding SPACE & type letters (spaces auto-skip!) to deal Emotional Damage and tilt the enemy team to 0%!",
		UiThemeFactory.GAMER_CYAN
	)
	_add_guide_step(
		gvb,
		"2. LISTEN FOR BOSS FOOTSTEPS",
		"Mr. Henderson patrols randomly (with sneaky fake-outs!). Watch the Hallway & Rearview Mirror — drop [SPACE] before he peeks over your cubicle!",
		UiThemeFactory.ACCENT_AMBER
	)
	_add_guide_step(
		gvb,
		"3. RELEASE [SPACE] + TYPE EXCEL",
		"While the Boss watches, keep [SPACE] released and rapidly type Excel entries to fill his Synergy Quota, lower Suspicion, and earn Corporate Bonus Cash!",
		UiThemeFactory.EXCEL_MINT
	)

	# Career Stats Panel
	var stats_card := PanelContainer.new()
	stats_card.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.08, 0.105, 0.15, 0.90), UiThemeFactory.BORDER_SUBTLE, 14, 1, 12, 18, 14)
	)
	right_wrap.add_child(stats_card)

	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 8)
	stats_card.add_child(svb)

	var s_head := Label.new()
	s_head.text = "CAREER TELEMETRY"
	s_head.add_theme_font_size_override("font_size", 12)
	s_head.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	svb.add_child(s_head)

	var s_grid := GridContainer.new()
	s_grid.columns = 2
	s_grid.add_theme_constant_override("h_separation", 12)
	s_grid.add_theme_constant_override("v_separation", 8)
	svb.add_child(s_grid)

	_stat_score = _add_stat_tile(s_grid, "BEST SCORE", "0", UiThemeFactory.ACCENT_GOLD)
	_stat_wpm = _add_stat_tile(s_grid, "PEAK TYPING SPEED", "0 WPM", UiThemeFactory.GAMER_CYAN)
	_stat_insults = _add_stat_tile(s_grid, "INSULTS LANDED", "0", UiThemeFactory.GAMER_MAGENTA)
	_stat_bosses = _add_stat_tile(s_grid, "BOSSES FOOLED", "0", UiThemeFactory.EXCEL_MINT)

	# Modals
	_upgrades_modal = UpgradesModal.new()
	add_child(_upgrades_modal)

	_settings_modal = SettingsModal.new()
	add_child(_settings_modal)


func _add_guide_step(parent: VBoxContainer, title_txt: String, desc_txt: String, accent: Color) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_accent_card(UiThemeFactory.BG_DARK, accent, UiThemeFactory.BORDER_SUBTLE, 10, 4, 12, 9)
	)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	card.add_child(vb)

	var t := Label.new()
	t.text = title_txt
	t.add_theme_font_size_override("font_size", 13)
	t.add_theme_color_override("font_color", accent)
	vb.add_child(t)

	var d := Label.new()
	d.text = desc_txt
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_font_size_override("font_size", 11)
	d.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	vb.add_child(d)


func _add_stat_tile(parent: GridContainer, label_txt: String, val_txt: String, accent: Color) -> Label:
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_DARK, UiThemeFactory.BORDER_SUBTLE, 9, 1, 0, 11, 7)
	)
	parent.add_child(tile)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	tile.add_child(vb)

	var lbl := Label.new()
	lbl.text = label_txt
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	vb.add_child(lbl)

	var val := Label.new()
	val.text = val_txt
	val.add_theme_font_size_override("font_size", 16)
	val.add_theme_color_override("font_color", accent)
	vb.add_child(val)
	return val


func _refresh() -> void:
	if _cash_lbl == null:
		return
	_cash_lbl.text = NumberFormatter.cash(float(GameState.cash))
	var rank: Dictionary = GameState.get_career_rank()
	var trophy_s: String = "  (🏆 x%d)" % GameState.championships_won if GameState.championships_won > 0 else ""
	_rank_lbl.text = "RANK: %s%s" % [str(rank["title"]).to_upper(), trophy_s]
	_rank_lbl.add_theme_color_override("font_color", rank["color"] as Color)

	for i in range(_diff_btns.size()):
		var d: Dictionary = GameState.DIFFICULTIES[i]
		UiThemeFactory.style_pill_toggle(_diff_btns[i], GameState.difficulty == i, d["accent"] as Color, 12, 12, 6)

	var cur_diff: Dictionary = GameState.get_difficulty_data()
	_diff_desc_lbl.text = str(cur_diff["subtitle"])
	_diff_desc_lbl.add_theme_color_override("font_color", cur_diff["accent"] as Color)

	_stat_score.text = NumberFormatter.exact(float(GameState.best_score))
	_stat_wpm.text = "%d WPM" % GameState.best_wpm
	_stat_insults.text = NumberFormatter.exact(float(GameState.total_insults_sent))
	_stat_bosses.text = NumberFormatter.exact(float(GameState.total_bosses_fooled))
