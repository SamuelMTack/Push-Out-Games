extends Node2D

## Master Controller for "Rat Apotheosis":
## Seamlessly shifts perspectives between Top-Down Real-Time Rat Swarm Foraging
## and the Side-View 2D Roguelike Card Battler where Swarm Size & Diet build your HP and Deck!

enum State { TITLE, FORAGE, BOSS_INTRO, BOSS_BATTLE, RELIC_DRAFT, VICTORY, DEFEAT }

var state: State = State.TITLE

# Backdrop shader
var _bg_layer: CanvasLayer
var _bg_rect: ColorRect
var _bg_mat: ShaderMaterial

# Two Distinct Gameplay Perspectives!
var _forage: ForageArena
var _ui_layer: CanvasLayer
var _boss_battle: BossBattle

# UI Screens & Overlays
var _forage_hud: Control
var _lvl_lbl: Label
var _swarm_lbl: Label
var _hp_preview_lbl: Label
var _tier_lbl: Label
var _diet_lbl: Label
var _swarm_bar: ProgressBar
var _challenge_btn: Button
var _mute_btn: Button

var _title_screen: Control
var _deck_modal: Control
var _deck_grid: GridContainer
var _deck_hdr_lbl: Label

var _transition_modal: Control
var _trans_box: VBoxContainer

var _relic_modal: Control
var _relic_row: HBoxContainer

var _end_modal: Control
var _end_box: VBoxContainer


func _ready() -> void:
	_build_layers()
	_apply_level_shader(0, false)
	_set_state(State.TITLE)


func _make_style(bg: Color, border: Color, rad: int = 10, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _style_btn(btn: Button, bg: Color, border: Color) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", _make_style(bg, border, 10, 2))
	btn.add_theme_stylebox_override("hover", _make_style(bg.lightened(0.16), border.lightened(0.15), 10, 2))
	btn.add_theme_stylebox_override("pressed", _make_style(bg.darkened(0.14), Color(1.0, 0.90, 0.30), 10, 2))
	btn.add_theme_stylebox_override("disabled", _make_style(Color(0.12, 0.10, 0.18, 0.72), Color(0.30, 0.28, 0.38), 10, 1))
	btn.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))


func _build_layers() -> void:
	# 1. Atmospheric Shader Backdrop (switches seamlessly between Top-Down Stone & Side-View Boss Stage!)
	_bg_layer = CanvasLayer.new()
	_bg_layer.layer = -10
	add_child(_bg_layer)

	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sh: Shader = load("res://shaders/gothic_arena.gdshader")
	if sh:
		_bg_mat = ShaderMaterial.new()
		_bg_mat.shader = sh
		_bg_rect.material = _bg_mat
	else:
		_bg_rect.color = Color(0.08, 0.06, 0.11)
	_bg_layer.add_child(_bg_rect)

	# 2. Top-Down Rat Swarm Foraging Arena (World Layer)
	_forage = ForageArena.new()
	_forage.visible = false
	_forage.swarm_updated.connect(_refresh_forage_hud)
	_forage.boss_portal_entered.connect(_open_boss_intro)
	add_child(_forage)

	# 3. UI & Side-View Boss Battler CanvasLayer
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 10
	add_child(_ui_layer)

	# Order from back to front: BossBattle -> ForageHUD -> Title -> Modals!
	_boss_battle = BossBattle.new()
	_boss_battle.battle_won.connect(_on_boss_won)
	_boss_battle.battle_lost.connect(_on_boss_lost)
	_ui_layer.add_child(_boss_battle)

	_build_forage_hud()
	_build_title_screen()
	_build_deck_modal()
	_build_transition_modal()
	_build_relic_modal()
	_build_end_modal()


