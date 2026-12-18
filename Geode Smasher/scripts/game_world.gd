extends Control
## Main Gameplay World for Geode Smasher.
## Responsive Split-Stage Lapidary Workshop:
##   - Reactive 4K Crystal Grotto backdrop shader tinted to each discovered gem
##   - Top Stats & Quick Navigation Bar (Coins, Smashed, Codex, Combo, Vault [G], Settings [Esc], Menu)
##   - Center Hero Stage: 6-Tier Geode Selector (+ Auto-Mix), Live HP & Click-Zone Guide Bar,
##     Interactive GeodeWorkbench, and Bottom Seismic Surge / Gem Appraisal Reveal Deck
##   - Right Docked Lapidary Sidebar: Hammer Tier Showcase, 6 Upgrades ([1]-[6], x1/x5 [B]),
##     and clickable Recent Discoveries Gem Strip opening directly in the Facet Inspector!

const ICON_TEX := preload("res://assets/branding/geode_smasher_icon.png")
const BACKDROP_SHADER := preload("res://shaders/cavern_backdrop.gdshader")
const SHIMMER_SHADER := preload("res://shaders/gem_sparkle.gdshader")
const SETTINGS_MODAL_SCRIPT := preload("res://scripts/settings_modal.gd")
const VAULT_MODAL_SCRIPT := preload("res://scripts/vault_modal.gd")

var _bg_mat: ShaderMaterial
var _time: float = 0.0
var _aura_col: Color = Color("#A866FF")
var _aura_target_col: Color = Color("#A866FF")
var _aura_strength: float = 0.24
var _aura_target_strength: float = 0.24

# Top bar widgets
var _coins_lbl: Label
var _smashed_lbl: Label
var _codex_lbl: Label
var _combo_panel: PanelContainer
var _combo_lbl: Label

# Geode selector ribbon
var _geode_btns: Dictionary = {}
var _auto_mix_btn: Button

# Stage header & workbench
var _geode_name_lbl: Label
var _hp_bar: ProgressBar
var _hp_lbl: Label
var _zone_badge: PanelContainer
var _zone_lbl: Label
var _workbench: GeodeWorkbench

# Bottom action deck (swaps between Surge Deck & Reveal Appraisal Card)
var _surge_card: PanelContainer
var _surge_bar: ProgressBar
var _surge_btn: Button
var _surge_sheen: ColorRect

var _reveal_card: PanelContainer
var _reveal_icon: GemIcon
var _reveal_title: Label
var _reveal_meta: Label
var _reveal_zone_lbl: Label
var _reveal_payout_lbl: Label
var _next_geode_btn: Button

# Right sidebar
var _sidebar: PanelContainer
var _hammer_name_lbl: Label
var _hammer_stats_lbl: Label
var _buy_mode_btn: Button
var _bulk_buy: int = 1
var _upgrade_rows: Dictionary = {}
var _recent_grid: GridContainer

var _modal: Control = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	GameState.state_changed.connect(_refresh_all_ui)
	GameState.vault_changed.connect(_refresh_recent_strip)
	GameState.geode_selection_changed.connect(_on_geode_selection_changed)
	resized.connect(_update_responsive_layout)
	_update_responsive_layout()
	_refresh_all_ui()
	_refresh_recent_strip()


func _exit_tree() -> void:
	if GameState.state_changed.is_connected(_refresh_all_ui):
		GameState.state_changed.disconnect(_refresh_all_ui)
	if GameState.vault_changed.is_connected(_refresh_recent_strip):
		GameState.vault_changed.disconnect(_refresh_recent_strip)
	if GameState.geode_selection_changed.is_connected(_on_geode_selection_changed):
		GameState.geode_selection_changed.disconnect(_on_geode_selection_changed)


func _unhandled_input(event: InputEvent) -> void:
	if _modal != null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				if _workbench.phase == GeodeWorkbench.Phase.REVEALED:
					SfxPlayer.play_coin_collect()
					_workbench.spawn_next_geode()
				else:
					_workbench.trigger_seismic_slam()
				get_viewport().set_input_as_handled()
			KEY_G:
				_open_vault()
				get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				_open_settings()
				get_viewport().set_input_as_handled()
			KEY_B:
				_toggle_buy_mode()
				get_viewport().set_input_as_handled()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
				var idx: int = int(event.keycode - KEY_1)
				if idx >= 0 and idx < GemData.UPGRADES.size():
					_buy_upgrade_id(String(GemData.UPGRADES[idx]["id"]))
					get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time += delta
	_aura_col = _aura_col.lerp(_aura_target_col, minf(1.0, delta * 3.8))
	_aura_strength = lerpf(_aura_strength, _aura_target_strength, minf(1.0, delta * 3.8))
	if _bg_mat != null:
		_bg_mat.set_shader_parameter("time_sec", _time)
		_bg_mat.set_shader_parameter("gem_aura_col", _aura_col)
		_bg_mat.set_shader_parameter("aura_strength", _aura_strength)

	# Keep live combo pill updated smoothly as combo decays
	if _workbench != null and _combo_panel != null:
		var c: int = _workbench.combo
		_combo_panel.visible = c >= 2
		if c >= 2:
			_combo_lbl.text = "COMBO ×%d" % c


