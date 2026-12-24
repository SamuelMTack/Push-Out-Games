extends Control
## Interactive Visual Novel Stage for Still Worth the Morning.
## Renders crossfading painted scenes, GPU atmosphere shaders, ambient particles,
## 3-slot animated CharacterCards, typewriter dialogue with voice blips, branching choices,
## chapter title cards, keepsake toasts, Quick Save/Load, Auto/Skip, and Ending Epilogue cards.

var engine: VnEngine

# Backdrop crossfade & atmosphere
var _bg_a: TextureRect
var _bg_b: TextureRect
var _bg_active_a: bool = true
var _bg_fade_t: float = 1.0
var _current_bg_id: String = ""
var _atmo_rect: ColorRect
var _atmo_mat: ShaderMaterial
var _particles: AmbientParticles
var _drift_t: float = 0.0

# 3-slot character stage
var _char_cards: Dictionary = {}

# HUD & Dialogue UI
var _hud_layer: Control
var _chapter_pill: Label
var _dialogue_wrap: PanelContainer
var _name_panel: PanelContainer
var _name_lbl: Label
var _body_lbl: Label
var _continue_lbl: Label
var _choice_box: VBoxContainer
var _auto_btn: Button
var _skip_btn: Button
var _journal_btn: Button

# Overlays (Chapter Title Card, Keepsake Toast, Status Notice, Ending Card)
var _chapter_card: Control
var _chapter_title_lbl: Label
var _chapter_sub_lbl: Label
var _chapter_timer: float = 0.0
var _toast_panel: PanelContainer
var _toast_title: Label
var _toast_sub: Label
var _toast_timer: float = 0.0
var _ui_hidden: bool = false
var _ending_shown: bool = false
var _active_modal: Control = null

# Typewriter & Reading modes
var _full_text: String = ""
var _visible_float: float = 0.0
var _is_typing: bool = false
var _current_speaker_id: String = "narrator"
var _last_char_int: int = 0
var _auto_mode: bool = false
var _skip_mode: bool = false
var _auto_wait_t: float = 0.0
var _skip_tick_t: float = 0.0
var _awaiting_choice: bool = false


func _ready() -> void:
	engine = VnEngine.new()
	_build_ui()
	GameSettings.settings_changed.connect(_on_settings_changed)
	_on_settings_changed()

	var result: Dictionary = {}
	if not GameSettings.pending_load_state.is_empty():
		var payload: Dictionary = GameSettings.pending_load_state.duplicate(true)
		GameSettings.pending_load_state = {}
		result = engine.deserialize(payload)
	else:
		result = engine.start_new(GameSettings.pending_player_name)

	_apply_step_result(result, true)


func _exit_tree() -> void:
	if GameSettings.settings_changed.is_connected(_on_settings_changed):
		GameSettings.settings_changed.disconnect(_on_settings_changed)


