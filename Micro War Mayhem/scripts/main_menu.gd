extends Control
## Entry scene for Micro War Mayhem.
## Plays a live AI-vs-AI Company of Heroes micro-battle right behind the title menu!
## Features Push-Out-Games branding, Difficulty & Map Biome presets, Soldier Class Cards,
## Tactical Obstacle & Building Brief, HQ Armory Upgrades, and Settings.

const LOGO_PATH := "res://assets/branding/PushOutGames Logo.png"

var _demo_field: BattlefieldView
var _upgrades_modal: UpgradesModal
var _settings_modal: SettingsModal

var _rank_lbl: Label
var _stars_lbl: Label
var _diff_btns: Array[Button] = []
var _biome_btns: Array[Button] = []
var _diff_desc_lbl: Label
var _stat_wins: Label
var _stat_ko: Label
var _stat_bldg: Label
var _stat_gren: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh()

	GameState.stars_changed.connect(func(_s: int) -> void: _refresh())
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
				SfxPlayer.play_order_confirm()
				GameState.go_to_battle()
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
	# 1) LIVE AI-vs-AI Micro-RTS Skirmish playing in the background!
	_demo_field = BattlefieldView.new()
	_demo_field.demo_mode = true
	_demo_field.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_demo_field)

	# Atmospheric tactical scrim so hero UI pops while tracers & grenades flash behind
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.04, 0.055, 0.07, 0.70)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)

	var vroot := VBoxContainer.new()
	vroot.add_theme_constant_override("separation", 16)
	margin.add_child(vroot)

	# --- TOP BAR ---
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	vroot.add_child(top_bar)

	var brand_pill := PanelContainer.new()
	brand_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.08, 0.11, 0.14, 0.94), UiThemeFactory.BORDER_SUBTLE, 10, 1, 8, 12, 6))
	top_bar.add_child(brand_pill)

	var bhb := HBoxContainer.new()
	bhb.add_theme_constant_override("separation", 9)
	brand_pill.add_child(bhb)

	if ResourceLoader.exists(LOGO_PATH):
		var logo_bg := PanelContainer.new()
		logo_bg.custom_minimum_size = Vector2(28.0, 28.0)
		logo_bg.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#FFFFFF"), Color("#D6E0EA"), 6, 1, 0, 2, 2))
		var logo_tex := TextureRect.new()
		logo_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		logo_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo_tex.texture = ResourceLoader.load(LOGO_PATH)
		logo_bg.add_child(logo_tex)
		bhb.add_child(logo_bg)

	var studio_lbl := Label.new()
	studio_lbl.text = "PUSH OUT GAMES  •  TACTICAL MICRO-RTS"
	studio_lbl.add_theme_font_size_override("font_size", 11)
	studio_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	bhb.add_child(studio_lbl)

	var top_sp := Control.new()
	top_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(top_sp)

	var rank_pill := PanelContainer.new()
	rank_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.10, 0.14, 0.18, 0.94), UiThemeFactory.ALLIED_BLUE, 9, 1, 6, 12, 6))
	top_bar.add_child(rank_pill)
	_rank_lbl = Label.new()
	_rank_lbl.text = "RANK: CORPORAL"
	_rank_lbl.add_theme_font_size_override("font_size", 12)
	_rank_lbl.add_theme_color_override("font_color", UiThemeFactory.ALLIED_BLUE)
	rank_pill.add_child(_rank_lbl)

	var stars_pill := PanelContainer.new()
	stars_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#292211"), UiThemeFactory.BRASS_GOLD, 9, 1, 6, 12, 6))
	top_bar.add_child(stars_pill)
	_stars_lbl = Label.new()
	_stars_lbl.text = "★ 0 STARS"
	_stars_lbl.add_theme_font_size_override("font_size", 12)
	_stars_lbl.add_theme_color_override("font_color", UiThemeFactory.BRASS_GOLD)
	stars_pill.add_child(_stars_lbl)

	var upg_btn := Button.new()
	upg_btn.text = "HQ ARMORY [U]"
	upg_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(upg_btn, 9, 12, 6, 12, UiThemeFactory.BRASS_GOLD, UiThemeFactory.BG_PANEL)
	upg_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_upgrades_modal.open_modal()
	)
	top_bar.add_child(upg_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS [S]"
	set_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(set_btn, 9, 12, 6, 12, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_PANEL)
	set_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_settings_modal.open_modal()
	)
	top_bar.add_child(set_btn)

	# --- MAIN TWO-COLUMN COMMAND BRIEF ---
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 22)
	vroot.add_child(body)

	# LEFT HERO CARD
	var left_panel := PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 1.08
	left_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.08, 0.11, 0.14, 0.92), UiThemeFactory.BORDER_STRONG, 14, 1, 20, 24, 20))
	body.add_child(left_panel)

	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 12)
	left_panel.add_child(lvb)

	var b_row := HBoxContainer.new()
	b_row.add_theme_constant_override("separation", 8)
	lvb.add_child(b_row)
	b_row.add_child(UiThemeFactory.make_badge("COMPANY OF HEROES STYLE MICRO-RTS", UiThemeFactory.ALLIED_BLUE, UiThemeFactory.TEXT_DARK, 10, 9, 3))
	b_row.add_child(UiThemeFactory.make_badge("RANDOMIZED MAPS", UiThemeFactory.BRASS_GOLD, UiThemeFactory.TEXT_DARK, 10, 9, 3))

	var title := Label.new()
	title.text = "MICRO WAR MAYHEM"
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	lvb.add_child(title)

	var sub := Label.new()
	sub.text = "Command asymmetric squads across randomized battlefields. Snap behind Tank Traps & Burnt-Out Tanks, occupy Buildings, deploy Machine Guns to pin enemies, and breach fortifications with AOE Grenadiers!"
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	lvb.add_child(sub)

	# Core 3+2 Unit Showcase Cards
	var unit_grid := VBoxContainer.new()
	unit_grid.add_theme_constant_override("separation", 6)
	lvb.add_child(unit_grid)

	_add_info_card(unit_grid, "[1] RIFLEMAN ($45)  •  CHEAP FRONTLINER", "Shoots slowly & inaccurately, but cheap to swarm flags, flank ridges & occupy houses.", UiThemeFactory.ALLIED_BLUE)
	_add_info_card(unit_grid, "[2] MG TEAM ($105)  •  STATIONARY SUPPRESSOR", "Must stop & deploy its tripod to fire! Rips tracer streams across a 72° arc & pins enemies.", UiThemeFactory.BRASS_GOLD)
	_add_info_card(unit_grid, "[3] GRENADIER ($95)  •  AOE EXPLOSIVES", "Lobs arcing frag grenades that ignore cover, wreck stationary MGs & breach buildings!", UiThemeFactory.BLAST_ORANGE)
	_add_info_card(unit_grid, "[4] SNIPER ($125) & [5] MEDIC ($80)", "Long-range anti-MG marksmen and field medics who heal nearby squads & fortify buildings.", UiThemeFactory.MEDIC_MINT)

	# Difficulty + Biome Selectors
	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 8)
	lvb.add_child(diff_row)

	_diff_btns.clear()
	for i in range(GameState.DIFFICULTIES.size()):
		var d: Dictionary = GameState.DIFFICULTIES[i]
		var b := Button.new()
		b.text = str(d["name"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		var ci: int = i
		b.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			GameState.set_difficulty(ci)
		)
		diff_row.add_child(b)
		_diff_btns.append(b)

	_diff_desc_lbl = Label.new()
	_diff_desc_lbl.add_theme_font_size_override("font_size", 11)
	_diff_desc_lbl.add_theme_color_override("font_color", UiThemeFactory.BRASS_GOLD)
	lvb.add_child(_diff_desc_lbl)

	var biome_row := HBoxContainer.new()
	biome_row.add_theme_constant_override("separation", 6)
	lvb.add_child(biome_row)
	var bl := Label.new()
	bl.text = "THEATER:"
	bl.add_theme_font_size_override("font_size", 10)
	bl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	biome_row.add_child(bl)

	var b_names: Array[String] = ["RANDOM", "NORMANDY", "CROSSROADS", "CANYON"]
	_biome_btns.clear()
	for i in range(b_names.size()):
		var bb := Button.new()
		bb.text = b_names[i]
		bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.focus_mode = Control.FOCUS_NONE
		var cb: int = i - 1
		bb.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			GameState.set_biome_choice(cb)
		)
		biome_row.add_child(bb)
		_biome_btns.append(bb)

	var sp_l := Control.new()
	sp_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lvb.add_child(sp_l)

	var play_btn := Button.new()
	play_btn.text = "DEPLOY TO RANDOM BATTLEFIELD  ▶  [ENTER]"
	play_btn.custom_minimum_size = Vector2(0.0, 50.0)
	play_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_primary_button(play_btn, 10, 18, 12, 16, UiThemeFactory.BRASS_GOLD, true)
	play_btn.pressed.connect(func() -> void:
		SfxPlayer.play_order_confirm()
		GameState.go_to_battle()
	)
	lvb.add_child(play_btn)

	# RIGHT COLUMN: Tactical Field Manual & Career Stats
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.88
	right_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.075, 0.10, 0.13, 0.90), UiThemeFactory.BORDER_SUBTLE, 14, 1, 18, 20, 18))
	body.add_child(right_panel)

	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 11)
	right_panel.add_child(rvb)

	var r_title := Label.new()
	r_title.text = "FIELD TACTICS & OBSTACLES"
	r_title.add_theme_font_size_override("font_size", 15)
	r_title.add_theme_color_override("font_color", UiThemeFactory.BRASS_GOLD)
	rvb.add_child(r_title)

	_add_info_card(rvb, "OCCUPYABLE BUILDINGS (FARMHOUSE / PILLBOX / RUIN)", "Right-click any empty or friendly building to garrison inside! Cutaway view shows troops firing from windows with -65% bullet damage & +22% range. Watch out for enemy Grenadiers!", UiThemeFactory.ALLIED_BLUE)
	_add_info_card(rvb, "TANK TRAPS & BURNT-OUT TANKS (DIRECTIONAL COVER)", "Hover near steel hedgehogs, sandbags, or smoking tank wrecks to preview Green/Yellow Cover Dots! Right-click to snap troops behind cover.", UiThemeFactory.COVER_GREEN)
	_add_info_card(rvb, "ROCKY MOUNTAINS (LINE-OF-SIGHT BLOCKERS)", "Craggy mountain ridges block bullets AND grenade arcs — use them to flank around Machine Gunner kill zones!", UiThemeFactory.TEXT_SECONDARY)
	_add_info_card(rvb, "VICTORY SECTORS & HQ ASSAULT", "Hold 2+ of 3 Capture Flags to drain Enemy Tickets to 0 — OR push straight through and destroy the Enemy HQ Bunker!", UiThemeFactory.AXIS_RED)

	var ctrl_panel := PanelContainer.new()
	ctrl_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_MID, UiThemeFactory.BORDER_SUBTLE, 9, 1, 0, 12, 9))
	rvb.add_child(ctrl_panel)

	var ctrl_lbl := Label.new()
	ctrl_lbl.text = "CONTROLS:\n• Left-Click / Drag Box: Select Troops (Double-Click = All of Class)\n• Right-Click: Move / Snap Cover / Occupy Building / Attack Target\n• [1]–[5]: Recruit Units  •  [Space]: Stop & Deploy MG  •  [F]: Attack-Move  •  [E]: Exit Building  •  [A]: Select All  •  [P]: Tactical Pause"
	ctrl_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctrl_lbl.add_theme_font_size_override("font_size", 11)
	ctrl_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	ctrl_panel.add_child(ctrl_lbl)

	var sp_r := Control.new()
	sp_r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rvb.add_child(sp_r)

	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 8)
	rvb.add_child(stats_row)
	_stat_wins = _add_stat_box(stats_row, "VICTORIES", "0", UiThemeFactory.BRASS_GOLD)
	_stat_ko = _add_stat_box(stats_row, "ENEMIES KO", "0", UiThemeFactory.AXIS_RED)
	_stat_bldg = _add_stat_box(stats_row, "GARRISONS", "0", UiThemeFactory.ALLIED_BLUE)
	_stat_gren = _add_stat_box(stats_row, "AOE HITS", "0", UiThemeFactory.BLAST_ORANGE)

	_upgrades_modal = UpgradesModal.new()
	add_child(_upgrades_modal)

	_settings_modal = SettingsModal.new()
	add_child(_settings_modal)