func _build_ui() -> void:
	# 1. Reactive 4K Crystal Grotto Backdrop
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_mat = ShaderMaterial.new()
	_bg_mat.shader = BACKDROP_SHADER
	_bg_mat.set_shader_parameter("focus_uv", Vector2(0.38, 0.52))
	_bg_mat.set_shader_parameter("aura_strength", 0.24)
	bg.material = _bg_mat
	add_child(bg)

	# 2. Outer Layout Margin
	var outer := MarginContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("margin_left", 12)
	outer.add_theme_constant_override("margin_right", 12)
	outer.add_theme_constant_override("margin_top", 10)
	outer.add_theme_constant_override("margin_bottom", 10)
	add_child(outer)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	outer.add_child(root_v)

	# TOP HEADER BAR
	_build_top_bar(root_v)

	# MAIN SPLIT STAGE (Left Hero Workbench + Right Lapidary Shop Sidebar)
	var main_h := HBoxContainer.new()
	main_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_h.add_theme_constant_override("separation", 12)
	root_v.add_child(main_h)

	_build_center_stage(main_h)
	_build_right_sidebar(main_h)


func _build_top_bar(parent: Control) -> void:
	var bar_panel := PanelContainer.new()
	bar_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.09, 0.08, 0.16, 0.92), UiTheme.BORDER_SLATE, 12, 1, 8, 14, 7
	))
	parent.add_child(bar_panel)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	bar_panel.add_child(h)

	var ico := TextureRect.new()
	ico.texture = ICON_TEX
	ico.custom_minimum_size = Vector2(34, 34)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(ico)

	var brand := UiTheme.make_label("GEODE SMASHER", 18, UiTheme.ACCENT_GOLD, true)
	h.add_child(brand)

	# Carat Coins pill
	var coin_p := PanelContainer.new()
	coin_p.add_theme_stylebox_override("panel", UiTheme.make_panel(Color("#1F1912"), UiTheme.BORDER_GOLD, 9, 1, 0, 12, 4))
	h.add_child(coin_p)
	_coins_lbl = UiTheme.make_label("0 COINS", 15, UiTheme.ACCENT_GOLD, true)
	coin_p.add_child(_coins_lbl)

	# Geodes Smashed pill
	var sm_p := PanelContainer.new()
	sm_p.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.BG_CARD, UiTheme.BORDER_SLATE, 9, 1, 0, 10, 4))
	h.add_child(sm_p)
	_smashed_lbl = UiTheme.make_label("Geodes: 0", 13, UiTheme.TEXT_SOFT)
	sm_p.add_child(_smashed_lbl)

	# Codex pill
	var cod_p := PanelContainer.new()
	cod_p.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.BG_CARD, UiTheme.BORDER_CYAN, 9, 1, 0, 10, 4))
	h.add_child(cod_p)
	_codex_lbl = UiTheme.make_label("Codex: 0/18 • 0/12", 13, UiTheme.ACCENT_CYAN)
	cod_p.add_child(_codex_lbl)

	# Live Combo pill
	_combo_panel = PanelContainer.new()
	_combo_panel.visible = false
	_combo_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color("#2D143B"), UiTheme.BORDER_ROSE, 9, 2, 0, 10, 4))
	h.add_child(_combo_panel)
	_combo_lbl = UiTheme.make_label("COMBO ×2", 13, UiTheme.ACCENT_ROSE, true)
	_combo_panel.add_child(_combo_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(spacer)

	var vault_btn := Button.new()
	vault_btn.text = "VAULT [G]"
	vault_btn.custom_minimum_size = Vector2(98, 34)
	UiTheme.style_button(vault_btn, UiTheme.BORDER_AMETHYST, 13, true)
	vault_btn.pressed.connect(func() -> void: _open_vault())
	h.add_child(vault_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS"
	set_btn.custom_minimum_size = Vector2(94, 34)
	UiTheme.style_button(set_btn, UiTheme.BORDER_CYAN, 13)
	set_btn.pressed.connect(_open_settings)
	h.add_child(set_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MENU"
	menu_btn.custom_minimum_size = Vector2(72, 34)
	UiTheme.style_button(menu_btn, UiTheme.BORDER_SLATE, 13)
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	h.add_child(menu_btn)


func _build_center_stage(parent: Control) -> void:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	parent.add_child(col)

	# 1. Geode Specimen Selector Ribbon
	var ribbon_p := PanelContainer.new()
	ribbon_p.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.09, 0.08, 0.16, 0.86), UiTheme.BORDER_SLATE, 11, 1, 0, 8, 6
	))
	col.add_child(ribbon_p)

	var rib_h := HBoxContainer.new()
	rib_h.add_theme_constant_override("separation", 6)
	ribbon_p.add_child(rib_h)

	for g in GemData.GEODES:
		var gid: String = String(g["id"])
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 38)
		btn.clip_text = true
		btn.pressed.connect(func() -> void: _on_geode_tier_clicked(gid))
		rib_h.add_child(btn)
		_geode_btns[gid] = btn

	_auto_mix_btn = Button.new()
	_auto_mix_btn.text = "AUTO-MIX"
	_auto_mix_btn.custom_minimum_size = Vector2(90, 38)
	_auto_mix_btn.tooltip_text = "Randomly cycle across all unlocked geode tiers!"
	_auto_mix_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.set_auto_mix(not GameState.auto_mix_geodes)
	)
	rib_h.add_child(_auto_mix_btn)

	# 2. Live Geode Info + Click-Zone Odds Strip
	var info_row := HBoxContainer.new()
	info_row.add_theme_constant_override("separation", 10)
	col.add_child(info_row)

	var hp_box := PanelContainer.new()
	hp_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_box.size_flags_stretch_ratio = 0.85
	hp_box.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.09, 0.08, 0.17, 0.84), UiTheme.BORDER_SLATE, 10, 1, 0, 12, 6))
	info_row.add_child(hp_box)

	var hp_v := VBoxContainer.new()
	hp_v.add_theme_constant_override("separation", 4)
	hp_box.add_child(hp_v)

	var hp_top := HBoxContainer.new()
	hp_v.add_child(hp_top)
	_geode_name_lbl = UiTheme.make_label("River Cobble Geode", 14, UiTheme.TEXT_IVORY, true)
	_geode_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_top.add_child(_geode_name_lbl)
	_hp_lbl = UiTheme.make_label("6 / 6 HP", 12, UiTheme.ACCENT_GOLD)
	hp_top.add_child(_hp_lbl)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(0, 11)
	_hp_bar.show_percentage = false
	UiTheme.style_progress_bar(_hp_bar, UiTheme.ACCENT_AMETHYST, 5)
	hp_v.add_child(_hp_bar)

	_zone_badge = PanelContainer.new()
	_zone_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_zone_badge.size_flags_stretch_ratio = 1.25
	_zone_badge.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.11, 0.09, 0.20, 0.88), UiTheme.BORDER_AMETHYST, 10, 1, 0, 12, 6))
	info_row.add_child(_zone_badge)

	_zone_lbl = UiTheme.make_label("Aim anywhere on the geode — click location & glowing veins shape the gem inside!", 12, UiTheme.TEXT_SOFT)
	_zone_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_zone_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_zone_badge.add_child(_zone_lbl)

	# 3. Hero Interactive Geode Workbench
	var stage_frame := PanelContainer.new()
	stage_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_frame.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.06, 0.05, 0.12, 0.42), UiTheme.BORDER_SLATE, 16, 1, 0, 0, 0
	))
	col.add_child(stage_frame)

	_workbench = GeodeWorkbench.new()
	_workbench.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_workbench.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_workbench.hover_zone_changed.connect(_on_hover_zone_changed)
	_workbench.geode_struck.connect(_on_geode_struck)
	_workbench.geode_shattered.connect(_on_geode_shattered)
	_workbench.geode_spawned.connect(_on_geode_spawned)
	_workbench.aura_color_changed.connect(func(c: Color, s: float) -> void:
		_aura_target_col = c
		_aura_target_strength = s
	)
	stage_frame.add_child(_workbench)

	# 4. Bottom Action Deck (Seismic Surge Bar OR Revealed Gem Appraisal Card)
	var deck_holder := Control.new()
	deck_holder.custom_minimum_size = Vector2(0, 92)
	col.add_child(deck_holder)

	# 4A. Seismic Surge Card (shown while cracking geode)
	_surge_card = PanelContainer.new()
	_surge_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_surge_card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.09, 0.08, 0.17, 0.92), UiTheme.BORDER_SLATE, 13, 1, 6, 16, 10
	))
	deck_holder.add_child(_surge_card)

	var sg_h := HBoxContainer.new()
	sg_h.add_theme_constant_override("separation", 14)
	_surge_card.add_child(sg_h)

	var sg_v := VBoxContainer.new()
	sg_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sg_v.alignment = BoxContainer.ALIGNMENT_CENTER
	sg_v.add_theme_constant_override("separation", 6)
	sg_h.add_child(sg_v)

	var sg_title := UiTheme.make_label("HARMONIC SEISMIC SURGE  •  Strike geodes & Glowing Veins to charge", 12, UiTheme.ACCENT_CYAN, true)
	sg_v.add_child(sg_title)

	_surge_bar = ProgressBar.new()
	_surge_bar.min_value = 0.0
	_surge_bar.max_value = 100.0
	_surge_bar.custom_minimum_size = Vector2(0, 18)
	_surge_bar.show_percentage = true
	UiTheme.style_progress_bar(_surge_bar, UiTheme.ACCENT_CYAN, 7)
	sg_v.add_child(_surge_bar)

	_surge_btn = Button.new()
	_surge_btn.text = "SEISMIC SLAM [SPACE]"
	_surge_btn.custom_minimum_size = Vector2(215, 56)
	_surge_btn.clip_contents = true
	UiTheme.style_button(_surge_btn, UiTheme.BORDER_CYAN, 14, true, 11)
	_surge_btn.pressed.connect(func() -> void: _workbench.trigger_seismic_slam())
	sg_h.add_child(_surge_btn)

	_surge_sheen = ColorRect.new()
	_surge_sheen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_surge_sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_surge_sheen.visible = false
	var smat := ShaderMaterial.new()
	smat.shader = SHIMMER_SHADER
	smat.set_shader_parameter("rainbow_mode", true)
	smat.set_shader_parameter("intensity", 0.36)
	_surge_sheen.material = smat
	_surge_btn.add_child(_surge_sheen)

	# 4B. Gem Reveal Appraisal Card (shown right after cracking open a geode!)
	_reveal_card = PanelContainer.new()
	_reveal_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_reveal_card.visible = false
	_reveal_card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.11, 0.09, 0.21, 0.96), UiTheme.BORDER_GOLD, 13, 2, 12, 14, 8
	))
	deck_holder.add_child(_reveal_card)

	var rv_h := HBoxContainer.new()
	rv_h.add_theme_constant_override("separation", 12)
	_reveal_card.add_child(rv_h)

	_reveal_icon = GemIcon.new()
	_reveal_icon.custom_minimum_size = Vector2(70, 70)
	_reveal_icon.interactive_light = true
	rv_h.add_child(_reveal_icon)

	var rv_info := VBoxContainer.new()
	rv_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv_info.alignment = BoxContainer.ALIGNMENT_CENTER
	rv_info.add_theme_constant_override("separation", 2)
	rv_h.add_child(rv_info)

	_reveal_title = UiTheme.make_label("Radiant Royal Amethyst", 18, UiTheme.ACCENT_GOLD, true)
	rv_info.add_child(_reveal_title)

	_reveal_meta = UiTheme.make_label("RARE  •  Celestial Star  •  4.8 ct", 13, UiTheme.ACCENT_CYAN)
	rv_info.add_child(_reveal_meta)

	_reveal_zone_lbl = UiTheme.make_label("Cleaved at Core Bullseye  •  1 Vein Crit", 11, UiTheme.TEXT_SOFT)
	rv_info.add_child(_reveal_zone_lbl)

	var rv_right := VBoxContainer.new()
	rv_right.alignment = BoxContainer.ALIGNMENT_CENTER
	rv_right.add_theme_constant_override("separation", 4)
	rv_h.add_child(rv_right)

	_reveal_payout_lbl = UiTheme.make_label("+120 COINS", 15, UiTheme.ACCENT_GOLD, true)
	_reveal_payout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv_right.add_child(_reveal_payout_lbl)

	_next_geode_btn = Button.new()
	_next_geode_btn.text = "NEXT GEODE [SPACE]"
	_next_geode_btn.custom_minimum_size = Vector2(188, 38)
	UiTheme.style_button(_next_geode_btn, UiTheme.BORDER_GOLD, 13, true, 10)
	_next_geode_btn.pressed.connect(func() -> void:
		SfxPlayer.play_coin_collect()
		_workbench.spawn_next_geode()
	)
	rv_right.add_child(_next_geode_btn)


