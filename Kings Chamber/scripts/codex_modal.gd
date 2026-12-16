class_name CodexModal
extends Control
## Chamber Codex — tabbed reference for How to Play, Keys, Arcane Buff Cards, and Lock Archetypes.

signal closed()

var _panel: PanelContainer
var _content_box: VBoxContainer
var _tab_buttons: Array[Button] = []
var _active_tab: int = 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	_update_panel_size()
	_select_tab(0)
	resized.connect(_update_panel_size)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		SfxPlayer.play_ui_click()
		closed.emit()
		queue_free()
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _update_panel_size() -> void:
	if _panel == null:
		return
	var vp := get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	var max_w := maxf(480.0, vp.x - 32.0)
	var max_h := maxf(360.0, vp.y - 32.0)
	var target_w := clampf(vp.x * 0.75, minf(640.0, max_w), minf(1200.0, max_w))
	var target_h := clampf(vp.y * 0.83, minf(440.0, max_h), minf(800.0, max_h))
	_panel.custom_minimum_size = Vector2(target_w, target_h)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.01, 0.04, 0.82)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(920, 590)
	_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_OBSIDIAN, UiThemeFactory.BORDER_GOLD, 16, 2, 18, 22, 18
	))
	center.add_child(_panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	_panel.add_child(root_v)

	# Header
	var hdr := HBoxContainer.new()
	root_v.add_child(hdr)
	var title := UiThemeFactory.make_label("ROYAL LOCKSMITH'S CODEX", 22, UiThemeFactory.ACCENT_GOLD, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	UiThemeFactory.style_secondary_button(close_btn, UiThemeFactory.BORDER_GOLD, 13, 8, 16, 8)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		closed.emit()
		queue_free()
	)
	hdr.add_child(close_btn)

	# Tabs
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	root_v.add_child(tab_row)
	var labels := ["How To Play", "Keys (%d)" % GameData.KEY_DEFS.size(), "Buff Cards (%d)" % GameData.CARD_DEFS.size(), "Door Locks (%d)" % GameData.LOCK_ARCHETYPES.size()]
	for i in range(labels.size()):
		var tb := Button.new()
		tb.text = labels[i]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx := i
		tb.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_select_tab(idx)
		)
		tab_row.add_child(tb)
		_tab_buttons.append(tb)

	# Scroll body
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(scroll)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_content_box)


func _select_tab(idx: int) -> void:
	_active_tab = idx
	for i in range(_tab_buttons.size()):
		if i == idx:
			UiThemeFactory.style_primary_button(_tab_buttons[i], UiThemeFactory.ACCENT_GOLD, 13, 8, 12, 7)
		else:
			UiThemeFactory.style_secondary_button(_tab_buttons[i], UiThemeFactory.BORDER_IRON, 13, 8, 12, 7)

	for ch in _content_box.get_children():
		ch.queue_free()

	match idx:
		0:
			_populate_rules()
		1:
			_populate_keys()
		2:
			_populate_cards()
		3:
			_populate_locks()


func _add_info_card(heading: String, body: String, accent: Color) -> void:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, accent.darkened(0.2), 10, 1, 4, 14, 10))
	_content_box.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	pc.add_child(v)
	v.add_child(UiThemeFactory.make_label(heading, 15, accent.lightened(0.2), true))
	var b := UiThemeFactory.make_label(body, 13, UiThemeFactory.TEXT_WARM)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(b)