func _on_settings_changed() -> void:
	if _atmo_mat != null:
		_atmo_mat.set_shader_parameter("reduced_motion", 1.0 if GameSettings.reduced_motion else 0.0)


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Dual crossfading painted background layers
	_bg_a = TextureRect.new()
	_bg_a.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_a.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_a.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_a)

	_bg_b = TextureRect.new()
	_bg_b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_b.modulate.a = 0.0
	add_child(_bg_b)

	# Dynamic GPU atmosphere overlay
	_atmo_rect = ColorRect.new()
	_atmo_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_atmo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh: Shader = load("res://shaders/scene_atmosphere.gdshader")
	if sh != null:
		_atmo_mat = ShaderMaterial.new()
		_atmo_mat.shader = sh
		_atmo_mat.set_shader_parameter("mood_mode", 0)
		_atmo_mat.set_shader_parameter("intensity", 1.0)
		_atmo_mat.set_shader_parameter("warmth", 0.78)
		_atmo_rect.material = _atmo_mat
	add_child(_atmo_rect)

	# Ambient particle layer
	_particles = AmbientParticles.new()
	_particles.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_particles)

	# Stage click catcher (click anywhere on canvas to advance dialogue or unhide UI)
	var stage_click := Button.new()
	stage_click.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_click.flat = true
	stage_click.focus_mode = Control.FOCUS_NONE
	stage_click.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	stage_click.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	stage_click.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	stage_click.pressed.connect(_on_stage_advance_pressed)
	add_child(stage_click)

	# 3-Slot Character Portrait Stage Container
	var stage_margin := MarginContainer.new()
	stage_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_margin.add_theme_constant_override("margin_left", 72)
	stage_margin.add_theme_constant_override("margin_right", 72)
	stage_margin.add_theme_constant_override("margin_top", 72)
	stage_margin.add_theme_constant_override("margin_bottom", 246)
	add_child(stage_margin)

	var stage_row := HBoxContainer.new()
	stage_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stage_row.add_theme_constant_override("separation", 42)
	stage_margin.add_child(stage_row)

	for slot_name in ["left", "center", "right"]:
		var holder := CenterContainer.new()
		holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage_row.add_child(holder)

		var card := CharacterCard.new()
		holder.add_child(card)
		_char_cards[slot_name] = card

	# HUD Layer (hidden cleanly on [H] Hide UI)
	_hud_layer = Control.new()
	_hud_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_layer)

	# Top-Left Chapter Pill
	var pill_panel := PanelContainer.new()
	pill_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	pill_panel.offset_left = 26
	pill_panel.offset_top = 18
	pill_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_panel.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.08, 0.07, 0.11, 0.80), UiTheme.COL_GOLD_SOFT, 14, 1, 16, 7, 6))
	_hud_layer.add_child(pill_panel)
	_chapter_pill = UiTheme.make_label("Chapter I — The Kettle Still Whistles", 14, UiTheme.COL_GOLD)
	pill_panel.add_child(_chapter_pill)

	# Floating Choice Box (centered over lower-middle stage when choices appear)
	var choice_center := CenterContainer.new()
	choice_center.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	choice_center.offset_top = -450
	choice_center.offset_bottom = -240
	choice_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(choice_center)

	_choice_box = VBoxContainer.new()
	_choice_box.custom_minimum_size = Vector2(760, 0)
	_choice_box.add_theme_constant_override("separation", 10)
	_choice_box.visible = false
	choice_center.add_child(_choice_box)

	# Bottom Dialogue Box Container
	var dlg_anchor := Control.new()
	dlg_anchor.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dlg_anchor.offset_left = 54
	dlg_anchor.offset_right = -54
	dlg_anchor.offset_top = -222
	dlg_anchor.offset_bottom = -20
	dlg_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(dlg_anchor)

	_dialogue_wrap = PanelContainer.new()
	_dialogue_wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dialogue_wrap.offset_top = 22
	_dialogue_wrap.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.08, 0.07, 0.11, 0.90), UiTheme.COL_GOLD, 16, 2, 28, 20, 14))
	dlg_anchor.add_child(_dialogue_wrap)

	var dlg_v := VBoxContainer.new()
	dlg_v.add_theme_constant_override("separation", 8)
	_dialogue_wrap.add_child(dlg_v)

	# Main dialogue text
	_body_lbl = Label.new()
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.add_theme_font_size_override("font_size", 21)
	_body_lbl.add_theme_color_override("font_color", UiTheme.COL_CREAM)
	_body_lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.01, 0.03, 0.72))
	_body_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_body_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_body_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dlg_v.add_child(_body_lbl)

	# Bottom Utility Toolbar + Continue Indicator
	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", 8)
	dlg_v.add_child(bar_row)

	_auto_btn = _make_tool_btn("Auto [A]", func() -> void:
		_toggle_auto()
	)
	bar_row.add_child(_auto_btn)

	_skip_btn = _make_tool_btn("Skip [Ctrl]", func() -> void:
		_toggle_skip()
	)
	bar_row.add_child(_skip_btn)

	bar_row.add_child(_make_tool_btn("Backlog [L]", func() -> void:
		_open_backlog_modal()
	))

	_journal_btn = _make_tool_btn("Journal [J]", func() -> void:
		_open_journal_modal()
	)
	bar_row.add_child(_journal_btn)

	bar_row.add_child(_make_tool_btn("Save", func() -> void:
		_open_save_modal()
	))
	bar_row.add_child(_make_tool_btn("Load", func() -> void:
		_open_load_modal()
	))
	bar_row.add_child(_make_tool_btn("Hide [H]", func() -> void:
		_set_ui_hidden(true)
	))
	bar_row.add_child(_make_tool_btn("Settings", func() -> void:
		_open_settings_modal()
	))
	bar_row.add_child(_make_tool_btn("Title", func() -> void:
		_return_to_title()
	))

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_row.add_child(spacer)

	_continue_lbl = UiTheme.make_label("Click / Space  ✦", 14, UiTheme.COL_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_continue_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_row.add_child(_continue_lbl)

	# Floating Speaker Nameplate overlapping top-left border of dialogue box
	_name_panel = PanelContainer.new()
	_name_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_name_panel.offset_left = 26
	_name_panel.offset_top = 0
	_name_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_panel.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.14, 0.11, 0.16, 0.96), UiTheme.COL_GOLD, 12, 2, 18, 6, 8))
	dlg_anchor.add_child(_name_panel)
	_name_lbl = UiTheme.make_label("", 18, UiTheme.COL_GOLD)
	_name_panel.add_child(_name_lbl)

	# Top-Right Keepsake / Quick-Save Toast Banner
	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_toast_panel.offset_left = -390
	_toast_panel.offset_right = -26
	_toast_panel.offset_top = 18
	_toast_panel.offset_bottom = 96
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.11, 0.09, 0.14, 0.94), UiTheme.COL_GOLD, 14, 2, 18, 10, 12))
	_toast_panel.visible = false
	add_child(_toast_panel)

	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 2)
	_toast_panel.add_child(tv)
	_toast_title = UiTheme.make_label("", 15, UiTheme.COL_GOLD)
	tv.add_child(_toast_title)
	_toast_sub = UiTheme.make_label("", 13, UiTheme.COL_CREAM)
	_toast_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(_toast_sub)

	# Fullscreen Animated Chapter Title Card Overlay
	_chapter_card = ColorRect.new()
	_chapter_card.color = Color(0.05, 0.04, 0.08, 0.92)
	_chapter_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chapter_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_chapter_card.visible = false
	add_child(_chapter_card)

	var ch_btn := Button.new()
	ch_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ch_btn.flat = true
	ch_btn.focus_mode = Control.FOCUS_NONE
	ch_btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	ch_btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	ch_btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	ch_btn.pressed.connect(func() -> void:
		_chapter_timer = 0.0
		_chapter_card.visible = false
	)
	_chapter_card.add_child(ch_btn)

	var ch_center := CenterContainer.new()
	ch_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ch_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chapter_card.add_child(ch_center)

	var ch_v := VBoxContainer.new()
	ch_v.custom_minimum_size = Vector2(700, 0)
	ch_v.add_theme_constant_override("separation", 12)
	ch_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ch_center.add_child(ch_v)

	_chapter_sub_lbl = UiTheme.make_label("", 15, UiTheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	ch_v.add_child(_chapter_sub_lbl)
	ch_v.add_child(UiTheme.make_divider(UiTheme.COL_GOLD, 2))
	_chapter_title_lbl = UiTheme.make_label("", 36, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	ch_v.add_child(_chapter_title_lbl)
	ch_v.add_child(UiTheme.make_label("✦", 18, UiTheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER))


func _make_tool_btn(label_txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = label_txt
	UiTheme.style_button(b, UiTheme.COL_GOLD, false, 12, 7)
	b.custom_minimum_size = Vector2(0, 28)
	b.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		cb.call()
	)
	return b


func _apply_step_result(res: Dictionary, immediate_bg: bool = false) -> void:
	if res.is_empty():
		return
	if res.has("finished_ending"):
		_show_ending_card(String(res["finished_ending"]))
		return

	var node: Dictionary = res.get("node", {})
	_chapter_pill.text = engine.current_chapter_title
	_journal_btn.text = "Journal [J] (%d/5)" % engine.keepsakes.size()

	# Background & atmosphere transition
	_set_background(engine.current_bg, immediate_bg)
	GameSettings.set_music_track(engine.current_music)

	# One-shot story foley SFX
	if node.has("sfx"):
		SfxPlayer.play(String(node["sfx"]))

	# Chapter interstitial card
	if bool(node.get("chapter_card", false)) and not immediate_bg:
		_show_chapter_card(String(node.get("chapter_title", engine.current_chapter_title)), String(node.get("chapter_sub", "")))
	elif bool(node.get("chapter_card", false)) and immediate_bg and engine.current_node_id == "ch1_start":
		_show_chapter_card(String(node.get("chapter_title", engine.current_chapter_title)), String(node.get("chapter_sub", "")))

	# Keepsake awarded toast
	var new_k: String = String(res.get("new_keepsake", ""))
	if not new_k.is_empty() and StoryData.KEEPSAKES.has(new_k):
		var kinfo: Dictionary = StoryData.KEEPSAKES[new_k]
		_show_toast("Mended Keepsake · %s %s" % [String(kinfo["icon"]), String(kinfo["title"])], String(kinfo["subtitle"]))

	# Update 3-slot character portrait stage
	var speaker_id: String = String(res.get("speaker_id", "narrator"))
	_current_speaker_id = speaker_id
	for slot_name in ["left", "center", "right"]:
		var card: CharacterCard = _char_cards[slot_name]
		if engine.current_chars.has(slot_name):
			var c_entry: Dictionary = engine.current_chars[slot_name]
			var cid: String = String(c_entry.get("id", ""))
			var expr: String = String(c_entry.get("expr", "warm"))
			card.set_character(cid, expr, cid == speaker_id)
		else:
			card.set_character("", "", false)

	# Speaker nameplate styling
	var sp_name: String = String(res.get("speaker_name", ""))
	if sp_name.is_empty():
		_name_panel.visible = false
	else:
		_name_panel.visible = true
		_name_lbl.text = sp_name
		var sp_col: Color = UiTheme.COL_GOLD
		if StoryData.CHARACTERS.has(speaker_id):
			sp_col = StoryData.CHARACTERS[speaker_id]["color"]
		_name_lbl.add_theme_color_override("font_color", sp_col)
		_name_panel.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.13, 0.10, 0.16, 0.96), sp_col, 12, 2, 18, 6, 8))

	# Typewriter reveal setup
	_full_text = String(res.get("text", ""))
	_body_lbl.text = _full_text
	_last_char_int = 0
	if GameSettings.text_speed_idx == 3 or _skip_mode:
		_visible_float = float(_full_text.length())
		_body_lbl.visible_characters = -1
		_is_typing = false
	else:
		_visible_float = 0.0
		_body_lbl.visible_characters = 0
		_is_typing = true
	_auto_wait_t = 0.0

	# Branching choices
	_clear_choices()
	if node.has("choices"):
		_awaiting_choice = true
		_skip_mode = false
		_sync_mode_buttons()
		_build_choices(node["choices"])
	else:
		_awaiting_choice = false

	# Seamless Auto-Save bookmark at every chapter opening & choice point
	if bool(node.get("chapter_card", false)) or node.has("choices") or node.has("ending"):
		GameSettings.write_save_slot("auto", engine.serialize())