func _build_right_sidebar(parent: Control) -> void:
	_sidebar = PanelContainer.new()
	_sidebar.custom_minimum_size = Vector2(356, 0)
	_sidebar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sidebar.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.08, 0.07, 0.15, 0.93), UiTheme.BORDER_SLATE, 14, 1, 10, 12, 12
	))
	parent.add_child(_sidebar)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 10)
	_sidebar.add_child(sv)

	# 1. Hammer Showcase Header Card
	var ham_card := PanelContainer.new()
	ham_card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.BG_CARD, UiTheme.BORDER_GOLD, 11, 1, 0, 12, 8))
	sv.add_child(ham_card)

	var ham_v := VBoxContainer.new()
	ham_v.add_theme_constant_override("separation", 2)
	ham_card.add_child(ham_v)

	var ham_tag := UiTheme.make_label("EQUIPPED LAPIDARY TOOL", 10, UiTheme.ACCENT_CYAN, true)
	ham_v.add_child(ham_tag)
	_hammer_name_lbl = UiTheme.make_label("Iron Rock Hammer", 16, UiTheme.ACCENT_GOLD, true)
	ham_v.add_child(_hammer_name_lbl)
	_hammer_stats_lbl = UiTheme.make_label("Strike Force: 1.0  •  Vein Scanner: 32%", 11, UiTheme.TEXT_SOFT)
	ham_v.add_child(_hammer_stats_lbl)

	# 2. Upgrades Header + x1/x5 Bulk Toggle
	var upg_hdr := HBoxContainer.new()
	sv.add_child(upg_hdr)
	var upg_title := UiTheme.make_label("WORKSHOP UPGRADES [1–6]", 13, UiTheme.ACCENT_GOLD, true)
	upg_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upg_hdr.add_child(upg_title)

	_buy_mode_btn = Button.new()
	_buy_mode_btn.text = "BUY ×1 [B]"
	_buy_mode_btn.custom_minimum_size = Vector2(92, 28)
	UiTheme.style_button(_buy_mode_btn, UiTheme.BORDER_CYAN, 11)
	_buy_mode_btn.pressed.connect(_toggle_buy_mode)
	upg_hdr.add_child(_buy_mode_btn)

	# 3. Scrollable 6 Upgrades List
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sv.add_child(scroll)

	var upg_list := VBoxContainer.new()
	upg_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upg_list.add_theme_constant_override("separation", 7)
	scroll.add_child(upg_list)

	for u in GemData.UPGRADES:
		var uid: String = String(u["id"])
		var acc: Color = u["accent"]

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.BG_CARD, UiTheme.BORDER_SLATE, 10, 1, 0, 10, 7))
		upg_list.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.add_theme_constant_override("separation", 2)
		row.add_child(info_v)

		var top_line := HBoxContainer.new()
		info_v.add_child(top_line)
		var nm_lbl := UiTheme.make_label("[%s] %s" % [String(u["hotkey"]), String(u["name"])], 13, acc, true)
		nm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_line.add_child(nm_lbl)
		var lv_lbl := UiTheme.make_label("Lv 0", 11, UiTheme.TEXT_SOFT)
		top_line.add_child(lv_lbl)

		var desc_lbl := UiTheme.make_label(String(u["desc"]), 10, UiTheme.TEXT_MUTED)
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_v.add_child(desc_lbl)

		var buy_btn := Button.new()
		buy_btn.text = "45"
		buy_btn.custom_minimum_size = Vector2(86, 40)
		UiTheme.style_button(buy_btn, acc, 12, true, 8, 6, 4)
		buy_btn.pressed.connect(func() -> void: _buy_upgrade_id(uid))
		row.add_child(buy_btn)

		_upgrade_rows[uid] = {
			"card": card,
			"lv_lbl": lv_lbl,
			"buy_btn": buy_btn,
			"accent": acc,
		}

	# 4. Recent Discoveries Mini-Gallery (Click any gem to inspect!)
	sv.add_child(HSeparator.new())
	var rec_hdr := HBoxContainer.new()
	sv.add_child(rec_hdr)
	var rec_t := UiTheme.make_label("RECENT FINDS (CLICK TO INSPECT)", 11, UiTheme.ACCENT_AMETHYST, true)
	rec_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rec_hdr.add_child(rec_t)

	var rec_frame := PanelContainer.new()
	rec_frame.custom_minimum_size = Vector2(0, 126)
	rec_frame.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.BG_PANEL_DARK, UiTheme.BORDER_SLATE, 10, 1, 0, 8, 8))
	sv.add_child(rec_frame)

	_recent_grid = GridContainer.new()
	_recent_grid.columns = 4
	_recent_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_recent_grid.add_theme_constant_override("h_separation", 6)
	_recent_grid.add_theme_constant_override("v_separation", 6)
	rec_frame.add_child(_recent_grid)


