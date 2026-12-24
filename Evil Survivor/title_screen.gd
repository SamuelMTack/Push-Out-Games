extends Control
## Title Screen for Evil Survivor (Steam Release Ready).
## Supports Keyboard, Mouse, and Full Gamepad / Steam Deck navigation,
## plus in-game Achievements & Lifetime Stats viewer and CC-BY / Open-Source Credits modal.

const UI_THEME := preload("res://UI_Theme.tres")

@onready var start_button: Button = %StartButton
@onready var shop_button: Button = %ShopButton
@onready var options_button: Button = %OptionsButton
@onready var achievements_button: Button = %AchievementsButton
@onready var credits_button: Button = %CreditsButton
@onready var exit_button: Button = %ExitButton
@onready var display_info_label: Label = %DisplayInfoLabel

var _active_modal: Control = null


func _ready() -> void:
	get_tree().paused = false
	start_button.pressed.connect(_on_start_button_pressed)
	shop_button.pressed.connect(_on_shop_button_pressed)
	options_button.pressed.connect(_on_options_button_pressed)
	if achievements_button != null:
		achievements_button.pressed.connect(_on_achievements_pressed)
	if credits_button != null:
		credits_button.pressed.connect(_on_credits_pressed)
	exit_button.pressed.connect(_on_exit_button_pressed)
	exit_button.visible = not OS.has_feature("web")

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_menu_music()

	var sm := get_node_or_null("/root/SteamManager")
	if sm != null:
		sm.set_rich_presence("In Main Menu")
		if achievements_button != null:
			achievements_button.text = "Achievements (%d/%d)" % [sm.get_unlocked_count(), sm.ACHIEVEMENTS.size()]

	var ds := get_node_or_null("/root/DisplaySettings")
	if ds and not ds.display_changed.is_connected(_refresh_display_badge):
		ds.display_changed.connect(_refresh_display_badge)
	resized.connect(_refresh_display_badge)
	_refresh_display_badge()

	start_button.grab_focus()


func _exit_tree() -> void:
	var ds := get_node_or_null("/root/DisplaySettings")
	if ds and ds.display_changed.is_connected(_refresh_display_badge):
		ds.display_changed.disconnect(_refresh_display_badge)


func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(_active_modal):
		if event.is_action_pressed("menu_back") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
			_close_modal()
			get_viewport().set_input_as_handled()


func _refresh_display_badge() -> void:
	if display_info_label == null:
		return
	var ver: String = String(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	var ds := get_node_or_null("/root/DisplaySettings")
	if ds:
		var phys: Vector2i = ds.get_active_render_resolution()
		display_info_label.text = "v%s  •  %d × %d  •  F11 / Alt+Enter: Fullscreen" % [ver, phys.x, phys.y]
	else:
		display_info_label.text = "v%s  •  F11 / Alt+Enter: Fullscreen" % ver


func _play_click() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("ui_click", 0.04, 0.85)


func _on_start_button_pressed() -> void:
	_play_click()
	get_tree().change_scene_to_file("res://character_select.tscn")


func _on_shop_button_pressed() -> void:
	_play_click()
	get_tree().change_scene_to_file("res://shop_menu.tscn")


func _on_options_button_pressed() -> void:
	_play_click()
	get_tree().change_scene_to_file("res://options_menu.tscn")


func _on_achievements_pressed() -> void:
	_play_click()
	_show_achievements_modal()


func _on_credits_pressed() -> void:
	_play_click()
	_show_credits_modal()


func _on_exit_button_pressed() -> void:
	_play_click()
	get_tree().quit()


func _close_modal() -> void:
	if is_instance_valid(_active_modal):
		_active_modal.queue_free()
		_active_modal = null
	_play_click()
	start_button.grab_focus()


func _build_modal_shell(title_text: String, subtitle_text: String) -> Dictionary:
	if is_instance_valid(_active_modal):
		_active_modal.queue_free()

	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.03, 0.01, 0.05, 0.82)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	_active_modal = overlay

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var vp := get_viewport_rect().size
	var panel := PanelContainer.new()
	panel.theme = UI_THEME
	panel.custom_minimum_size = Vector2(
		clampf(vp.x * 0.58, 520.0, 740.0),
		clampf(vp.y * 0.80, 440.0, 620.0)
	)
	center.add_child(panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	panel.add_child(root_v)

	var t_lbl := Label.new()
	t_lbl.text = title_text
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_lbl.add_theme_font_size_override("font_size", 24)
	t_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36, 1.0))
	root_v.add_child(t_lbl)

	if subtitle_text != "":
		var s_lbl := Label.new()
		s_lbl.text = subtitle_text
		s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s_lbl.add_theme_font_size_override("font_size", 13)
		s_lbl.add_theme_color_override("font_color", Color(0.84, 0.78, 0.88, 0.95))
		s_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		root_v.add_child(s_lbl)

	root_v.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(scroll)

	var content_v := VBoxContainer.new()
	content_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_v.add_theme_constant_override("separation", 8)
	scroll.add_child(content_v)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(200, 42)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(_close_modal)
	root_v.add_child(close_btn)
	close_btn.grab_focus()

	return {"content": content_v, "close_btn": close_btn}


