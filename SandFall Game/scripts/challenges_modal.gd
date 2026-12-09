class_name ChallengesModal
extends Control
## Modal listing the 6 playable SandFall Physics Challenges with completion state & quick launch.

signal challenge_selected(challenge_id: String)
signal sandbox_requested
signal closed

var _grid: GridContainer
var _count_lbl: Label
var _exit_btn: Button
var active_challenge_id: String = ""


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.03, 0.07, 0.78)
	backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			close_modal()
	)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(820, 500)
	card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.ACCENT_CYAN, 14, 2, 24, 22, 18
	))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	vbox.add_child(hdr)

	var tbox := VBoxContainer.new()
	tbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(tbox)

	var title := Label.new()
	title.text = "PHYSICS CHALLENGES"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	tbox.add_child(title)

	var sub := Label.new()
	sub.text = "Complete hands-on chemistry & pyrotechnic goals to earn bonus Alchemy Points."
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	tbox.add_child(sub)

	_count_lbl = Label.new()
	_count_lbl.add_theme_font_size_override("font_size", 13)
	_count_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	hdr.add_child(_count_lbl)

	_exit_btn = Button.new()
	_exit_btn.text = "FREE SANDBOX"
	UiThemeFactory.style_secondary_button(_exit_btn, 8, 12, 7, 11, UiThemeFactory.ACCENT_ROSE)
	_exit_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui()
		visible = false
		sandbox_requested.emit()
	)
	hdr.add_child(_exit_btn)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	UiThemeFactory.style_secondary_button(close_btn, 8, 14, 7, 12)
	close_btn.pressed.connect(close_modal)
	hdr.add_child(close_btn)

	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	vbox.add_child(_grid)


func open_modal(current_active_id: String = "") -> void:
	active_challenge_id = current_active_id
	SfxPlayer.play_ui()
	_refresh()
	visible = true


func close_modal() -> void:
	if visible:
		SfxPlayer.play_ui()
		visible = false
		closed.emit()


func _refresh() -> void:
	Reactions.ensure_init()
	_count_lbl.text = "%d / %d CLEARED" % [GameState.get_completed_challenge_count(), GameState.get_total_challenges()]
	_exit_btn.visible = not active_challenge_id.is_empty()

	for ch in _grid.get_children():
		ch.queue_free()

	for c in Reactions.challenges:
		var cid: String = String(c["id"])
		var done: bool = GameState.completed_challenges.has(cid)
		var is_cur: bool = (cid == active_challenge_id)
		var col: Color = c["icon_color"] as Color

		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var bd: Color = UiThemeFactory.ACCENT_EMERALD if done else (col if is_cur else UiThemeFactory.BORDER_STRONG)
		var bg: Color = Color(col.r, col.g, col.b, 0.12) if (done or is_cur) else Color(0.068, 0.10, 0.19, 0.94)
		panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(bg, bd, 10, 2 if (done or is_cur) else 1, 6, 14, 12))
		_grid.add_child(panel)

		var pv := VBoxContainer.new()
		pv.add_theme_constant_override("separation", 6)
		panel.add_child(pv)

		var top := HBoxContainer.new()
		pv.add_child(top)

		var tl := Label.new()
		tl.text = String(c["title"])
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tl.add_theme_font_size_override("font_size", 15)
		tl.add_theme_color_override("font_color", col.lightened(0.18))
		top.add_child(tl)

		var badge := Label.new()
		badge.text = "✓ CLEARED" if done else ("+%d pts" % int(c["reward"]))
		badge.add_theme_font_size_override("font_size", 11)
		badge.add_theme_color_override("font_color", UiThemeFactory.ACCENT_EMERALD if done else UiThemeFactory.ACCENT_GOLD)
		top.add_child(badge)

		var sum := Label.new()
		sum.text = String(c["summary"])
		sum.add_theme_font_size_override("font_size", 12)
		sum.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		sum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pv.add_child(sum)

		var tip := Label.new()
		tip.text = "Tip: " + String(c["tip"])
		tip.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tip.add_theme_font_size_override("font_size", 11)
		tip.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pv.add_child(tip)

		var btn := Button.new()
		btn.text = "RESTART CHALLENGE" if is_cur else ("REPLAY" if done else "START CHALLENGE")
		if done:
			UiThemeFactory.style_secondary_button(btn, 8, 12, 6, 12, UiThemeFactory.ACCENT_EMERALD)
		else:
			UiThemeFactory.style_primary_button(btn, 8, 12, 6, 12, col)
		btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui()
			visible = false
			challenge_selected.emit(cid)
		)
		pv.add_child(btn)