func _update_responsive_layout() -> void:
	if _sidebar == null:
		return
	var vp := get_viewport_rect().size
	if vp.x <= 10.0:
		return
	_sidebar.custom_minimum_size = Vector2(clampf(vp.x * 0.28, 336.0, 420.0), 0.0)


func _refresh_all_ui() -> void:
	_coins_lbl.text = "%s COINS" % GemData.format_number(float(GameState.coins))
	_smashed_lbl.text = "Geodes: %s" % GemData.format_number(float(GameState.geodes_smashed))
	var prog := GameState.get_codex_progress()
	_codex_lbl.text = "Minerals %d/%d  •  Shapes %d/%d" % [
		int(prog["minerals_found"]), int(prog["minerals_total"]),
		int(prog["shapes_found"]), int(prog["shapes_total"]),
	]

	# Geode selector buttons
	for g in GemData.GEODES:
		var gid: String = String(g["id"])
		var btn: Button = _geode_btns[gid]
		var unlocked: bool = GameState.is_geode_unlocked(gid)
		var selected: bool = (not GameState.auto_mix_geodes and GameState.selected_geode_id == gid)
		var short_name: String = String(g["name"]).get_slice(" ", 0)
		if unlocked:
			btn.text = short_name
			btn.tooltip_text = "%s (%d HP • ×%.1f value)" % [String(g["name"]), int(g["hp"]), float(g["value_mult"])]
			UiTheme.style_button(btn, UiTheme.BORDER_GOLD if selected else UiTheme.BORDER_AMETHYST, 12, selected, 8, 6, 4)
		else:
			var cost: int = int(g["unlock_cost"])
			var can_buy: bool = GameState.coins >= cost
			btn.text = "🔒 %s" % GemData.format_number(float(cost))
			btn.tooltip_text = "Unlock %s for %s Coins" % [String(g["name"]), GemData.format_number(float(cost))]
			UiTheme.style_button(btn, UiTheme.BORDER_EMERALD if can_buy else UiTheme.BORDER_SLATE, 11, can_buy, 8, 6, 4)

	UiTheme.style_button(_auto_mix_btn, UiTheme.BORDER_CYAN, 11, GameState.auto_mix_geodes, 8, 6, 4)

	# Hammer card
	var ham := GameState.get_hammer_info()
	_hammer_name_lbl.text = "%s  (Tier %d/6)" % [String(ham["name"]), int(ham["tier"]) + 1]
	_hammer_stats_lbl.text = "Force: %.1f  •  Vein Sight: %d%%  •  Appraisal: ×%.2f" % [
		GameState.get_strike_damage(),
		int(round(GameState.get_vein_visibility() * 100.0)),
		1.0 + float(GameState.get_upgrade_level("appraisal")) * 0.22,
	]

	# Seismic Surge bar & ready glow
	var surge_pct: float = GameState.surge_charge * 100.0
	_surge_bar.value = surge_pct
	var surge_ready: bool = GameState.surge_charge >= 0.999
	_surge_btn.disabled = not surge_ready
	_surge_sheen.visible = surge_ready
	if surge_ready:
		_surge_btn.text = "★ SLAM READY [SPACE] ★"
		UiTheme.style_button(_surge_btn, UiTheme.BORDER_GOLD, 13, true, 11)
	else:
		_surge_btn.text = "SEISMIC SLAM (%d%%)" % int(floor(surge_pct))
		UiTheme.style_button(_surge_btn, UiTheme.BORDER_CYAN, 13, false, 11)

	# Upgrades list
	for u in GemData.UPGRADES:
		var uid: String = String(u["id"])
		var row: Dictionary = _upgrade_rows[uid]
		var lv: int = GameState.get_upgrade_level(uid)
		var max_lv: int = int(u["max_level"])
		var lv_lbl: Label = row["lv_lbl"]
		var buy_btn: Button = row["buy_btn"]
		var acc: Color = row["accent"]

		lv_lbl.text = "MAX" if lv >= max_lv else "Lv %d/%d" % [lv, max_lv]
		if lv >= max_lv:
			buy_btn.text = "MAXED"
			buy_btn.disabled = true
			UiTheme.style_button(buy_btn, UiTheme.BORDER_SLATE, 11, false, 8, 6, 4)
		else:
			var cost := _calc_bulk_cost(uid, lv, max_lv, _bulk_buy)
			var can_afford: bool = GameState.coins >= cost["total"] and cost["count"] > 0
			buy_btn.disabled = not can_afford
			buy_btn.text = "%s%s" % [
				GemData.format_number(float(cost["total"])),
				"" if cost["count"] <= 1 else "\n(×%d)" % int(cost["count"]),
			]
			UiTheme.style_button(buy_btn, acc if can_afford else UiTheme.BORDER_SLATE, 11, can_afford, 8, 4, 4)


