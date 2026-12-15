extends Control
## Entry scene for Manga Exchange.
## Showcases an animated Akihabara neon trading backdrop, rotating holographic Manga Cover
## Collector Slabs, live scrolling ticker tape, 3 Floor Difficulty Presets,
## Broker Rank & Career Telemetry, Cover Vault Gallery, Desk Upgrades, and Settings.

const LOGO_PATH := "res://assets/branding/PushOutGames Logo.png"
const BACKDROP_SHADER_PATH := "res://shaders/exchange_backdrop.gdshader"

var _bg_mat: ShaderMaterial
var _time_sec: float = 0.0
var _showcase_timer: float = 0.0
var _showcase_offset: int = 0

var _gallery_modal: CoverGalleryModal
var _upgrades_modal: UpgradesModal
var _settings_modal: SettingsModal

var _rank_lbl: Label
var _vault_lbl: Label
var _diff_btns: Array[Button] = []
var _diff_desc_lbl: Label
var _stat_worth: Label
var _stat_flip: Label
var _stat_series: Label
var _stat_briefs: Label

var _showcase_slabs: Array[MangaCoverSlab] = []
var _showcase_price_lbls: Array[Label] = []
var _showcase_title_lbls: Array[Label] = []
var _ticker_tape: TickerTape


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh_showcase()
	_refresh_stats()

	GameState.vault_changed.connect(func(_v: int, _p: int) -> void: _refresh_stats())
	GameState.settings_changed.connect(_refresh_stats)
	GameState.stats_changed.connect(_refresh_stats)
	GameState.upgrades_changed.connect(_refresh_stats)


func _unhandled_input(event: InputEvent) -> void:
	if _gallery_modal.visible or _upgrades_modal.visible or _settings_modal.visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		match k.keycode:
			KEY_ENTER, KEY_KP_ENTER:
				SfxPlayer.play_opening_bell()
				GameState.start_new_run()
				get_viewport().set_input_as_handled()
			KEY_G:
				SfxPlayer.play_ui_click()
				_gallery_modal.open_gallery()
				get_viewport().set_input_as_handled()
			KEY_U:
				SfxPlayer.play_ui_click()
				_upgrades_modal.open_modal()
				get_viewport().set_input_as_handled()
			KEY_S:
				SfxPlayer.play_ui_click()
				_settings_modal.open_modal()
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time_sec += delta
	if _bg_mat != null:
		_bg_mat.set_shader_parameter("time_sec", _time_sec)
		_bg_mat.set_shader_parameter("bull_mood", 0.35 + 0.25 * sin(_time_sec * 0.65))
		_bg_mat.set_shader_parameter("hype_glow", 0.25 + 0.20 * sin(_time_sec * 1.1))
		_bg_mat.set_shader_parameter("panic_pulse", 0.0)

	_showcase_timer += delta
	if _showcase_timer >= 4.2:
		_showcase_timer = 0.0
		_showcase_offset = (_showcase_offset + 1) % MangaCatalog.SERIES.size()
		_refresh_showcase()