func _show_achievements_modal() -> void:
	var sm := get_node_or_null("/root/SteamManager")
	var gm := get_node_or_null("/root/GameManager")
	var unlocked_cnt: int = sm.get_unlocked_count() if sm != null else 0
	var total_cnt: int = sm.ACHIEVEMENTS.size() if sm != null else 0

	var summary := "Unlocked: %d / %d" % [unlocked_cnt, total_cnt]
	if gm != null:
		summary += "  •  Enemies Slain: %d  •  Bosses: %d  •  Stages Cleared: %d/10" % [
			int(gm.total_enemies_defeated),
			int(gm.total_bosses_defeated),
			gm.completed_levels.size(),
		]

	var shell := _build_modal_shell("ACHIEVEMENTS & STATS", summary)
	var content: VBoxContainer = shell["content"]

	if sm == null:
		return

	for a in sm.ACHIEVEMENTS:
		var aid := String(a["id"])
		var is_done: bool = sm.is_unlocked(aid)

		var row_panel := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.16, 0.08, 0.18, 0.92) if is_done else Color(0.08, 0.04, 0.10, 0.78)
		sb.border_color = Color(1.0, 0.84, 0.32, 0.95) if is_done else Color(0.36, 0.26, 0.42, 0.65)
		sb.set_border_width_all(2 if is_done else 1)
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		row_panel.add_theme_stylebox_override("panel", sb)
		content.add_child(row_panel)

		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		row_panel.add_child(h)

		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 2)
		h.add_child(v)

		var name_l := Label.new()
		name_l.text = String(a["name"])
		name_l.add_theme_font_size_override("font_size", 15)
		name_l.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40, 1.0) if is_done else Color(0.75, 0.72, 0.80, 1.0))
		v.add_child(name_l)

		var desc_l := Label.new()
		desc_l.text = String(a["desc"])
		desc_l.add_theme_font_size_override("font_size", 12)
		desc_l.add_theme_color_override("font_color", Color(0.88, 0.85, 0.92, 0.95) if is_done else Color(0.58, 0.55, 0.64, 0.90))
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(desc_l)

		var status_l := Label.new()
		status_l.text = "★ UNLOCKED" if is_done else "LOCKED"
		status_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		status_l.add_theme_font_size_override("font_size", 12)
		status_l.add_theme_color_override("font_color", Color(0.45, 0.98, 0.58, 1.0) if is_done else Color(0.55, 0.50, 0.60, 0.85))
		h.add_child(status_l)


func _show_credits_modal() -> void:
	var ver: String = String(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	var shell := _build_modal_shell("CREDITS & LICENSES", "Evil Survivor v%s  •  Published by Push-Out Games" % ver)
	var content: VBoxContainer = shell["content"]

	var sections := [
		["DEVELOPMENT & PUBLISHING", "Push-Out Games\nGame Design, Programming, Custom Weapons, Backgrounds & Steam Key Art"],
		["MUSIC (CC-BY & CC0)", "JRPG OST (Rev 2) — Composed by Avgvst (Licensed under Creative Commons Attribution CC-BY)\nBattle Theme A — OpenGameArt / CC0 Public Domain"],
		["SOUND EFFECTS (CC0)", "The Essential Retro Video Game Sound Effects Collection — Juhani Junkala (CC0 1.0)\nGUI Sound Effects — Lokif (CC0 1.0)"],
		["SPRITES & TILES (CC0)", "Dungeon Crawl Stone Soup Tiles — DCSS Tile Contributors (CC0 1.0 Public Domain)\nCustom Weapon, Enemy & Background Artwork — Push-Out Games"],
		["ENGINE & LICENSING", "Built with Godot Engine (https://godotengine.org) — Licensed under the MIT License.\nFull third-party license text is included in THIRD_PARTY_LICENSES.txt."],
	]

	for sec in sections:
		var h_lbl := Label.new()
		h_lbl.text = String(sec[0])
		h_lbl.add_theme_font_size_override("font_size", 14)
		h_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36, 1.0))
		content.add_child(h_lbl)

		var b_lbl := Label.new()
		b_lbl.text = String(sec[1])
		b_lbl.add_theme_font_size_override("font_size", 13)
		b_lbl.add_theme_color_override("font_color", Color(0.90, 0.88, 0.94, 1.0))
		b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(b_lbl)

		content.add_child(HSeparator.new())
