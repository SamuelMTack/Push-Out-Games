class_name PortraitPanel
extends PanelContainer
## HuniePop-style side showcase panel that dynamically transitions across
## 3 unlockable stage images as the player reaches higher point thresholds.

signal stage_preview_selected(stage_idx: int)
signal fullscreen_requested(stage_idx: int)

var _level_idx: int = 0
var _level_data: Match3LevelData
var _accent: Color = UiThemeFactory.ACCENT_ROSE
var _thresholds: PackedInt32Array = PackedInt32Array([250, 600, 1000])
var _reached_stage: int = -1      # -1 = none yet, 0..2 = highest reached this run
var _displayed_stage: int = -1    # Currently shown stage (-1 = intro / frosted preview)
var _crop_to_fill: bool = false
var _start_stage_1_revealed: bool = false
var _has_custom_intro: bool = false

var _target_score: float = 0.0
var _display_score: float = 0.0
var _meter_pulse: float = 0.0
var _toast_timer: float = 0.0
var _quote_override_timer: float = 0.0
var _img_zoom_tween: Tween
var _img_fade_tween: Tween
var _flash_tween: Tween
var _toast_tween: Tween

var _frame_panel: PanelContainer
var _img_holder: Control
var _img_back: TextureRect
var _img_front: TextureRect
var _bg_tint_rect: ColorRect
var _locked_veil: ColorRect
var _locked_badge_label: Label
var _locked_sub_label: Label
var _flash_rect: ColorRect
var _fx_overlay: _PortraitFxOverlay

var _stage_pill_panel: PanelContainer
var _stage_pill_label: Label
var _inspect_btn: Button

var _toast_panel: PanelContainer
var _toast_label: Label

var _quote_panel: PanelContainer
var _quote_title_label: Label
var _quote_body_label: Label

var _name_label: Label
var _subtitle_label: Label
var _score_summary_label: Label
var _next_goal_label: Label
var _meter_canvas: _TierMeterCanvas
var _pip_buttons: Array[Button] = []


func _ready() -> void:
	_build_ui()


func _process(delta: float) -> void:
	if absf(_display_score - _target_score) > 0.25:
		_display_score = lerpf(_display_score, _target_score, minf(1.0, delta * 9.5))
		if absf(_display_score - _target_score) <= 0.5:
			_display_score = _target_score
		if _meter_canvas != null:
			_meter_canvas.set_score(_display_score)

	if _meter_pulse > 0.0:
		_meter_pulse = maxf(0.0, _meter_pulse - delta * 3.6)
		if _meter_canvas != null:
			_meter_canvas.set_pulse(_meter_pulse)

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_hide_toast()

	if _quote_override_timer > 0.0:
		_quote_override_timer -= delta
		if _quote_override_timer <= 0.0:
			_refresh_quote_for_displayed_stage()


func configure_level(level_idx: int) -> void:
	_level_idx = level_idx
	_level_data = GameState.get_level_data(level_idx)
	_accent = _level_data.accent_color
	_thresholds = _level_data.get_all_thresholds()
	_crop_to_fill = GameState.pack.portrait_crop_to_fill if GameState.pack != null else false
	_start_stage_1_revealed = GameState.pack.start_with_stage_1_revealed if GameState.pack != null else false
	_has_custom_intro = _level_data.intro_image != null

	_reached_stage = 0 if _start_stage_1_revealed else -1
	_displayed_stage = _reached_stage
	_target_score = 0.0
	_display_score = 0.0
	_meter_pulse = 0.0
	_toast_timer = 0.0
	_quote_override_timer = 0.0

	if _frame_panel == null:
		_build_ui()

	# Update panel styling with the level's signature accent color
	add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#1E152F", 0.96), _accent.darkened(0.28), 22, 2, 18, 16, 14
	))
	_frame_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#110B1C"), _accent.lightened(0.12), 18, 2, 10, 6, 6
	))
	_bg_tint_rect.color = _accent.darkened(0.78)

	var stretch: TextureRect.StretchMode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if _crop_to_fill else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_img_back.stretch_mode = stretch
	_img_front.stretch_mode = stretch

	_name_label.text = _level_data.level_title
	_subtitle_label.text = _level_data.subtitle

	_meter_canvas.configure(_thresholds, _accent)
	_meter_canvas.set_score(0.0)
	_fx_overlay.set_accent(_accent)

	_toast_panel.visible = false
	_toast_panel.modulate.a = 0.0
	_flash_rect.modulate.a = 0.0

	_apply_stage_image(_displayed_stage, false)
	_refresh_labels(0)
	_refresh_pip_buttons()