func _build_ui() -> void:
	# 1) Custom GL Compatibility Akihabara Trading Floor Shader Backdrop
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = UiThemeFactory.BG_VOID
	if ResourceLoader.exists(BACKDROP_SHADER_PATH):
		var sh: Shader = ResourceLoader.load(BACKDROP_SHADER_PATH) as Shader
		if sh != null:
			_bg_mat = ShaderMaterial.new()
			_bg_mat.shader = sh
			bg.material = _bg_mat
	add_child(bg)

	# 2) Outer VBox with bottom LED Ticker Tape
	var outer := VBoxContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("separation", 0)
	add_child(outer)

	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 18)
	outer.add_child(margin)

	var vroot := VBoxContainer.new()
	vroot.add_theme_constant_override("separation", 18)
	margin.add_child(vroot)

	# --- TOP BAR ---
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	vroot.add_child(top_bar)

	var brand_pill := PanelContainer.new()
	brand_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.08, 0.11, 0.18, 0.94), UiThemeFactory.BORDER_SUBTLE, 12, 1, 8, 12, 6))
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
	studio_lbl.text = "PUSH OUT GAMES  •  TOKYO MANGA EXCHANGE (TMX)"
	studio_lbl.add_theme_font_size_override("font_size", 11)
	studio_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	bhb.add_child(studio_lbl)

	var top_sp := Control.new()
	top_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(top_sp)

	var rank_pill := PanelContainer.new()
	rank_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.11, 0.14, 0.23, 0.92), UiThemeFactory.ACCENT_GOLD, 10, 1, 6, 12, 6))
	top_bar.add_child(rank_pill)
	_rank_lbl = Label.new()
	_rank_lbl.text = "RANK: MANGA BROWSER"
	_rank_lbl.add_theme_font_size_override("font_size", 12)
	_rank_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	rank_pill.add_child(_rank_lbl)

	var vault_pill := PanelContainer.new()
	vault_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#0F241C"), UiThemeFactory.ACCENT_BULL, 10, 1, 6, 12, 6))
	top_bar.add_child(vault_pill)
	_vault_lbl = Label.new()
	_vault_lbl.text = "VAULT: $0"
	_vault_lbl.add_theme_font_size_override("font_size", 12)
	_vault_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_BULL)
	vault_pill.add_child(_vault_lbl)

	var gal_btn := Button.new()
	gal_btn.text = "COVERS [G]"
	gal_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(gal_btn, 10, 12, 6, 12, UiThemeFactory.ACCENT_MAGENTA, UiThemeFactory.BG_PANEL)
	gal_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_gallery_modal.open_gallery()
	)
	top_bar.add_child(gal_btn)

	var upg_btn := Button.new()
	upg_btn.text = "UPGRADES [U]"
	upg_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(upg_btn, 10, 12, 6, 12, UiThemeFactory.ACCENT_GOLD, UiThemeFactory.BG_PANEL)
	upg_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_upgrades_modal.open_modal()
	)
	top_bar.add_child(upg_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS [S]"
	set_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(set_btn, 10, 12, 6, 12, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_PANEL)
	set_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_settings_modal.open_modal()
	)
	top_bar.add_child(set_btn)

	# --- MAIN HERO TWO-COLUMN SPLIT ---
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 24)
	vroot.add_child(body)

	# LEFT HERO COLUMN: Title + How to Play + Difficulty + PLAY CTA + Career Stats
	var left_panel := PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 1.08
	left_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.08, 0.11, 0.19, 0.92), UiThemeFactory.BORDER_STRONG, 18, 1, 20, 24, 20))
	body.add_child(left_panel)

	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 13)
	left_panel.add_child(lvb)

	var badge_row := HBoxContainer.new()
	badge_row.add_theme_constant_override("separation", 8)
	lvb.add_child(badge_row)
	badge_row.add_child(UiThemeFactory.make_badge("LIVE SIMULATED EXCHANGE", UiThemeFactory.ACCENT_MAGENTA, Color("#FFFFFF"), 10, 9, 3))
	badge_row.add_child(UiThemeFactory.make_badge("10 COLLECTIBLE MANGA COVERS", UiThemeFactory.ACCENT_CYAN, UiThemeFactory.TEXT_DARK, 10, 9, 3))

	var hero_title := Label.new()
	hero_title.text = "MANGA EXCHANGE"
	hero_title.add_theme_font_size_override("font_size", 46)
	hero_title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	lvb.add_child(hero_title)

	var hero_sub := Label.new()
	hero_sub.text = "Buy undervalued manga issues before insider hype hits, ride explosive rarity spikes, and liquidate before the Closing Bell runs out!"
	hero_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_sub.add_theme_font_size_override("font_size", 14)
	hero_sub.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	lvb.add_child(hero_sub)

	# 3-step visual rules strip
	var rules_grid := VBoxContainer.new()
	rules_grid.add_theme_constant_override("separation", 7)
	lvb.add_child(rules_grid)

	_add_rule_card(rules_grid, "ISSUE & RARITY PRICING", "Vol. 1 Debuts, 1st-Print Foils & Mythic Grails command huge multipliers and wilder swings.", UiThemeFactory.ACCENT_GOLD)
	_add_rule_card(rules_grid, "ADVANCE HYPE BRIEFS", "Insider news arrives 15–30s in advance! Snag cheap copies BEFORE the countdown hits 0s.", UiThemeFactory.ACCENT_CYAN)
	_add_rule_card(rules_grid, "BEAT THE EXCHANGE CLOCK", "Time is tight! Use hotkeys [1–8], [Q] Buy, [E] Sell, [A] All-In, [D] Dump to smash your Day Goal.", UiThemeFactory.ACCENT_BULL)

	# Difficulty Preset Row
	var diff_hdr := Label.new()
	diff_hdr.text = "SELECT TRADING FLOOR SPEED:"
	diff_hdr.add_theme_font_size_override("font_size", 11)
	diff_hdr.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	lvb.add_child(diff_hdr)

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
		var captured_i: int = i
		b.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			GameState.set_difficulty(captured_i)
		)
		diff_row.add_child(b)
		_diff_btns.append(b)

	_diff_desc_lbl = Label.new()
	_diff_desc_lbl.text = ""
	_diff_desc_lbl.add_theme_font_size_override("font_size", 12)
	_diff_desc_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	lvb.add_child(_diff_desc_lbl)

	var sp_mid := Control.new()
	sp_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lvb.add_child(sp_mid)

	# Main Play Button
	var play_btn := Button.new()
	play_btn.text = "RING OPENING BELL  •  START TRADING  [ENTER]"
	play_btn.custom_minimum_size = Vector2(0.0, 52.0)
	play_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_primary_button(play_btn, 12, 20, 12, 16, UiThemeFactory.ACCENT_BULL, true)
	play_btn.pressed.connect(func() -> void:
		SfxPlayer.play_opening_bell()
		GameState.start_new_run()
	)
	lvb.add_child(play_btn)

	# Career Telemetry Strip
	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 8)
	lvb.add_child(stats_row)
	_stat_worth = _add_stat_box(stats_row, "BEST DAY", "$0", UiThemeFactory.ACCENT_BULL)
	_stat_flip = _add_stat_box(stats_row, "TOP FLIP", "$0", UiThemeFactory.ACCENT_GOLD)
	_stat_series = _add_stat_box(stats_row, "COVERS TRADED", "0/10", UiThemeFactory.ACCENT_MAGENTA)
	_stat_briefs = _add_stat_box(stats_row, "HYPE PLAYS", "0", UiThemeFactory.ACCENT_CYAN)

	# RIGHT HERO COLUMN: Live Rotating Holographic Manga Cover Showcase!
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.96
	right_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.07, 0.10, 0.17, 0.90), UiThemeFactory.ACCENT_CYAN.lerp(UiThemeFactory.BORDER_STRONG, 0.5), 18, 1, 20, 18, 16))
	body.add_child(right_panel)

	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 10)
	right_panel.add_child(rvb)

	var r_head := HBoxContainer.new()
	rvb.add_child(r_head)

	var r_title := Label.new()
	r_title.text = "FEATURED FLOOR LISTINGS"
	r_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_title.add_theme_font_size_override("font_size", 14)
	r_title.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	r_head.add_child(r_title)

	var browse_btn := Button.new()
	browse_btn.text = "VIEW ALL 10 COVERS →"
	browse_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(browse_btn, 8, 10, 4, 11, UiThemeFactory.ACCENT_MAGENTA, UiThemeFactory.BG_CARD)
	browse_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_gallery_modal.open_gallery()
	)
	r_head.add_child(browse_btn)

	# Featured Big Center Slab + 2 Side Preview Slabs
	var showcase_row := HBoxContainer.new()
	showcase_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	showcase_row.add_theme_constant_override("separation", 12)
	rvb.add_child(showcase_row)

	_showcase_slabs.clear()
	_showcase_price_lbls.clear()
	_showcase_title_lbls.clear()

	for slot in range(3):
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 6)
		showcase_row.add_child(col)

		var slab := MangaCoverSlab.new(true)
		slab.size_flags_vertical = Control.SIZE_EXPAND_FILL
		slab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var captured_slot: int = slot
		slab.cover_clicked.connect(func() -> void:
			SfxPlayer.play_ui_click()
			var s_idx: int = (_showcase_offset + captured_slot) % MangaCatalog.SERIES.size()
			var s_def: Dictionary = MangaCatalog.SERIES[s_idx]
			var r_id: int = [4, 5, 3][captured_slot]
			var iss: String = ["Vol. 1", "FINAL VOL.", "Vol. 0"][captured_slot]
			_gallery_modal.open_inspect(s_def["id"], iss, r_id, "9.8 MINT")
		)
		col.add_child(slab)
		_showcase_slabs.append(slab)

		var t_lbl := Label.new()
		t_lbl.text = "KATANA RAMEN"
		t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t_lbl.clip_text = true
		t_lbl.add_theme_font_size_override("font_size", 11)
		t_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		col.add_child(t_lbl)
		_showcase_title_lbls.append(t_lbl)

		var p_lbl := Label.new()
		p_lbl.text = "$184.00 ▲+28%"
		p_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p_lbl.add_theme_font_size_override("font_size", 11)
		p_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_BULL)
		col.add_child(p_lbl)
		_showcase_price_lbls.append(p_lbl)

	# Bottom tip inside showcase panel
	var tip_panel := PanelContainer.new()
	tip_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_accent_card(UiThemeFactory.BG_MID, UiThemeFactory.ACCENT_MAGENTA, UiThemeFactory.BORDER_SUBTLE, 10, 4, 12, 8))
	rvb.add_child(tip_panel)

	var tip_lbl := Label.new()
	tip_lbl.text = "PRO TIP: Click any holographic cover above to inspect full art, or jump straight onto the floor. Watch the Advance Hype Wire on the right — buying before the countdown hits 0s is how billionaires are made!"
	tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_lbl.add_theme_font_size_override("font_size", 11)
	tip_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	tip_panel.add_child(tip_lbl)

	# --- BOTTOM LIVE LED TICKER TAPE ---
	_ticker_tape = TickerTape.new()
	outer.add_child(_ticker_tape)
	var demo_seg: Array[Dictionary] = [
		{"text": "  ★ TOKYO MANGA EXCHANGE OPEN — 10 COLLECTIBLE FAKE MANGA SERIES  •", "color": UiThemeFactory.ACCENT_GOLD},
		{"text": "  KNTR [Vol. 1 FOIL] $168.50 ▲+31.4%  •", "color": UiThemeFactory.ACCENT_BULL},
		{"text": "  DRGN [FINAL GRAIL] $542.00 ▲+58.2%  •", "color": UiThemeFactory.ACCENT_MAGENTA},
		{"text": "  ⚡ ADVANCE BRIEF: MECHA SHIBA 9000 ANIME MOVIE LEAKED!  •", "color": UiThemeFactory.ACCENT_CYAN},
		{"text": "  SLCE [Vol. 0 RARE] $84.50 ▲+19.1%  •", "color": UiThemeFactory.ACCENT_BULL},
		{"text": "  DRFT [Vol. 3 REPRINT] $29.00 ▼-11.5%  •", "color": UiThemeFactory.ACCENT_BEAR},
		{"text": "  ABYS [Vol. 12 UR] $192.00 ▲+24.6%  •", "color": UiThemeFactory.ACCENT_BULL},
	]
	_ticker_tape.set_demo_items(demo_seg)

	# --- MODALS ---
	_gallery_modal = CoverGalleryModal.new()
	add_child(_gallery_modal)

	_upgrades_modal = UpgradesModal.new()
	add_child(_upgrades_modal)

	_settings_modal = SettingsModal.new()
	add_child(_settings_modal)


