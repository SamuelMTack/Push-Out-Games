extends Control
## Main Menu for D-Ark Knight Chronicles 3.
## Showcases the painted dark-fantasy citadel artwork, animated arcane ember particles,
## hooded D-Ark Knight + [D] emblem, Continue / New Knight with meta-progression summary,
## adaptive soundtrack trigger, and 4K Display & Audio Settings.

const ICON_TEX := preload("res://assets/branding/dark_knight_chronicles_3_icon.png")
const TITLE_BACKDROP_TEX := preload("res://assets/art/title_backdrop.png")
const SHIMMER_SHADER := preload("res://shaders/arcane_shimmer.gdshader")
const SETTINGS_MODAL_SCRIPT := preload("res://scripts/settings_modal.gd")

var _card: PanelContainer
var _ember_layer: Control
var _motes: Array[Dictionary] = []
var _time: float = 0.0
var _settings_modal: Control = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	GameState.is_in_game_world = false
	MusicManager.refresh_music()
	for _i in range(42):
		_motes.append({
			"nx": randf(),
			"ny": randf(),
			"r": randf_range(1.6, 4.4),
			"spd": randf_range(0.012, 0.038),
			"phase": randf() * TAU,
			"col": UiTheme.ACCENT_CYAN if randf() < 0.52 else UiTheme.ACCENT_GOLD,
		})
	_build_ui()
	_update_card_size()
	resized.connect(_update_card_size)


func _process(delta: float) -> void:
	_time += delta
	for m in _motes:
		m["ny"] = float(m["ny"]) - float(m["spd"]) * delta
		if float(m["ny"]) < -0.05:
			m["ny"] = 1.05
			m["nx"] = randf()
	if _ember_layer != null:
		_ember_layer.queue_redraw()


func _draw_embers() -> void:
	var w: float = _ember_layer.size.x
	var h: float = _ember_layer.size.y
	if w <= 2.0 or h <= 2.0:
		return

	# Subtle central arcane aura behind the menu card
	_ember_layer.draw_circle(Vector2(w * 0.5, h * 0.50), minf(w, h) * 0.44, Color(0.24, 0.14, 0.44, 0.14))
	_ember_layer.draw_circle(Vector2(w * 0.5, h * 0.50), minf(w, h) * 0.24, Color(0.32, 0.85, 0.96, 0.08))

	for m in _motes:
		var px: float = float(m["nx"]) * w + sin(_time * 1.4 + float(m["phase"])) * 18.0
		var py: float = float(m["ny"]) * h
		var c: Color = m["col"]
		var alpha: float = 0.22 + 0.44 * (0.5 + 0.5 * sin(_time * 2.5 + float(m["phase"])))
		_ember_layer.draw_circle(Vector2(px, py), float(m["r"]) * 1.7, Color(c.r, c.g, c.b, alpha * 0.24))
		_ember_layer.draw_circle(Vector2(px, py), float(m["r"]), Color(c.r, c.g, c.b, alpha))