func _build_forage_hud() -> void:
	_forage_hud = Control.new()
	_forage_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_forage_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_forage_hud.visible = false
	_ui_layer.add_child(_forage_hud)

	var bar := PanelContainer.new()
	bar.anchor_left = 0.0
	bar.anchor_right = 1.0
	bar.anchor_top = 0.0
	bar.anchor_bottom = 0.0
	bar.offset_left = 14
	bar.offset_right = -14
	bar.offset_top = 8
	bar.offset_bottom = 84
	bar.add_theme_stylebox_override("panel", _make_style(Color(0.07, 0.05, 0.14, 0.92), Color(1.0, 0.80, 0.26, 0.80), 12, 2))
	_forage_hud.add_child(bar)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	bar.add_child(hb)

	# Left: Level + Swarm Counter + Progress Bar
	var l_col := VBoxContainer.new()
	l_col.custom_minimum_size = Vector2(290, 0)
	l_col.add_theme_constant_override("separation", 4)
	hb.add_child(l_col)

	var l_top := HBoxContainer.new()
	l_col.add_child(l_top)

	_lvl_lbl = Label.new()
	_lvl_lbl.text = "STAGE I: CELLAR UNDERWORLD"
	_lvl_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lvl_lbl.add_theme_font_size_override("font_size", 12)
	_lvl_lbl.add_theme_color_override("font_color", Color(0.95, 0.84, 0.45))
	l_top.add_child(_lvl_lbl)

	_swarm_lbl = Label.new()
	_swarm_lbl.text = "SWARM: 1 / 10"
	_swarm_lbl.add_theme_font_size_override("font_size", 15)
	_swarm_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.30))
	l_top.add_child(_swarm_lbl)

	_swarm_bar = ProgressBar.new()
	_swarm_bar.min_value = 0.0
	_swarm_bar.max_value = 100.0
	_swarm_bar.show_percentage = false
	_swarm_bar.custom_minimum_size = Vector2(0, 14)
	var sbg := StyleBoxFlat.new()
	sbg.bg_color = Color(0.12, 0.08, 0.20)
	sbg.set_corner_radius_all(5)
	var sfg := StyleBoxFlat.new()
	sfg.bg_color = Color(1.0, 0.82, 0.22)
	sfg.set_corner_radius_all(5)
	_swarm_bar.add_theme_stylebox_override("background", sbg)
	_swarm_bar.add_theme_stylebox_override("fill", sfg)
	l_col.add_child(_swarm_bar)

	# Center: Live Boss Battle Power Preview (HP + Deck Tier + Diet Cards!)
	var m_col := VBoxContainer.new()
	m_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_col.alignment = BoxContainer.ALIGNMENT_CENTER
	m_col.add_theme_constant_override("separation", 3)
	hb.add_child(m_col)

	var m_top := HBoxContainer.new()
	m_top.add_theme_constant_override("separation", 14)
	m_col.add_child(m_top)

	_hp_preview_lbl = Label.new()
	_hp_preview_lbl.text = "BOSS DUEL HP: 19  |  3 ENERGY"
	_hp_preview_lbl.add_theme_font_size_override("font_size", 14)
	_hp_preview_lbl.add_theme_color_override("font_color", Color(0.40, 1.0, 0.62))
	m_top.add_child(_hp_preview_lbl)

	_tier_lbl = Label.new()
	_tier_lbl.text = "TIER I: CELLAR BAND"
	_tier_lbl.add_theme_font_size_override("font_size", 13)
	_tier_lbl.add_theme_color_override("font_color", Color(0.40, 0.94, 1.0))
	m_top.add_child(_tier_lbl)

	_diet_lbl = Label.new()
	_diet_lbl.text = "Guide cursor to eat food & grow swarm! Specialty foods add rare Boss Cards!"
	_diet_lbl.add_theme_font_size_override("font_size", 11)
	_diet_lbl.add_theme_color_override("font_color", Color(0.82, 0.84, 0.94))
	m_col.add_child(_diet_lbl)

	# Right: Deck Preview + Challenge Boss + Audio
	var deck_btn := Button.new()
	deck_btn.text = "VIEW DECK"
	deck_btn.custom_minimum_size = Vector2(108, 42)
	_style_btn(deck_btn, Color(0.18, 0.24, 0.46), Color(0.38, 0.92, 1.0))
	deck_btn.pressed.connect(func() -> void:
		AudioEngine.play("click")
		_open_deck_preview()
	)
	hb.add_child(deck_btn)

	_challenge_btn = Button.new()
	_challenge_btn.text = "BOSS SEALED"
	_challenge_btn.custom_minimum_size = Vector2(174, 42)
	_challenge_btn.disabled = true
	_style_btn(_challenge_btn, Color(0.66, 0.16, 0.36), Color(1.0, 0.88, 0.28))
	_challenge_btn.pressed.connect(func() -> void:
		AudioEngine.play("boss_gong", 1.0, -3.0)
		_open_boss_intro()
	)
	hb.add_child(_challenge_btn)

	_mute_btn = Button.new()
	_mute_btn.text = "SFX"
	_mute_btn.custom_minimum_size = Vector2(58, 42)
	_style_btn(_mute_btn, Color(0.16, 0.10, 0.26), Color(0.65, 0.68, 0.88))
	_mute_btn.pressed.connect(func() -> void:
		AudioEngine.set_muted(not AudioEngine.muted)
		_mute_btn.text = "MUTE" if AudioEngine.muted else "SFX"
	)
	hb.add_child(_mute_btn)


