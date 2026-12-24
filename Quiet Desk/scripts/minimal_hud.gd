class_name MinimalHud
extends CanvasLayer
## Minimalist Centered HUD, Live Bottom Soundscape Strip & Collapsible Soundscape Sculptor Drawer.
## Keeps the cluttered office completely unobstructed on launch while letting you fine-tune
## volumes, restore or add calm sound anchors, switch presets, or enter Pure View [H].

signal toggle_object_requested(oid: String)
signal preset_requested(preset_id: String)
signal waves_toggled(show_waves: bool)
signal light_mode_cycled
signal save_requested
signal load_requested

var _root: Control
var _top_wrap: CenterContainer
var _state_label: Label
var _calm_label: Label
var _drawer_btn: Button
var _waves_btn: Button
var _light_btn: Button
var _pure_restore_btn: Button

# Bottom compact active-soundscape chip bar
var _strip_wrap: CenterContainer
var _strip_box: HBoxContainer
var _strip_empty_lbl: Label

# Collapsible right-side Soundscape Mixer & Object Restore Drawer
var _drawer: PanelContainer
var _drawer_open: bool = false
var _pure_hidden: bool = false
var _show_waves: bool = true
var _obj_rows: Dictionary = {}   # oid -> {toggle_btn, slider, card}
var _master_slider: HSlider

# Soft centered poetic whisper toast
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_t: float = 0.0


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = MinimalUiTheme.build_theme()
	add_child(_root)

	_build_top_bar()
	_build_bottom_strip()
	_build_drawer()
	_build_pure_restore_btn()
	_build_toast()

	RoomAudio.room_state_changed.connect(refresh_ui)
	refresh_ui()


func _build_top_bar() -> void:
	_top_wrap = CenterContainer.new()
	_top_wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_wrap.offset_top = 12
	_top_wrap.offset_bottom = 62
	_top_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_top_wrap)

	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", MinimalUiTheme.panel_box(MinimalUiTheme.BG_GLASS, MinimalUiTheme.BORDER_SOFT, 14, 9))
	_top_wrap.add_child(bar)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	bar.add_child(hb)

	_state_label = Label.new()
	_state_label.add_theme_font_size_override("font_size", 15)
	_state_label.add_theme_color_override("font_color", MinimalUiTheme.TEXT_WARM)
	hb.add_child(_state_label)

	_calm_label = Label.new()
	_calm_label.add_theme_color_override("font_color", MinimalUiTheme.TEXT_SAGE)
	hb.add_child(_calm_label)

	var s1 := VSeparator.new()
	s1.modulate = Color(1.0, 1.0, 1.0, 0.25)
	hb.add_child(s1)

	_drawer_btn = Button.new()
	_drawer_btn.text = "Soundscape Mixer ▸"
	_drawer_btn.tooltip_text = "Mix remaining sound volumes, add calm anchors (vinyl, fountain, chime), or restore items [M]"
	_drawer_btn.pressed.connect(toggle_drawer)
	hb.add_child(_drawer_btn)

	_waves_btn = Button.new()
	_waves_btn.text = "Waves: On"
	_waves_btn.tooltip_text = "Toggle visual acoustic sound rings [W]"
	_waves_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_tap")
		_show_waves = not _show_waves
		_waves_btn.text = "Waves: On" if _show_waves else "Waves: Off"
		waves_toggled.emit(_show_waves)
	)
	hb.add_child(_waves_btn)

	_light_btn = Button.new()
	_light_btn.text = "Light: Auto"
	_light_btn.tooltip_text = "Cycle room sunlight mood [L]"
	_light_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_tap")
		light_mode_cycled.emit()
	)
	hb.add_child(_light_btn)

	var pure_btn := Button.new()
	pure_btn.text = "Pure View [H]"
	pure_btn.tooltip_text = "Hide all UI to simply sit in your quiet room [H]"
	pure_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_tap")
		set_pure_hidden(true)
	)
	hb.add_child(pure_btn)


func set_light_label(lbl: String) -> void:
	if _light_btn != null:
		_light_btn.text = "Light: %s" % lbl


