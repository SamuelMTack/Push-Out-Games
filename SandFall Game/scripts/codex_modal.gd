class_name CodexModal
extends Control
## Alchemy Reaction Codex Modal showing all 20 discoverable physics reactions
## plus a quick keyboard shortcuts reference bar.

signal closed

var _grid: GridContainer
var _progress_lbl: Label
var _score_lbl: Label
var _progress_bar: ProgressBar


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
	card.custom_minimum_size = Vector2(860, 560)
	card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.ACCENT_GOLD, 14, 2, 24, 22, 18
	))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	# Header row
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	vbox.add_child(hbox)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	hbox.add_child(title_box)

	var title := Label.new()
	title.text = "ALCHEMY REACTION CODEX"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	title_box.add_child(title)

	var sub := Label.new()
	sub.text = "Trigger real-time element physics interactions to discover all 20 reactions and earn Alchemy Points."
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	title_box.add_child(sub)

	_score_lbl = Label.new()
	_score_lbl.add_theme_font_size_override("font_size", 14)
	_score_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	hbox.add_child(_score_lbl)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	UiThemeFactory.style_secondary_button(close_btn, 8, 14, 7, 12, UiThemeFactory.BORDER_STRONG)
	close_btn.pressed.connect(close_modal)
	hbox.add_child(close_btn)

	# Progress bar row
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 10)
	vbox.add_child(prow)

	_progress_bar = ProgressBar.new()
	_progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_bar.custom_minimum_size = Vector2(0, 14)
	_progress_bar.show_percentage = false
	_progress_bar.add_theme_stylebox_override("background", UiThemeFactory.make_panel(Color("#080D1B"), UiThemeFactory.BORDER_SUBTLE, 7, 1, 0, 0, 0))
	_progress_bar.add_theme_stylebox_override("fill", UiThemeFactory.make_panel(UiThemeFactory.ACCENT_GOLD, UiThemeFactory.ACCENT_GOLD.lightened(0.3), 7, 0, 0, 0, 0))
	prow.add_child(_progress_bar)

	_progress_lbl = Label.new()
	_progress_lbl.add_theme_font_size_override("font_size", 13)
	_progress_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	prow.add_child(_progress_lbl)

	# Scrollable 2-column grid of reactions
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_grid)

	# Footer hotkey cheat-sheet
	var footer := PanelContainer.new()
	footer.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#090F1F"), UiThemeFactory.BORDER_SUBTLE, 8, 1, 0, 12, 7))
	vbox.add_child(footer)

	var flbl := Label.new()
	flbl.text = "SHORTCUTS:  [1-0] Quick Elements  •  [Scroll / [ ]] Brush Size  •  [Right-Click] Erase  •  [Shift+Drag] Line  •  [Alt+Click] Eyedropper  •  [Space] Pause  •  [.] Step  •  [Ctrl+Z] Undo  •  [T] Thermal"
	flbl.add_theme_font_size_override("font_size", 11)
	flbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	flbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_child(flbl)


func open_modal() -> void:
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
	var total: int = Reactions.list.size()
	var disc: int = GameState.get_discovered_count()
	_progress_bar.max_value = float(maxi(1, total))
	_progress_bar.value = float(disc)
	_progress_lbl.text = "%d / %d Discovered" % [disc, total]
	_score_lbl.text = "SCORE: %s pts" % UiThemeFactory.format_int(GameState.alchemy_score)

	for ch in _grid.get_children():
		ch.queue_free()

	for r in Reactions.list:
		var rid: String = String(r["id"])
		var found: bool = GameState.discovered_reactions.has(rid)
		var col: Color = r["color"] as Color
		var item := PanelContainer.new()
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg: Color = Color(col.r, col.g, col.b, 0.11) if found else Color(0.06, 0.085, 0.16, 0.85)
		var bd: Color = col if found else UiThemeFactory.BORDER_SUBTLE
		item.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(bg, bd, 9, 1 if not found else 2, 0, 12, 9))
		_grid.add_child(item)

		var iv := VBoxContainer.new()
		iv.add_theme_constant_override("separation", 3)
		item.add_child(iv)

		var top := HBoxContainer.new()
		iv.add_child(top)

		var name_lbl := Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.text = ("★  " + String(r["title"])) if found else ("◇  ???  (Undiscovered)")
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.add_theme_color_override("font_color", col.lightened(0.2) if found else UiThemeFactory.TEXT_MUTED)
		top.add_child(name_lbl)

		var pts_lbl := Label.new()
		pts_lbl.text = ("+%d pts" % int(r["points"])) if not found else "UNLOCKED"
		pts_lbl.add_theme_font_size_override("font_size", 10)
		pts_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_EMERALD if found else UiThemeFactory.ACCENT_GOLD)
		top.add_child(pts_lbl)

		var form := Label.new()
		form.text = "%s  →  %s" % [String(r["formula"]), String(r["result"]) if found else "???"]
		form.add_theme_font_size_override("font_size", 11)
		form.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY if found else UiThemeFactory.TEXT_SECONDARY)
		iv.add_child(form)

		var desc := Label.new()
		desc.text = String(r["desc"]) if found else "Experiment with these elements in the chamber to reveal!"
		desc.add_theme_font_size_override("font_size", 11)
		desc.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		iv.add_child(desc)