func _set_background(bg_id: String, immediate: bool) -> void:
	if bg_id == _current_bg_id and not immediate:
		return
	_current_bg_id = bg_id
	var binfo: Dictionary = StoryData.BACKGROUNDS.get(bg_id, StoryData.BACKGROUNDS["teahouse"])
	var tex: Texture2D = load(String(binfo["path"]))
	var tint: Color = binfo["tint"]
	var mood: int = int(binfo["mood"])

	if _atmo_mat != null:
		_atmo_mat.set_shader_parameter("mood_mode", mood)
	_particles.set_mood(mood)

	if immediate:
		_bg_a.texture = tex
		_bg_a.modulate = Color(tint.r, tint.g, tint.b, 1.0)
		_bg_b.modulate.a = 0.0
		_bg_active_a = true
		_bg_fade_t = 1.0
		return

	_bg_active_a = not _bg_active_a
	var target_r: TextureRect = _bg_a if _bg_active_a else _bg_b
	target_r.texture = tex
	target_r.modulate = Color(tint.r, tint.g, tint.b, 0.0)
	_bg_fade_t = 0.0


func _clear_choices() -> void:
	for child in _choice_box.get_children():
		child.queue_free()
	_choice_box.visible = false


func _build_choices(choices: Array) -> void:
	_choice_box.visible = true
	for idx in range(choices.size()):
		var c: Dictionary = choices[idx]
		var btn := Button.new()
		btn.text = engine.format_text(String(c.get("text", "")))
		btn.custom_minimum_size = Vector2(720, 54)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiTheme.style_button(btn, UiTheme.COL_GOLD, true, 16, 12)
		UiTheme.attach_gold_shimmer(btn, 0.20)
		var captured_idx: int = idx
		btn.pressed.connect(func() -> void:
			SfxPlayer.play("choice_select")
			_awaiting_choice = false
			_clear_choices()
			var res: Dictionary = engine.select_choice(captured_idx)
			_apply_step_result(res, false)
		)
		_choice_box.add_child(btn)


