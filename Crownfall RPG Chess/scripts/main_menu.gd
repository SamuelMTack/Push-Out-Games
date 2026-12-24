extends Control
## Main Menu for Crownfall RPG Chess.
## Showcases painted cathedral chess artwork, floating embers, match mode selector
## (vs 3-Tier AI, Champion Blitz, Obsidian Boss Trial, Local 2-Player), career record,
## and 4K Display & Audio Settings.

const ICON_TEX := preload("res://assets/branding/crownfall_icon.png")
const TITLE_BG_TEX := preload("res://assets/art/crownfall_title_art.png")
const SHIMMER_SHADER := preload("res://shaders/arcane_shimmer.gdshader")
const SETTINGS_MODAL_SCRIPT := preload("res://scripts/settings_modal.gd")

var _card: PanelContainer
var _ember_layer: Control
var _mode_buttons: Dictionary = {}
var _mode_desc_lbl: Label
var _motes: Array[Dictionary] = []
var _time: float = 0.0
var _settings_modal: Control = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	GameSettings.in_match_scene = false
	GameSettings.match_intense = false
	MusicManager.refresh_music()

	for _i in range(36):
		_motes.append({
			"nx": randf(),
			"ny": randf(),
			"r": randf_range(1.6, 4.0),
			"spd": randf_range(0.012, 0.036),
			"phase": randf() * TAU,
			"col": UiTheme.ACCENT_GOLD if randf() < 0.55 else UiTheme.ACCENT_PURPLE,
		})
	_build_ui()
	_refresh_mode_selection()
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
	for m in _motes:
		var px: float = float(m["nx"]) * w + sin(_time * 1.3 + float(m["phase"])) * 16.0
		var py: float = float(m["ny"]) * h
		var c: Color = m["col"]
		var al: float = 0.20 + 0.42 * (0.5 + 0.5 * sin(_time * 2.4 + float(m["phase"])))
		_ember_layer.draw_circle(Vector2(px, py), float(m["r"]) * 1.6, Color(c.r, c.g, c.b, al * 0.25))
		_ember_layer.draw_circle(Vector2(px, py), float(m["r"]), Color(c.r, c.g, c.b, al))