func _populate_rules() -> void:
	_add_info_card(
		"1. Guess & Test Random Keys Against Royal Locks",
		"Each Doorway presents a locked chamber door with its own Lock Resistance. Your Keyring holds random keys, each with a different unlock chance % and special trait. Pick a key and click TURN KEY (or click the keyhole directly!) to spin the Fate Dial.",
		UiThemeFactory.ACCENT_GOLD
	)
	_add_info_card(
		"2. Hidden True Resonance",
		"On every doorway, ONE secret key on your keyring resonates with the lock! Trying the Resonant Key grants a hidden +25% unlock chance (+35% on Mirror Locks) and +50% Royal Tokens. Guess wisely — or use Diviner's Lens / Sovereign's Intuition to reveal it!",
		UiThemeFactory.ACCENT_VIOLET
	)
	_add_info_card(
		"3. Stack Arcane Buff Cards on Your Keys",
		"Play Buff Cards from your hand before turning a key! Key-Target cards permanently empower a chosen key (+Chance, Double Roll, Shield, Retain, Midas 2x Tokens, Echo Split, Clone), while Instant cards oil the lock, reveal Resonance, upgrade your weakest key, or forge new keys.",
		UiThemeFactory.ACCENT_CYAN
	)
	_add_info_card(
		"4. Risk, Snaps & Tumbler Insight",
		"If a key fails, it snaps and is lost (unless protected by Durability, Iron Ward, or Tempered Steel). Each snapped key grants +4% Tumbler Insight on that doorway so your next guess has better odds! When a key succeeds, the lock claims it unless it has RETAIN.",
		UiThemeFactory.ACCENT_CRIMSON
	)
	_add_info_card(
		"5. Push Deeper for Royal Tokens & Permanent Buffs",
		"Every doorway cleared banks Royal Tokens immediately and opens Chamber Spoils (fresh random keys + draft 1 of 3 Buff Cards). Every 5th doorway is a Twin-Bolt Boss Vault with massive rewards! Spend Royal Tokens in The King's Treasury to unlock 10 permanent buffs.",
		UiThemeFactory.ACCENT_EMERALD
	)


func _populate_keys() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_content_box.add_child(grid)

	for def in GameData.KEY_DEFS:
		var r: int = int(def["rarity"])
		var rcol: Color = GameData.RARITY_COLORS[r]
		var pc := PanelContainer.new()
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pc.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, rcol.darkened(0.2), 10, 1, 4, 12, 8))
		grid.add_child(pc)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		pc.add_child(row)

		var kv := KeyVisual.new()
		kv.custom_minimum_size = Vector2(90, 44)
		kv.setup(def, false, false)
		row.add_child(kv)

		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)

		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 6)
		v.add_child(top)
		top.add_child(UiThemeFactory.make_label(String(def["name"]), 14, UiThemeFactory.TEXT_IVORY, true))
		top.add_child(UiThemeFactory.make_badge("%d%% Base" % int(def["base_chance"]), rcol, 11))
		top.add_child(UiThemeFactory.make_badge(String(GameData.RARITY_NAMES[r]), rcol, 10))

		var d := UiThemeFactory.make_label(String(def["desc"]), 12, UiThemeFactory.TEXT_WARM)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d)


func _populate_cards() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_content_box.add_child(grid)

	for def in GameData.CARD_DEFS:
		var r: int = int(def["rarity"])
		var rcol: Color = GameData.RARITY_COLORS[r]
		var acc: Color = def["accent"]
		var pc := PanelContainer.new()
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pc.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, acc.darkened(0.25), 10, 1, 4, 12, 8))
		grid.add_child(pc)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		pc.add_child(row)

		var cv := CardVisual.new()
		cv.custom_minimum_size = Vector2(44, 44)
		cv.setup(String(def["sigil"]), acc)
		row.add_child(cv)

		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)

		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 6)
		v.add_child(top)
		top.add_child(UiThemeFactory.make_label(String(def["name"]), 14, UiThemeFactory.TEXT_IVORY, true))
		var t_str := "KEY BUFF" if String(def["target"]) == "key" else "INSTANT"
		top.add_child(UiThemeFactory.make_badge(t_str, acc, 10))
		top.add_child(UiThemeFactory.make_badge(String(GameData.RARITY_NAMES[r]), rcol, 10))

		var d := UiThemeFactory.make_label(String(def["desc"]), 12, UiThemeFactory.TEXT_WARM)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d)


func _populate_locks() -> void:
	for arch in GameData.LOCK_ARCHETYPES:
		var trim: Color = arch["door_trim"]
		var pen: int = int(arch["penalty"])
		var tbon: int = int(arch["token_bonus"])
		var heading := "%s  (Resistance: -%d%%  |  Bonus: +%d ♛)" % [String(arch["name"]), pen, tbon]
		_add_info_card(heading, String(arch["desc"]), trim)