func _show_chapter_card(title_txt: String, sub_txt: String) -> void:
	_chapter_title_lbl.text = title_txt
	_chapter_sub_lbl.text = sub_txt
	_chapter_card.modulate.a = 1.0
	_chapter_card.visible = true
	_chapter_timer = 2.65
	SfxPlayer.play("chapter")


func _show_toast(title_txt: String, sub_txt: String) -> void:
	_toast_title.text = title_txt
	_toast_sub.text = sub_txt
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	_toast_timer = 4.2


func _process(delta: float) -> void:
	_drift_t += delta

	# Gentle Ken Burns motion on background
	if not GameSettings.reduced_motion:
		var s: float = 1.025 + 0.015 * sin(_drift_t * 0.16)
		_bg_a.pivot_offset = _bg_a.size * 0.5
		_bg_b.pivot_offset = _bg_b.size * 0.5
		_bg_a.scale = Vector2(s, s)
		_bg_b.scale = Vector2(s, s)
	else:
		_bg_a.scale = Vector2.ONE
		_bg_b.scale = Vector2.ONE

	# Background crossfade
	if _bg_fade_t < 1.0:
		_bg_fade_t = minf(1.0, _bg_fade_t + delta / 0.85)
		var active_r: TextureRect = _bg_a if _bg_active_a else _bg_b
		var old_r: TextureRect = _bg_b if _bg_active_a else _bg_a
		active_r.modulate.a = _bg_fade_t
		old_r.modulate.a = 1.0 - _bg_fade_t

	# Chapter Title Card auto-fade
	if _chapter_card.visible:
		_chapter_timer -= delta
		if _chapter_timer < 0.65:
			_chapter_card.modulate.a = clampf(_chapter_timer / 0.65, 0.0, 1.0)
		if _chapter_timer <= 0.0:
			_chapter_card.visible = false
		return

	# Toast auto-fade
	if _toast_panel.visible:
		_toast_timer -= delta
		if _toast_timer < 0.6:
			_toast_panel.modulate.a = clampf(_toast_timer / 0.6, 0.0, 1.0)
		if _toast_timer <= 0.0:
			_toast_panel.visible = false

	if _ending_shown or is_instance_valid(_active_modal):
		return

	# Typewriter text progression
	if _is_typing:
		_visible_float += GameSettings.get_chars_per_sec() * delta
		var cur_i: int = mini(_full_text.length(), int(_visible_float))
		if cur_i > _last_char_int:
			_body_lbl.visible_characters = cur_i
			var ch_str: String = _full_text.substr(cur_i - 1, 1)
			if ch_str != " " and ch_str != "." and ch_str != ",":
				SfxPlayer.play_voice_blip(_current_speaker_id)
			_last_char_int = cur_i
		if cur_i >= _full_text.length():
			_is_typing = false
			_body_lbl.visible_characters = -1
	else:
		# Pulse continue indicator when waiting for input
		if not _awaiting_choice:
			_continue_lbl.visible = true
			_continue_lbl.modulate.a = 0.55 + 0.45 * sin(_drift_t * 4.0)
		else:
			_continue_lbl.visible = false

		# Skip / Auto-Read automation
		if _skip_mode and not _awaiting_choice:
			_skip_tick_t += delta
			if _skip_tick_t >= 0.11:
				_skip_tick_t = 0.0
				_advance_story()
		elif _auto_mode and not _awaiting_choice:
			_auto_wait_t += delta
			if _auto_wait_t >= GameSettings.auto_delay_sec:
				_auto_wait_t = 0.0
				_advance_story()

	if _is_typing:
		_continue_lbl.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if _ending_shown:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var ke: InputEventKey = event as InputEventKey
		if ke.keycode == KEY_ESCAPE:
			if is_instance_valid(_active_modal):
				VnModals.close_modal(_active_modal)
				_active_modal = null
			elif _ui_hidden:
				_set_ui_hidden(false)
			else:
				_open_settings_modal()
			get_viewport().set_input_as_handled()
			return

		if is_instance_valid(_active_modal):
			return

		if _ui_hidden:
			if ke.keycode == KEY_H or ke.keycode == KEY_SPACE or ke.keycode == KEY_ENTER:
				_set_ui_hidden(false)
				get_viewport().set_input_as_handled()
			return

		match ke.keycode:
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				_on_stage_advance_pressed()
				get_viewport().set_input_as_handled()
			KEY_A:
				_toggle_auto()
				get_viewport().set_input_as_handled()
			KEY_CTRL:
				_toggle_skip()
				get_viewport().set_input_as_handled()
			KEY_H:
				_set_ui_hidden(true)
				get_viewport().set_input_as_handled()
			KEY_L:
				_open_backlog_modal()
				get_viewport().set_input_as_handled()
			KEY_J:
				_open_journal_modal()
				get_viewport().set_input_as_handled()
			KEY_F5:
				GameSettings.write_save_slot("quick", engine.serialize())
				SfxPlayer.play("save_chime")
				_show_toast("Quick-Saved (F5)", engine.current_chapter_title)
				get_viewport().set_input_as_handled()
			KEY_F9:
				var q: Dictionary = GameSettings.get_save_slot("quick")
				if not q.is_empty():
					SfxPlayer.play("ui_click")
					_apply_step_result(engine.deserialize(q), true)
					_show_toast("Quick-Loaded (F9)", engine.current_chapter_title)
				get_viewport().set_input_as_handled()