func _calc_bulk_cost(uid: String, start_lv: int, max_lv: int, want: int) -> Dictionary:
	var n: int = mini(want, max_lv - start_lv)
	if n <= 0:
		return {"count": 0, "total": 0}
	var total: int = 0
	var actual: int = 0
	for i in range(n):
		var c: int = GemData.get_upgrade_cost(uid, start_lv + i)
		if actual > 0 and total + c > GameState.coins:
			break
		total += c
		actual += 1
	return {"count": actual, "total": total}


func _refresh_recent_strip() -> void:
	if _recent_grid == null:
		return
	for ch in _recent_grid.get_children():
		ch.queue_free()

	for i in range(8):
		if i < GameState.recent_gems.size():
			var gem: Dictionary = GameState.recent_gems[i]
			var r_info := GemData.get_rarity(String(gem["rarity"]))
			var m_info := GemData.get_mineral(String(gem["mineral_id"]))
			var s_info := GemData.get_shape(String(gem["shape_id"]))

			var slot := Button.new()
			slot.custom_minimum_size = Vector2(68, 52)
			slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			slot.tooltip_text = "%s (%s)\n%s • %.1f ct • %s Coins\nClick to inspect facets" % [
				String(m_info["name"]), String(s_info["name"]),
				String(r_info["name"]), float(gem["carat"]),
				GemData.format_number(float(gem["value"])),
			]
			UiTheme.style_button(slot, r_info["border"] as Color, 10, false, 8, 2, 2)
			var captured := gem
			slot.pressed.connect(func() -> void: _open_vault(captured))
			_recent_grid.add_child(slot)

			var ico := GemIcon.new()
			ico.set_anchors_preset(Control.PRESET_FULL_RECT)
			ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ico.pad_fraction = 0.78
			ico.set_gem(gem)
			slot.add_child(ico)
		else:
			var empty := PanelContainer.new()
			empty.custom_minimum_size = Vector2(68, 52)
			empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			empty.add_theme_stylebox_override("panel", UiTheme.make_panel(Color("#120F22"), Color("#292242"), 8, 1, 0, 2, 2))
			_recent_grid.add_child(empty)