func _add_info_card(parent: VBoxContainer, head_txt: String, body_txt: String, accent: Color) -> void:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UiThemeFactory.make_accent_card(Color(0.11, 0.14, 0.18, 0.90), accent, UiThemeFactory.BORDER_SUBTLE, 8, 4, 10, 6))
	parent.add_child(pc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	pc.add_child(vb)

	var l1 := Label.new()
	l1.text = head_txt
	l1.add_theme_font_size_override("font_size", 11)
	l1.add_theme_color_override("font_color", accent)
	vb.add_child(l1)

	var l2 := Label.new()
	l2.text = body_txt
	l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l2.add_theme_font_size_override("font_size", 10)
	l2.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	vb.add_child(l2)


func _add_stat_box(parent: HBoxContainer, caption: String, init_val: String, col: Color) -> Label:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_MID, UiThemeFactory.BORDER_SUBTLE, 8, 1, 0, 6, 5))
	parent.add_child(pc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	pc.add_child(vb)

	var c_lbl := Label.new()
	c_lbl.text = caption
	c_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_lbl.add_theme_font_size_override("font_size", 9)
	c_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	vb.add_child(c_lbl)

	var v_lbl := Label.new()
	v_lbl.text = init_val
	v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v_lbl.add_theme_font_size_override("font_size", 15)
	v_lbl.add_theme_color_override("font_color", col)
	vb.add_child(v_lbl)
	return v_lbl


func _refresh() -> void:
	_rank_lbl.text = "RANK: %s" % GameState.get_rank_title()
	_stars_lbl.text = "★ %d STARS" % GameState.command_stars

	for i in range(_diff_btns.size()):
		var d: Dictionary = GameState.DIFFICULTIES[i]
		UiThemeFactory.style_pill_toggle(_diff_btns[i], GameState.difficulty == i, d["accent"] as Color, 11, 10, 5)
	for i in range(_biome_btns.size()):
		UiThemeFactory.style_pill_toggle(_biome_btns[i], GameState.biome_choice == (i - 1), UiThemeFactory.BRASS_GOLD, 10, 8, 4)

	var cur_d: Dictionary = GameState.get_difficulty_cfg()
	_diff_desc_lbl.text = "%s  •  Victory Reward: ★%d Command Stars" % [str(cur_d["subtitle"]), int(cur_d["star_reward"])]

	_stat_wins.text = str(GameState.battles_won)
	_stat_ko.text = str(GameState.total_enemies_ko)
	_stat_bldg.text = str(GameState.total_buildings_occupied)
	_stat_gren.text = str(GameState.total_grenade_hits)
