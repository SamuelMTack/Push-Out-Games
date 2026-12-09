extends Control
## Main Menu for Toilet Aim Game (Golden Stream — Opacity Skin Edition).
## Features PushOutGames branding, difficulty selector, career stats, Play Arcade / Endless,
## direct access to the Token Shop & Toilet Skin Upload Studio, and a live animated
## 3D-shaded Toilet showcase displaying your currently equipped Opacity Skin!

var _time_sec: float = 0.0
var _water_mat: ShaderMaterial
var _toilet_mat: ShaderMaterial
var _skin_badge_lbl: Label
var _stats_lbl: Label
var _skin_btn: Button
var _diff_btns: Array[Button] = []

var _skin_modal: SkinStudioModal
var _upgrades_modal: UpgradesModal
var _settings_modal: SettingsModal


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	SfxPlayer.stop_stream_audio()
	_build_ui()
	GameState.economy_changed.connect(_refresh_all)
	GameState.skin_changed.connect(_refresh_all)
	GameState.settings_changed.connect(_refresh_all)
	_refresh_all()


func _process(delta: float) -> void:
	_time_sec += minf(delta, 0.05)
	if _water_mat != null:
		_water_mat.set_shader_parameter("time_sec", _time_sec)
		_water_mat.set_shader_parameter("bullseye_glow", 0.42 + 0.32 * sin(_time_sec * 3.2))
		var r_age: float = fmod(_time_sec, 1.45)
		_water_mat.set_shader_parameter("ripple_0", Vector4(0.5, 0.5, r_age, 0.75))
	if _toilet_mat != null:
		_toilet_mat.set_shader_parameter("time_sec", _time_sec)
	queue_redraw()