func _build_ui() -> void:
	# 1. Painted Dark-Fantasy Citadel Backdrop (4K-safe COVERED aspect scaling)
	var bg_tex := TextureRect.new()
	bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_tex.texture = TITLE_BACKDROP_TEX
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_tex)

	# 2. Atmospheric Gothic Scrim for Crisp Typography Readability
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.05, 0.04, 0.09, 0.54)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)

	# 3. Animated Arcane Embers Layer
	_ember_layer = Control.new()
	_ember_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ember_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ember_layer.draw.connect(_draw_embers)
	add_child(_ember_layer)

	# 4. Centered Citadel Menu Card
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(520, 520)
	_card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.08, 0.07, 0.13, 0.90), UiTheme.BORDER_BRONZE, 18, 2, 28, 34, 26
	))
	center.add_child(_card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_child(v)

	var ico_center := CenterContainer.new()
	v.add_child(ico_center)
	var ico := TextureRect.new()
	ico.texture = ICON_TEX
	ico.custom_minimum_size = Vector2(118, 118)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico_center.add_child(ico)

	var title := UiTheme.make_label("D-ARK KNIGHT CHRONICLES 3", 30, UiTheme.ACCENT_GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	var sub := UiTheme.make_label(
		"12 Knightly Disciplines (Lv 1–100)  •  6 Realms & 4 Gauntlet Dungeons\nCompanions, [D] Glyphs, Ascension & The Infamous [D] Keystrike Engine",
		13, UiTheme.TEXT_SOFT
	)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub)

	if GameState.has_existing_save:
		var preview_panel := PanelContainer.new()
		preview_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
			Color(0.11, 0.09, 0.17, 0.92), UiTheme.BORDER_SLATE, 10, 1, 0, 14, 9
		))
		v.add_child(preview_panel)

		var pv := VBoxContainer.new()
		pv.add_theme_constant_override("separation", 3)
		preview_panel.add_child(pv)

		var preview_lbl := UiTheme.make_label(
			"Saved Knight  •  Total Lv %d  •  Knight %d  •  %s Coin" % [
				GameState.get_total_level(),
				GameState.get_combat_level(),
				GameData.format_number(GameState.gold),
			],
			13, UiTheme.ACCENT_CYAN, true
		)
		preview_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pv.add_child(preview_lbl)

		var meta_lbl := UiTheme.make_label(
			"Ascensions: %d (%d Crowns)  •  Pets: %d/%d  •  Chronicle: %d/%d" % [
				GameState.ascension_count,
				GameState.astral_crowns,
				GameState.unlocked_companions.size(),
				GameData.COMPANIONS.size(),
				GameState.unlocked_achievements.size(),
				GameData.ACHIEVEMENTS.size(),
			],
			11, UiTheme.TEXT_SOFT
		)
		meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pv.add_child(meta_lbl)

		var cont_btn := Button.new()
		cont_btn.text = "CONTINUE CHRONICLE"
		cont_btn.custom_minimum_size = Vector2(0, 50)
		cont_btn.clip_contents = true
		UiTheme.style_button(cont_btn, UiTheme.BORDER_EMERALD, 17, true, 10, 16, 10)
		_attach_shimmer(cont_btn, Color(0.55, 1.0, 0.78, 1.0), 0.24)
		cont_btn.pressed.connect(_on_continue_pressed)
		v.add_child(cont_btn)

		var new_btn := Button.new()
		new_btn.text = "FORGE NEW KNIGHT"
		new_btn.custom_minimum_size = Vector2(0, 42)
		UiTheme.style_button(new_btn, UiTheme.BORDER_PURPLE, 14, false, 10, 14, 8)
		new_btn.pressed.connect(_on_new_pressed)
		v.add_child(new_btn)
	else:
		var play_btn := Button.new()
		play_btn.text = "BEGIN CHRONICLE"
		play_btn.custom_minimum_size = Vector2(0, 52)
		play_btn.clip_contents = true
		UiTheme.style_button(play_btn, UiTheme.BORDER_GOLD, 18, true, 10, 16, 10)
		_attach_shimmer(play_btn, Color(1.0, 0.90, 0.55, 1.0), 0.28)
		play_btn.pressed.connect(_on_new_pressed)
		v.add_child(play_btn)

	var opt_btn := Button.new()
	opt_btn.text = "SETTINGS, MUSIC & 4K DISPLAY"
	opt_btn.custom_minimum_size = Vector2(0, 42)
	UiTheme.style_button(opt_btn, UiTheme.BORDER_CYAN, 14, false, 10, 14, 8)
	opt_btn.pressed.connect(_on_settings_pressed)
	v.add_child(opt_btn)

	if not OS.has_feature("web"):
		var quit_btn := Button.new()
		quit_btn.text = "QUIT"
		quit_btn.custom_minimum_size = Vector2(0, 38)
		UiTheme.style_button(quit_btn, UiTheme.BORDER_SLATE, 13, false, 10, 14, 6)
		quit_btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			get_tree().quit()
		)
		v.add_child(quit_btn)

	var footer := UiTheme.make_label("Press F11 or Alt+Enter anytime for 4K Fullscreen  •  Press [D] in-game to Keystrike!", 12, UiTheme.TEXT_MUTED)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(footer)


func _attach_shimmer(target: Control, sheen: Color, intensity: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SHIMMER_SHADER
	mat.set_shader_parameter("sheen_color", sheen)
	mat.set_shader_parameter("speed", 0.45)
	mat.set_shader_parameter("intensity", intensity)
	var ov := ColorRect.new()
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.color = Color.WHITE
	ov.material = mat
	target.add_child(ov)


func _update_card_size() -> void:
	if _card == null:
		return
	var vp: Vector2 = get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	var max_w: float = maxf(340.0, vp.x - 40.0)
	_card.custom_minimum_size = Vector2(clampf(vp.x * 0.45, minf(500.0, max_w), minf(600.0, max_w)), 0.0)


func _on_continue_pressed() -> void:
	SfxPlayer.play_ui_click()
	get_tree().change_scene_to_file("res://scenes/game_world.tscn")


func _on_new_pressed() -> void:
	SfxPlayer.play_ui_click()
	GameState.start_new_character()
	get_tree().change_scene_to_file("res://scenes/game_world.tscn")


func _on_settings_pressed() -> void:
	SfxPlayer.play_ui_click()
	if is_instance_valid(_settings_modal):
		return
	var modal: SettingsModal = SETTINGS_MODAL_SCRIPT.new() as SettingsModal
	modal.show_reset_button = GameState.has_existing_save
	modal.closed.connect(func() -> void: _settings_modal = null)
	modal.reset_requested.connect(func() -> void: get_tree().reload_current_scene())
	add_child(modal)
	_settings_modal = modal
