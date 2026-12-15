class_name CoverGalleryModal
extends Control
## Dual-mode Manga Cover Gallery & Full-Screen Collector Cover Inspector.
## Lets players admire all 10 fake manga covers with holographic foil shaders,
## view series lore & valuation breakdown, and track career trading records.

signal closed()

var _grid_view: Control
var _inspect_view: Control
var _count_lbl: Label
var _card_buttons: Array[Dictionary] = []

# Inspector elements
var _inspect_slab: MangaCoverSlab
var _insp_title: Label
var _insp_meta: Label
var _insp_synopsis: Label
var _insp_pricing: Label
var _insp_stats: Label
var _insp_rarity_row: HBoxContainer
var _insp_rarity_btns: Array[Button] = []
var _insp_back_btn: Button

var _current_series_idx: int = 0
var _preview_rarity_id: int = 4
var _preview_issue_code: String = "Vol. 1"
var _preview_condition: String = "9.8 MINT"
var _opened_directly_to_inspect: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		match k.keycode:
			KEY_ESCAPE:
				SfxPlayer.play_ui_click()
				if _inspect_view.visible and not _opened_directly_to_inspect:
					_show_grid()
				else:
					close_modal()
				get_viewport().set_input_as_handled()
			KEY_LEFT, KEY_A:
				if _inspect_view.visible:
					SfxPlayer.play_select(_current_series_idx)
					_step_inspect(-1)
					get_viewport().set_input_as_handled()
			KEY_RIGHT, KEY_D:
				if _inspect_view.visible:
					SfxPlayer.play_select(_current_series_idx)
					_step_inspect(1)
					get_viewport().set_input_as_handled()


func open_gallery() -> void:
	_opened_directly_to_inspect = false
	visible = true
	_refresh_grid()
	_show_grid()


func open_inspect(series_id: StringName, issue_code: String = "Vol. 1", rarity_id: int = 4, condition_grade: String = "9.8 MINT") -> void:
	_opened_directly_to_inspect = true
	_preview_issue_code = issue_code
	_preview_rarity_id = clampi(rarity_id, 0, MangaCatalog.RARITIES.size() - 1)
	_preview_condition = condition_grade
	_current_series_idx = 0
	for i in range(MangaCatalog.SERIES.size()):
		if MangaCatalog.SERIES[i]["id"] == series_id:
			_current_series_idx = i
			break
	visible = true
	_refresh_inspector()
	_show_inspect()


func close_modal() -> void:
	visible = false
	closed.emit()


func _show_grid() -> void:
	_grid_view.visible = true
	_inspect_view.visible = false


func _show_inspect() -> void:
	_grid_view.visible = false
	_inspect_view.visible = true
	_insp_back_btn.visible = not _opened_directly_to_inspect