func _build_title_screen() -> void:
	_title_screen = Control.new()
	_title_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_layer.add_child(_title_screen)

	# Widescreen Custom Key Art Background!
	var art := TextureRect.new()
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://assets/art/apotheosis_keyart.png"):
		art.texture = load("res://assets/art/apotheosis_keyart.png")
	_title_screen.add_child(art)

	# Dark atmospheric readability scrim
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.05, 0.03, 0.09, 0.62)
	_title_screen.add_child(scrim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_screen.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(740, 490)
	card.add_theme_stylebox_override("panel", _make_style(Color(0.07, 0.04, 0.14, 0.90), Color(1.0, 0.84, 0.26), 18, 3))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var top_hb := HBoxContainer.new()
	top_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.add_theme_constant_override("separation", 18)
	vb.add_child(top_hb)

	var icon_r := TextureRect.new()
	icon_r.custom_minimum_size = Vector2(114, 114)
	icon_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists("res://assets/branding/ra_icon.png"):
		icon_r.texture = load("res://assets/branding/ra_icon.png")
	top_hb.add_child(icon_r)

	var t_vb := VBoxContainer.new()
	t_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.add_child(t_vb)

	var title := Label.new()
	title.text = "RAT APOTHEOSIS"
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.28))
	t_vb.add_child(title)

	var sub := Label.new()
	sub.text = "From Humble Cellar Vermin to Divine Rodent Pantheon"
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color(0.95, 0.80, 0.98))
	t_vb.add_child(sub)

	var how := Label.new()
	how.text = "PHASE 1 (TOP-DOWN SWARM FORAGING):\n  Move your cursor to lead your rat, devour 6 kinds of food, dodge traps, and grow a writhing Rat Swarm!\n\nPHASE 2 (SIDE-VIEW ROGUELIKE CARD BATTLER):\n  Enter the Boss Gate to shift perspectives! Your Swarm Size directly sets your MAX HP and unlocks Tier I-IV Cards (including RAT APOTHEOSIS!), while specialty foods inject Venom, Fury, Oracle & Halo cards into your deck!\n  Vanquish 4 escalating Bosses & draft permanent Relics to achieve RAT APOTHEOSIS!"
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how.add_theme_font_size_override("font_size", 14)
	how.add_theme_color_override("font_color", Color(0.90, 0.92, 0.98))
	vb.add_child(how)

	var play_btn := Button.new()
	play_btn.text = "BEGIN THE RAT APOTHEOSIS"
	play_btn.custom_minimum_size = Vector2(360, 56)
	play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_btn.add_theme_font_size_override("font_size", 20)
	_style_btn(play_btn, Color(0.68, 0.18, 0.34), Color(1.0, 0.88, 0.28))
	play_btn.pressed.connect(func() -> void:
		AudioEngine.play("apotheosis", 1.1, -4.0)
		RatData.start_new_run()
		_start_forage_stage()
	)
	vb.add_child(play_btn)


func _build_deck_modal() -> void:
	_deck_modal = Control.new()
	_deck_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_deck_modal.visible = false
	_ui_layer.add_child(_deck_modal)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.08, 0.86)
	_deck_modal.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_deck_modal.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(920, 560)
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.07, 0.05, 0.16, 0.98), Color(0.36, 0.92, 1.0), 16, 3))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)

	_deck_hdr_lbl = Label.new()
	_deck_hdr_lbl.text = "YOUR SWARM-BUILT BOSS DECK"
	_deck_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deck_hdr_lbl.add_theme_font_size_override("font_size", 22)
	_deck_hdr_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
	hdr.add_child(_deck_hdr_lbl)

	var close_b := Button.new()
	close_b.text = "BACK TO FORAGING"
	close_b.custom_minimum_size = Vector2(168, 38)
	_style_btn(close_b, Color(0.24, 0.12, 0.34), Color(1.0, 0.44, 0.64))
	close_b.pressed.connect(func() -> void:
		AudioEngine.play("click")
		_deck_modal.visible = false
		_forage.active = true
	)
	hdr.add_child(close_b)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	_deck_grid = GridContainer.new()
	_deck_grid.columns = 4
	_deck_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deck_grid.add_theme_constant_override("h_separation", 10)
	_deck_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_deck_grid)