func _on_stage_advance_pressed() -> void:
	if _ending_shown or is_instance_valid(_active_modal):
		return
	if _chapter_card.visible:
		_chapter_timer = 0.0
		_chapter_card.visible = false
		return
	if _ui_hidden:
		_set_ui_hidden(false)
		return
	if _is_typing:
		_is_typing = false
		_body_lbl.visible_characters = -1
		return
	if _awaiting_choice:
		return
	SfxPlayer.play("page_turn", 0.05, 0.72)
	_advance_story()


func _advance_story() -> void:
	var res: Dictionary = engine.advance()
	_apply_step_result(res, false)


func _toggle_auto() -> void:
	_auto_mode = not _auto_mode
	if _auto_mode:
		_skip_mode = false
	_sync_mode_buttons()


func _toggle_skip() -> void:
	_skip_mode = not _skip_mode
	if _skip_mode:
		_auto_mode = false
	_sync_mode_buttons()


func _sync_mode_buttons() -> void:
	UiTheme.style_button(_auto_btn, UiTheme.COL_GOLD, _auto_mode, 12, 7)
	UiTheme.style_button(_skip_btn, UiTheme.COL_AMBER, _skip_mode, 12, 7)


func _set_ui_hidden(hidden: bool) -> void:
	_ui_hidden = hidden
	_hud_layer.visible = not hidden
	if hidden:
		_auto_mode = false
		_skip_mode = false
		_sync_mode_buttons()