func set_score(score: int) -> void:
	_target_score = float(score)
	_refresh_labels(score)
	if _meter_canvas != null:
		_meter_canvas.set_reached_stage(_reached_stage)


func pulse_meter(strength: float = 0.85) -> void:
	_meter_pulse = minf(1.3, maxf(_meter_pulse, strength))
	if _meter_canvas != null:
		_meter_canvas.set_pulse(_meter_pulse)


func celebrate_combo(combo_step: int, is_favorite: bool) -> void:
	if _fx_overlay != null:
		_fx_overlay.emit_burst(6 + mini(combo_step * 3, 12), false)
	if _reached_stage < 0:
		return
	if combo_step >= 3:
		_show_temporary_quote("%d× Cascade!" % combo_step, "Whoa, what a dazzling chain!", 2.2)
	elif is_favorite and combo_step >= 2:
		_show_temporary_quote("Favorite Match!", "You remembered my favorite gem!", 1.8)


func reveal_stage(stage_idx: int, newly_unlocked_in_gallery: bool) -> void:
	var clamped: int = clampi(stage_idx, 0, 2)
	if clamped > _reached_stage:
		_reached_stage = clamped
	_displayed_stage = clamped
	_apply_stage_image(clamped, true)
	_refresh_pip_buttons()
	if _meter_canvas != null:
		_meter_canvas.set_reached_stage(_reached_stage)
	pulse_meter(1.3)

	# Radial flash + particle celebration
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_rect.color = _accent.lightened(0.62) if clamped < 2 else Color("#FFF3C4")
	_flash_rect.modulate.a = 0.88
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash_rect, "modulate:a", 0.0, 0.58).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if _fx_overlay != null:
		_fx_overlay.emit_burst(24 + clamped * 12, true)

	var toast_text: String = ""
	if newly_unlocked_in_gallery:
		toast_text = "★ IMAGE %d UNLOCKED  •  SAVED TO GALLERY" % (clamped + 1)
	else:
		toast_text = "★ IMAGE %d REACHED!" % (clamped + 1)
	_show_toast(toast_text, clamped == 2)
	_refresh_labels(int(round(_target_score)))


func get_meter_target_global_pos() -> Vector2:
	if _meter_canvas != null and _meter_canvas.is_inside_tree():
		var rect: Rect2 = _meter_canvas.get_global_rect()
		var max_pts: float = float(maxi(1, _thresholds[2]))
		var ratio: float = clampf(_target_score / max_pts, 0.06, 0.94)
		return Vector2(rect.position.x + rect.size.x * ratio, rect.position.y + rect.size.y * 0.5)
	return get_global_rect().get_center()


