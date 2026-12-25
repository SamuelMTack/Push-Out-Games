extends Node3D
## Root Studio Orchestrator for "Clay Pottery Art Studio".
## Wires the 3D PotteryWheel3D scene, StudioUI menus/trays, PotteryData shop/orders/shelf,
## and AudioEngine studio audio & keyboard shortcuts.

enum Screen { TITLE, ORDERS, SCULPT, FIRING, PAINT, APPRAISE, SHELF }

var screen: int = Screen.TITLE
var _active_order_idx: int = -1   # -1 = Free Clay Studio
var _active_clay_id: String = "terracotta"
var _active_glaze_id: String = "cobalt"
var _active_pattern_id: String = "solid"
var _shelf_idx: int = 0

var wheel: PotteryWheel3D
var ui: StudioUI


func _ready() -> void:
	wheel = PotteryWheel3D.new()
	add_child(wheel)

	ui = StudioUI.new()
	add_child(ui)

	# Wire 3D Pottery Wheel signals
	wheel.match_updated.connect(ui.update_match_meter)
	wheel.firing_finished.connect(_on_firing_finished)

	# Wire StudioUI signals
	ui.open_orders_requested.connect(_open_orders)
	ui.start_free_studio_requested.connect(_start_free_studio)
	ui.open_shelf_requested.connect(_open_shelf)
	ui.start_order_requested.connect(_start_order)
	ui.back_to_title_requested.connect(_back_to_title)
	ui.tool_selected.connect(_select_tool)
	ui.clay_selected.connect(_select_clay)
	ui.glaze_selected.connect(_select_glaze)
	ui.pattern_selected.connect(_select_pattern)
	ui.glossy_toggled.connect(func(g: bool) -> void: wheel.set_glossy_glaze(g))
	ui.undo_requested.connect(func() -> void: wheel.undo_sculpt())
	ui.reset_blob_requested.connect(func() -> void: wheel.reset_clay_blob())
	ui.ghost_toggled.connect(func() -> void: ui.set_ghost_label(wheel.toggle_ghost_guide()))
	ui.fire_kiln_requested.connect(_begin_firing)
	ui.clear_glaze_requested.connect(func() -> void: wheel.clear_paint_glaze())
	ui.finish_pot_requested.connect(_finish_and_appraise)
	ui.appraise_next_requested.connect(_on_appraise_next)
	ui.shelf_step_requested.connect(_step_shelf)
	ui.mute_toggled.connect(_toggle_mute)
	ui.fullscreen_toggled.connect(_toggle_fullscreen)

	ui.update_mute_buttons(AudioEngine.muted)
	_back_to_title()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ke: InputEventKey = event as InputEventKey
		match ke.keycode:
			KEY_ESCAPE:
				if screen != Screen.TITLE and screen != Screen.FIRING:
					_back_to_title()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
				if screen == Screen.SCULPT:
					_select_tool(ke.keycode - KEY_1)
			KEY_Z:
				if screen == Screen.SCULPT and (ke.ctrl_pressed or ke.meta_pressed):
					wheel.undo_sculpt()
			KEY_G:
				if screen == Screen.SCULPT:
					ui.set_ghost_label(wheel.toggle_ghost_guide())
			KEY_LEFT:
				if screen == Screen.SHELF:
					_step_shelf(-1)
			KEY_RIGHT:
				if screen == Screen.SHELF:
					_step_shelf(1)
			KEY_M:
				_toggle_mute()
			KEY_F11:
				_toggle_fullscreen()


func _back_to_title() -> void:
	screen = Screen.TITLE
	_active_order_idx = -1
	wheel.start_title_showcase()
	ui.show_title()


func _open_orders() -> void:
	screen = Screen.ORDERS
	ui.show_orders()


func _start_free_studio() -> void:
	_active_order_idx = -1
	screen = Screen.SCULPT
	wheel.start_new_sculpt(_active_clay_id, {})
	ui.show_sculpt_hud("🏺 FREE CLAY STUDIO", false, _active_clay_id)
	ui.show_toast("Drag directly on the spinning clay blob to shape your masterpiece!")


func _start_order(order_idx: int) -> void:
	_active_order_idx = clampi(order_idx, 0, PotteryData.ORDERS.size() - 1)
	var ord: Dictionary = PotteryData.ORDERS[_active_order_idx]
	screen = Screen.SCULPT
	wheel.start_new_sculpt(_active_clay_id, ord)
	ui.show_sculpt_hud("📜 ORDER: %s" % String(ord["name"]), true, _active_clay_id)
	ui.set_ghost_label(wheel.show_ghost_guide)
	ui.show_toast("Sculpt the clay to match the golden silhouette, then Fire in the Kiln!")


func _select_tool(tool_id: int) -> void:
	wheel.active_tool = clampi(tool_id, 0, 5)
	ui.set_selected_tool(wheel.active_tool)


func _select_clay(clay_id: String) -> void:
	if not PotteryData.is_clay_unlocked(clay_id):
		if PotteryData.buy_clay(clay_id):
			AudioEngine.play("buy", 1.0, 0.92)
			ui.show_toast("✦ UNLOCKED %s!" % String(PotteryData.get_clay(clay_id)["name"]).to_upper(), Color(1.0, 0.88, 0.36))
		else:
			ui.show_toast("Need more Studio Coins! Complete Artisan Orders to earn 🪙!", Color(1.0, 0.56, 0.42))
			return
	_active_clay_id = clay_id
	wheel.set_clay_type(clay_id)
	ui.show_sculpt_hud("📜 ORDER: %s" % String(PotteryData.ORDERS[_active_order_idx]["name"]) if _active_order_idx >= 0 else "🏺 FREE CLAY STUDIO", _active_order_idx >= 0, _active_clay_id)
	ui.set_selected_tool(wheel.active_tool)


