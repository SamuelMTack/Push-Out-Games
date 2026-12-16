extends Control
## Atmospheric Obsidian & Gold Royal Vault Main Menu for Kings Chamber.
## Features a live procedural keyhole crest with orbiting enchanted keys,
## persistent Token/Record strip, and instant access to the Permanent Buffs Vault & Codex.

const BACKDROP_SHADER := preload("res://shaders/chamber_backdrop.gdshader")

var _bg_mat: ShaderMaterial
var _crest_canvas: Control
var _card: PanelContainer
var _time: float = 0.0
var _orbit_keys: Array[Dictionary] = []

var _tokens_lbl: Label
var _record_lbl: Label
var _ranks_lbl: Label
var _vault_btn: Button
var _modal_layer: Control


func _ready() -> void:
	_orbit_keys = [
		GameData.get_key_def("kings_signet"),
		GameData.get_key_def("obsidian_master"),
		GameData.get_key_def("gilded_royal"),
		GameData.get_key_def("glass_phantom"),
		GameData.get_key_def("blood_forged"),
		GameData.get_key_def("jesters_trick"),
	]
	_build_ui()
	_update_responsive_layout()
	_refresh_stats()
	resized.connect(_update_responsive_layout)
	GameState.tokens_changed.connect(_on_state_updated)
	GameState.upgrades_changed.connect(_on_upgrades_updated)


func _exit_tree() -> void:
	if GameState.tokens_changed.is_connected(_on_state_updated):
		GameState.tokens_changed.disconnect(_on_state_updated)
	if GameState.upgrades_changed.is_connected(_on_upgrades_updated):
		GameState.upgrades_changed.disconnect(_on_upgrades_updated)


func _on_state_updated(_v: int) -> void:
	_refresh_stats()


func _on_upgrades_updated() -> void:
	_refresh_stats()


func _process(delta: float) -> void:
	_time += delta
	if _bg_mat != null:
		_bg_mat.set_shader_parameter("time_sec", _time)
	if _crest_canvas != null:
		_crest_canvas.queue_redraw()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_mat = ShaderMaterial.new()
	_bg_mat.shader = BACKDROP_SHADER
	bg.material = _bg_mat
	add_child(bg)

	# Full-screen procedural animated crest & floating keys behind UI
	_crest_canvas = Control.new()
	_crest_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crest_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crest_canvas.draw.connect(_draw_menu_art)
	add_child(_crest_canvas)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(560, 520)
	_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color(0.068, 0.052, 0.095, 0.90), UiThemeFactory.BORDER_GOLD, 18, 2, 24, 30, 24
	))
	center.add_child(_card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_card.add_child(v)

	var crown_lbl := UiThemeFactory.make_label("♛", 34, UiThemeFactory.ACCENT_GOLD, true)
	crown_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(crown_lbl)

	var title := UiThemeFactory.make_label("KINGS CHAMBER", 42, UiThemeFactory.ACCENT_GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	var tagline := UiThemeFactory.make_label(
		"A Random Key-to-Lock Guessing Roguelike • Enchant Keys • Unlock Infinite Vaults",
		13, UiThemeFactory.TEXT_WARM
	)
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(tagline)

	# Stats strip
	var stat_panel := PanelContainer.new()
	stat_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_CARD, UiThemeFactory.BORDER_IRON, 11, 1, 4, 14, 9
	))
	v.add_child(stat_panel)

	var stat_row := HBoxContainer.new()
	stat_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stat_row.add_theme_constant_override("separation", 24)
	stat_panel.add_child(stat_row)

	_tokens_lbl = UiThemeFactory.make_label("♛ 0 Tokens", 15, UiThemeFactory.ACCENT_GOLD, true)
	stat_row.add_child(_tokens_lbl)
	_record_lbl = UiThemeFactory.make_label("Best: Door 0", 14, UiThemeFactory.ACCENT_EMERALD, true)
	stat_row.add_child(_record_lbl)
	_ranks_lbl = UiThemeFactory.make_label("Buffs: 0", 14, UiThemeFactory.ACCENT_VIOLET, true)
	stat_row.add_child(_ranks_lbl)

	var sp1 := Control.new()
	sp1.custom_minimum_size = Vector2(0, 4)
	v.add_child(sp1)

	# Primary Play Button
	var play_btn := Button.new()
	play_btn.text = "ENTER THE CHAMBER  (NEW RUN)"
	play_btn.custom_minimum_size = Vector2(0, 52)
	UiThemeFactory.style_primary_button(play_btn, UiThemeFactory.ACCENT_GOLD, 18, 12, 22, 12)
	play_btn.pressed.connect(func() -> void:
		SfxPlayer.play_unlock()
		get_tree().change_scene_to_file("res://scenes/chamber_game.tscn")
	)
	v.add_child(play_btn)

	# Permanent Buffs Treasury Button
	_vault_btn = Button.new()
	_vault_btn.text = "♛  THE KING'S TREASURY  (PERMANENT BUFFS)"
	_vault_btn.custom_minimum_size = Vector2(0, 46)
	UiThemeFactory.style_primary_button(_vault_btn, UiThemeFactory.ACCENT_VIOLET, 15, 11, 18, 10)
	_vault_btn.pressed.connect(_open_vault)
	v.add_child(_vault_btn)

	# Codex & Settings Row
	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 10)
	v.add_child(sub_row)

	var codex_btn := Button.new()
	codex_btn.text = "LOCKSMITH'S CODEX"
	codex_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	codex_btn.custom_minimum_size = Vector2(0, 40)
	UiThemeFactory.style_secondary_button(codex_btn, UiThemeFactory.BORDER_GOLD, 14, 10, 14, 8)
	codex_btn.pressed.connect(_open_codex)
	sub_row.add_child(codex_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS"
	set_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_btn.custom_minimum_size = Vector2(0, 40)
	UiThemeFactory.style_secondary_button(set_btn, UiThemeFactory.BORDER_IRON, 14, 10, 14, 8)
	set_btn.pressed.connect(_open_settings)
	sub_row.add_child(set_btn)

	var quit_btn := Button.new()
	quit_btn.text = "QUIT"
	quit_btn.custom_minimum_size = Vector2(0, 36)
	UiThemeFactory.style_secondary_button(quit_btn, UiThemeFactory.ACCENT_CRIMSON, 13, 9, 14, 6)
	quit_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		get_tree().quit()
	)
	v.add_child(quit_btn)

	var footer := UiThemeFactory.make_label("Godot 4.8 • Push Out Games • Keys • Arcane Cards • Permanent Royal Vault", 11, UiThemeFactory.TEXT_MUTED)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(footer)

	# Modal layer
	_modal_layer = Control.new()
	_modal_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_modal_layer)