func _build_ui() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	# Header: Character name + subtitle + Stage pill
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	root.add_child(head)

	var name_col := VBoxContainer.new()
	name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_col.add_theme_constant_override("separation", 1)
	head.add_child(name_col)

	_name_label = Label.new()
	_name_label.text = "Hana"
	_name_label.add_theme_font_size_override("font_size", 21)
	_name_label.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	name_col.add_child(_name_label)

	_subtitle_label = Label.new()
	_subtitle_label.text = "Sakura Terrace"
	_subtitle_label.add_theme_font_size_override("font_size", 12)
	_subtitle_label.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	name_col.add_child(_subtitle_label)

	_stage_pill_panel = PanelContainer.new()
	_stage_pill_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stage_pill_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#2F1E48"), UiThemeFactory.BORDER_STRONG, 99, 1, 0, 12, 5
	))
	head.add_child(_stage_pill_panel)

	_stage_pill_label = Label.new()
	_stage_pill_label.text = "IMAGE 0 / 3"
	_stage_pill_label.add_theme_font_size_override("font_size", 12)
	_stage_pill_label.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	_stage_pill_panel.add_child(_stage_pill_label)

	# Tall framed showcase portrait
	_frame_panel = PanelContainer.new()
	_frame_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frame_panel.custom_minimum_size = Vector2(280, 320)
	root.add_child(_frame_panel)

	_img_holder = Control.new()
	_img_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_img_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_img_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_img_holder.clip_contents = true
	_frame_panel.add_child(_img_holder)

	_bg_tint_rect = ColorRect.new()
	_bg_tint_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_tint_rect.color = Color("#130C21")
	_bg_tint_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_img_holder.add_child(_bg_tint_rect)

	_img_back = TextureRect.new()
	_img_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_img_back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img_back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_img_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_img_holder.add_child(_img_back)

	_img_front = TextureRect.new()
	_img_front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_img_front.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img_front.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_img_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_img_holder.add_child(_img_front)

	# Click overlay for viewing an unlocked image fullscreen
	_inspect_btn = Button.new()
	_inspect_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiThemeFactory.make_empty_button(_inspect_btn)
	_inspect_btn.tooltip_text = "Click to zoom unlocked image"
	_inspect_btn.pressed.connect(func() -> void:
		if _displayed_stage >= 0:
			SfxPlayer.play_ui_click()
			fullscreen_requested.emit(_displayed_stage)
	)
	_img_holder.add_child(_inspect_btn)

	# Frosted mystery veil shown before Stage 1 threshold is reached
	_locked_veil = ColorRect.new()
	_locked_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_locked_veil.color = Color(0.06, 0.03, 0.11, 0.78)
	_locked_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_img_holder.add_child(_locked_veil)

	var lock_center := CenterContainer.new()
	lock_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lock_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_locked_veil.add_child(lock_center)

	var lock_card := PanelContainer.new()
	lock_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#1E1333", 0.92), UiThemeFactory.BORDER_STRONG, 18, 1, 14, 24, 18
	))
	lock_center.add_child(lock_card)

	var lock_col := VBoxContainer.new()
	lock_col.alignment = BoxContainer.ALIGNMENT_CENTER
	lock_col.add_theme_constant_override("separation", 6)
	lock_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_card.add_child(lock_col)

	var heart_icon := Label.new()
	heart_icon.text = "✦  🔒  ✦"
	heart_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heart_icon.add_theme_font_size_override("font_size", 22)
	heart_icon.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	lock_col.add_child(heart_icon)

	_locked_badge_label = Label.new()
	_locked_badge_label.text = "Reach 250 pts"
	_locked_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_locked_badge_label.add_theme_font_size_override("font_size", 18)
	_locked_badge_label.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	lock_col.add_child(_locked_badge_label)

	_locked_sub_label = Label.new()
	_locked_sub_label.text = "to reveal Image 1"
	_locked_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_locked_sub_label.add_theme_font_size_override("font_size", 13)
	_locked_sub_label.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	lock_col.add_child(_locked_sub_label)

	# Bottom speech/caption overlay inside frame
	var quote_margin := MarginContainer.new()
	quote_margin.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	quote_margin.add_theme_constant_override("margin_left", 10)
	quote_margin.add_theme_constant_override("margin_right", 10)
	quote_margin.add_theme_constant_override("margin_bottom", 10)
	quote_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_img_holder.add_child(quote_margin)

	_quote_panel = PanelContainer.new()
	_quote_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quote_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#140B22", 0.84), Color("#FFFFFF", 0.22), 12, 1, 6, 12, 8
	))
	quote_margin.add_child(_quote_panel)

	var q_col := VBoxContainer.new()
	q_col.add_theme_constant_override("separation", 2)
	q_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quote_panel.add_child(q_col)

	_quote_title_label = Label.new()
	_quote_title_label.text = "Stage I"
	_quote_title_label.add_theme_font_size_override("font_size", 12)
	_quote_title_label.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	q_col.add_child(_quote_title_label)

	_quote_body_label = Label.new()
	_quote_body_label.text = "Match gems to unlock all 3 portraits!"
	_quote_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote_body_label.add_theme_font_size_override("font_size", 12)
	_quote_body_label.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	q_col.add_child(_quote_body_label)

	# Top floating unlock toast banner
	var toast_margin := MarginContainer.new()
	toast_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	toast_margin.add_theme_constant_override("margin_left", 10)
	toast_margin.add_theme_constant_override("margin_right", 10)
	toast_margin.add_theme_constant_override("margin_top", 10)
	toast_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_img_holder.add_child(toast_margin)

	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#2E143B", 0.94), UiThemeFactory.ACCENT_GOLD, 99, 2, 10, 14, 6
	))
	toast_margin.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.text = "★ IMAGE 1 UNLOCKED!"
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 11)
	_toast_label.add_theme_color_override("font_color", Color("#FFF4CC"))
	_toast_panel.add_child(_toast_label)

	# Radial reveal flash layer
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color.WHITE
	_flash_rect.modulate.a = 0.0
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_img_holder.add_child(_flash_rect)

	# Custom heart & sparkle burst overlay
	_fx_overlay = _PortraitFxOverlay.new()
	_fx_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_img_holder.add_child(_fx_overlay)

	# --- 3-Tier Point Progress Section ---
	var meter_box := VBoxContainer.new()
	meter_box.add_theme_constant_override("separation", 6)
	root.add_child(meter_box)

	var meta_row := HBoxContainer.new()
	meter_box.add_child(meta_row)

	_score_summary_label = Label.new()
	_score_summary_label.text = "0 / 1,000 pts"
	_score_summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_score_summary_label.add_theme_font_size_override("font_size", 13)
	_score_summary_label.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	meta_row.add_child(_score_summary_label)

	_next_goal_label = Label.new()
	_next_goal_label.text = "250 pts to Image 1"
	_next_goal_label.add_theme_font_size_override("font_size", 12)
	_next_goal_label.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	meta_row.add_child(_next_goal_label)

	_meter_canvas = _TierMeterCanvas.new()
	_meter_canvas.custom_minimum_size = Vector2(0, 22)
	_meter_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meter_box.add_child(_meter_canvas)

	# 3 clickable Stage milestone pips
	var pip_row := HBoxContainer.new()
	pip_row.add_theme_constant_override("separation", 8)
	meter_box.add_child(pip_row)

	_pip_buttons.clear()
	for s in range(3):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 34)
		var stage_copy: int = s
		btn.pressed.connect(func() -> void:
			_on_pip_pressed(stage_copy)
		)
		pip_row.add_child(btn)
		_pip_buttons.append(btn)