# ==============================================================================
# SIGNAL HANDLERS & ACTIONS
# ==============================================================================

func _on_geode_tier_clicked(geode_id: String) -> void:
	var was_unlocked: bool = GameState.is_geode_unlocked(geode_id)
	if GameState.unlock_or_select_geode(geode_id):
		if was_unlocked:
			SfxPlayer.play_ui_click()
		else:
			SfxPlayer.play_upgrade()
	else:
		SfxPlayer.play_error()


func _on_geode_selection_changed() -> void:
	_refresh_all_ui()
	if _workbench != null:
		_workbench.spawn_next_geode()


func _on_geode_spawned(geode_id: String, max_hp_val: float) -> void:
	var g := GemData.get_geode(geode_id)
	_geode_name_lbl.text = String(g["name"])
	_hp_bar.max_value = max_hp_val
	_hp_bar.value = max_hp_val
	_hp_lbl.text = "%d / %d HP" % [int(ceil(max_hp_val)), int(ceil(max_hp_val))]
	UiTheme.style_progress_bar(_hp_bar, UiTheme.ACCENT_AMETHYST, 5)

	_surge_card.visible = true
	_reveal_card.visible = false
	_zone_lbl.text = "Aim anywhere on the geode — click location & glowing veins shape the gem inside!"
	_zone_lbl.add_theme_color_override("font_color", UiTheme.TEXT_SOFT)


