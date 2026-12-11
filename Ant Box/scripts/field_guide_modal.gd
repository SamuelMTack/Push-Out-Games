class_name FieldGuideModal
extends Control
## Entomology Field Guide for Ant Box:
## Shows all Ant Castes, Giant Bugs (with defeated counts), and Tamagotchi Care & Treats.

signal closed

var _tab_idx: int = 0
var _tab_btns: Array[Button] = []
var _list_box: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.02, 0.01, 0.74)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(680.0, 500.0)
	card.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_WOOD_DARK, UiThemeFactory.BORDER_BRASS, 16, 2, 20, 22, 18)
	)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	# Header
	var head := HBoxContainer.new()
	vbox.add_child(head)
	var title := UiThemeFactory.make_label("TERRARIUM FIELD GUIDE", 20, UiThemeFactory.ACCENT_HONEY, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Close"
	UiThemeFactory.style_primary_button(close_btn, UiThemeFactory.ACCENT_HONEY, 13, 8, 16, 6)
	close_btn.pressed.connect(close_modal)
	head.add_child(close_btn)

	# Tabs
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	vbox.add_child(tab_row)
	var labels: Array[String] = ["Ant Castes", "Giant Intruder Bugs", "Tamagotchi Care & Treats"]
	for i in range(labels.size()):
		var tb := Button.new()
		tb.text = labels[i]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx: int = i
		tb.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_tab_idx = idx
			_refresh_content()
		)
		_tab_btns.append(tb)
		tab_row.add_child(tb)

	# Scroll content
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_list_box)


func open_modal() -> void:
	visible = true
	_refresh_content()


func close_modal() -> void:
	SfxPlayer.play_ui_click()
	visible = false
	closed.emit()


func _refresh_content() -> void:
	for i in range(_tab_btns.size()):
		UiThemeFactory.style_card_button(_tab_btns[i], i == _tab_idx, UiThemeFactory.ACCENT_HONEY, 13, 8, 10, 7)

	for ch in _list_box.get_children():
		ch.queue_free()

	if _tab_idx == 0:
		for d in GameState.ANT_TYPES:
			_add_entry_card(
				"%s  •  Cost: %d Nectar" % [String(d["name"]), int(d["cost"])],
				"HP %d  |  DMG %.0f  |  Speed %.0f" % [int(d["max_hp"]), float(d["damage"]), float(d["speed"])],
				String(d["role"]),
				d["accent"]
			)
	elif _tab_idx == 1:
		for b in GameState.BUG_TYPES:
			var kills: int = int(GameState.bugs_defeated_by_type.get(String(b["id"]), 0))
			_add_entry_card(
				"%s  •  Reward: +%d Nectar  (Defeated: %d)" % [String(b["name"]), int(b["reward"]), kills],
				"HP %d  |  DMG %.0f  |  Armor %d%%" % [int(b["max_hp"]), float(b["damage"]), int(round(float(b["armor"]) * 100.0))],
				String(b["desc"]),
				b["accent"]
			)
	else:
		_add_entry_card(
			"Tamagotchi Thought Bubbles (Hungry, Tired, Bored)",
			"Well-fed, rested, entertained ants become Happy & Thriving (+24% DMG & +18% Speed!)",
			"• Hungry: Drop Cookie Crumbs, Berries, or defeat giant bugs for Protein Feasts.\n• Tired: Ants waddle to the Ant Nest or a Flower to nap (Zzz), or wake up fast with Honeycomb!\n• Bored: Drop fragrant Wildflowers, click ants directly to Pet them (<3), or release a Bug to battle!",
			UiThemeFactory.ACCENT_BLOSSOM
		)
		for t in GameState.TREAT_TYPES:
			_add_entry_card(
				"%s  •  Cost: %d Nectar  (%d bites)" % [String(t["name"]), int(t["cost"]), int(t["bites"])],
				"Hunger +%.0f  |  Energy +%.0f  |  Fun +%.0f  |  Heal +%.0f" % [float(t["hunger"]), float(t["energy"]), float(t["fun"]), float(t["heal"])],
				String(t["desc"]),
				t["color"]
			)


func _add_entry_card(title_txt: String, stats_txt: String, desc_txt: String, accent: Color) -> void:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, accent.darkened(0.18), 10, 2, 4, 12, 9)
	)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	pc.add_child(vb)

	vb.add_child(UiThemeFactory.make_label(title_txt, 14, accent.lightened(0.28), true))
	vb.add_child(UiThemeFactory.make_label(stats_txt, 12, UiThemeFactory.ACCENT_HONEY))
	var dl := UiThemeFactory.make_label(desc_txt, 12, UiThemeFactory.TEXT_WARM)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(dl)
	_list_box.add_child(pc)