func _on_pip_pressed(stage_idx: int) -> void:
	var can_view: bool = stage_idx <= _reached_stage or GameState.is_image_unlocked(_level_idx, stage_idx)
	if not can_view:
		SfxPlayer.play_invalid()
		return
	SfxPlayer.play_ui_click()
	_displayed_stage = stage_idx
	_apply_stage_image(stage_idx, true)
	_refresh_pip_buttons()
	stage_preview_selected.emit(stage_idx)


func _apply_stage_image(stage_idx: int, animate: bool) -> void:
	var target_tex: Texture2D
	if stage_idx < 0:
		target_tex = GameState.get_intro_texture(_level_idx)
		_locked_veil.visible = not _has_custom_intro
		_inspect_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_locked_badge_label.text = "Reach %s pts" % UiThemeFactory.format_points(_thresholds[0])
		_locked_sub_label.text = "to reveal Image 1"
	else:
		target_tex = GameState.get_stage_texture(_level_idx, stage_idx)
		_locked_veil.visible = false
		_inspect_btn.mouse_filter = Control.MOUSE_FILTER_STOP

	if not animate or _img_front.texture == null:
		_img_back.texture = target_tex
		_img_front.texture = target_tex
		_img_front.modulate.a = 1.0
		_img_front.scale = Vector2.ONE
	else:
		_img_back.texture = _img_front.texture
		_img_front.texture = target_tex
		_img_front.pivot_offset = _img_holder.size * 0.5
		_img_front.scale = Vector2(1.11, 1.11)
		_img_front.modulate.a = 0.0

		if _img_fade_tween != null and _img_fade_tween.is_valid():
			_img_fade_tween.kill()
		_img_fade_tween = create_tween()
		_img_fade_tween.tween_property(_img_front, "modulate:a", 1.0, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

		if _img_zoom_tween != null and _img_zoom_tween.is_valid():
			_img_zoom_tween.kill()
		_img_zoom_tween = create_tween()
		_img_zoom_tween.tween_property(_img_front, "scale", Vector2.ONE, 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	_refresh_quote_for_displayed_stage()


func _refresh_quote_for_displayed_stage() -> void:
	if _level_data == null:
		return
	if _displayed_stage < 0:
		_quote_title_label.text = "✦  PREVIEW"
		_quote_body_label.text = "Match gems to reach %s pts and unlock Image 1!" % UiThemeFactory.format_points(_thresholds[0])
		_quote_title_label.add_theme_color_override("font_color", _accent.lightened(0.45))
	else:
		var romans := PackedStringArray(["I", "II", "III"])
		var roman: String = romans[clampi(_displayed_stage, 0, 2)]
		var st_title: String = _level_data.get_stage_title(_displayed_stage)
		var st_cap: String = _level_data.get_stage_caption(_displayed_stage)
		_quote_title_label.text = "★  STAGE %s  •  %s" % [roman, st_title.to_upper()]
		_quote_title_label.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER if _displayed_stage == 2 else _accent.lightened(0.45))
		_quote_body_label.text = ("“%s”" % st_cap) if not st_cap.is_empty() else "Click portrait to inspect full size."


func _show_temporary_quote(title_text: String, body_text: String, duration: float) -> void:
	_quote_title_label.text = "♥  " + title_text.to_upper()
	_quote_title_label.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	_quote_body_label.text = "“%s”" % body_text
	_quote_override_timer = duration


func _show_toast(message: String, is_final: bool) -> void:
	_toast_label.text = message
	_toast_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color("#3A240B", 0.95) if is_final else Color("#2F1440", 0.94),
		UiThemeFactory.ACCENT_GOLD if is_final else _accent.lightened(0.25),
		99, 2, 12, 14, 6
	))
	_toast_panel.visible = true
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_panel.modulate.a = 0.0
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast_panel, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_toast_timer = 2.8