func _open_deck_preview() -> void:
	_forage.active = false
	for ch in _deck_grid.get_children():
		ch.queue_free()

	var deck := RatData.build_swarm_deck()
	var tier := RatData.get_swarm_tier()
	_deck_hdr_lbl.text = "%s (%d Rats -> %d HP, %d Cards)" % [str(tier["title"]), RatData.swarm_size, RatData.compute_boss_max_hp(), deck.size()]

	for card in deck:
		var cp := PanelContainer.new()
		cp.custom_minimum_size = Vector2(204, 128)
		cp.add_theme_stylebox_override("panel", _make_style(Color(0.11, 0.08, 0.22), card["color"], 10, 2))
		_deck_grid.add_child(cp)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 4)
		cp.add_child(cv)

		var top := Label.new()
		top.text = "[%d E] %s" % [int(card["cost"]), str(card["name"])]
		top.add_theme_font_size_override("font_size", 14)
		top.add_theme_color_override("font_color", card["color"])
		cv.add_child(top)

		var desc := Label.new()
		desc.text = RatData.format_card_desc(card, 0, RatData.swarm_size)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 12)
		desc.add_theme_color_override("font_color", Color(0.90, 0.92, 0.98))
		cv.add_child(desc)

	_deck_modal.visible = true


func _build_transition_modal() -> void:
	_transition_modal = Control.new()
	_transition_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_transition_modal.visible = false
	_ui_layer.add_child(_transition_modal)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.02, 0.09, 0.88)
	_transition_modal.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_transition_modal.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 400)
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.04, 0.18, 0.98), Color(1.0, 0.84, 0.26), 16, 3))
	center.add_child(panel)

	_trans_box = VBoxContainer.new()
	_trans_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_trans_box.add_theme_constant_override("separation", 12)
	panel.add_child(_trans_box)


func _build_relic_modal() -> void:
	_relic_modal = Control.new()
	_relic_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_relic_modal.visible = false
	_ui_layer.add_child(_relic_modal)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.08, 0.88)
	_relic_modal.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_relic_modal.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(880, 420)
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.05, 0.18, 0.98), Color(1.0, 0.88, 0.28), 16, 3))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = "BOSS VANQUISHED! CHOOSE A SACRED RAT RELIC"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 26)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.90, 0.28))
	vb.add_child(hdr)

	var sub := Label.new()
	sub.text = "Your surviving swarm advances to the next arena carrying this permanent blessing!"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.45, 0.96, 1.0))
	vb.add_child(sub)

	_relic_row = HBoxContainer.new()
	_relic_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_relic_row.add_theme_constant_override("separation", 16)
	vb.add_child(_relic_row)


func _build_end_modal() -> void:
	_end_modal = Control.new()
	_end_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_modal.visible = false
	_ui_layer.add_child(_end_modal)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.08, 0.90)
	_end_modal.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_modal.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(700, 440)
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.04, 0.16, 0.98), Color(1.0, 0.88, 0.28), 18, 3))
	center.add_child(panel)

	_end_box = VBoxContainer.new()
	_end_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_box.add_theme_constant_override("separation", 14)
	panel.add_child(_end_box)


func _apply_level_shader(level_idx: int, is_battle: bool) -> void:
	if _bg_mat == null:
		return
	var lvl: Dictionary = RatData.get_level(level_idx)
	_bg_mat.set_shader_parameter("col_dark", lvl["col_dark"])
	_bg_mat.set_shader_parameter("col_mid", lvl["col_mid"])
	_bg_mat.set_shader_parameter("col_glow", lvl["col_glow"])
	_bg_mat.set_shader_parameter("battle_mode", 1.0 if is_battle else 0.0)
	_bg_mat.set_shader_parameter("apotheosis_glow", clampf(float(RatData.swarm_size) / 50.0, 0.15, 1.0))


func _set_state(new_state: State) -> void:
	state = new_state
	_title_screen.visible = (state == State.TITLE)
	_forage_hud.visible = (state == State.FORAGE)
	_deck_modal.visible = false
	_transition_modal.visible = (state == State.BOSS_INTRO)
	_relic_modal.visible = (state == State.RELIC_DRAFT)
	_end_modal.visible = (state == State.VICTORY or state == State.DEFEAT)