func _on_geode_struck(hp_val: float, max_hp_val: float, _zone_id: String, _is_vein: bool, _combo_val: int) -> void:
	_hp_bar.max_value = max_hp_val
	_hp_bar.value = hp_val
	_hp_lbl.text = "%d / %d HP" % [maxi(0, int(ceil(hp_val))), int(ceil(max_hp_val))]
	var frac: float = hp_val / maxf(1.0, max_hp_val)
	var bar_col: Color = UiTheme.ACCENT_AMETHYST if frac > 0.5 else (UiTheme.ACCENT_GOLD if frac > 0.25 else UiTheme.ACCENT_ROSE)
	UiTheme.style_progress_bar(_hp_bar, bar_col, 5)


func _on_hover_zone_changed(zone_id: String, is_vein: bool) -> void:
	if _workbench.phase != GeodeWorkbench.Phase.INTACT:
		return
	if zone_id == "":
		_zone_lbl.text = "Hover over the geode to aim: Core, Crown, Flanks, Base, Rim, or glowing Resonance Veins!"
		_zone_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
		_zone_badge.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.11, 0.09, 0.20, 0.88), UiTheme.BORDER_SLATE, 10, 1, 0, 12, 6))
		return

	var z := GemData.get_zone(zone_id)
	var zc: Color = z["color"]
	if is_vein:
		_zone_lbl.text = "★ RESONANCE VEIN! — %s" % String(z["hint"])
	else:
		_zone_lbl.text = "%s — %s" % [String(z["name"]).to_upper(), String(z["hint"])]
	_zone_lbl.add_theme_color_override("font_color", zc)
	_zone_badge.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.12, 0.10, 0.22, 0.92), zc, 10, 2 if is_vein else 1, 0, 12, 6))