func _hide_toast() -> void:
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_toast_tween.tween_callback(func() -> void:
		if is_instance_valid(_toast_panel):
			_toast_panel.visible = false
	)


func _refresh_labels(score: int) -> void:
	var shown_count: int = clampi(_reached_stage + 1, 0, 3)
	_stage_pill_label.text = "IMAGE %d / 3" % shown_count
	if shown_count == 3:
		_stage_pill_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
			Color("#3D2B10"), UiThemeFactory.ACCENT_GOLD, 99, 2, 4, 12, 5
		))
		_stage_pill_label.add_theme_color_override("font_color", Color("#FFF2B8"))
	else:
		_stage_pill_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
			Color("#2D1D47"), _accent.darkened(0.15), 99, 1, 0, 12, 5
		))
		_stage_pill_label.add_theme_color_override("font_color", _accent.lightened(0.48))

	_score_summary_label.text = "%s / %s pts" % [
		UiThemeFactory.format_points(score),
		UiThemeFactory.format_points(_thresholds[2])
	]

	if _reached_stage < 2:
		var next_stage: int = _reached_stage + 1
		var rem: int = maxi(0, _thresholds[next_stage] - score)
		_next_goal_label.text = "%s to Image %d" % [UiThemeFactory.format_points(rem), next_stage + 1]
		_next_goal_label.add_theme_color_override("font_color", _accent.lightened(0.42))
	else:
		_next_goal_label.text = "★ All 3 Unlocked!"
		_next_goal_label.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)


func _refresh_pip_buttons() -> void:
	var romans: PackedStringArray = ["I", "II", "III"]
	for s in range(3):
		var btn: Button = _pip_buttons[s]
		var reached_now: bool = s <= _reached_stage
		var unlocked_ever: bool = GameState.is_image_unlocked(_level_idx, s)
		var is_active: bool = s == _displayed_stage
		var pts_txt: String = UiThemeFactory.format_points(_thresholds[s])
		var icon: String = "♥" if reached_now else ("★" if unlocked_ever else "🔒")
		btn.text = "%s %s · %s" % [icon, romans[s], pts_txt]
		var pip_accent: Color = UiThemeFactory.ACCENT_GOLD if s == 2 else _accent
		UiThemeFactory.style_secondary_button(
			btn, 10, 8, 5, 11, is_active or reached_now, pip_accent
		)
		if unlocked_ever and not reached_now:
			btn.tooltip_text = "Unlocked in Gallery — click to preview (%s pts to reach this run)" % pts_txt
		elif reached_now:
			btn.tooltip_text = "Stage %d reached — click to display" % (s + 1)
		else:
			btn.tooltip_text = "Reach %s points in this level to unlock Image %d" % [pts_txt, s + 1]