func _start_forage_stage() -> void:
	_boss_battle.stop_battle()
	_apply_level_shader(RatData.current_level, false)
	AudioEngine.set_music_mode(false)
	_set_state(State.FORAGE)
	_forage.start_level(RatData.current_level)
	_refresh_forage_hud()


func _refresh_forage_hud() -> void:
	var lvl: Dictionary = RatData.get_level()
	var min_sw: int = int(lvl["min_swarm"])
	var ready: bool = RatData.swarm_size >= min_sw
	var tier: Dictionary = RatData.get_swarm_tier()
	var deck_size: int = RatData.build_swarm_deck().size()

	_lvl_lbl.text = str(lvl["name"]).to_upper()
	_swarm_lbl.text = "SWARM: %d / %d%s" % [RatData.swarm_size, min_sw, " (READY!)" if ready else ""]
	_swarm_bar.value = clampf((float(RatData.swarm_size) / float(maxi(min_sw, 1))) * 100.0, 0.0, 100.0)

	_hp_preview_lbl.text = "BOSS DUEL HP: %d  |  %d ENERGY  |  %d CARDS" % [
		RatData.compute_boss_max_hp(),
		RatData.compute_base_energy(),
		deck_size,
	]
	_tier_lbl.text = str(tier["title"])
	_tier_lbl.add_theme_color_override("font_color", tier["color"])

	var d := RatData.diet_counts
	_diet_lbl.text = "Special Rats: Plague %d  |  Fury %d  |  Oracle %d  |  Crown %d   (Keep eating past %d for higher HP & Tier IV cards!)" % [
		int(d["plague"]), int(d["fury"]), int(d["oracle"]), int(d["crown"]), min_sw,
	]

	_challenge_btn.disabled = not ready
	_challenge_btn.text = "CHALLENGE BOSS!" if ready else ("NEED %d RATS" % min_sw)
	_apply_level_shader(RatData.current_level, false)


func _open_boss_intro() -> void:
	_forage.stop_foraging()
	_apply_level_shader(RatData.current_level, true)
	AudioEngine.set_music_mode(true)
	_set_state(State.BOSS_INTRO)

	for ch in _trans_box.get_children():
		ch.queue_free()

	var lvl: Dictionary = RatData.get_level()
	var tier: Dictionary = RatData.get_swarm_tier()
	var deck := RatData.build_swarm_deck()

	var k := Label.new()
	k.text = "PERSPECTIVE SHIFT  —  SIDE-VIEW ROGUELIKE BOSS DUEL"
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	k.add_theme_font_size_override("font_size", 13)
	k.add_theme_color_override("font_color", Color(0.42, 0.96, 1.0))
	_trans_box.add_child(k)

	var bn := Label.new()
	bn.text = str(lvl["boss_name"])
	bn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bn.add_theme_font_size_override("font_size", 36)
	bn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
	_trans_box.add_child(bn)

	var bt := Label.new()
	bt.text = "%s  (%d Boss HP)" % [str(lvl["boss_title"]), int(lvl["boss_hp"])]
	bt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bt.add_theme_font_size_override("font_size", 16)
	bt.add_theme_color_override("font_color", Color(1.0, 0.44, 0.50))
	_trans_box.add_child(bt)

	var q := Label.new()
	q.text = str(lvl["boss_quote"])
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q.add_theme_font_size_override("font_size", 15)
	q.add_theme_color_override("font_color", Color(0.92, 0.88, 0.98))
	_trans_box.add_child(q)

	var sw_summary := Label.new()
	sw_summary.text = "YOUR SWARM OF %d RATS FORGED:\n%d MAX HP  •  %d ENERGY / TURN  •  %d-CARD %s DECK!" % [
		RatData.swarm_size,
		RatData.compute_boss_max_hp(),
		RatData.compute_base_energy(),
		deck.size(),
		str(tier["title"]),
	]
	sw_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sw_summary.add_theme_font_size_override("font_size", 16)
	sw_summary.add_theme_color_override("font_color", Color(0.38, 1.0, 0.65))
	_trans_box.add_child(sw_summary)

	var fight_btn := Button.new()
	fight_btn.text = "DRAW OPENING HAND & FIGHT!"
	fight_btn.custom_minimum_size = Vector2(320, 52)
	fight_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fight_btn.add_theme_font_size_override("font_size", 18)
	_style_btn(fight_btn, Color(0.68, 0.16, 0.34), Color(1.0, 0.88, 0.28))
	fight_btn.pressed.connect(func() -> void:
		AudioEngine.play("card_play")
		_set_state(State.BOSS_BATTLE)
		_boss_battle.start_battle(RatData.current_level)
	)
	_trans_box.add_child(fight_btn)