func _draw() -> void:
	var sz: Vector2 = size
	# Stylish tiled bathroom slate gradient backdrop
	draw_rect(Rect2(Vector2.ZERO, sz), UiThemeFactory.BG_VOID)
	var step_px: float = 64.0
	var cols: int = int(ceil(sz.x / step_px)) + 1
	var rows: int = int(ceil(sz.y / step_px)) + 1
	for r in range(rows):
		for c in range(cols):
			var alt: bool = ((r + c) & 1) == 0
			var col: Color = Color(0.065, 0.12, 0.19, 0.52) if alt else Color(0.045, 0.088, 0.145, 0.52)
			draw_rect(Rect2(float(c) * step_px + 1.0, float(r) * step_px + 1.0, step_px - 2.0, step_px - 2.0), col)
	# Soft golden-aqua ambient spotlight halos
	draw_circle(Vector2(sz.x * 0.72, sz.y * 0.52), 290.0, Color(0.22, 0.78, 0.98, 0.07))
	draw_circle(Vector2(sz.x * 0.28, sz.y * 0.35), 260.0, Color(1.0, 0.82, 0.22, 0.06))


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 42)
	margin.add_theme_constant_override("margin_right", 42)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	add_child(margin)

	var root_h := HBoxContainer.new()
	root_h.add_theme_constant_override("separation", 32)
	margin.add_child(root_h)

	# --- LEFT HERO COLUMN ---
	var left_v := VBoxContainer.new()
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_v.add_theme_constant_override("separation", 14)
	root_h.add_child(left_v)

	# Brand Row
	var brand_h := HBoxContainer.new()
	brand_h.add_theme_constant_override("separation", 12)
	left_v.add_child(brand_h)

	var logo_tex: Texture2D = ImageUploadUtil.load_texture_from_path("res://assets/branding/PushOutGames Logo.png", 256)
	if logo_tex != null:
		var logo_bg := PanelContainer.new()
		logo_bg.custom_minimum_size = Vector2(54.0, 54.0)
		logo_bg.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#FFFFFF"), UiThemeFactory.ACCENT_GOLD, 12, 2, 6, 4, 4))
		brand_h.add_child(logo_bg)
		var l_tr := TextureRect.new()
		l_tr.texture = logo_tex
		l_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		l_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		l_tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l_tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
		logo_bg.add_child(l_tr)

	var b_titles := VBoxContainer.new()
	b_titles.add_theme_constant_override("separation", 1)
	brand_h.add_child(b_titles)
	b_titles.add_child(UiThemeFactory.make_label("PUSH OUT GAMES PRESENTS", 11, UiThemeFactory.ACCENT_AQUA, true))
	b_titles.add_child(UiThemeFactory.make_label("GOLDEN STREAM: TOILET AIM", 30, UiThemeFactory.ACCENT_GOLD, true))
	b_titles.add_child(UiThemeFactory.make_label("Fight chaotic random pulls with your mouse • Earn Points • Upload Custom Toilet Opacity Skins!", 13, UiThemeFactory.TEXT_SECONDARY))

	# How-to-Play Summary Card
	var loop_card := PanelContainer.new()
	loop_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.06, 0.115, 0.19, 0.90), UiThemeFactory.BORDER_SUBTLE, 14, 1, 8, 16, 12))
	left_v.add_child(loop_card)

	var loop_v := VBoxContainer.new()
	loop_v.add_theme_constant_override("separation", 5)
	loop_card.add_child(loop_v)
	loop_v.add_child(UiThemeFactory.make_label("HOW TO PLAY", 11, UiThemeFactory.ACCENT_GOLD, true))
	loop_v.add_child(UiThemeFactory.make_label("1. Steer your stream with the Mouse as random directional pulls yank it off-target.", 12, UiThemeFactory.TEXT_PRIMARY))
	loop_v.add_child(UiThemeFactory.make_label("2. The closer your stream lands to the water Bullseye center, the faster Points & Streaks climb!", 12, UiThemeFactory.TEXT_PRIMARY))
	loop_v.add_child(UiThemeFactory.make_label("3. Spend 1,000 PTS to buy Skin Tokens, then Upload ANY image as a 3D Toilet Opacity Skin!", 12, UiThemeFactory.ACCENT_MINT))

	# Difficulty Picker
	var diff_box := VBoxContainer.new()
	diff_box.add_theme_constant_override("separation", 6)
	left_v.add_child(diff_box)
	diff_box.add_child(UiThemeFactory.make_label("SELECT STREAM PULL DIFFICULTY", 11, UiThemeFactory.TEXT_MUTED, true))
	var diff_h := HBoxContainer.new()
	diff_h.add_theme_constant_override("separation", 8)
	diff_box.add_child(diff_h)
	_diff_btns.clear()
	for di in range(GameState.DIFFICULTY_NAMES.size()):
		var db := Button.new()
		db.text = GameState.DIFFICULTY_NAMES[di]
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var d_idx: int = di
		db.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			GameState.difficulty = d_idx
			GameState.notify_settings_changed()
		)
		diff_h.add_child(db)
		_diff_btns.append(db)

	# Action Buttons
	var play_row := HBoxContainer.new()
	play_row.add_theme_constant_override("separation", 12)
	left_v.add_child(play_row)

	var play_btn := Button.new()
	play_btn.text = "PLAY ARCADE ROUND  ▶"
	play_btn.custom_minimum_size = Vector2(0.0, 52.0)
	play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_primary_button(play_btn, 12, 20, 12, 17, UiThemeFactory.ACCENT_GOLD, true)
	play_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.endless_mode = false
		GameState.notify_settings_changed()
		get_tree().change_scene_to_file("res://scenes/toilet_game.tscn")
	)
	play_row.add_child(play_btn)

	var endless_btn := Button.new()
	endless_btn.text = "ENDLESS FREEPLAY ∞"
	endless_btn.custom_minimum_size = Vector2(205.0, 52.0)
	UiThemeFactory.style_secondary_button(endless_btn, 12, 16, 12, 14, UiThemeFactory.ACCENT_AQUA)
	endless_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.endless_mode = true
		GameState.notify_settings_changed()
		get_tree().change_scene_to_file("res://scenes/toilet_game.tscn")
	)
	play_row.add_child(endless_btn)

	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 10)
	left_v.add_child(sub_row)

	_skin_btn = Button.new()
	_skin_btn.text = "TOILET SKIN STUDIO & TOKENS"
	_skin_btn.custom_minimum_size = Vector2(0.0, 44.0)
	_skin_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_primary_button(_skin_btn, 10, 16, 10, 14, UiThemeFactory.ACCENT_VIOLET, false)
	_skin_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_skin_modal.open_modal()
	)
	sub_row.add_child(_skin_btn)

	var upg_btn := Button.new()
	upg_btn.text = "UPGRADES"
	upg_btn.custom_minimum_size = Vector2(126.0, 44.0)
	UiThemeFactory.style_secondary_button(upg_btn, 10, 14, 10, 13, UiThemeFactory.ACCENT_GOLD)
	upg_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_upgrades_modal.open_modal()
	)
	sub_row.add_child(upg_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS"
	set_btn.custom_minimum_size = Vector2(114.0, 44.0)
	UiThemeFactory.style_secondary_button(set_btn, 10, 14, 10, 13)
	set_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_settings_modal.open_modal()
	)
	sub_row.add_child(set_btn)

	# Career Stats Strip
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_v.add_child(spacer)

	var stats_panel := PanelContainer.new()
	stats_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.055, 0.105, 0.17, 0.92), UiThemeFactory.BORDER_SUBTLE, 12, 1, 4, 16, 10))
	left_v.add_child(stats_panel)
	_stats_lbl = UiThemeFactory.make_label("", 12, UiThemeFactory.TEXT_SECONDARY)
	stats_panel.add_child(_stats_lbl)

	# --- RIGHT LIVE SKINNED TOILET SHOWCASE ---
	var right_card := PanelContainer.new()
	right_card.custom_minimum_size = Vector2(430.0, 0.0)
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.065, 0.125, 0.20, 0.92), UiThemeFactory.BORDER_STRONG, 18, 2, 18, 18, 18))
	root_h.add_child(right_card)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right_card.add_child(rv)

	var sh_top := UiThemeFactory.make_label("YOUR EQUIPPED TOILET", 12, UiThemeFactory.ACCENT_AQUA, true)
	sh_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(sh_top)

	_skin_badge_lbl = UiThemeFactory.make_label("Classic Porcelain", 19, UiThemeFactory.TEXT_PRIMARY, true)
	_skin_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(_skin_badge_lbl)

	var stage := CenterContainer.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_child(stage)

	var holder := Control.new()
	holder.custom_minimum_size = Vector2(340.0, 402.0)
	stage.add_child(holder)

	_water_mat = ShaderMaterial.new()
	_water_mat.shader = GameState.get_toilet_water_shader()
	_water_mat.set_shader_parameter("show_target_rings", 0.85)
	var water_c := ColorRect.new()
	water_c.material = _water_mat
	var ww: float = ToiletArtBuilder.WATER_RADII_UV.x * 2.0 * 1.12 * 340.0
	var wh: float = ToiletArtBuilder.WATER_RADII_UV.y * 2.0 * 1.12 * 402.0
	water_c.position = Vector2(ToiletArtBuilder.WATER_CENTER_UV.x * 340.0 - ww * 0.5, ToiletArtBuilder.WATER_CENTER_UV.y * 402.0 - wh * 0.5)
	water_c.size = Vector2(ww, wh)
	holder.add_child(water_c)

	_toilet_mat = ShaderMaterial.new()
	_toilet_mat.shader = GameState.get_toilet_skin_shader()
	var toilet_c := TextureRect.new()
	toilet_c.texture = GameState.base_porcelain_tex
	toilet_c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	toilet_c.stretch_mode = TextureRect.STRETCH_SCALE
	toilet_c.position = Vector2.ZERO
	toilet_c.size = Vector2(340.0, 402.0)
	toilet_c.material = _toilet_mat
	holder.add_child(toilet_c)

	var foot_hint := UiThemeFactory.make_label("Upload any PNG/JPG/WEBP in Skin Studio to reimage this toilet!", 11, UiThemeFactory.TEXT_MUTED)
	foot_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(foot_hint)

	# Modals
	_skin_modal = SkinStudioModal.new()
	add_child(_skin_modal)

	_upgrades_modal = UpgradesModal.new()
	add_child(_upgrades_modal)

	_settings_modal = SettingsModal.new()
	add_child(_settings_modal)