func set_waves_enabled(on: bool) -> void:
	_show_waves = on
	if _waves_btn != null:
		_waves_btn.text = "Waves: On" if _show_waves else "Waves: Off"


func toggle_drawer() -> void:
	SfxPlayer.play("ui_tap")
	_drawer_open = not _drawer_open
	_drawer.visible = _drawer_open and not _pure_hidden
	_drawer_btn.text = "Soundscape Mixer ▾" if _drawer_open else "Soundscape Mixer ▸"


func set_pure_hidden(hide_ui: bool) -> void:
	_pure_hidden = hide_ui
	_top_wrap.visible = not hide_ui
	_strip_wrap.visible = not hide_ui
	_drawer.visible = _drawer_open and not hide_ui
	_pure_restore_btn.visible = hide_ui


func is_pure_hidden() -> bool:
	return _pure_hidden


func _build_pure_restore_btn() -> void:
	_pure_restore_btn = Button.new()
	_pure_restore_btn.text = "Show Controls [H]"
	_pure_restore_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_pure_restore_btn.offset_left = -152
	_pure_restore_btn.offset_top = -44
	_pure_restore_btn.offset_right = -14
	_pure_restore_btn.offset_bottom = -14
	_pure_restore_btn.modulate = Color(1.0, 1.0, 1.0, 0.48)
	_pure_restore_btn.visible = false
	_pure_restore_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_tap")
		set_pure_hidden(false)
	)
	_root.add_child(_pure_restore_btn)


func _build_bottom_strip() -> void:
	_strip_wrap = CenterContainer.new()
	_strip_wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_strip_wrap.offset_top = -54
	_strip_wrap.offset_bottom = -10
	_strip_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_strip_wrap)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", MinimalUiTheme.panel_box(Color(0.10, 0.11, 0.125, 0.80), MinimalUiTheme.BORDER_SOFT, 14, 7))
	_strip_wrap.add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(540, 30)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)

	_strip_box = HBoxContainer.new()
	_strip_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_strip_box)

	_strip_empty_lbl = Label.new()
	_strip_empty_lbl.text = "Pure sunlit silence — open Soundscape Mixer to invite back rain, tea, vinyl, or chimes."
	_strip_empty_lbl.add_theme_font_size_override("font_size", 12)
	_strip_empty_lbl.add_theme_color_override("font_color", MinimalUiTheme.TEXT_SAGE)
	_strip_box.add_child(_strip_empty_lbl)


