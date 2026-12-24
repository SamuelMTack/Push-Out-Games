class_name VnModals
extends RefCounted
## Reusable 4K-scalable modal overlays for Still Worth the Morning:
## Settings, Save/Load Slots, Heart Journal & Keepsakes, Story Backlog, and CG/Ending Gallery.


static func _make_backdrop(parent: Node) -> PanelContainer:
	var dim := ColorRect.new()
	dim.name = "ModalBackdrop"
	dim.color = Color(0.03, 0.02, 0.05, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.make_box(UiTheme.COL_BG_DEEP, UiTheme.COL_GOLD, 18, 2, 26, 22, 22))
	center.add_child(panel)
	panel.set_meta("backdrop", dim)
	return panel


static func close_modal(panel: Control) -> void:
	if panel == null:
		return
	if panel.has_meta("backdrop"):
		var dim: Node = panel.get_meta("backdrop")
		if is_instance_valid(dim):
			dim.queue_free()
	elif is_instance_valid(panel):
		panel.queue_free()


# =============================================================================
# 1. SETTINGS MODAL
# =============================================================================
static func open_settings(parent: Node) -> Control:
	var panel: PanelContainer = _make_backdrop(parent)
	panel.custom_minimum_size = Vector2(620, 560)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := UiTheme.make_label("Settings & Comfort", 24, UiTheme.COL_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Close"
	UiTheme.style_button(close_btn, UiTheme.COL_GOLD, false, 14)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		close_modal(panel)
	)
	header.add_child(close_btn)
	vbox.add_child(UiTheme.make_divider())

	# Master / Music / SFX sliders
	_add_slider_row(vbox, "Master Volume", GameSettings.master_volume, func(v: float) -> void:
		GameSettings.master_volume = v
		GameSettings.notify_settings_changed()
	)
	_add_slider_row(vbox, "Soundtrack Volume", GameSettings.music_volume, func(v: float) -> void:
		GameSettings.music_volume = v
		GameSettings.notify_settings_changed()
	)
	_add_slider_row(vbox, "Chimes & Voice Blips", GameSettings.sfx_volume, func(v: float) -> void:
		GameSettings.sfx_volume = v
		GameSettings.notify_settings_changed()
	)

	# Music Track Mode selector
	var track_row := HBoxContainer.new()
	vbox.add_child(track_row)
	var track_lbl := UiTheme.make_label("Soundtrack Selection", 16, UiTheme.COL_CREAM)
	track_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track_row.add_child(track_lbl)
	var track_opt := OptionButton.new()
	track_opt.custom_minimum_size = Vector2(280, 34)
	var sel_idx: int = 0
	for i in range(MusicManager.TRACKS.size()):
		var t: Dictionary = MusicManager.TRACKS[i]
		track_opt.add_item(String(t["label"]), i)
		if String(t["id"]) == GameSettings.music_mode:
			sel_idx = i
	track_opt.selected = sel_idx
	track_opt.item_selected.connect(func(idx: int) -> void:
		SfxPlayer.play("ui_click")
		GameSettings.music_mode = String(MusicManager.TRACKS[idx]["id"])
		GameSettings.notify_settings_changed()
	)
	track_row.add_child(track_opt)

	vbox.add_child(UiTheme.make_divider(Color(0.95, 0.78, 0.42, 0.25), 1))

	# Text Speed selector
	var spd_row := HBoxContainer.new()
	vbox.add_child(spd_row)
	var spd_lbl := UiTheme.make_label("Text Reveal Speed", 16, UiTheme.COL_CREAM)
	spd_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spd_row.add_child(spd_lbl)
	var spd_opt := OptionButton.new()
	spd_opt.custom_minimum_size = Vector2(220, 34)
	spd_opt.add_item("Gentle (Slow)", 0)
	spd_opt.add_item("Comfortable", 1)
	spd_opt.add_item("Brisk (Fast)", 2)
	spd_opt.add_item("Instant", 3)
	spd_opt.selected = GameSettings.text_speed_idx
	spd_opt.item_selected.connect(func(idx: int) -> void:
		SfxPlayer.play("ui_click")
		GameSettings.text_speed_idx = idx
		GameSettings.notify_settings_changed()
	)
	spd_row.add_child(spd_opt)

	# Auto-Read Delay slider
	var auto_row := HBoxContainer.new()
	vbox.add_child(auto_row)
	var auto_lbl := UiTheme.make_label("Auto-Read Pause", 16, UiTheme.COL_CREAM)
	auto_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auto_row.add_child(auto_lbl)
	var auto_val := UiTheme.make_label("%.1fs" % GameSettings.auto_delay_sec, 15, UiTheme.COL_GOLD)
	auto_val.custom_minimum_size = Vector2(54, 0)
	var auto_slider := HSlider.new()
	auto_slider.min_value = 0.8
	auto_slider.max_value = 5.5
	auto_slider.step = 0.2
	auto_slider.value = GameSettings.auto_delay_sec
	auto_slider.custom_minimum_size = Vector2(200, 24)
	auto_slider.value_changed.connect(func(v: float) -> void:
		GameSettings.auto_delay_sec = v
		auto_val.text = "%.1fs" % v
		GameSettings.notify_settings_changed()
	)
	auto_row.add_child(auto_slider)
	auto_row.add_child(auto_val)

	vbox.add_child(UiTheme.make_divider(Color(0.95, 0.78, 0.42, 0.25), 1))

	# Toggles
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(grid)

	_add_toggle(grid, "Music Enabled", GameSettings.music_enabled, func(on: bool) -> void:
		GameSettings.music_enabled = on
		GameSettings.notify_settings_changed()
	)
	_add_toggle(grid, "Soft Voice Blips", GameSettings.voice_blips_enabled, func(on: bool) -> void:
		GameSettings.voice_blips_enabled = on
		GameSettings.notify_settings_changed()
	)
	_add_toggle(grid, "Fullscreen (F11)", GameSettings.fullscreen_enabled, func(on: bool) -> void:
		GameSettings.set_fullscreen(on)
	)
	_add_toggle(grid, "Reduced Motion", GameSettings.reduced_motion, func(on: bool) -> void:
		GameSettings.reduced_motion = on
		GameSettings.notify_settings_changed()
	)

	var hint := UiTheme.make_label("Shortcuts: Space/Click Advance · A Auto · Ctrl Skip · H Hide UI · L Backlog · J Journal · F5/F9 Quick Save/Load · F11 Fullscreen", 12, UiTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(hint)
	return panel


static func _add_slider_row(parent: Control, label_txt: String, initial: float, cb: Callable) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var lbl := UiTheme.make_label(label_txt, 16, UiTheme.COL_CREAM)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)

	var pct := UiTheme.make_label("%d%%" % int(round(initial * 100.0)), 15, UiTheme.COL_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	pct.custom_minimum_size = Vector2(52, 0)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.02
	sl.value = initial
	sl.custom_minimum_size = Vector2(220, 24)
	sl.value_changed.connect(func(v: float) -> void:
		pct.text = "%d%%" % int(round(v * 100.0))
		cb.call(v)
	)
	row.add_child(sl)
	row.add_child(pct)


static func _add_toggle(parent: Control, label_txt: String, initial: bool, cb: Callable) -> void:
	var chk := CheckButton.new()
	chk.text = label_txt
	chk.button_pressed = initial
	chk.focus_mode = Control.FOCUS_NONE
	chk.add_theme_font_size_override("font_size", 15)
	chk.add_theme_color_override("font_color", UiTheme.COL_CREAM)
	chk.toggled.connect(func(on: bool) -> void:
		SfxPlayer.play("ui_click")
		cb.call(on)
	)
	parent.add_child(chk)


# =============================================================================
# 2. SAVE / LOAD SLOTS MODAL
# =============================================================================
static func open_save_load(
	parent: Node,
	mode: String,
	on_save_cb: Callable,
	on_load_cb: Callable
) -> Control:
	var panel: PanelContainer = _make_backdrop(parent)
	panel.custom_minimum_size = Vector2(840, 560)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title_txt: String = "Save Your Bookmark" if mode == "save" else "Load a Bookmark"
	var title := UiTheme.make_label(title_txt, 24, UiTheme.COL_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Close"
	UiTheme.style_button(close_btn, UiTheme.COL_GOLD, false, 14)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		close_modal(panel)
	)
	header.add_child(close_btn)
	vbox.add_child(UiTheme.make_divider())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)

	var keys: Array[Dictionary] = []
	if mode == "load":
		keys.append({"key": "auto", "label": "Auto-Save Bookmark"})
		keys.append({"key": "quick", "label": "Quick-Save (F5)"})
	for i in range(1, GameSettings.SAVE_SLOT_COUNT + 1):
		keys.append({"key": "slot_%d" % i, "label": "Bookmark Slot %d" % i})

	for entry in keys:
		var slot_key: String = String(entry["key"])
		var slot_label: String = String(entry["label"])
		var data: Dictionary = GameSettings.get_save_slot(slot_key)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(360, 128)
		card.add_theme_stylebox_override("panel", UiTheme.make_box(UiTheme.COL_PANEL_SOFT, UiTheme.COL_GOLD_SOFT if not data.is_empty() else Color(0.45, 0.40, 0.42, 0.35), 12, 1, 12, 10, 4))
		grid.add_child(card)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		card.add_child(hbox)

		# Mini scene thumbnail
		var thumb := TextureRect.new()
		thumb.custom_minimum_size = Vector2(112, 84)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		if not data.is_empty():
			var bg_id: String = String(data.get("bg", "teahouse"))
			var bg_info: Dictionary = StoryData.BACKGROUNDS.get(bg_id, StoryData.BACKGROUNDS["teahouse"])
			thumb.texture = load(String(bg_info["path"]))
		hbox.add_child(thumb)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.add_theme_constant_override("separation", 4)
		hbox.add_child(info_v)

		var top_row := HBoxContainer.new()
		info_v.add_child(top_row)
		var slot_title := UiTheme.make_label(slot_label, 14, UiTheme.COL_GOLD)
		slot_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_row.add_child(slot_title)

		if not data.is_empty():
			var ts_lbl := UiTheme.make_label(String(data.get("saved_at", "")), 11, UiTheme.COL_MUTED)
			top_row.add_child(ts_lbl)

			var ch_lbl := UiTheme.make_label("%s · %s" % [String(data.get("player_name", "Rowan")), String(data.get("chapter_title", ""))], 13, UiTheme.COL_CREAM)
			ch_lbl.clip_text = true
			info_v.add_child(ch_lbl)

			var snip := UiTheme.make_label(String(data.get("snippet", "")), 12, UiTheme.COL_MUTED)
			snip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			snip.max_lines_visible = 2
			info_v.add_child(snip)
		else:
			var empty_lbl := UiTheme.make_label("Empty bookmark — click Save to keep your place here." if mode == "save" else "No story saved in this slot yet.", 13, Color(0.65, 0.62, 0.60, 0.8))
			empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info_v.add_child(empty_lbl)

		var btn_row := HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 8)
		info_v.add_child(btn_row)

		var act_btn := Button.new()
		act_btn.text = "Save Here" if mode == "save" else "Load Bookmark"
		act_btn.disabled = (mode == "load" and data.is_empty())
		UiTheme.style_button(act_btn, UiTheme.COL_GOLD, mode == "save" or not data.is_empty(), 13, 8)
		act_btn.pressed.connect(func() -> void:
			if mode == "save":
				SfxPlayer.play("save_chime")
				if on_save_cb.is_valid():
					on_save_cb.call(slot_key)
				close_modal(panel)
			else:
				SfxPlayer.play("ui_click")
				close_modal(panel)
				if on_load_cb.is_valid():
					on_load_cb.call(data)
		)
		btn_row.add_child(act_btn)

		if not data.is_empty() and slot_key.begins_with("slot_"):
			var del_btn := Button.new()
			del_btn.text = "Clear"
			UiTheme.style_button(del_btn, UiTheme.COL_ROSE, false, 12, 8)
			del_btn.pressed.connect(func() -> void:
				SfxPlayer.play("ui_click")
				GameSettings.delete_save_slot(slot_key)
				close_modal(panel)
				open_save_load(parent, mode, on_save_cb, on_load_cb)
			)
			btn_row.add_child(del_btn)

	return panel