func _open_backlog_modal() -> void:
	if is_instance_valid(_active_modal):
		VnModals.close_modal(_active_modal)
	_auto_mode = false
	_skip_mode = false
	_sync_mode_buttons()
	_active_modal = VnModals.open_backlog(self, engine)


func _open_journal_modal() -> void:
	if is_instance_valid(_active_modal):
		VnModals.close_modal(_active_modal)
	_auto_mode = false
	_skip_mode = false
	_sync_mode_buttons()
	_active_modal = VnModals.open_journal(self, engine)


func _open_settings_modal() -> void:
	if is_instance_valid(_active_modal):
		VnModals.close_modal(_active_modal)
	_auto_mode = false
	_skip_mode = false
	_sync_mode_buttons()
	_active_modal = VnModals.open_settings(self)


func _open_save_modal() -> void:
	if is_instance_valid(_active_modal):
		VnModals.close_modal(_active_modal)
	_auto_mode = false
	_skip_mode = false
	_sync_mode_buttons()
	_active_modal = VnModals.open_save_load(
		self,
		"save",
		func(slot_key: String) -> void:
			GameSettings.write_save_slot(slot_key, engine.serialize())
			_show_toast("Bookmark Saved", engine.current_chapter_title),
		Callable()
	)


func _open_load_modal() -> void:
	if is_instance_valid(_active_modal):
		VnModals.close_modal(_active_modal)
	_auto_mode = false
	_skip_mode = false
	_sync_mode_buttons()
	_active_modal = VnModals.open_save_load(
		self,
		"load",
		Callable(),
		func(data: Dictionary) -> void:
			_apply_step_result(engine.deserialize(data), true)
			_show_toast("Bookmark Loaded", engine.current_chapter_title)
	)