func _refresh_all() -> void:
	if _toilet_mat != null:
		GameState.apply_skin_to_material(_toilet_mat)
	if _skin_badge_lbl != null:
		_skin_badge_lbl.text = GameState.get_skin_display_name(GameState.active_skin_id)
	if _stats_lbl != null:
		_stats_lbl.text = "BANK: %s PTS   •   TOKENS: %d   •   UPLOADED SKINS: %d   •   BEST ROUND: %s PTS   •   BEST ACC: %.0f%%" % [
			NumberFormatter.format_int(GameState.points),
			GameState.skin_tokens,
			GameState.custom_skins.size(),
			NumberFormatter.format_int(GameState.best_round_score),
			GameState.best_accuracy,
		]
	if _skin_btn != null:
		if GameState.skin_tokens > 0:
			_skin_btn.text = "SKIN STUDIO & UPLOAD (%d TOKENS READY!)" % GameState.skin_tokens
			UiThemeFactory.style_primary_button(_skin_btn, 10, 16, 10, 14, UiThemeFactory.ACCENT_MINT, true)
		elif GameState.can_buy_token(1):
			_skin_btn.text = "SKIN STUDIO — BUY TOKEN READY!"
			UiThemeFactory.style_primary_button(_skin_btn, 10, 16, 10, 14, UiThemeFactory.ACCENT_GOLD, true)
		else:
			_skin_btn.text = "TOILET SKIN STUDIO & TOKENS"
			UiThemeFactory.style_primary_button(_skin_btn, 10, 16, 10, 14, UiThemeFactory.ACCENT_VIOLET, false)
	for di in range(_diff_btns.size()):
		UiThemeFactory.style_pill_toggle(_diff_btns[di], di == GameState.difficulty, UiThemeFactory.ACCENT_GOLD, 12, 10, 7)