class _TierMeterCanvas extends Control:
	var _thresholds: PackedInt32Array = PackedInt32Array([250, 600, 1000])
	var _accent: Color = UiThemeFactory.ACCENT_ROSE
	var _score: float = 0.0
	var _reached_stage: int = -1
	var _pulse: float = 0.0

	func configure(thresholds: PackedInt32Array, accent: Color) -> void:
		_thresholds = thresholds
		_accent = accent
		_reached_stage = -1
		queue_redraw()

	func set_score(val: float) -> void:
		_score = maxf(0.0, val)
		queue_redraw()

	func set_reached_stage(st: int) -> void:
		_reached_stage = st
		queue_redraw()

	func set_pulse(p: float) -> void:
		_pulse = p
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 8.0 or h <= 4.0:
			return
		var bar_h: float = 12.0
		var bar_y: float = (h - bar_h) * 0.5
		var pad_x: float = 8.0
		var track_w: float = maxf(10.0, w - pad_x * 2.0)

		# Track background
		var track_rect := Rect2(pad_x, bar_y, track_w, bar_h)
		draw_rect(track_rect, Color("#120A20"), true)
		draw_circle(Vector2(pad_x, h * 0.5), bar_h * 0.5, Color("#120A20"))
		draw_circle(Vector2(pad_x + track_w, h * 0.5), bar_h * 0.5, Color("#120A20"))

		var max_pts: float = float(maxi(1, _thresholds[2]))
		var ratio: float = clampf(_score / max_pts, 0.0, 1.0)
		var fill_w: float = track_w * ratio

		if fill_w > 1.0:
			var fill_col: Color = _accent.lerp(UiThemeFactory.ACCENT_GOLD, clampf(ratio * 0.65, 0.0, 0.65))
			fill_col = fill_col.lightened(_pulse * 0.28)
			if _pulse > 0.05:
				draw_rect(
					Rect2(pad_x, bar_y - 2.5, fill_w, bar_h + 5.0),
					Color(fill_col.r, fill_col.g, fill_col.b, _pulse * 0.30),
					true
				)
			draw_circle(Vector2(pad_x, h * 0.5), bar_h * 0.5, fill_col)
			draw_rect(Rect2(pad_x, bar_y, fill_w, bar_h), fill_col, true)
			draw_circle(Vector2(pad_x + fill_w, h * 0.5), bar_h * 0.5, fill_col.lightened(0.22))
			# Top glossy highlight
			draw_rect(Rect2(pad_x + 1.0, bar_y + 1.5, maxf(0.0, fill_w - 2.0), 3.2), Color(1.0, 1.0, 1.0, 0.38), true)

		# Subtle border
		draw_rect(track_rect, Color(1.0, 1.0, 1.0, 0.14), false, 1.0)

		# 3 Stage threshold diamond milestones
		for s in range(3):
			var t_ratio: float = clampf(float(_thresholds[s]) / max_pts, 0.05, 1.0)
			var mx: float = pad_x + track_w * t_ratio
			var my: float = h * 0.5
			var lit: bool = s <= _reached_stage or _score >= float(_thresholds[s])
			var r: float = (8.5 if s == 2 else 7.2) + (_pulse * 1.4 if lit else 0.0)
			var col: Color = (UiThemeFactory.ACCENT_GOLD if s == 2 else _accent.lightened(0.35)) if lit else Color("#3E2F5C")
			var pts := PackedVector2Array([
				Vector2(mx, my - r),
				Vector2(mx + r, my),
				Vector2(mx, my + r),
				Vector2(mx - r, my),
			])
			draw_colored_polygon(pts, col)
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]),
				Color("#FFF6D6") if lit else Color("#705B96"), 1.6, true)


