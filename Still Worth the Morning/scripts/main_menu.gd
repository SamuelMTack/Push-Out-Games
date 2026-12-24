extends Control
## Main Menu for Still Worth the Morning.
## Displays the painted Lantern Festival pier with live rising golden lantern particles,
## name customization for New Story, Continue/Load bookmarks, Memories Gallery, and Settings.

var _bg_rect: TextureRect
var _atmo_rect: ColorRect
var _particles: AmbientParticles
var _continue_btn: Button
var _gallery_btn: Button
var _meta_lbl: Label
var _drift_t: float = 0.0


func _ready() -> void:
	GameSettings.set_music_track("morning")
	_build_scene()
	_refresh_meta_ui()
	GameSettings.saves_changed.connect(_refresh_meta_ui)


func _exit_tree() -> void:
	if GameSettings.saves_changed.is_connected(_refresh_meta_ui):
		GameSettings.saves_changed.disconnect(_refresh_meta_ui)


func _build_scene() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Fullscreen painted festival dawn backdrop
	_bg_rect = TextureRect.new()
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_rect.texture = load("res://assets/backgrounds/bg_festival.png")
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_rect)

	# Atmosphere shader (Floating lanterns & warm dawn bloom)
	_atmo_rect = ColorRect.new()
	_atmo_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_atmo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh: Shader = load("res://shaders/scene_atmosphere.gdshader")
	if sh != null:
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("mood_mode", 4)
		mat.set_shader_parameter("intensity", 1.0)
		mat.set_shader_parameter("warmth", 0.85)
		_atmo_rect.material = mat
	add_child(_atmo_rect)

	# Live rising miniature lantern & sparkle particles
	_particles = AmbientParticles.new()
	_particles.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_particles.set_mood(4)
	add_child(_particles)

	# Subtle warm left gradient scrim so menu typography gleams cleanly
	var left_scrim := ColorRect.new()
	left_scrim.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	left_scrim.offset_right = 560
	left_scrim.color = Color(0.05, 0.04, 0.08, 0.62)
	left_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(left_scrim)

	# Main layout margin
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 52)
	margin.add_theme_constant_override("margin_right", 52)
	margin.add_theme_constant_override("margin_top", 38)
	margin.add_theme_constant_override("margin_bottom", 34)
	add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 36)
	margin.add_child(hbox)

	# Left Title & Navigation Card
	var menu_panel := PanelContainer.new()
	menu_panel.custom_minimum_size = Vector2(448, 0)
	menu_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu_panel.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.09, 0.08, 0.12, 0.88), UiTheme.COL_GOLD, 20, 2, 30, 26, 20))
	hbox.add_child(menu_panel)

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 12)
	menu_panel.add_child(mv)

	# Emblem + Title Row
	var brand_row := HBoxContainer.new()
	brand_row.add_theme_constant_override("separation", 14)
	brand_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	mv.add_child(brand_row)

	var icon_frame := PanelContainer.new()
	icon_frame.custom_minimum_size = Vector2(74, 74)
	icon_frame.clip_contents = true
	icon_frame.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.06, 0.05, 0.08, 1.0), UiTheme.COL_GOLD, 14, 2, 2, 2, 6))
	brand_row.add_child(icon_frame)

	var icon_tex := TextureRect.new()
	icon_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	icon_tex.texture = load("res://assets/branding/still_worth_icon.png")
	icon_frame.add_child(icon_tex)

	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand_row.add_child(title_v)
	title_v.add_child(UiTheme.make_label("STILL WORTH", 14, UiTheme.COL_GOLD))
	title_v.add_child(UiTheme.make_label("The Morning", 34, UiTheme.COL_CREAM))

	var sub_lbl := UiTheme.make_label("A Cozy Visual Novel of Scars, Tea, and Loving Yourself Again", 14, UiTheme.COL_MUTED)
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mv.add_child(sub_lbl)
	mv.add_child(UiTheme.make_divider())

	# Primary CTA — Begin a New Morning
	var new_btn := Button.new()
	new_btn.text = "✦  Begin a New Morning"
	new_btn.custom_minimum_size = Vector2(0, 50)
	UiTheme.style_button(new_btn, UiTheme.COL_GOLD, true, 18, 12)
	UiTheme.attach_gold_shimmer(new_btn, 0.30)
	new_btn.pressed.connect(func() -> void:
		SfxPlayer.play("choice_select")
		_open_name_dialog()
	)
	mv.add_child(new_btn)

	# Continue Reading
	_continue_btn = Button.new()
	_continue_btn.text = "☀  Continue Reading"
	_continue_btn.custom_minimum_size = Vector2(0, 44)
	UiTheme.style_button(_continue_btn, UiTheme.COL_TEAL, false, 16, 10)
	_continue_btn.pressed.connect(_on_continue_pressed)
	mv.add_child(_continue_btn)

	# Load Bookmark
	var load_btn := Button.new()
	load_btn.text = "Load Bookmark"
	load_btn.custom_minimum_size = Vector2(0, 42)
	UiTheme.style_button(load_btn, UiTheme.COL_GOLD, false, 16, 10)
	load_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		VnModals.open_save_load(self, "load", Callable(), _launch_from_save)
	)
	mv.add_child(load_btn)

	# Memories & Endings Gallery
	_gallery_btn = Button.new()
	_gallery_btn.text = "Memories & Endings Gallery"
	_gallery_btn.custom_minimum_size = Vector2(0, 42)
	UiTheme.style_button(_gallery_btn, UiTheme.COL_ROSE, false, 16, 10)
	_gallery_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		VnModals.open_gallery(self)
	)
	mv.add_child(_gallery_btn)

	# Settings & Quit Row
	var foot_row := HBoxContainer.new()
	foot_row.add_theme_constant_override("separation", 10)
	mv.add_child(foot_row)

	var set_btn := Button.new()
	set_btn.text = "Settings"
	set_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_btn.custom_minimum_size = Vector2(0, 40)
	UiTheme.style_button(set_btn, UiTheme.COL_GOLD, false, 15, 10)
	set_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		VnModals.open_settings(self)
	)
	foot_row.add_child(set_btn)

	var quit_btn := Button.new()
	quit_btn.text = "Quit"
	quit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quit_btn.custom_minimum_size = Vector2(0, 40)
	UiTheme.style_button(quit_btn, UiTheme.COL_MUTED, false, 15, 10)
	quit_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		get_tree().quit()
	)
	foot_row.add_child(quit_btn)

	mv.add_child(UiTheme.make_divider(Color(0.95, 0.78, 0.42, 0.25), 1))
	_meta_lbl = UiTheme.make_label("", 12, UiTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	mv.add_child(_meta_lbl)

	# Right Side — Breathing poetic quote card floating gently near bottom-right
	var right_spacer := Control.new()
	right_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(right_spacer)

	var quote_card := PanelContainer.new()
	quote_card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	quote_card.offset_left = -460
	quote_card.offset_right = -40
	quote_card.offset_top = -126
	quote_card.offset_bottom = -34
	quote_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quote_card.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.08, 0.07, 0.11, 0.74), UiTheme.COL_GOLD_SOFT, 14, 1, 20, 14, 10))
	add_child(quote_card)

	var qv := VBoxContainer.new()
	qv.add_theme_constant_override("separation", 4)
	quote_card.add_child(qv)
	var q_txt := UiTheme.make_label("\"Broken once. Mended in liquid gold.\nStill worthy of the morning sun.\"", 16, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
	qv.add_child(q_txt)
	qv.add_child(UiTheme.make_label("Push-Out-Games · 5 Chapters · 3 Feel-Good Endings · F11 Fullscreen", 12, UiTheme.COL_GOLD, HORIZONTAL_ALIGNMENT_RIGHT))


func _refresh_meta_ui() -> void:
	var has_save: bool = GameSettings.has_any_save()
	_continue_btn.disabled = not has_save
	var end_count: int = GameSettings.unlocked_endings.size()
	var keep_count: int = GameSettings.unlocked_keepsakes.size()
	_gallery_btn.text = "Memories & Endings Gallery (%d/3)" % end_count
	_meta_lbl.text = "Endings Found: %d/3  ·  Keepsakes: %d/5  ·  Scenes: %d/4" % [end_count, keep_count, mini(4, GameSettings.unlocked_bgs.size())]


func _process(delta: float) -> void:
	if GameSettings.reduced_motion:
		_bg_rect.scale = Vector2.ONE
		return
	_drift_t += delta
	var s: float = 1.03 + 0.018 * sin(_drift_t * 0.18)
	_bg_rect.pivot_offset = _bg_rect.size * 0.5
	_bg_rect.scale = Vector2(s, s)


func _on_continue_pressed() -> void:
	var latest: String = GameSettings.get_latest_save_key()
	if latest.is_empty():
		return
	var payload: Dictionary = GameSettings.get_save_slot(latest)
	if payload.is_empty():
		return
	SfxPlayer.play("choice_select")
	_launch_from_save(payload)


func _launch_from_save(payload: Dictionary) -> void:
	GameSettings.pending_load_state = payload
	get_tree().change_scene_to_file("res://scenes/story_stage.tscn")


func _open_name_dialog() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.05, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(520, 290)
	card.add_theme_stylebox_override("panel", UiTheme.make_box(UiTheme.COL_BG_DEEP, UiTheme.COL_GOLD, 18, 2, 28, 24, 20))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

	v.add_child(UiTheme.make_label("Welcome to The Mended Wick", 24, UiTheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var intro := UiTheme.make_label("What name do the townsfolk of Sunbreak Cove call you?\n(Leave as Rowan or enter your own name.)", 15, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(intro)

	var name_edit := LineEdit.new()
	name_edit.text = GameSettings.pending_player_name
	name_edit.placeholder_text = "Rowan"
	name_edit.max_length = 20
	name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_edit.custom_minimum_size = Vector2(0, 44)
	name_edit.add_theme_font_size_override("font_size", 20)
	name_edit.add_theme_color_override("font_color", UiTheme.COL_CREAM)
	name_edit.add_theme_stylebox_override("normal", UiTheme.make_box(Color(0.14, 0.12, 0.17, 0.96), UiTheme.COL_GOLD_SOFT, 10, 2, 14, 8, 2))
	name_edit.add_theme_stylebox_override("focus", UiTheme.make_box(Color(0.18, 0.15, 0.21, 0.98), UiTheme.COL_GOLD, 10, 2, 14, 8, 4))
	v.add_child(name_edit)

	var start_fn := func() -> void:
		var chosen: String = name_edit.text.strip_edges()
		if chosen.is_empty():
			chosen = "Rowan"
		GameSettings.pending_player_name = chosen
		GameSettings.pending_load_state = {}
		SfxPlayer.play("chapter")
		get_tree().change_scene_to_file("res://scenes/story_stage.tscn")

	name_edit.text_submitted.connect(func(_t: String) -> void:
		start_fn.call()
	)

	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 12)
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(btns)

	var cancel_b := Button.new()
	cancel_b.text = "Back"
	cancel_b.custom_minimum_size = Vector2(140, 42)
	UiTheme.style_button(cancel_b, UiTheme.COL_MUTED, false, 15, 10)
	cancel_b.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		dim.queue_free()
	)
	btns.add_child(cancel_b)

	var go_b := Button.new()
	go_b.text = "Open the Shutters ✦"
	go_b.custom_minimum_size = Vector2(220, 42)
	UiTheme.style_button(go_b, UiTheme.COL_GOLD, true, 16, 10)
	UiTheme.attach_gold_shimmer(go_b, 0.28)
	go_b.pressed.connect(start_fn)
	btns.add_child(go_b)

	name_edit.grab_focus()
	name_edit.select_all()