func _on_geode_shattered(gems: Array[Dictionary], discovery_info: Dictionary, _geode_id: String) -> void:
	if gems.is_empty():
		return
	var main_gem: Dictionary = gems[0]
	var mineral := GemData.get_mineral(String(main_gem["mineral_id"]))
	var shape := GemData.get_shape(String(main_gem["shape_id"]))
	var rarity := GemData.get_rarity(String(main_gem["rarity"]))
	var luster := GemData.get_luster(String(main_gem["luster_id"]))
	var zone := GemData.get_zone(String(main_gem["zone_id"]))

	_reveal_icon.set_gem(main_gem)
	_reveal_title.text = "%s %s" % [String(luster["name"]), String(mineral["name"])]
	_reveal_title.add_theme_color_override("font_color", rarity["color"])

	var extra_str: String = ""
	if gems.size() > 1:
		extra_str = "   •   +%d Satellite %s!" % [gems.size() - 1, "Gem" if gems.size() == 2 else "Gems"]
	_reveal_meta.text = "%s   •   %s   •   %.1f ct%s" % [
		String(rarity["name"]), String(shape["name"]), float(main_gem["carat"]), extra_str
	]

	var badges: Array[String] = ["Cleaved at %s" % String(zone["name"])]
	var v_hits: int = int(main_gem.get("vein_hits", 0))
	if v_hits > 0:
		badges.append("%d Vein %s" % [v_hits, "Crit" if v_hits == 1 else "Crits"])
	if not (discovery_info["new_minerals"] as Array).is_empty():
		badges.append("★ NEW MINERAL")
	if not (discovery_info["new_shapes"] as Array).is_empty():
		badges.append("★ NEW SHAPE")
	_reveal_zone_lbl.text = "   •   ".join(badges)

	_reveal_payout_lbl.text = "+%s COINS" % GemData.format_number(float(discovery_info["total_payout"]))
	_reveal_card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.11, 0.09, 0.21, 0.96), rarity["border"] as Color, 13, 2, 12, 14, 8
	))

	_surge_card.visible = false
	_reveal_card.visible = true
	_zone_lbl.text = "SHATTERED OPEN! Move your mouse across the crystal to inspect its sparkling facets."
	_zone_lbl.add_theme_color_override("font_color", rarity["color"])


func _toggle_buy_mode() -> void:
	SfxPlayer.play_ui_click()
	_bulk_buy = 5 if _bulk_buy == 1 else 1
	_buy_mode_btn.text = "BUY ×%d [B]" % _bulk_buy
	_refresh_all_ui()


func _buy_upgrade_id(upgrade_id: String) -> void:
	var bought: int = GameState.buy_upgrade(upgrade_id, _bulk_buy)
	if bought > 0:
		SfxPlayer.play_upgrade()
	else:
		SfxPlayer.play_error()


func _open_vault(inspect_gem: Dictionary = {}) -> void:
	if _modal != null:
		return
	SfxPlayer.play_ui_click()
	var m: VaultModal = VAULT_MODAL_SCRIPT.new() as VaultModal
	m.initial_inspect_gem = inspect_gem
	m.closed.connect(func() -> void: _modal = null)
	_modal = m
	add_child(m)


func _open_settings() -> void:
	if _modal != null:
		return
	SfxPlayer.play_ui_click()
	var m: SettingsModal = SETTINGS_MODAL_SCRIPT.new() as SettingsModal
	m.closed.connect(func() -> void: _modal = null)
	m.reset_requested.connect(func() -> void:
		_refresh_all_ui()
		_refresh_recent_strip()
		if _workbench != null:
			_workbench.spawn_next_geode()
	)
	_modal = m
	add_child(m)