func _add_rule_card(parent: VBoxContainer, head_txt: String, body_txt: String, accent: Color) -> void:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UiThemeFactory.make_accent_card(Color(0.10, 0.14, 0.24, 0.90), accent, UiThemeFactory.BORDER_SUBTLE, 9, 4, 11, 7))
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
	l2.add_theme_font_size_override("font_size", 11)
	l2.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	vb.add_child(l2)


func _add_stat_box(parent: HBoxContainer, caption: String, val_txt: String, col: Color) -> Label:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_MID, UiThemeFactory.BORDER_SUBTLE, 9, 1, 0, 8, 6))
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
	v_lbl.text = val_txt
	v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v_lbl.add_theme_font_size_override("font_size", 14)
	v_lbl.add_theme_color_override("font_color", col)
	vb.add_child(v_lbl)
	return v_lbl


func _refresh_showcase() -> void:
	var preview_rarities: Array[int] = [4, 5, 3]
	var preview_issues: Array[String] = ["Vol. 1", "FINAL VOL.", "Vol. 0"]
	var preview_grades: Array[String] = ["9.8 MINT", "10.0 PRISTINE", "9.6 NM+"]
	var preview_deltas: Array[float] = [28.4, 54.2, 19.7]

	for slot in range(3):
		var s_idx: int = (_showcase_offset + slot) % MangaCatalog.SERIES.size()
		var s: Dictionary = MangaCatalog.SERIES[s_idx]
		var r_id: int = preview_rarities[slot]
		var r: Dictionary = MangaCatalog.get_rarity(r_id)
		var est: float = float(s["base_price"]) * float(r["mult"]) * 1.45

		_showcase_slabs[slot].set_manga(s["id"], preview_issues[slot], r_id, preview_grades[slot])
		_showcase_title_lbls[slot].text = str(s["title"])
		_showcase_price_lbls[slot].text = "%s  ▲+%.1f%%" % [NumberFormatter.cash_precise(est), preview_deltas[slot]]


func _refresh_stats() -> void:
	_rank_lbl.text = "RANK: %s" % GameState.get_rank_title()
	_vault_lbl.text = "VAULT: %s" % NumberFormatter.cash(float(GameState.vault_cash))

	for i in range(_diff_btns.size()):
		var d: Dictionary = GameState.DIFFICULTIES[i]
		UiThemeFactory.style_pill_toggle(_diff_btns[i], GameState.difficulty == i, d["accent"] as Color, 12, 10, 6)

	var cur_d: Dictionary = GameState.get_difficulty_cfg()
	_diff_desc_lbl.text = "%s  •  Start Capital: %s  •  Session: %ds" % [
		str(cur_d["subtitle"]),
		NumberFormatter.cash(GameState.get_starting_run_cash()),
		int(round(GameState.get_day_duration())),
	]

	_stat_worth.text = NumberFormatter.cash(float(GameState.best_day_net_worth))
	_stat_flip.text = NumberFormatter.signed_cash(float(GameState.best_single_flip))
	_stat_series.text = "%d / %d" % [GameState.get_discovered_series_count(), MangaCatalog.SERIES.size()]
	_stat_briefs.text = str(GameState.total_briefs_caught)
