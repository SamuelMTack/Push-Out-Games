extends Control
## Main Menu for Ant Box.
## Features a live, interactive miniature Ant Box showcase where ants scurry,
## pop Tamagotchi thought bubbles (Hungry, Bored, Tired, Happy), and react if you click
## the terrarium to drop flowers & cookies!

var _bg_rect: ColorRect
var _bg_mat: ShaderMaterial
var _showcase_arena: AntBoxArena
var _stats_lbl: Label
var _settings_modal: SettingsModal
var _guide_modal: FieldGuideModal
var _time: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Sunlit tabletop mahogany shader backdrop
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sh: Shader = load("res://shaders/terrarium_backdrop.gdshader") as Shader
	if sh != null:
		_bg_mat = ShaderMaterial.new()
		_bg_mat.shader = sh
		_bg_rect.material = _bg_mat
	add_child(_bg_rect)

	_build_ui()

	_settings_modal = SettingsModal.new()
	_settings_modal.closed.connect(_refresh_stats)
	add_child(_settings_modal)

	_guide_modal = FieldGuideModal.new()
	add_child(_guide_modal)

	_refresh_stats()


func _process(delta: float) -> void:
	_time += minf(delta, 0.05)
	if _bg_mat != null:
		_bg_mat.set_shader_parameter("time_sec", _time)
		_bg_mat.set_shader_parameter("battle_tension", 0.0)


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	add_child(margin)

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 26)
	margin.add_child(split)

	# Left Menu Column
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(400.0, 0.0)
	left_panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_WOOD_DARK, UiThemeFactory.BORDER_BRASS, 18, 2, 16, 26, 24)
	)
	split.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 14)
	left_panel.add_child(lv)

	var badge := UiThemeFactory.make_label("PUSH-OUT GAMES  •  GODOT 4.8", 11, UiThemeFactory.ACCENT_MOSS, true)
	lv.add_child(badge)

	var title := UiThemeFactory.make_label("ANT BOX", 48, UiThemeFactory.ACCENT_HONEY, true)
	lv.add_child(title)

	var sub := UiThemeFactory.make_label(
		"Tamagotchi Ant Terrarium & Giant Bug Battler",
		15,
		UiThemeFactory.TEXT_CREAM,
		true
	)
	lv.add_child(sub)

	var blurb := UiThemeFactory.make_label(
		"Summon, care for, battle, and lose expressive ants inside your sunlit desktop terrarium. Drop fragrant flowers & tasty snacks when they feel Hungry, Tired, or Bored — then swarm giant Centipedes, Cockroaches, Horned Beetles, Mantises, and Wolf Spiders!",
		13,
		UiThemeFactory.TEXT_WARM
	)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lv.add_child(blurb)

	var sp1 := Control.new()
	sp1.custom_minimum_size = Vector2(0.0, 8.0)
	lv.add_child(sp1)

	# Primary Play CTA
	var play_btn := Button.new()
	play_btn.text = "OPEN ANT BOX"
	play_btn.custom_minimum_size = Vector2(0.0, 52.0)
	UiThemeFactory.style_primary_button(play_btn, UiThemeFactory.ACCENT_HONEY, 18, 12, 20, 12)
	play_btn.pressed.connect(func() -> void:
		SfxPlayer.play_summon()
		get_tree().change_scene_to_file("res://scenes/ant_box_game.tscn")
	)
	lv.add_child(play_btn)

	# Secondary actions row
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	lv.add_child(btn_row)

	var guide_btn := Button.new()
	guide_btn.text = "Field Guide"
	guide_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_card_button(guide_btn, false, UiThemeFactory.ACCENT_MOSS, 14, 10, 14, 10)
	guide_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_guide_modal.open_modal()
	)
	btn_row.add_child(guide_btn)

	var settings_btn := Button.new()
	settings_btn.text = "Settings"
	settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_card_button(settings_btn, false, UiThemeFactory.BORDER_BRASS, 14, 10, 14, 10)
	settings_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_settings_modal.open_modal()
	)
	btn_row.add_child(settings_btn)

	# Spacer
	var sp2 := Control.new()
	sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(sp2)

	# Lifetime Colony Ledger card
	var stat_card := PanelContainer.new()
	stat_card.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, UiThemeFactory.BORDER_WOOD, 12, 1, 4, 14, 10)
	)
	lv.add_child(stat_card)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 4)
	stat_card.add_child(sv)
	sv.add_child(UiThemeFactory.make_label("COLONY LEDGER", 11, UiThemeFactory.ACCENT_HONEY, true))
	_stats_lbl = UiThemeFactory.make_label("", 12, UiThemeFactory.TEXT_WARM)
	_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(_stats_lbl)

	# Right Live Interactive Ant Box Showcase
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 8)
	split.add_child(right_vb)

	var hint_row := HBoxContainer.new()
	right_vb.add_child(hint_row)
	var live_lbl := UiThemeFactory.make_label("LIVE TERRARIUM PREVIEW  •  Click inside to toss a Flower or Cookie!", 12, UiThemeFactory.TEXT_WARM, true)
	live_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_row.add_child(live_lbl)

	_showcase_arena = AntBoxArena.new()
	_showcase_arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_showcase_arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(_showcase_arena)
	call_deferred("_init_showcase")


func _init_showcase() -> void:
	if _showcase_arena != null:
		_showcase_arena.setup_menu_showcase()


func _refresh_stats() -> void:
	if _stats_lbl == null:
		return
	_stats_lbl.text = "Highest Wave: %d   |   Bugs Defeated: %d\nAnts Summoned: %d   |   Fallen Heroes: %d   |   Treats Dropped: %d" % [
		GameState.highest_wave,
		GameState.total_bugs_defeated,
		GameState.total_ants_summoned,
		GameState.total_ants_lost,
		GameState.total_treats_dropped
	]