# =============================================================================
# 3. HEART JOURNAL & KEEPSAKES MODAL
# =============================================================================
static func open_journal(parent: Node, engine: VnEngine) -> Control:
	var panel: PanelContainer = _make_backdrop(parent)
	panel.custom_minimum_size = Vector2(820, 560)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := UiTheme.make_label("%s's Heart Journal & Mended Keepsakes" % engine.player_name, 23, UiTheme.COL_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Close"
	UiTheme.style_button(close_btn, UiTheme.COL_GOLD, false, 14)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		close_modal(panel)
	)
	header.add_child(close_btn)
	vbox.add_child(UiTheme.make_divider())

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 18)
	vbox.add_child(cols)

	# Left column: Heart Virtues & Bonds
	var left_v := VBoxContainer.new()
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.add_theme_constant_override("separation", 10)
	cols.add_child(left_v)

	left_v.add_child(UiTheme.make_label("Heart Virtues", 17, UiTheme.COL_GOLD))
	_add_virtue_bar(left_v, "☀ Self-Compassion", int(engine.stats.get("compassion", 1)), 14, UiTheme.COL_GOLD)
	_add_virtue_bar(left_v, "✦ Honesty", int(engine.stats.get("honesty", 1)), 14, UiTheme.COL_TEAL)
	_add_virtue_bar(left_v, "♡ Warmth", int(engine.stats.get("warmth", 1)), 14, UiTheme.COL_ROSE)

	left_v.add_child(UiTheme.make_divider(Color(0.95, 0.78, 0.42, 0.25), 1))
	left_v.add_child(UiTheme.make_label("Kindred Spirits", 17, UiTheme.COL_GOLD))

	for cid in ["pip", "maren", "soren", "echo"]:
		var cdata: Dictionary = StoryData.CHARACTERS[cid]
		var bond_val: int = int(engine.bonds.get(cid, 1))
		var brow := HBoxContainer.new()
		brow.add_theme_constant_override("separation", 10)
		left_v.add_child(brow)

		var avatar := TextureRect.new()
		avatar.custom_minimum_size = Vector2(44, 44)
		avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		avatar.texture = load(String(cdata["portrait"]))
		brow.add_child(avatar)

		var bv := VBoxContainer.new()
		bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		brow.add_child(bv)
		bv.add_child(UiTheme.make_label("%s — %s" % [String(cdata["name"]), String(cdata["title"])], 14, cdata["color"]))
		var hearts: String = ""
		var capped: int = clampi(bond_val, 1, 5)
		for h_i in range(5):
			hearts += "♥ " if h_i < capped else "♡ "
		bv.add_child(UiTheme.make_label(hearts.strip_edges(), 13, UiTheme.COL_GOLD))

	# Right column: Mended Keepsakes
	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 8)
	cols.add_child(right_v)

	right_v.add_child(UiTheme.make_label("Mended Keepsakes (%d / 5)" % engine.keepsakes.size(), 17, UiTheme.COL_GOLD))
	var k_scroll := ScrollContainer.new()
	k_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_v.add_child(k_scroll)
	var k_list := VBoxContainer.new()
	k_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k_list.add_theme_constant_override("separation", 8)
	k_scroll.add_child(k_list)

	for kid in ["brass_compass", "kintsugi_cup", "apple_seed", "warm_cloak", "dawn_lantern"]:
		var kinfo: Dictionary = StoryData.KEEPSAKES[kid]
		var unlocked: bool = engine.keepsakes.has(kid)
		var kcard := PanelContainer.new()
		kcard.add_theme_stylebox_override("panel", UiTheme.make_box(UiTheme.COL_PANEL_SOFT if unlocked else Color(0.10, 0.09, 0.11, 0.72), UiTheme.COL_GOLD_SOFT if unlocked else Color(0.4, 0.38, 0.4, 0.25), 10, 1, 12, 8, 2))
		k_list.add_child(kcard)

		var kv := VBoxContainer.new()
		kcard.add_child(kv)
		if unlocked:
			kv.add_child(UiTheme.make_label("%s  %s" % [String(kinfo["icon"]), String(kinfo["title"])], 15, UiTheme.COL_GOLD))
			var desc_lbl := UiTheme.make_label(String(kinfo["desc"]), 13, UiTheme.COL_CREAM)
			desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			kv.add_child(desc_lbl)
		else:
			kv.add_child(UiTheme.make_label("◌  Undiscovered Keepsake (%s)" % String(kinfo["subtitle"]), 14, UiTheme.COL_MUTED))

	return panel