func _refresh_stats() -> void:
	if _tokens_lbl == null:
		return
	_tokens_lbl.text = "♛ %d Tokens" % GameState.tokens
	_record_lbl.text = "Best: Door %d" % GameState.best_doorway
	_ranks_lbl.text = "Buff Ranks: %d" % GameState.get_total_upgrade_ranks()
	var affordable := 0
	for def in GameData.PERMANENT_UPGRADES:
		if GameState.can_buy_upgrade(String(def["id"])):
			affordable += 1
	if affordable > 0:
		_vault_btn.text = "♛  KING'S TREASURY  (%d Upgrades Affordable!)" % affordable
	else:
		_vault_btn.text = "♛  THE KING'S TREASURY  (PERMANENT BUFFS)"


func _update_responsive_layout() -> void:
	if _card == null:
		return
	var vp := get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	var max_w := maxf(360.0, vp.x - 32.0)
	var max_h := maxf(360.0, vp.y - 32.0)
	var target_w := clampf(vp.x * 0.44, minf(480.0, max_w), minf(640.0, max_w))
	var target_h := clampf(vp.y * 0.72, minf(460.0, max_h), minf(580.0, max_h))
	_card.custom_minimum_size = Vector2(target_w, target_h)


func _draw_menu_art() -> void:
	var c := _crest_canvas.size * 0.5
	var s := maxf(0.65, minf(_crest_canvas.size.x / 1280.0, _crest_canvas.size.y / 720.0))
	var rad_x := minf(_crest_canvas.size.x * 0.40, 460.0 * s)
	var rad_y := minf(_crest_canvas.size.y * 0.39, 270.0 * s)

	# Subtle ornate golden rings behind the menu panel (128 segments for crisp 4K curves)
	_crest_canvas.draw_arc(c, 310.0 * s, 0.0, TAU, 128, Color(0.85, 0.66, 0.30, 0.14), 2.0 * s, true)
	_crest_canvas.draw_arc(c, 345.0 * s, 0.0, TAU, 128, Color(0.72, 0.48, 0.96, 0.10), 1.5 * s, true)

	# Orbiting procedural ornate keys
	for i in range(_orbit_keys.size()):
		var ang := _time * 0.24 + float(i) * (TAU / float(_orbit_keys.size()))
		var pos := c + Vector2(cos(ang) * rad_x, sin(ang) * rad_y)
		var rot := ang + PI * 0.5 + sin(_time * 1.6 + float(i)) * 0.12
		KeyVisual.draw_key_icon(_crest_canvas, pos, 1.35 * s, _orbit_keys[i], _time, rot, i == 0, false)


func _open_vault() -> void:
	SfxPlayer.play_ui_click()
	var m := VaultShopModal.new()
	_modal_layer.add_child(m)


func _open_codex() -> void:
	SfxPlayer.play_ui_click()
	var m := CodexModal.new()
	_modal_layer.add_child(m)


func _open_settings() -> void:
	SfxPlayer.play_ui_click()
	var m := SettingsModal.new()
	_modal_layer.add_child(m)