func _build_drawer() -> void:
	_drawer = PanelContainer.new()
	_drawer.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_drawer.offset_left = -362
	_drawer.offset_top = 68
	_drawer.offset_right = -14
	_drawer.offset_bottom = -62
	_drawer.visible = false
	_drawer.add_theme_stylebox_override("panel", MinimalUiTheme.panel_box(MinimalUiTheme.BG_GLASS, MinimalUiTheme.BORDER_SOFT, 14, 12))
	_root.add_child(_drawer)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	_drawer.add_child(root_vb)

	var hdr := Label.new()
	hdr.text = "Sculpt Your Minimalist Soundscape"
	hdr.add_theme_font_size_override("font_size", 15)
	hdr.add_theme_color_override("font_color", MinimalUiTheme.TEXT_WARM)
	root_vb.add_child(hdr)

	# Master Volume Slider
	var mv_hb := HBoxContainer.new()
	root_vb.add_child(mv_hb)
	var mv_l := Label.new()
	mv_l.text = "Room Volume"
	mv_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mv_l.add_theme_font_size_override("font_size", 12)
	mv_hb.add_child(mv_l)
	_master_slider = HSlider.new()
	_master_slider.custom_minimum_size = Vector2(165, 16)
	_master_slider.min_value = 0.0
	_master_slider.max_value = 1.0
	_master_slider.step = 0.01
	_master_slider.value = RoomAudio.master_volume
	_master_slider.value_changed.connect(func(v: float) -> void:
		RoomAudio.set_master_volume(v)
	)
	mv_hb.add_child(_master_slider)

	# Curated Soundscape Presets + Save / Load
	var pre_flow := HFlowContainer.new()
	pre_flow.add_theme_constant_override("h_separation", 5)
	pre_flow.add_theme_constant_override("v_separation", 5)
	root_vb.add_child(pre_flow)
	var presets := [
		["chaotic", "Busy Office"],
		["rain_tea", "Rain & Tea"],
		["vinyl_study", "Vinyl Study"],
		["zen_water", "Water & Chime"],
		["pure_silence", "Pure Silence"],
	]
	for pr in presets:
		var pid: String = String(pr[0])
		var pb := Button.new()
		pb.text = String(pr[1])
		pb.add_theme_font_size_override("font_size", 11)
		pb.pressed.connect(func() -> void:
			preset_requested.emit(pid)
		)
		pre_flow.add_child(pb)

	var sl_row := HBoxContainer.new()
	sl_row.add_theme_constant_override("separation", 6)
	root_vb.add_child(sl_row)
	var sv_b := Button.new()
	sv_b.text = "Save My Mix"
	sv_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv_b.add_theme_font_size_override("font_size", 11)
	sv_b.pressed.connect(func() -> void: save_requested.emit())
	sl_row.add_child(sv_b)
	var ld_b := Button.new()
	ld_b.text = "Load Saved"
	ld_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ld_b.add_theme_font_size_override("font_size", 11)
	ld_b.pressed.connect(func() -> void: load_requested.emit())
	sl_row.add_child(ld_b)

	# Scrollable list of Calm Anchors first (easy to invite in!), then Noisy Office Items
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(scroll)

	var list_vb := VBoxContainer.new()
	list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vb.add_theme_constant_override("separation", 6)
	scroll.add_child(list_vb)

	var calm_hdr := Label.new()
	calm_hdr.text = "MINDFUL MINIMALIST SOUNDS"
	calm_hdr.add_theme_font_size_override("font_size", 11)
	calm_hdr.add_theme_color_override("font_color", MinimalUiTheme.TEXT_SAGE)
	list_vb.add_child(calm_hdr)
	for o1 in RoomData.OBJECTS:
		if String(o1["category"]) == "calm":
			_add_object_row(list_vb, o1)

	var clutter_hdr := Label.new()
	clutter_hdr.text = "BUSY OFFICE CLUTTER (CLICK ROOM OR TOGGLE)"
	clutter_hdr.add_theme_font_size_override("font_size", 11)
	clutter_hdr.add_theme_color_override("font_color", MinimalUiTheme.TEXT_CORAL)
	list_vb.add_child(clutter_hdr)
	for o2 in RoomData.OBJECTS:
		if String(o2["category"]) == "clutter":
			_add_object_row(list_vb, o2)


func _add_object_row(parent: Control, obj: Dictionary) -> void:
	var oid: String = String(obj["id"])
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", MinimalUiTheme.panel_box(MinimalUiTheme.BG_CARD, MinimalUiTheme.BORDER_SOFT, 9, 7))
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	vb.add_child(top)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 0)
	top.add_child(title_vb)

	var nm := Label.new()
	nm.text = String(obj["name"])
	nm.add_theme_font_size_override("font_size", 12)
	title_vb.add_child(nm)

	var tg := Label.new()
	tg.text = String(obj["sound_tag"])
	tg.add_theme_font_size_override("font_size", 10)
	tg.add_theme_color_override("font_color", MinimalUiTheme.TEXT_DIM)
	title_vb.add_child(tg)

	var btn := Button.new()
	btn.add_theme_font_size_override("font_size", 11)
	btn.pressed.connect(func() -> void:
		toggle_object_requested.emit(oid)
	)
	top.add_child(btn)

	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.01
	sl.value = RoomAudio.get_object_volume(oid)
	sl.value_changed.connect(func(v: float) -> void:
		RoomAudio.set_object_volume(oid, v)
	)
	vb.add_child(sl)

	_obj_rows[oid] = {"btn": btn, "slider": sl, "card": card}


