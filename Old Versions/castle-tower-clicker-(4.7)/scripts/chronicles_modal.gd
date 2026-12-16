class_name ChroniclesModal
extends Control
## Royal Chronicles (20 permanent-bonus milestones) + Spire Coronation & Hall of Spires modal.

signal closed

var _active_tab: int = 0 # 0 = Chronicles, 1 = Coronation & Hall of Spires
var _tab_chron_btn: Button
var _tab_crown_btn: Button
var _summary_lbl: Label
var _content_box: VBoxContainer
var _crown_armed: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func open_modal(tab_idx: int = 0) -> void:
	_active_tab = tab_idx
	_crown_armed = false
	_rebuild()
	visible = true


func close_modal() -> void:
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
			close_modal()
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.03, 0.08, 0.84)
	backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				close_modal()
	)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(780.0, 570.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.BORDER_GOLD, 16, 2, 24, 22, 18))
	center.add_child(panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	panel.add_child(root_v)

	# Header
	var hdr := HBoxContainer.new()
	root_v.add_child(hdr)
	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title_v)
	title_v.add_child(UiThemeFactory.make_label("ROYAL CHRONICLES & HALL OF SPIRES", 20, UiThemeFactory.ACCENT_GOLD, true))
	_summary_lbl = UiThemeFactory.make_label("", 12, UiThemeFactory.TEXT_SECONDARY)
	title_v.add_child(_summary_lbl)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(36.0, 36.0)
	UiThemeFactory.style_secondary_button(close_btn, 9, 8, 4, 15)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	hdr.add_child(close_btn)

	# Tabs
	var tab_h := HBoxContainer.new()
	tab_h.add_theme_constant_override("separation", 8)
	root_v.add_child(tab_h)

	_tab_chron_btn = Button.new()
	_tab_chron_btn.text = "MILESTONE CHRONICLES (20)"
	_tab_chron_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_chron_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_active_tab = 0
		_crown_armed = false
		_rebuild()
	)
	tab_h.add_child(_tab_chron_btn)

	_tab_crown_btn = Button.new()
	_tab_crown_btn.text = "SPIRE CORONATION & HALL OF SPIRES"
	_tab_crown_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_crown_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_active_tab = 1
		_crown_armed = false
		_rebuild()
	)
	tab_h.add_child(_tab_crown_btn)

	# Scroll body
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(scroll)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_content_box)

	var foot := HBoxContainer.new()
	root_v.add_child(foot)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp)
	var done_btn := Button.new()
	done_btn.text = "CLOSE"
	UiThemeFactory.style_primary_button(done_btn, 9, 20, 8, 13, UiThemeFactory.ACCENT_GOLD, true)
	done_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	foot.add_child(done_btn)


func _rebuild() -> void:
	for ch in _content_box.get_children():
		ch.queue_free()

	var unlocked_n: int = GameState.unlocked_chronicles.size()
	var total_n: int = GameState.CHRONICLES.size()
	var bonus_pct: int = int(round((GameState.get_chronicle_gold_mult() - 1.0) * 100.0))
	_summary_lbl.text = "Chronicles Unlocked: %d / %d (+%d%% Permanent Gold)   •   Royal Crowns: %d ♛   •   Highest Altitude: %s" % [
		unlocked_n,
		total_n,
		bonus_pct,
		GameState.royal_crowns,
		NumberFormatter.format_altitude(GameState.highest_altitude_m),
	]

	UiThemeFactory.style_pill_toggle(_tab_chron_btn, _active_tab == 0, UiThemeFactory.ACCENT_GOLD, 12, 12, 8)
	UiThemeFactory.style_pill_toggle(_tab_crown_btn, _active_tab == 1, UiThemeFactory.ACCENT_VIOLET, 12, 12, 8)

	if _active_tab == 0:
		_build_chronicles_list()
	else:
		_build_coronation_view()


func _build_chronicles_list() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	_content_box.add_child(grid)

	for c in GameState.CHRONICLES:
		var cid: String = String(c["id"])
		var done: bool = GameState.unlocked_chronicles.has(cid)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg: Color = Color(0.11, 0.16, 0.25, 0.96) if done else Color(0.06, 0.08, 0.14, 0.85)
		var bd: Color = UiThemeFactory.ACCENT_GOLD if done else UiThemeFactory.BORDER_SUBTLE
		card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(bg, bd, 10, 2 if done else 1, 4, 12, 8))
		grid.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 3)
		card.add_child(cv)

		var top_h := HBoxContainer.new()
		cv.add_child(top_h)
		var nm := UiThemeFactory.make_label(("✦ " if done else "○ ") + String(c["name"]), 13, UiThemeFactory.ACCENT_GOLD if done else UiThemeFactory.TEXT_SECONDARY, done)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_h.add_child(nm)
		top_h.add_child(UiThemeFactory.make_label("+6% GOLD" if done else "LOCKED", 10, UiThemeFactory.ACCENT_MINT if done else UiThemeFactory.TEXT_MUTED, done))

		var desc := UiThemeFactory.make_label(String(c["desc"]), 11, UiThemeFactory.TEXT_PRIMARY if done else UiThemeFactory.TEXT_MUTED)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(desc)