func _step_inspect(dir: int) -> void:
	_current_series_idx = posmod(_current_series_idx + dir, MangaCatalog.SERIES.size())
	_refresh_inspector()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.025, 0.035, 0.065, 0.88)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				close_modal()
	)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1040.0, 620.0)
	panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_DARK, UiThemeFactory.ACCENT_MAGENTA, 16, 2, 28, 22, 18)
	)
	center.add_child(panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 12)
	panel.add_child(root_vb)

	# Modal Header
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	root_vb.add_child(head)

	var title := Label.new()
	title.text = "MANGA COVER VAULT & COLLECTOR INSPECTOR"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	head.add_child(title)

	_count_lbl = Label.new()
	_count_lbl.text = "TRADED: 0 / 10"
	_count_lbl.add_theme_font_size_override("font_size", 13)
	_count_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	head.add_child(_count_lbl)

	var close_btn := Button.new()
	close_btn.text = "CLOSE [ESC]"
	close_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(close_btn, 8, 12, 5, 11, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_CARD)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	head.add_child(close_btn)

	# --- VIEW 1: 5x2 GALLERY GRID ---
	_grid_view = VBoxContainer.new()
	_grid_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid_view.add_theme_constant_override("separation", 10)
	root_vb.add_child(_grid_view)

	var hint := Label.new()
	hint.text = "Click any Manga volume to inspect its full-size holographic collector cover, synopsis, and rarity foils!"
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	_grid_view.add_child(hint)

	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_grid_view.add_child(grid)

	_card_buttons.clear()
	for i in range(MangaCatalog.SERIES.size()):
		var s: Dictionary = MangaCatalog.SERIES[i]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var card_style: StyleBoxFlat = UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_SUBTLE, 10, 1, 6, 8, 7)
		card.add_theme_stylebox_override("panel", card_style)
		grid.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_theme_constant_override("separation", 4)
		card.add_child(cvb)

		var tex := TextureRect.new()
		tex.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.texture = MangaCatalog.get_cover_texture(s["id"])
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_child(tex)

		var t_lbl := Label.new()
		t_lbl.text = str(s["title"])
		t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t_lbl.clip_text = true
		t_lbl.add_theme_font_size_override("font_size", 11)
		t_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		cvb.add_child(t_lbl)

		var sub_lbl := Label.new()
		sub_lbl.text = "%s • NOT TRADED" % str(s["ticker"])
		sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub_lbl.add_theme_font_size_override("font_size", 10)
		sub_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
		cvb.add_child(sub_lbl)

		var captured_i: int = i
		card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton:
				var mb := ev as InputEventMouseButton
				if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
					SfxPlayer.play_select(captured_i)
					_current_series_idx = captured_i
					var rec: Dictionary = GameState.collection_records.get(str(MangaCatalog.SERIES[captured_i]["id"]), {})
					var best_r: int = int(rec.get("best_rarity", -1))
					_preview_rarity_id = best_r if best_r >= 0 else 4
					_preview_issue_code = "Vol. 1"
					_preview_condition = "9.8 MINT"
					_refresh_inspector()
					_show_inspect()
		)

		_card_buttons.append({
			"panel": card,
			"style": card_style,
			"sub_lbl": sub_lbl,
			"series_id": s["id"],
			"ticker": str(s["ticker"]),
		})

	# --- VIEW 2: LARGE HOLO COVER INSPECTOR ---
	_inspect_view = HBoxContainer.new()
	_inspect_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_inspect_view.add_theme_constant_override("separation", 24)
	_inspect_view.visible = false
	root_vb.add_child(_inspect_view)

	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(360.0, 0.0)
	left_col.add_theme_constant_override("separation", 8)
	_inspect_view.add_child(left_col)

	_inspect_slab = MangaCoverSlab.new(true)
	_inspect_slab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_inspect_slab.custom_minimum_size = Vector2(340.0, 480.0)
	left_col.add_child(_inspect_slab)

	var hover_note := Label.new()
	hover_note.text = "Move cursor over cover to tilt holographic foil sheen!"
	hover_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hover_note.add_theme_font_size_override("font_size", 11)
	hover_note.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	left_col.add_child(hover_note)

	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 12)
	_inspect_view.add_child(right_col)

	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 8)
	right_col.add_child(nav_row)

	_insp_back_btn = Button.new()
	_insp_back_btn.text = "← ALL 10 COVERS"
	_insp_back_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(_insp_back_btn, 8, 12, 5, 11, UiThemeFactory.ACCENT_CYAN, UiThemeFactory.BG_PANEL)
	_insp_back_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_show_grid()
	)
	nav_row.add_child(_insp_back_btn)

	var nav_sp := Control.new()
	nav_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_row.add_child(nav_sp)

	var prev_btn := Button.new()
	prev_btn.text = "◀ PREV [←]"
	prev_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(prev_btn, 8, 11, 5, 11, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_CARD)
	prev_btn.pressed.connect(func() -> void:
		SfxPlayer.play_select(_current_series_idx)
		_step_inspect(-1)
	)
	nav_row.add_child(prev_btn)

	var next_btn := Button.new()
	next_btn.text = "NEXT [→] ▶"
	next_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(next_btn, 8, 11, 5, 11, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_CARD)
	next_btn.pressed.connect(func() -> void:
		SfxPlayer.play_select(_current_series_idx)
		_step_inspect(1)
	)
	nav_row.add_child(next_btn)

	_insp_title = Label.new()
	_insp_title.text = "KATANA RAMEN"
	_insp_title.add_theme_font_size_override("font_size", 30)
	_insp_title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	right_col.add_child(_insp_title)

	_insp_meta = Label.new()
	_insp_meta.text = "TICKER: KNTR  •  BY CHEF KENJI BLADE  •  SHONEN BATTLE"
	_insp_meta.add_theme_font_size_override("font_size", 13)
	_insp_meta.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	right_col.add_child(_insp_meta)

	var syn_panel := PanelContainer.new()
	syn_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_SUBTLE, 10, 1, 4, 14, 12))
	right_col.add_child(syn_panel)

	_insp_synopsis = Label.new()
	_insp_synopsis.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_synopsis.add_theme_font_size_override("font_size", 14)
	_insp_synopsis.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	syn_panel.add_child(_insp_synopsis)

	# Rarity Foil Preview Switcher
	var foil_lbl := Label.new()
	foil_lbl.text = "PREVIEW RARITY FOIL FINISH & PRICE MULTIPLIER:"
	foil_lbl.add_theme_font_size_override("font_size", 11)
	foil_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	right_col.add_child(foil_lbl)

	_insp_rarity_row = HBoxContainer.new()
	_insp_rarity_row.add_theme_constant_override("separation", 6)
	right_col.add_child(_insp_rarity_row)

	_insp_rarity_btns.clear()
	for r_idx in range(MangaCatalog.RARITIES.size()):
		var r: Dictionary = MangaCatalog.RARITIES[r_idx]
		var rb := Button.new()
		rb.text = "%s ×%.1f" % [str(r["short"]), float(r["mult"])]
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rb.focus_mode = Control.FOCUS_NONE
		var captured_r: int = r_idx
		rb.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_preview_rarity_id = captured_r
			_refresh_inspector()
		)
		_insp_rarity_row.add_child(rb)
		_insp_rarity_btns.append(rb)

	# Valuation & Career Record Box
	var val_panel := PanelContainer.new()
	val_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_accent_card(UiThemeFactory.BG_PANEL, UiThemeFactory.ACCENT_CYAN, UiThemeFactory.BORDER_SUBTLE, 10, 4, 14, 11))
	right_col.add_child(val_panel)

	var vvb := VBoxContainer.new()
	vvb.add_theme_constant_override("separation", 6)
	val_panel.add_child(vvb)

	_insp_pricing = Label.new()
	_insp_pricing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_pricing.add_theme_font_size_override("font_size", 13)
	_insp_pricing.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	vvb.add_child(_insp_pricing)

	_insp_stats = Label.new()
	_insp_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_stats.add_theme_font_size_override("font_size", 12)
	_insp_stats.add_theme_color_override("font_color", UiThemeFactory.ACCENT_BULL)
	vvb.add_child(_insp_stats)