func _build_ui() -> void:
	var bg_tex := TextureRect.new()
	bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_tex.texture = TITLE_BG_TEX
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_tex)

	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.05, 0.03, 0.09, 0.58)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)

	_ember_layer = Control.new()
	_ember_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ember_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ember_layer.draw.connect(_draw_embers)
	add_child(_ember_layer)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(620, 560)
	_card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.08, 0.06, 0.13, 0.91), UiTheme.BORDER_GOLD, 18, 2, 26, 30, 22
	))
	center.add_child(_card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_card.add_child(v)

	# Crest + Title Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 14)
	hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(hdr)

	var ico := TextureRect.new()
	ico.texture = ICON_TEX
	ico.custom_minimum_size = Vector2(82, 82)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hdr.add_child(ico)

	var title_v := VBoxContainer.new()
	title_v.alignment = BoxContainer.ALIGNMENT_CENTER
	title_v.add_theme_constant_override("separation", 3)
	hdr.add_child(title_v)
	title_v.add_child(UiTheme.make_label("CROWNFALL RPG CHESS", 30, UiTheme.ACCENT_GOLD, true))
	title_v.add_child(UiTheme.make_label("Capture Foes • Earn Hero XP • Unleash 6 Class Abilities", 13, UiTheme.TEXT_SOFT))

	# Career record strip
	var rec_lbl := UiTheme.make_label(
		"Record: %dW – %dL – %dD  •  Captures: %d  •  Abilities Cast: %d  •  Peak Hero Lv.%d" % [
			GameSettings.career_wins,
			GameSettings.career_losses,
			GameSettings.career_draws,
			GameSettings.career_captures,
			GameSettings.career_abilities_cast,
			GameSettings.career_max_hero_level,
		],
		12, UiTheme.ACCENT_CYAN
	)
	rec_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rec_lbl)

	v.add_child(HSeparator.new())
	v.add_child(UiTheme.make_label("SELECT BATTLE MODE", 12, UiTheme.ACCENT_GOLD, true))

	# 2-column grid of all 6 match modes
	var m_grid := GridContainer.new()
	m_grid.columns = 2
	m_grid.add_theme_constant_override("h_separation", 8)
	m_grid.add_theme_constant_override("v_separation", 8)
	v.add_child(m_grid)

	for m in RpgData.MATCH_MODES:
		var mid: String = String(m["id"])
		var b := Button.new()
		b.text = String(m["name"])
		b.custom_minimum_size = Vector2(0, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			GameSettings.selected_mode_id = mid
			GameSettings.save_data()
			_refresh_mode_selection()
		)
		m_grid.add_child(b)
		_mode_buttons[mid] = b

	var desc_panel := PanelContainer.new()
	desc_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_CARD, UiTheme.BORDER_SLATE, 9, 1, 0, 12, 8
	))
	v.add_child(desc_panel)
	_mode_desc_lbl = UiTheme.make_label("", 12, UiTheme.TEXT_IVORY)
	_mode_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_panel.add_child(_mode_desc_lbl)

	# Primary Play CTA with diagonal shimmer
	var play_btn := Button.new()
	play_btn.text = "ENTER THE THRONE ROOM"
	play_btn.custom_minimum_size = Vector2(0, 50)
	play_btn.clip_contents = true
	UiTheme.style_button(play_btn, UiTheme.BORDER_GOLD, 18, true, 10, 16, 10)
	_attach_shimmer(play_btn, Color(1.0, 0.90, 0.52, 1.0), 0.28)
	play_btn.pressed.connect(_on_play_pressed)
	v.add_child(play_btn)

	# Secondary row
	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 10)
	v.add_child(bot_row)

	var opt_btn := Button.new()
	opt_btn.text = "SETTINGS, MUSIC & 4K"
	opt_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt_btn.custom_minimum_size = Vector2(0, 40)
	UiTheme.style_button(opt_btn, UiTheme.BORDER_CYAN, 13, false, 9, 12, 6)
	opt_btn.pressed.connect(_on_settings_pressed)
	bot_row.add_child(opt_btn)

	if not OS.has_feature("web"):
		var quit_btn := Button.new()
		quit_btn.text = "QUIT"
		quit_btn.custom_minimum_size = Vector2(130, 40)
		UiTheme.style_button(quit_btn, UiTheme.BORDER_SLATE, 13, false, 9, 12, 6)
		quit_btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			get_tree().quit()
		)
		bot_row.add_child(quit_btn)

	var foot := UiTheme.make_label("Push-Out Games  •  Press [Q] in-match to cast Hero Abilities  •  Press F11 for 4K Fullscreen", 11, UiTheme.TEXT_MUTED)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(foot)


func _attach_shimmer(target: Control, sheen: Color, intensity: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SHIMMER_SHADER
	mat.set_shader_parameter("sheen_color", sheen)
	mat.set_shader_parameter("speed", 0.48)
	mat.set_shader_parameter("intensity", intensity)
	var ov := ColorRect.new()
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.color = Color.WHITE
	ov.material = mat
	target.add_child(ov)


func _refresh_mode_selection() -> void:
	var sel_id: String = GameSettings.selected_mode_id
	var sel_def: Dictionary = RpgData.get_mode(sel_id)
	for m in RpgData.MATCH_MODES:
		var mid: String = String(m["id"])
		if _mode_buttons.has(mid):
			var is_sel: bool = (mid == sel_id)
			UiTheme.style_button(_mode_buttons[mid], m["accent"], 12, is_sel, 8, 10, 6)
	if _mode_desc_lbl != null:
		_mode_desc_lbl.text = "%s — %s" % [String(sel_def["name"]), String(sel_def["desc"])]


func _update_card_size() -> void:
	if _card == null:
		return
	var vp := get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	var max_w: float = maxf(440.0, vp.x - 40.0)
	_card.custom_minimum_size = Vector2(clampf(vp.x * 0.52, minf(580.0, max_w), minf(700.0, max_w)), 0.0)


func _on_play_pressed() -> void:
	SfxPlayer.play_ui_click()
	get_tree().change_scene_to_file("res://scenes/game_world.tscn")


func _on_settings_pressed() -> void:
	SfxPlayer.play_ui_click()
	if is_instance_valid(_settings_modal):
		return
	var modal: SettingsModal = SETTINGS_MODAL_SCRIPT.new() as SettingsModal
	modal.closed.connect(func() -> void: _settings_modal = null)
	add_child(modal)
	_settings_modal = modal