func _begin_firing() -> void:
	if screen != Screen.SCULPT:
		return
	screen = Screen.FIRING
	ui.show_firing_hud()
	wheel.begin_kiln_firing()


func _on_firing_finished() -> void:
	screen = Screen.PAINT
	wheel.active_glaze_id = _active_glaze_id
	wheel.active_pattern_id = _active_pattern_id
	ui.show_paint_hud(_active_glaze_id, _active_pattern_id, wheel.glossy_glaze)
	ui.show_toast("✨ BISQUE FIRED! Paint ceramic glazes & patterns around your spinning pot!", Color(1.0, 0.90, 0.46))


func _select_glaze(glaze_id: String) -> void:
	if not PotteryData.is_glaze_unlocked(glaze_id):
		if PotteryData.buy_glaze(glaze_id):
			AudioEngine.play("buy", 1.05, 0.92)
			ui.show_toast("✦ UNLOCKED %s GLAZE!" % String(PotteryData.get_glaze(glaze_id)["name"]).to_upper(), Color(1.0, 0.88, 0.36))
		else:
			ui.show_toast("Need more Studio Coins to unlock this glaze!", Color(1.0, 0.56, 0.42))
			return
	_active_glaze_id = glaze_id
	wheel.active_glaze_id = glaze_id
	ui.show_paint_hud(_active_glaze_id, _active_pattern_id, wheel.glossy_glaze)


func _select_pattern(pattern_id: String) -> void:
	if not PotteryData.is_pattern_unlocked(pattern_id):
		if PotteryData.buy_pattern(pattern_id):
			AudioEngine.play("buy", 1.12, 0.92)
			ui.show_toast("✦ UNLOCKED NEW CERAMIC PATTERN!", Color(1.0, 0.88, 0.36))
		else:
			ui.show_toast("Need more Studio Coins to unlock this pattern!", Color(1.0, 0.56, 0.42))
			return
	_active_pattern_id = pattern_id
	wheel.active_pattern_id = pattern_id
	ui.show_paint_hud(_active_glaze_id, _active_pattern_id, wheel.glossy_glaze)


func _finish_and_appraise() -> void:
	if screen != Screen.PAINT:
		return
	screen = Screen.APPRAISE
	wheel.enter_appraise_view()

	var match_pct: int = wheel.compute_match_percent()
	var paint_bonus: int = mini(45, wheel.paint_strokes.size() * 8)
	var stars: int = 1
	if match_pct >= 86:
		stars = 3
	elif match_pct >= 70:
		stars = 2

	var pot_name: String = "Artisan Ceramic"
	var earned: int = 65 + int(float(match_pct) * 0.8) + paint_bonus
	var has_next: bool = false
	if _active_order_idx >= 0:
		var ord: Dictionary = PotteryData.ORDERS[_active_order_idx]
		pot_name = String(ord["name"])
		var base_rew: float = float(ord["reward"])
		earned = int(round(base_rew * (0.45 + 0.75 * float(match_pct) / 100.0))) + paint_bonus
		has_next = (_active_order_idx + 1 < PotteryData.ORDERS.size())
	else:
		var c_nm: String = String(PotteryData.get_clay(_active_clay_id)["name"])
		pot_name = "%s Vessel" % c_nm

	var entry: Dictionary = wheel.serialize_current_pot(pot_name, earned, match_pct)
	PotteryData.record_completed_pot(entry, earned, _active_order_idx, match_pct, stars)
	AudioEngine.play("coins", 1.0, 0.98)
	ui.show_appraise_modal(pot_name, _active_order_idx >= 0, match_pct, stars, earned, has_next)


func _on_appraise_next() -> void:
	if _active_order_idx >= 0 and _active_order_idx + 1 < PotteryData.ORDERS.size():
		_start_order(_active_order_idx + 1)
	elif _active_order_idx >= 0:
		_open_orders()
	else:
		_start_free_studio()


func _open_shelf() -> void:
	screen = Screen.SHELF
	_shelf_idx = 0
	_display_shelf_pot()


func _step_shelf(delta_i: int) -> void:
	if PotteryData.shelf_pots.is_empty():
		return
	_shelf_idx = (_shelf_idx + delta_i + PotteryData.shelf_pots.size()) % PotteryData.shelf_pots.size()
	_display_shelf_pot()


func _display_shelf_pot() -> void:
	var tot: int = PotteryData.shelf_pots.size()
	if tot <= 0:
		wheel.start_title_showcase()
		ui.show_shelf_hud({}, 0, 0)
	else:
		var pot: Dictionary = PotteryData.shelf_pots[_shelf_idx]
		wheel.load_saved_shelf_pot(pot)
		ui.show_shelf_hud(pot, _shelf_idx, tot)


func _toggle_mute() -> void:
	AudioEngine.set_muted(not AudioEngine.muted)
	ui.update_mute_buttons(AudioEngine.muted)


func _toggle_fullscreen() -> void:
	var mode: int = DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