func _return_to_title() -> void:
	GameSettings.write_save_slot("auto", engine.serialize())
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _show_ending_card(ending_id: String) -> void:
	_ending_shown = true
	_auto_mode = false
	_skip_mode = false
	_hud_layer.visible = false
	GameSettings.unlock_ending(ending_id)

	var einfo: Dictionary = StoryData.ENDINGS.get(ending_id, StoryData.ENDINGS["golden_seam"])
	var accent: Color = einfo["accent"]

	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.06, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(760, 520)
	card.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.09, 0.08, 0.13, 0.94), accent, 22, 2, 36, 30, 24))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	v.add_child(UiTheme.make_label(String(einfo["badge"]), 14, accent, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UiTheme.make_label(String(einfo["title"]), 34, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UiTheme.make_label(String(einfo["subtitle"]), 16, UiTheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UiTheme.make_divider(accent, 2))

	var aff := UiTheme.make_label(engine.format_text(String(einfo["affirmation"])), 16, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	aff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(aff)

	var epi := UiTheme.make_label(engine.format_text(String(einfo["epilogue"])), 15, UiTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	epi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(epi)

	v.add_child(UiTheme.make_divider(Color(accent.r, accent.g, accent.b, 0.35), 1))

	var summary_txt: String = "%s's Journey  ·  ☀ Self-Compassion: %d   ✦ Honesty: %d   ♡ Warmth: %d   ·  Keepsakes: %d / 5   ·  Endings Found: %d / 3" % [
		engine.player_name,
		int(engine.stats.get("compassion", 1)),
		int(engine.stats.get("honesty", 1)),
		int(engine.stats.get("warmth", 1)),
		engine.keepsakes.size(),
		GameSettings.unlocked_endings.size(),
	]
	var sum_lbl := UiTheme.make_label(summary_txt, 14, UiTheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	sum_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sum_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	v.add_child(btn_row)

	var replay_btn := Button.new()
	replay_btn.text = "✦  Begin a New Morning"
	replay_btn.custom_minimum_size = Vector2(230, 46)
	UiTheme.style_button(replay_btn, accent, true, 16, 10)
	UiTheme.attach_gold_shimmer(replay_btn, 0.28)
	replay_btn.pressed.connect(func() -> void:
		SfxPlayer.play("chapter")
		GameSettings.pending_load_state = {}
		get_tree().change_scene_to_file("res://scenes/story_stage.tscn")
	)
	btn_row.add_child(replay_btn)

	var title_btn := Button.new()
	title_btn.text = "Return to Title & Gallery"
	title_btn.custom_minimum_size = Vector2(230, 46)
	UiTheme.style_button(title_btn, UiTheme.COL_GOLD, false, 16, 10)
	title_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	btn_row.add_child(title_btn)