func _on_boss_won(_hp_ratio: float) -> void:
	_boss_battle.stop_battle()
	RatData.bosses_defeated += 1

	# Final Boss defeated -> TRUE RAT APOTHEOSIS!!
	if RatData.current_level >= RatData.LEVELS.size() - 1:
		_show_end_screen(true)
		return

	# Otherwise offer 3 Permanent Rat Relics before advancing to the next stage!
	_set_state(State.RELIC_DRAFT)
	for ch in _relic_row.get_children():
		ch.queue_free()

	var draft := RatData.get_draft_relics(3)
	for rel in draft:
		var rid: String = str(rel["id"])
		var col: Color = rel["color"]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(252, 220)
		_style_btn(btn, Color(0.12, 0.08, 0.24), col)

		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 10)
		btn.add_child(vb)

		var nm := Label.new()
		nm.text = str(rel["name"])
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.add_theme_font_size_override("font_size", 18)
		nm.add_theme_color_override("font_color", col)
		vb.add_child(nm)

		var ds := Label.new()
		ds.text = str(rel["desc"])
		ds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.add_theme_font_size_override("font_size", 14)
		ds.add_theme_color_override("font_color", Color(0.92, 0.94, 1.0))
		vb.add_child(ds)

		btn.pressed.connect(func() -> void:
			AudioEngine.play("apotheosis", 1.15, -4.0)
			RatData.add_relic(rid)
			RatData.advance_to_next_level()
			_start_forage_stage()
		)
		_relic_row.add_child(btn)


func _on_boss_lost() -> void:
	_boss_battle.stop_battle()
	_show_end_screen(false)


func _show_end_screen(victory: bool) -> void:
	AudioEngine.set_music_mode(false)
	if victory:
		AudioEngine.play("apotheosis", 1.0, -2.0)
	_set_state(State.VICTORY if victory else State.DEFEAT)

	for ch in _end_box.get_children():
		ch.queue_free()

	var hdr := Label.new()
	hdr.text = "RAT APOTHEOSIS ACHIEVED!!" if victory else "THE SWARM WAS SCATTERED..."
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 36)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.90, 0.28) if victory else Color(1.0, 0.36, 0.42))
	_end_box.add_child(hdr)

	var sub := Label.new()
	if victory:
		sub.text = "The Grand Demiurge kneels before the Golden Whisker! Your glorious rat legion now rules the Celestial Pantry forever!"
	else:
		sub.text = "Tip: Keep foraging past the minimum swarm threshold to build higher Max HP, unlock Tier III/IV cards, and recruit specialty Plague/Fury/Oracle/Crown rats!"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color(0.90, 0.92, 0.98))
	_end_box.add_child(sub)

	var stats := Label.new()
	stats.text = "BOSSES VANQUISHED: %d / %d   |   PEAK SWARM: %d RATS   |   FOODS DEVOURED: %d" % [
		RatData.bosses_defeated,
		RatData.LEVELS.size(),
		RatData.best_swarm,
		RatData.total_foods_eaten,
	]
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_font_size_override("font_size", 15)
	stats.add_theme_color_override("font_color", Color(0.42, 0.96, 1.0))
	_end_box.add_child(stats)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	_end_box.add_child(row)

	if not victory:
		var retry_stage := Button.new()
		retry_stage.text = "RE-FORAGE THIS STAGE"
		retry_stage.custom_minimum_size = Vector2(230, 50)
		_style_btn(retry_stage, Color(0.16, 0.44, 0.56), Color(0.40, 0.96, 1.0))
		retry_stage.pressed.connect(func() -> void:
			AudioEngine.play("click")
			RatData.swarm_size = maxi(4, RatData.swarm_size / 2)
			_start_forage_stage()
		)
		row.add_child(retry_stage)

	var new_run := Button.new()
	new_run.text = "NEW ASCENSION RUN"
	new_run.custom_minimum_size = Vector2(230, 50)
	_style_btn(new_run, Color(0.68, 0.18, 0.34), Color(1.0, 0.88, 0.28))
	new_run.pressed.connect(func() -> void:
		AudioEngine.play("apotheosis", 1.1, -4.0)
		RatData.start_new_run()
		_start_forage_stage()
	)
	row.add_child(new_run)