func _build_toast() -> void:
	var wrap := CenterContainer.new()
	wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	wrap.offset_top = -104
	wrap.offset_bottom = -60
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(wrap)

	_toast_panel = PanelContainer.new()
	_toast_panel.add_theme_stylebox_override("panel", MinimalUiTheme.panel_box(Color(0.11, 0.12, 0.14, 0.90), MinimalUiTheme.BORDER_WARM, 14, 9))
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(_toast_panel)

	_toast_lbl = Label.new()
	_toast_lbl.add_theme_color_override("font_color", MinimalUiTheme.TEXT_WARM)
	_toast_panel.add_child(_toast_lbl)


func show_toast(msg: String, duration: float = 3.2) -> void:
	_toast_lbl.text = msg
	_toast_t = duration
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0


func refresh_ui() -> void:
	var calm: float = RoomAudio.get_calmness()
	var clutter_n: int = RoomAudio.get_active_clutter_count()
	var total_n: int = RoomAudio.get_total_active_count()

	_state_label.text = RoomData.get_calmness_title(calm, total_n)
	if clutter_n > 0:
		_calm_label.text = "Calm %d%% · %d noisy left" % [int(round(calm * 100.0)), clutter_n]
		_calm_label.add_theme_color_override("font_color", MinimalUiTheme.TEXT_CORAL if clutter_n > 5 else MinimalUiTheme.TEXT_WARM)
	else:
		var calm_n: int = RoomAudio.get_active_calm_count()
		_calm_label.text = "Calm 100%% · %d gentle sound%s" % [calm_n, "" if calm_n == 1 else "s"]
		_calm_label.add_theme_color_override("font_color", MinimalUiTheme.TEXT_SAGE)

	if _master_slider != null:
		_master_slider.set_value_no_signal(RoomAudio.master_volume)

	# Sync right-side Soundscape Mixer cards
	for oid in _obj_rows.keys():
		var row: Dictionary = _obj_rows[oid]
		var on: bool = RoomAudio.is_present(String(oid))
		var b: Button = row["btn"]
		var sl: HSlider = row["slider"]
		var card: PanelContainer = row["card"]
		b.text = "Remove" if on else "Add Back"
		sl.visible = on
		sl.set_value_no_signal(RoomAudio.get_object_volume(String(oid)))
		card.modulate = Color.WHITE if on else Color(0.75, 0.75, 0.78, 0.62)

	# Rebuild ultra-clean Bottom Active Soundscape Chips
	for ch in _strip_box.get_children():
		if ch != _strip_empty_lbl:
			ch.queue_free()

	var shown: int = 0
	for o in RoomData.OBJECTS:
		var oid2: String = String(o["id"])
		if not RoomAudio.is_present(oid2):
			continue
		shown += 1
		var is_calm: bool = (String(o["category"]) == "calm")
		var chip := Button.new()
		chip.text = "%s %s ×" % ["○" if is_calm else "•", String(o["sound_tag"])]
		chip.add_theme_font_size_override("font_size", 11)
		chip.tooltip_text = "Click to remove %s from the room" % String(o["name"])
		if is_calm:
			chip.add_theme_stylebox_override("normal", MinimalUiTheme.btn_box(MinimalUiTheme.BG_BTN_ACTIVE, MinimalUiTheme.BORDER_SAGE, 12, 9, 3))
		else:
			chip.add_theme_stylebox_override("normal", MinimalUiTheme.btn_box(Color(0.24, 0.16, 0.16, 0.88), Color(0.86, 0.48, 0.44, 0.45), 12, 9, 3))
		chip.pressed.connect(func() -> void:
			toggle_object_requested.emit(oid2)
		)
		_strip_box.add_child(chip)
	_strip_empty_lbl.visible = (shown == 0)


func _process(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t = maxf(0.0, _toast_t - delta)
		_toast_panel.modulate.a = clampf(_toast_t / 0.7, 0.0, 1.0)
		if _toast_t <= 0.0:
			_toast_panel.visible = false