static func _add_virtue_bar(parent: Control, label_txt: String, value: int, max_v: int, col: Color) -> void:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	parent.add_child(row)

	var top := HBoxContainer.new()
	row.add_child(top)
	var lbl := UiTheme.make_label(label_txt, 14, UiTheme.COL_CREAM)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(lbl)
	top.add_child(UiTheme.make_label("%d" % value, 14, col))

	var pb := ProgressBar.new()
	pb.min_value = 0
	pb.max_value = max_v
	pb.value = mini(value, max_v)
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 10)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.08, 0.07, 0.10, 0.9)
	bg_sb.set_corner_radius_all(5)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = col
	fill_sb.set_corner_radius_all(5)
	pb.add_theme_stylebox_override("background", bg_sb)
	pb.add_theme_stylebox_override("fill", fill_sb)
	row.add_child(pb)


# =============================================================================
# 4. STORY BACKLOG MODAL
# =============================================================================
static func open_backlog(parent: Node, engine: VnEngine) -> Control:
	var panel: PanelContainer = _make_backdrop(parent)
	panel.custom_minimum_size = Vector2(780, 540)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := UiTheme.make_label("Story Transcript (Backlog)", 23, UiTheme.COL_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Close"
	UiTheme.style_button(close_btn, UiTheme.COL_GOLD, false, 14)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		close_modal(panel)
	)
	header.add_child(close_btn)
	vbox.add_child(UiTheme.make_divider())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	for entry in engine.backlog:
		var sp_id: String = String(entry.get("speaker_id", "narrator"))
		var sp_name: String = String(entry.get("speaker_name", ""))
		var txt: String = String(entry.get("text", ""))
		var col: Color = UiTheme.COL_GOLD
		if StoryData.CHARACTERS.has(sp_id):
			col = StoryData.CHARACTERS[sp_id]["color"]

		var item_box := VBoxContainer.new()
		item_box.add_theme_constant_override("separation", 2)
		list.add_child(item_box)
		if not sp_name.is_empty():
			item_box.add_child(UiTheme.make_label(sp_name, 14, col))
		var body := UiTheme.make_label(txt, 15, UiTheme.COL_CREAM if not sp_name.is_empty() else UiTheme.COL_MUTED)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item_box.add_child(body)
		list.add_child(UiTheme.make_divider(Color(0.95, 0.78, 0.42, 0.14), 1))

	scroll.call_deferred("set_v_scroll", 999999)
	return panel