class _PortraitFxOverlay extends Control:
	var _accent: Color = UiThemeFactory.ACCENT_ROSE
	var _particles: Array[Dictionary] = []
	var _rings: Array[Dictionary] = []

	func set_accent(col: Color) -> void:
		_accent = col

	func emit_burst(count: int, with_ring: bool) -> void:
		var w: float = maxf(100.0, size.x)
		var h: float = maxf(100.0, size.y)
		var center := Vector2(w * 0.5, h * 0.45)
		if with_ring:
			_rings.append({
				"pos": center,
				"r": 16.0,
				"max_r": maxf(w, h) * 0.65,
				"life": 0.0,
				"dur": 0.58,
				"color": _accent.lightened(0.45),
			})
		for i in range(count):
			var is_heart: bool = (i % 3 == 0)
			var px: float = randf_range(w * 0.08, w * 0.92)
			var py: float = randf_range(h * 0.20, h * 0.88) if not with_ring else center.y + randf_range(-h * 0.25, h * 0.30)
			var vel := Vector2(randf_range(-58.0, 58.0), randf_range(-175.0, -68.0))
			var col: Color = UiThemeFactory.ACCENT_GOLD_HOVER if (i % 4 == 1) else (_accent.lightened(0.28) if is_heart else Color("#FFF8F0"))
			_particles.append({
				"pos": Vector2(px, py),
				"vel": vel,
				"sz": randf_range(5.5, 13.0),
				"life": 0.0,
				"dur": randf_range(0.75, 1.45),
				"heart": is_heart,
				"color": col,
				"phase": randf_range(0.0, TAU),
			})
		set_process(true)
		queue_redraw()

	func _ready() -> void:
		set_process(false)

	func _process(delta: float) -> void:
		for i in range(_particles.size() - 1, -1, -1):
			var p: Dictionary = _particles[i]
			p["life"] = float(p["life"]) + delta
			if float(p["life"]) >= float(p["dur"]):
				_particles.remove_at(i)
				continue
			var pos: Vector2 = p["pos"] as Vector2
			var vel: Vector2 = p["vel"] as Vector2
			var phase: float = float(p["phase"])
			pos += vel * delta
			pos.x += sin(float(p["life"]) * 5.0 + phase) * 24.0 * delta
			vel.y *= pow(0.52, delta)
			p["pos"] = pos
			p["vel"] = vel
			_particles[i] = p

		for i in range(_rings.size() - 1, -1, -1):
			var rg: Dictionary = _rings[i]
			rg["life"] = float(rg["life"]) + delta
			if float(rg["life"]) >= float(rg["dur"]):
				_rings.remove_at(i)
			else:
				_rings[i] = rg

		queue_redraw()
		if _particles.is_empty() and _rings.is_empty():
			set_process(false)

	func _draw() -> void:
		for rg in _rings:
			var t: float = clampf(float(rg["life"]) / float(rg["dur"]), 0.0, 1.0)
			var ease_t: float = 1.0 - pow(1.0 - t, 3.0)
			var rad: float = lerpf(float(rg["r"]), float(rg["max_r"]), ease_t)
			var c: Color = rg["color"] as Color
			c.a = (1.0 - t) * 0.72
			draw_arc(rg["pos"] as Vector2, rad, 0.0, TAU, 48, c, lerpf(6.0, 1.2, t), true)

		for p in _particles:
			var t: float = clampf(float(p["life"]) / float(p["dur"]), 0.0, 1.0)
			var alpha: float = sin(minf(1.0, t * 4.0) * PI * 0.5) * (1.0 - pow(t, 1.8))
			var c: Color = p["color"] as Color
			c.a = clampf(alpha, 0.0, 1.0)
			var pos: Vector2 = p["pos"] as Vector2
			var sz: float = float(p["sz"]) * (0.7 + 0.45 * sin(t * PI))
			if bool(p["heart"]):
				_draw_mini_heart(pos, sz, c)
			else:
				_draw_sparkle(pos, sz, c)

	func _draw_sparkle(pos: Vector2, sz: float, col: Color) -> void:
		var k: float = sz * 0.28
		var pts := PackedVector2Array([
			pos + Vector2(0.0, -sz),
			pos + Vector2(k, -k),
			pos + Vector2(sz, 0.0),
			pos + Vector2(k, k),
			pos + Vector2(0.0, sz),
			pos + Vector2(-k, k),
			pos + Vector2(-sz, 0.0),
			pos + Vector2(-k, -k),
		])
		draw_colored_polygon(pts, col)

	func _draw_mini_heart(pos: Vector2, sz: float, col: Color) -> void:
		var r: float = sz * 0.44
		draw_circle(pos + Vector2(-r * 0.75, -r * 0.35), r, col)
		draw_circle(pos + Vector2(r * 0.75, -r * 0.35), r, col)
		var tri := PackedVector2Array([
			pos + Vector2(-sz * 0.74, -r * 0.08),
			pos + Vector2(sz * 0.74, -r * 0.08),
			pos + Vector2(0.0, sz * 0.78),
		])
		draw_colored_polygon(tri, col)