func _refresh_grid() -> void:
	_count_lbl.text = "SERIES TRADED: %d / %d" % [GameState.get_discovered_series_count(), MangaCatalog.SERIES.size()]
	for entry in _card_buttons:
		var sid: String = str(entry["series_id"])
		var rec: Dictionary = GameState.collection_records.get(sid, {})
		var traded: bool = bool(rec.get("traded", false))
		var best_r: int = int(rec.get("best_rarity", -1))
		var style: StyleBoxFlat = entry["style"] as StyleBoxFlat
		var sub: Label = entry["sub_lbl"] as Label
		if traded and best_r >= 0:
			var r_def: Dictionary = MangaCatalog.get_rarity(best_r)
			var r_col: Color = r_def["color"] as Color
			style.border_color = r_col
			sub.text = "%s • BEST: %s" % [str(entry["ticker"]), str(r_def["short"])]
			sub.add_theme_color_override("font_color", r_col)
		else:
			style.border_color = UiThemeFactory.BORDER_SUBTLE
			sub.text = "%s • READY TO TRADE" % str(entry["ticker"])
			sub.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)


func _refresh_inspector() -> void:
	var s: Dictionary = MangaCatalog.get_series_by_index(_current_series_idx)
	var r: Dictionary = MangaCatalog.get_rarity(_preview_rarity_id)
	_inspect_slab.set_manga(s["id"], _preview_issue_code, _preview_rarity_id, _preview_condition)

	_insp_title.text = str(s["title"])
	_insp_meta.text = "TICKER: %s  •  AUTHOR: %s  •  %s  •  %s" % [
		str(s["ticker"]),
		str(s["author"]),
		str(s["genre"]),
		str(s["imprint"]),
	]
	_insp_synopsis.text = str(s["synopsis"])

	var base_p: float = float(s["base_price"])
	var est_p: float = base_p * float(r["mult"]) * 1.65
	_insp_pricing.text = "BASE SERIES PRICE: %s   •   %s MULTIPLIER: ×%.2f   •   DEBUT VOL.1 EST: %s" % [
		NumberFormatter.cash_precise(base_p),
		str(r["label"]),
		float(r["mult"]),
		NumberFormatter.cash_precise(est_p),
	]

	var rec: Dictionary = GameState.collection_records.get(str(s["id"]), {})
	var copies: int = int(rec.get("copies_bought", 0))
	var best_p: int = int(rec.get("best_profit", 0))
	var best_r: int = int(rec.get("best_rarity", -1))
	var best_r_txt: String = str(MangaCatalog.get_rarity(best_r)["label"]) if best_r >= 0 else "NONE YET"
	_insp_stats.text = "YOUR CAREER RECORD  —  Copies Bought: %d  •  Highest Rarity Owned: %s  •  Best Flip: %s" % [
		copies,
		best_r_txt,
		NumberFormatter.signed_cash(float(best_p)),
	]

	for i in range(_insp_rarity_btns.size()):
		var r_col: Color = MangaCatalog.RARITIES[i]["color"] as Color
		UiThemeFactory.style_pill_toggle(_insp_rarity_btns[i], i == _preview_rarity_id, r_col, 10, 6, 5)