# =============================================================================
# 5. MEMORIES & ENDINGS GALLERY MODAL (MAIN MENU)
# =============================================================================
static func open_gallery(parent: Node) -> Control:
	var panel: PanelContainer = _make_backdrop(parent)
	panel.custom_minimum_size = Vector2(900, 590)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := UiTheme.make_label("Memories, Art & Endings Gallery", 24, UiTheme.COL_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Close"
	UiTheme.style_button(close_btn, UiTheme.COL_GOLD, false, 14)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		close_modal(panel)
	)
	header.add_child(close_btn)
	vbox.add_child(UiTheme.make_divider())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 16)
	scroll.add_child(content)

	# Endings section
	content.add_child(UiTheme.make_label("Discovered Endings (%d / 3)" % GameSettings.unlocked_endings.size(), 18, UiTheme.COL_GOLD))
	var end_row := HBoxContainer.new()
	end_row.add_theme_constant_override("separation", 12)
	content.add_child(end_row)

	for eid in ["golden_seam", "open_hearth", "gentle_horizons"]:
		var einfo: Dictionary = StoryData.ENDINGS[eid]
		var found: bool = GameSettings.unlocked_endings.has(eid)
		var ecard := PanelContainer.new()
		ecard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var accent: Color = einfo["accent"]
		ecard.add_theme_stylebox_override("panel", UiTheme.make_box(UiTheme.COL_PANEL_SOFT if found else Color(0.10, 0.09, 0.12, 0.72), accent if found else Color(0.42, 0.40, 0.42, 0.30), 12, 2 if found else 1, 14, 12, 4))
		end_row.add_child(ecard)

		var ev := VBoxContainer.new()
		ev.add_theme_constant_override("separation", 5)
		ecard.add_child(ev)
		ev.add_child(UiTheme.make_label(String(einfo["badge"]), 11, accent if found else UiTheme.COL_MUTED))
		ev.add_child(UiTheme.make_label(String(einfo["title"]) if found else "Undiscovered Ending", 17, UiTheme.COL_CREAM if found else UiTheme.COL_MUTED))
		var sub := UiTheme.make_label(String(einfo["affirmation"]) if found else "Reach the Festival of Floating Lanterns with a new Heart balance to unlock.", 12, UiTheme.COL_MUTED)
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ev.add_child(sub)

	# Painted Backgrounds CG section
	content.add_child(UiTheme.make_divider(Color(0.95, 0.78, 0.42, 0.25), 1))
	content.add_child(UiTheme.make_label("Painted Memories (Click any unlocked artwork to view fullscreen)", 18, UiTheme.COL_GOLD))

	var cg_grid := GridContainer.new()
	cg_grid.columns = 2
	cg_grid.add_theme_constant_override("h_separation", 14)
	cg_grid.add_theme_constant_override("v_separation", 14)
	content.add_child(cg_grid)

	for bg_id in ["teahouse", "greenhouse", "lighthouse", "festival"]:
		var binfo: Dictionary = StoryData.BACKGROUNDS[bg_id]
		var unlocked: bool = GameSettings.unlocked_bgs.has(bg_id)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiTheme.make_box(UiTheme.COL_PANEL_SOFT, UiTheme.COL_GOLD_SOFT if unlocked else Color(0.4, 0.38, 0.4, 0.28), 12, 1, 10, 10, 4))
		cg_grid.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)

		var img_btn := Button.new()
		img_btn.custom_minimum_size = Vector2(360, 172)
		img_btn.focus_mode = Control.FOCUS_NONE
		img_btn.disabled = not unlocked
		img_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if unlocked else Control.CURSOR_ARROW
		cv.add_child(img_btn)

		var tex_r := TextureRect.new()
		tex_r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tex_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if unlocked:
			tex_r.texture = load(String(binfo["path"]))
		else:
			tex_r.modulate = Color(0.15, 0.14, 0.18, 1.0)
		img_btn.add_child(tex_r)

		if unlocked:
			img_btn.pressed.connect(func() -> void:
				SfxPlayer.play("ui_click")
				_open_cg_viewer(parent, binfo)
			)

		cv.add_child(UiTheme.make_label(String(binfo["title"]) if unlocked else "Locked Scene — Explore the story to unlock", 14, UiTheme.COL_GOLD if unlocked else UiTheme.COL_MUTED))

	return panel