func _build_coronation_view() -> void:
	# Info Card about Endless Loops + Optional Spire Coronation
	var info := PanelContainer.new()
	info.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, UiThemeFactory.BORDER_GOLD, 12, 1, 6, 16, 12))
	_content_box.add_child(info)

	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 6)
	info.add_child(iv)
	iv.add_child(UiThemeFactory.make_label("ENDLESS SKY LOOPS & OPTIONAL SPIRE CORONATION", 14, UiThemeFactory.ACCENT_GOLD, true))
	var exp_lbl := UiThemeFactory.make_label(
		"Your castle climbs endlessly! Crossing every 6,000 m pierces the Celestial Sky Veil into a new Realm Loop (×2.5 cumulative Gold + automatic Royal Crowns!) without ever resetting.\n\n"
		+ "Optionally, once your tower reaches 500 m+, you may perform a Spire Coronation to record your monument permanently in the Hall of Spires, claim bonus Royal Crowns (+15% passive Gold each & spendable on Royal Decrees), and launch a grander new spire!",
		12,
		UiThemeFactory.TEXT_SECONDARY
	)
	exp_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	iv.add_child(exp_lbl)

	var can_crown: bool = GameState.can_crown_spire()
	var pending: int = GameState.get_pending_coronation_crowns()

	var act_h := HBoxContainer.new()
	act_h.add_theme_constant_override("separation", 12)
	iv.add_child(act_h)

	var st_lbl := UiThemeFactory.make_label(
		("READY TO CROWN: +%d ♛ ROYAL CROWNS" % pending) if can_crown else ("Reach 500 m to unlock Spire Coronation (Current: %s)" % NumberFormatter.format_altitude(GameState.get_altitude_m())),
		13,
		UiThemeFactory.ACCENT_MINT if can_crown else UiThemeFactory.TEXT_MUTED,
		true
	)
	st_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act_h.add_child(st_lbl)

	var crown_btn := Button.new()
	crown_btn.disabled = not can_crown
	crown_btn.text = "CONFIRM CORONATION (+%d ♛)!" % pending if _crown_armed else ("CROWN SPIRE (+%d ♛)" % pending if can_crown else "LOCKED (500m)")
	UiThemeFactory.style_primary_button(crown_btn, 10, 18, 9, 13, UiThemeFactory.ACCENT_VIOLET if _crown_armed else UiThemeFactory.ACCENT_GOLD, not _crown_armed)
	crown_btn.pressed.connect(func() -> void:
		if not _crown_armed:
			_crown_armed = true
			SfxPlayer.play_ui_click()
			_rebuild()
			return
		GameState.perform_spire_coronation()
		_crown_armed = false
		_rebuild()
	)
	act_h.add_child(crown_btn)

	# Hall of Spires Monument Log
	_content_box.add_child(UiThemeFactory.make_label("HALL OF CROWNED SPIRES (%d MONUMENTS)" % GameState.hall_of_spires.size(), 12, UiThemeFactory.ACCENT_SKY, true))

	if GameState.hall_of_spires.is_empty():
		var empty_l := UiThemeFactory.make_label("No spires crowned yet — keep building skyward through endless realms or crown a spire at 500 m+!", 12, UiThemeFactory.TEXT_MUTED)
		_content_box.add_child(empty_l)
	else:
		for rec in GameState.hall_of_spires:
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, UiThemeFactory.BORDER_SUBTLE, 10, 1, 4, 14, 9))
			_content_box.add_child(card)
			var rh := HBoxContainer.new()
			card.add_child(rh)
			var left_lbl := UiThemeFactory.make_label("%s  —  %s" % [String(rec.get("title", "Spire")), String(rec.get("era_name", "Fieldstone"))], 13, UiThemeFactory.ACCENT_GOLD, true)
			left_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rh.add_child(left_lbl)
			var right_lbl := UiThemeFactory.make_label("Altitude: %s   •   Realm %s   •   %s Bricks" % [
				NumberFormatter.format_altitude(float(rec.get("altitude_m", 0.0))),
				NumberFormatter.to_roman(int(rec.get("realm_loop", 1))),
				NumberFormatter.compact(float(rec.get("bricks", 0))),
			], 12, UiThemeFactory.TEXT_SECONDARY)
			rh.add_child(right_lbl)
