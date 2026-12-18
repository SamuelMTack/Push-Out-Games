extends Control
## Main Menu for D-Ark Knight Chronicles 3.
## Showcases the hooded D-Ark Knight + [D] emblem, Continue / New Knight, 4K Display Settings,
## and animated arcane embers.

const ICON_TEX := preload("res://assets/branding/dark_knight_chronicles_3_icon.png")
const SETTINGS_MODAL_SCRIPT := preload("res://scripts/settings_modal.gd")

var _card: PanelContainer
var _motes: Array[Dictionary] = []
var _time: float = 0.0
var _settings_modal: Control = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	GameState.is_in_game_world = false
	for _i in range(34):
		_motes.append({
			"nx": randf(),
			"ny": randf(),
			"r": randf_range(1.8, 4.4),
			"spd": randf_range(0.012, 0.036),
			"phase": randf() * TAU,
			"col": UiTheme.ACCENT_CYAN if randf() < 0.55 else UiTheme.ACCENT_GOLD,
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
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 2.0 or h <= 2.0:
		return

	var bands: int = 16
	var bh: float = h / float(bands)
	for i in range(bands):
		var c: Color = Color("#1B1429").lerp(Color("#08060D"), float(i) / float(bands - 1))
		draw_rect(Rect2(0.0, float(i) * bh, w, bh + 1.0), c, true)

	draw_circle(Vector2(w * 0.5, h * 0.48), minf(w, h) * 0.42, Color(0.28, 0.16, 0.46, 0.16))
	draw_circle(Vector2(w * 0.5, h * 0.48), minf(w, h) * 0.22, Color(0.32, 0.85, 0.96, 0.08))

	for m in _motes:
		var px: float = float(m["nx"]) * w + sin(_time * 1.4 + float(m["phase"])) * 16.0
		var py: float = float(m["ny"]) * h
		var c: Color = m["col"]
		var alpha: float = 0.24 + 0.36 * (0.5 + 0.5 * sin(_time * 2.5 + float(m["phase"])))
		draw_circle(Vector2(px, py), float(m["r"]), Color(c.r, c.g, c.b, alpha))


func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(510, 500)
	_card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.09, 0.08, 0.14, 0.95), UiTheme.BORDER_BRONZE, 18, 2, 24, 34, 28
	))
	center.add_child(_card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 13)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_child(v)

	var ico_center := CenterContainer.new()
	v.add_child(ico_center)
	var ico := TextureRect.new()
	ico.texture = ICON_TEX
	ico.custom_minimum_size = Vector2(124, 124)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico_center.add_child(ico)

	var title := UiTheme.make_label("D-ARK KNIGHT CHRONICLES 3", 30, UiTheme.ACCENT_GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	var sub := UiTheme.make_label(
		"11 Knightly Disciplines (Lv 1–100)  •  6 Dark-Fantasy Realms\nActive Clicker Combat & The Infamous [D] Keystrike Engine",
		13, UiTheme.TEXT_SOFT
	)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub)

	if GameState.has_existing_save:
		var preview_panel := PanelContainer.new()
		preview_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
			UiTheme.BG_CARD, UiTheme.BORDER_SLATE, 10, 1, 0, 14, 8
		))
		v.add_child(preview_panel)
		var preview_lbl := UiTheme.make_label(
			"Saved Knight  •  Total Lv %d  •  Combat %d  •  %s Coin" % [
				GameState.get_total_level(),
				GameState.get_combat_level(),
				GameData.format_number(GameState.gold),
			],
			13, UiTheme.ACCENT_CYAN
		)
		preview_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		preview_panel.add_child(preview_lbl)

		var cont_btn := Button.new()
		cont_btn.text = "CONTINUE CHRONICLE"
		cont_btn.custom_minimum_size = Vector2(0, 50)
		UiTheme.style_button(cont_btn, UiTheme.BORDER_EMERALD, 17, true, 10, 16, 10)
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
		UiTheme.style_button(play_btn, UiTheme.BORDER_GOLD, 18, true, 10, 16, 10)
		play_btn.pressed.connect(_on_new_pressed)
		v.add_child(play_btn)

	var opt_btn := Button.new()
	opt_btn.text = "SETTINGS & 4K DISPLAY"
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


func _update_card_size() -> void:
	if _card == null:
		return
	var vp: Vector2 = get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	var max_w: float = maxf(340.0, vp.x - 40.0)
	_card.custom_minimum_size = Vector2(clampf(vp.x * 0.44, minf(480.0, max_w), minf(580.0, max_w)), 0.0)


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