static func _open_cg_viewer(parent: Node, binfo: Dictionary) -> void:
	var overlay := ColorRect.new()
	overlay.color = Color(0.02, 0.01, 0.04, 0.94)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(overlay)

	var tex := TextureRect.new()
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.texture = load(String(binfo["path"]))
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(tex)

	var caption_bar := PanelContainer.new()
	caption_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	caption_bar.offset_top = -96
	caption_bar.offset_bottom = -18
	caption_bar.offset_left = 80
	caption_bar.offset_right = -80
	caption_bar.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.09, 0.08, 0.11, 0.88), UiTheme.COL_GOLD_SOFT, 14, 1, 20, 12, 10))
	overlay.add_child(caption_bar)

	var hbox := HBoxContainer.new()
	caption_bar.add_child(hbox)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(v)
	v.add_child(UiTheme.make_label(String(binfo["title"]), 18, UiTheme.COL_GOLD))
	var cap := UiTheme.make_label(String(binfo["caption"]), 15, UiTheme.COL_CREAM)
	cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(cap)

	var back_btn := Button.new()
	back_btn.text = "Close Artwork"
	UiTheme.style_button(back_btn, UiTheme.COL_GOLD, true, 14)
	back_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		overlay.queue_free()
	)
	hbox.add_child(back_btn)
