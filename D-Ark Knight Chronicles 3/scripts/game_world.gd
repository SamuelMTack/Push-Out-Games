extends Control
## Main Split-Stage Top-Ribbon Active-Idle RPG Dashboard for D-Ark Knight Chronicles 3.
## Features a GPU obsidian-citadel backdrop shader, persistent Left Knight Stage + Live Analytics
## + Shimmering [D] Keystrike Console, procedural 4K vector ItemIcons, and responsive Right Workspaces
## (Battle Realms, Multi-Wave Dungeons, Knight Armory w/ [D] Glyphs, Vault w/ Openable Chests,
## Citadel Market, 10 Companions, 20 Chronicle Achievements + D-Ark Ascension, and 8 Craft/Gather Disciplines).

const ICON_TEX := preload("res://assets/branding/dark_knight_chronicles_3_icon.png")
const STAGE_CANVAS_SCRIPT := preload("res://scripts/stage_canvas.gd")
const SETTINGS_MODAL_SCRIPT := preload("res://scripts/settings_modal.gd")
const ITEM_ICON_SCRIPT := preload("res://scripts/item_icon.gd")
const BACKDROP_SHADER := preload("res://shaders/citadel_backdrop.gdshader")
const SHIMMER_SHADER := preload("res://shaders/arcane_shimmer.gdshader")

var _current_view: String = "forestry"  # combat, dungeons, equipment, bank, shop, companions, chronicle, or skill_id
var _selected_zone_id: String = "outskirts"
var _bank_filter: String = "all"
var _shop_filter: String = "clicker"
var _ascend_confirm_pending: bool = false

# GPU Backdrop Shader state
var _bg_mat: ShaderMaterial = null
var _bg_time: float = 0.0
var _overdrive_shader_pulse: float = 0.0

# Top header widgets
var _gold_lbl: Label
var _crowns_lbl: Label
var _total_lv_lbl: Label
var _combat_lv_lbl: Label
var _activity_lbl: Label
var _potion_lbl: Label
var _fullscreen_btn: Button

# Top navigation ribbon button maps
var _nav_buttons: Dictionary = {}
var _combat_stat_labels: Dictionary = {}

# Left Column: Persistent Knight Stage & Infamous [D] Keystrike Console
var _left_col: VBoxContainer
var _stage_canvas: StageCanvas
var _live_cycle_bar: ProgressBar
var _live_cycle_lbl: Label
var _quick_ration_btn: Button
var _quick_stop_btn: Button
var _d_key_btn: Button
var _d_chain_lbl: Label
var _d_cps_lbl: Label
var _d_power_lbl: Label
var _d_overdrive_bar: ProgressBar
var _analytics_xp_lbl: Label
var _analytics_dps_lbl: Label
var _analytics_pet_lbl: Label
var _d_key_flash: float = 0.0
var _d_key_hot_styled: bool = false

# Right Column: Active Scrollable Workspace
var _view_scroll: ScrollContainer
var _view_content: VBoxContainer

# Live-updated dynamic widget refs inside right workspace
var _skill_xp_bar: ProgressBar
var _skill_xp_lbl: Label
var _skill_lvl_lbl: Label
var _combat_log_vbox: VBoxContainer

# Toast & Modals
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_timer: float = 0.0
var _settings_modal: Control = null
var _offline_overlay: Control = null
var _header_dirty: bool = false
var _view_dirty: bool = false
var _last_grid_cols: int = 2


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	GameState.is_in_game_world = true
	MusicManager.refresh_music()

	if GameState.in_dungeon:
		_current_view = "dungeons"
	elif GameState.in_combat:
		_current_view = "combat"
		_selected_zone_id = GameState.combat_zone_id
	elif not GameState.active_skill_id.is_empty():
		_current_view = GameState.active_skill_id
	else:
		_current_view = "forestry"

	_build_layout()
	_connect_signals()
	_switch_view(_current_view)
	_refresh_header_and_ribbon()
	_update_fullscreen_btn()
	_update_column_widths()

	if not GameState.pending_offline_report.is_empty():
		call_deferred("_show_offline_modal")


func _exit_tree() -> void:
	GameState.is_in_game_world = false
	GameState.save_game()
	if GameState.state_changed.is_connected(_on_state_changed):
		GameState.state_changed.disconnect(_on_state_changed)
	if GameState.bank_changed.is_connected(_on_bank_changed):
		GameState.bank_changed.disconnect(_on_bank_changed)
	if GameState.equipment_changed.is_connected(_on_equipment_changed):
		GameState.equipment_changed.disconnect(_on_equipment_changed)
	if GameState.click_pulse.is_connected(_on_click_pulse):
		GameState.click_pulse.disconnect(_on_click_pulse)
	if GameState.combat_log_entry.is_connected(_on_combat_log_entry):
		GameState.combat_log_entry.disconnect(_on_combat_log_entry)
	if GameState.toast_requested.is_connected(_show_toast):
		GameState.toast_requested.disconnect(_show_toast)
	if GameState.display_changed.is_connected(_update_fullscreen_btn):
		GameState.display_changed.disconnect(_update_fullscreen_btn)


func _connect_signals() -> void:
	GameState.state_changed.connect(_on_state_changed)
	GameState.bank_changed.connect(_on_bank_changed)
	GameState.equipment_changed.connect(_on_equipment_changed)
	GameState.click_pulse.connect(_on_click_pulse)
	GameState.combat_log_entry.connect(_on_combat_log_entry)
	GameState.toast_requested.connect(_show_toast)
	GameState.display_changed.connect(_update_fullscreen_btn)
	resized.connect(_on_resized)


# ==============================================================================
# THE INFAMOUS [D] KEY & GLOBAL SHORTCUTS
# ==============================================================================

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if is_instance_valid(_offline_overlay):
				_offline_overlay.queue_free()
				_offline_overlay = null
				get_viewport().set_input_as_handled()
				return
			if not is_instance_valid(_settings_modal):
				_open_settings()
				get_viewport().set_input_as_handled()
				return

		# THE INFAMOUS [D] KEY — substitutes clicking anywhere in the chronicle!
		if (
			event.keycode == KEY_D
			and not event.ctrl_pressed
			and not event.alt_pressed
			and not event.meta_pressed
			and not is_instance_valid(_settings_modal)
			and not is_instance_valid(_offline_overlay)
		):
			GameState.trigger_active_click(true, false)
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_bg_time += delta
	if _overdrive_shader_pulse > 0.0:
		_overdrive_shader_pulse = maxf(0.0, _overdrive_shader_pulse - delta * 1.45)
	if _bg_mat != null:
		_bg_mat.set_shader_parameter("time_sec", _bg_time)
		_bg_mat.set_shader_parameter("overdrive_pulse", _overdrive_shader_pulse)

	if _d_key_flash > 0.0:
		_d_key_flash = maxf(0.0, _d_key_flash - delta * 5.0)
		_update_d_key_visual()

	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false

	_update_live_bars()

	if _header_dirty:
		_header_dirty = false
		_refresh_header_and_ribbon()

	if _view_dirty:
		_view_dirty = false
		var saved_scroll: int = _view_scroll.scroll_vertical
		_rebuild_current_view()
		_view_scroll.set_deferred("scroll_vertical", saved_scroll)


func _on_resized() -> void:
	_update_fullscreen_btn()
	_update_column_widths()
	var cols: int = _compute_grid_columns()
	if cols != _last_grid_cols:
		_last_grid_cols = cols
		_view_dirty = true


func _update_column_widths() -> void:
	if _left_col == null:
		return
	var w: float = size.x
	if w <= 10.0:
		return
	var left_w: float = clampf(w * 0.37, 355.0, 520.0)
	_left_col.custom_minimum_size = Vector2(left_w, 0.0)


func _compute_grid_columns() -> int:
	var left_w: float = clampf(size.x * 0.37, 355.0, 520.0)
	var avail: float = maxf(300.0, size.x - left_w - 52.0)
	if avail >= 960.0:
		return 3
	if avail >= 560.0:
		return 2
	return 1


# ==============================================================================
# MASTER TOP-RIBBON + SPLIT-STAGE LAYOUT
# ==============================================================================

func _build_layout() -> void:
	# GPU Obsidian Gothic Citadel Masonry & Torchlight Backdrop
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = UiTheme.BG_VOID
	_bg_mat = ShaderMaterial.new()
	_bg_mat.shader = BACKDROP_SHADER
	bg.material = _bg_mat
	add_child(bg)

	var root_v := VBoxContainer.new()
	root_v.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_v.add_theme_constant_override("separation", 0)
	add_child(root_v)

	_build_top_header(root_v)
	_build_top_nav_ribbon(root_v)

	var split_pad := MarginContainer.new()
	split_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split_pad.add_theme_constant_override("margin_left", 14)
	split_pad.add_theme_constant_override("margin_right", 14)
	split_pad.add_theme_constant_override("margin_top", 12)
	split_pad.add_theme_constant_override("margin_bottom", 12)
	root_v.add_child(split_pad)

	var split_h := HBoxContainer.new()
	split_h.add_theme_constant_override("separation", 14)
	split_pad.add_child(split_h)

	_build_left_knight_column(split_h)
	_build_right_workspace_column(split_h)
	_build_toast_overlay()


func _build_top_header(parent: VBoxContainer) -> void:
	var bar := PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, 52)
	bar.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.08, 0.06, 0.12, 0.94), UiTheme.BORDER_BRONZE, 0, 1, 0, 14, 5
	))
	parent.add_child(bar)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 9)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(h)

	var ico := TextureRect.new()
	ico.texture = ICON_TEX
	ico.custom_minimum_size = Vector2(36, 36)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(ico)

	h.add_child(UiTheme.make_label("D-ARK KNIGHT CHRONICLES 3", 15, UiTheme.ACCENT_GOLD, true))

	var gold_panel := PanelContainer.new()
	gold_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_CARD, UiTheme.BORDER_GOLD, 8, 1, 0, 10, 4
	))
	h.add_child(gold_panel)
	_gold_lbl = UiTheme.make_label("100 Coin", 13, UiTheme.ACCENT_GOLD, true)
	gold_panel.add_child(_gold_lbl)

	_crowns_lbl = UiTheme.make_label("👑 0", 12, Color("#DE6BFF"), true)
	_crowns_lbl.visible = false
	h.add_child(_crowns_lbl)

	_total_lv_lbl = UiTheme.make_label("Total Lv: 12", 12, UiTheme.TEXT_SOFT)
	h.add_child(_total_lv_lbl)

	_combat_lv_lbl = UiTheme.make_label("Knight: 1", 12, UiTheme.ACCENT_CRIMSON)
	h.add_child(_combat_lv_lbl)

	_activity_lbl = UiTheme.make_label("Campfire Idle", 12, UiTheme.ACCENT_CYAN)
	h.add_child(_activity_lbl)

	_potion_lbl = UiTheme.make_label("", 12, UiTheme.ACCENT_PURPLE)
	_potion_lbl.visible = false
	h.add_child(_potion_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(spacer)

	var save_btn := Button.new()
	save_btn.text = "SAVE"
	UiTheme.style_button(save_btn, UiTheme.BORDER_EMERALD, 12, false, 7, 9, 4)
	save_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.save_game()
		_show_toast("Chronicle Saved!", UiTheme.ACCENT_EMERALD)
	)
	h.add_child(save_btn)

	_fullscreen_btn = Button.new()
	_fullscreen_btn.text = "FULLSCREEN"
	_fullscreen_btn.tooltip_text = "Toggle Fullscreen (F11 / Alt+Enter)"
	UiTheme.style_button(_fullscreen_btn, UiTheme.BORDER_SLATE, 12, false, 7, 9, 4)
	_fullscreen_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.toggle_fullscreen()
	)
	h.add_child(_fullscreen_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS"
	UiTheme.style_button(set_btn, UiTheme.BORDER_SLATE, 12, false, 7, 9, 4)
	set_btn.pressed.connect(_open_settings)
	h.add_child(set_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MENU"
	UiTheme.style_button(menu_btn, UiTheme.BORDER_SLATE, 12, false, 7, 9, 4)
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.save_game()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	h.add_child(menu_btn)


func _build_top_nav_ribbon(parent: VBoxContainer) -> void:
	var ribbon := PanelContainer.new()
	ribbon.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.10, 0.08, 0.16, 0.92), UiTheme.BORDER_SLATE, 0, 1, 0, 12, 6
	))
	parent.add_child(ribbon)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 5)
	ribbon.add_child(flow)

	_add_ribbon_btn(flow, "combat", "⚔ Battle", UiTheme.BORDER_CRIMSON)
	_add_ribbon_btn(flow, "dungeons", "🏰 Dungeons", Color("#FF9A4D"))
	_add_ribbon_btn(flow, "equipment", "🛡 Knight", UiTheme.BORDER_CYAN)
	_add_ribbon_btn(flow, "bank", "📦 Vault", UiTheme.BORDER_GOLD)
	_add_ribbon_btn(flow, "shop", "⚖ Market", UiTheme.BORDER_PURPLE)
	_add_ribbon_btn(flow, "companions", "🐾 Pets", UiTheme.BORDER_EMERALD)
	_add_ribbon_btn(flow, "chronicle", "👑 Chronicle", Color("#DE6BFF"))

	var sep := VSeparator.new()
	sep.custom_minimum_size = Vector2(8, 24)
	flow.add_child(sep)

	for sid in GameData.SKILL_ORDER:
		var s: Dictionary = GameData.get_skill(sid)
		_add_ribbon_btn(flow, sid, String(s["name"]), s["color"])


func _add_ribbon_btn(parent: Container, view_id: String, txt: String, accent: Color) -> void:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(0, 29)
	UiTheme.style_button(btn, accent, 12, false, 7, 9, 4)
	btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_switch_view(view_id)
	)
	parent.add_child(btn)
	_nav_buttons[view_id] = btn


func _build_left_knight_column(parent: HBoxContainer) -> void:
	_left_col = VBoxContainer.new()
	_left_col.custom_minimum_size = Vector2(410, 0)
	_left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left_col.add_theme_constant_override("separation", 9)
	parent.add_child(_left_col)

	# 1. Persistent Animated Knight & Skill Stage
	_stage_canvas = STAGE_CANVAS_SCRIPT.new() as StageCanvas
	_stage_canvas.custom_minimum_size = Vector2(340, 232)
	_stage_canvas.view_mode = "auto"
	_stage_canvas.stage_clicked.connect(func() -> void:
		GameState.trigger_active_click(false, false)
	)
	_left_col.add_child(_stage_canvas)

	# 2. Live Activity & Quick Ration Strip
	var act_panel := PanelContainer.new()
	act_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.10, 0.08, 0.16, 0.90), UiTheme.BORDER_SLATE, 10, 1, 0, 12, 8
	))
	_left_col.add_child(act_panel)

	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 6)
	act_panel.add_child(av)

	_live_cycle_lbl = UiTheme.make_label("Idle at Citadel Campfire", 12, UiTheme.TEXT_SOFT)
	_live_cycle_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	av.add_child(_live_cycle_lbl)

	_live_cycle_bar = ProgressBar.new()
	_live_cycle_bar.min_value = 0.0
	_live_cycle_bar.max_value = 1.0
	_live_cycle_bar.value = 0.0
	_live_cycle_bar.show_percentage = false
	_live_cycle_bar.custom_minimum_size = Vector2(0, 11)
	UiTheme.style_progress_bar(_live_cycle_bar, UiTheme.ACCENT_CYAN, 5)
	av.add_child(_live_cycle_bar)

	var q_row := HBoxContainer.new()
	q_row.add_theme_constant_override("separation", 6)
	av.add_child(q_row)

	_quick_ration_btn = Button.new()
	_quick_ration_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quick_ration_btn.pressed.connect(func() -> void:
		if not GameState.eat_equipped_food(false):
			SfxPlayer.play_error()
	)
	q_row.add_child(_quick_ration_btn)

	_quick_stop_btn = Button.new()
	_quick_stop_btn.text = "STOP"
	UiTheme.style_button(_quick_stop_btn, UiTheme.ACCENT_CRIMSON, 12, false, 7, 10, 5)
	_quick_stop_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		if GameState.in_combat:
			GameState.stop_combat()
		else:
			GameState.stop_skill()
	)
	q_row.add_child(_quick_stop_btn)

	# 3. THE INFAMOUS [D] KEYSTRIKE CONSOLE + LIVE ANALYTICS
	var console := PanelContainer.new()
	console.size_flags_vertical = Control.SIZE_EXPAND_FILL
	console.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.10, 0.08, 0.16, 0.92), UiTheme.BORDER_BRONZE, 12, 2, 10, 14, 11
	))
	_left_col.add_child(console)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 7)
	console.add_child(cv)

	var chdr := HBoxContainer.new()
	cv.add_child(chdr)
	var ct := UiTheme.make_label("D-ARK KEYSTRIKE CONSOLE", 12, UiTheme.ACCENT_GOLD, true)
	ct.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chdr.add_child(ct)
	_d_cps_lbl = UiTheme.make_label("0.0 D/s", 12, UiTheme.ACCENT_CYAN)
	chdr.add_child(_d_cps_lbl)

	_d_key_btn = Button.new()
	_d_key_btn.text = "[ D ]   KEYSTRIKE"
	_d_key_btn.custom_minimum_size = Vector2(0, 60)
	_d_key_btn.clip_contents = true
	_d_key_btn.tooltip_text = "Click here OR mash the Infamous [D] Key to surge skills, strike foes & unleash D-Ark Overdrive!"
	UiTheme.style_button(_d_key_btn, UiTheme.BORDER_GOLD, 20, true, 12, 16, 10)
	_attach_shimmer(_d_key_btn, Color(0.55, 0.96, 1.0, 1.0), 0.28)
	_d_key_btn.pressed.connect(func() -> void:
		GameState.trigger_active_click(false, false)
	)
	cv.add_child(_d_key_btn)

	var chain_row := HBoxContainer.new()
	cv.add_child(chain_row)
	_d_chain_lbl = UiTheme.make_label("D-CHAIN: 0 (×1.00)", 13, UiTheme.ACCENT_CYAN, true)
	_d_chain_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chain_row.add_child(_d_chain_lbl)

	_d_power_lbl = UiTheme.make_label("Surge +22%  •  OD 0%", 12, UiTheme.TEXT_SOFT)
	chain_row.add_child(_d_power_lbl)

	_d_overdrive_bar = ProgressBar.new()
	_d_overdrive_bar.min_value = 0.0
	_d_overdrive_bar.max_value = 100.0
	_d_overdrive_bar.value = 0.0
	_d_overdrive_bar.show_percentage = false
	_d_overdrive_bar.custom_minimum_size = Vector2(0, 13)
	UiTheme.style_progress_bar(_d_overdrive_bar, UiTheme.ACCENT_PURPLE, 6)
	cv.add_child(_d_overdrive_bar)

	# 4. Live Rolling Analytics & Active Companion Bar
	var ana_row := HBoxContainer.new()
	ana_row.add_theme_constant_override("separation", 8)
	cv.add_child(ana_row)
	_analytics_xp_lbl = UiTheme.make_label("XP/hr: 0", 11, UiTheme.ACCENT_EMERALD)
	_analytics_xp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ana_row.add_child(_analytics_xp_lbl)
	_analytics_dps_lbl = UiTheme.make_label("DPS: 0.0", 11, UiTheme.ACCENT_CRIMSON)
	ana_row.add_child(_analytics_dps_lbl)
	_analytics_pet_lbl = UiTheme.make_label("🐾 None", 11, UiTheme.TEXT_MUTED)
	ana_row.add_child(_analytics_pet_lbl)

	# 5. Knight Combat Disciplines Readout Grid
	cv.add_child(HSeparator.new())
	var disc_grid := GridContainer.new()
	disc_grid.columns = 2
	disc_grid.add_theme_constant_override("h_separation", 10)
	disc_grid.add_theme_constant_override("v_separation", 4)
	cv.add_child(disc_grid)

	for cid in GameData.COMBAT_SKILLS:
		var s: Dictionary = GameData.get_skill(cid)
		var lbl := UiTheme.make_label("%s: Lv 1" % String(s["name"]), 12, s["color"])
		disc_grid.add_child(lbl)
		_combat_stat_labels[cid] = lbl


func _build_right_workspace_column(parent: HBoxContainer) -> void:
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.08, 0.07, 0.13, 0.88), UiTheme.BORDER_SLATE, 12, 1, 0, 14, 12
	))
	parent.add_child(right_panel)

	_view_scroll = ScrollContainer.new()
	_view_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_view_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_panel.add_child(_view_scroll)

	_view_content = VBoxContainer.new()
	_view_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view_content.add_theme_constant_override("separation", 10)
	_view_scroll.add_child(_view_content)


func _build_toast_overlay() -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.anchor_left = 1.0
	_toast_panel.anchor_right = 1.0
	_toast_panel.anchor_top = 1.0
	_toast_panel.anchor_bottom = 1.0
	_toast_panel.offset_left = -430.0
	_toast_panel.offset_right = -18.0
	_toast_panel.offset_top = -64.0
	_toast_panel.offset_bottom = -16.0
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.11, 0.09, 0.16, 0.96), UiTheme.BORDER_GOLD, 10, 2, 10, 14, 8
	))
	add_child(_toast_panel)
	_toast_lbl = UiTheme.make_label("", 13, UiTheme.ACCENT_GOLD, true)
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_panel.add_child(_toast_lbl)


func _attach_shimmer(target: Control, sheen: Color, intensity: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SHIMMER_SHADER
	mat.set_shader_parameter("sheen_color", sheen)
	mat.set_shader_parameter("speed", 0.52)
	mat.set_shader_parameter("intensity", intensity)
	var ov := ColorRect.new()
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.color = Color.WHITE
	ov.material = mat
	target.add_child(ov)


func _make_item_icon(item_id: String, sz: float = 34.0) -> ItemIcon:
	var ic: ItemIcon = ITEM_ICON_SCRIPT.new() as ItemIcon
	ic.setup(item_id, sz)
	return ic


# ==============================================================================
# VIEW SWITCHING & WORKSPACE BUILDERS
# ==============================================================================

func _switch_view(view_id: String) -> void:
	_current_view = view_id
	_ascend_confirm_pending = false
	_refresh_header_and_ribbon()
	_rebuild_current_view()


func _clear_view_content() -> void:
	_skill_xp_bar = null
	_skill_xp_lbl = null
	_skill_lvl_lbl = null
	_combat_log_vbox = null
	for c in _view_content.get_children():
		c.queue_free()


func _sync_stage_canvas() -> void:
	if _stage_canvas == null:
		return
	_stage_canvas.preview_zone_id = _selected_zone_id
	var z: Dictionary = GameData.get_zone(_selected_zone_id)
	if not z.is_empty():
		var mons: Array = z["monsters"]
		if not mons.is_empty():
			_stage_canvas.preview_monster_id = String(mons[0]["id"])
	if GameState.in_combat:
		_stage_canvas.view_mode = "combat"
	elif not GameState.active_skill_id.is_empty():
		_stage_canvas.view_mode = GameState.active_skill_id
	elif _current_view in ["combat", "dungeons"]:
		_stage_canvas.view_mode = "combat"
	elif GameData.SKILLS.has(_current_view):
		_stage_canvas.view_mode = _current_view
	else:
		_stage_canvas.view_mode = "auto"


func _rebuild_current_view() -> void:
	_clear_view_content()
	_sync_stage_canvas()
	_last_grid_cols = _compute_grid_columns()

	match _current_view:
		"combat":
			_build_combat_view()
		"dungeons":
			_build_dungeons_view()
		"equipment":
			_build_equipment_view()
		"bank":
			_build_bank_view()
		"shop":
			_build_shop_view()
		"companions":
			_build_companions_view()
		"chronicle":
			_build_chronicle_view()
		_:
			_build_skill_view(_current_view)

	_update_live_bars()


# --- SKILL WORKSPACE ---

func _build_skill_view(skill_id: String) -> void:
	var skill: Dictionary = GameData.get_skill(skill_id)
	if skill.is_empty():
		return
	var accent: Color = skill["color"]

	var hdr_panel := PanelContainer.new()
	hdr_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_PANEL, accent.darkened(0.25), 10, 1, 0, 14, 10
	))
	_view_content.add_child(hdr_panel)

	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 6)
	hdr_panel.add_child(hv)

	var top_row := HBoxContainer.new()
	hv.add_child(top_row)

	var prog: Dictionary = GameData.xp_progress_in_level(GameState.get_skill_xp(skill_id))
	_skill_lvl_lbl = UiTheme.make_label("%s  —  Level %d / 100" % [String(skill["name"]), int(prog["level"])], 18, accent, true)
	_skill_lvl_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_skill_lvl_lbl)

	_skill_xp_lbl = UiTheme.make_label(
		"XP: %s / %s" % [GameData.format_number(float(prog["current"])), GameData.format_number(float(prog["needed"]))],
		13, UiTheme.TEXT_SOFT
	)
	top_row.add_child(_skill_xp_lbl)

	var desc_l := UiTheme.make_label(String(skill["desc"]), 12, UiTheme.TEXT_MUTED)
	desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hv.add_child(desc_l)

	_skill_xp_bar = ProgressBar.new()
	_skill_xp_bar.min_value = 0.0
	_skill_xp_bar.max_value = 1.0
	_skill_xp_bar.value = float(prog["ratio"])
	_skill_xp_bar.show_percentage = false
	_skill_xp_bar.custom_minimum_size = Vector2(0, 10)
	UiTheme.style_progress_bar(_skill_xp_bar, accent, 5)
	hv.add_child(_skill_xp_bar)

	var grid := GridContainer.new()
	grid.columns = _compute_grid_columns()
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view_content.add_child(grid)

	var actions: Array = GameData.SKILL_ACTIONS.get(skill_id, [])
	var cur_lvl: int = GameState.get_skill_level(skill_id)
	for act in actions:
		grid.add_child(_make_action_card(skill_id, act, cur_lvl))


func _make_action_card(skill_id: String, act: Dictionary, skill_lvl: int) -> PanelContainer:
	var aid: String = String(act["id"])
	var req_lvl: int = int(act["level"])
	var unlocked: bool = skill_lvl >= req_lvl
	var is_active: bool = (GameState.active_skill_id == skill_id and GameState.active_action_id == aid)
	var has_mats: bool = GameState.has_inputs_for_action(act)
	var accent: Color = act.get("accent", UiTheme.BORDER_SLATE)
	var out_id: String = String(act["output"])

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var border: Color = UiTheme.ACCENT_GOLD if is_active else (accent.darkened(0.2) if unlocked else Color("#282138"))
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_CARD_ALT if is_active else UiTheme.BG_CARD,
		border, 10, 2 if is_active else 1, 0, 11, 9
	))

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	card.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	v.add_child(hdr)

	hdr.add_child(_make_item_icon(out_id, 34.0))

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 1)
	hdr.add_child(title_col)

	var name_row := HBoxContainer.new()
	title_col.add_child(name_row)
	var name_l := UiTheme.make_label(String(act["name"]), 13, accent if unlocked else UiTheme.TEXT_MUTED, unlocked)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_row.add_child(name_l)
	name_row.add_child(UiTheme.make_label("Lv %d" % req_lvl, 11, UiTheme.ACCENT_EMERALD if unlocked else UiTheme.ACCENT_CRIMSON))

	var dur: float = GameState.get_action_duration(skill_id, act)
	var rank_roman: String = GameData.proficiency_label(GameState.get_proficiency_rank(aid))
	var owned: int = GameState.get_item_count(out_id)
	var meta_l := UiTheme.make_label(
		"+%d XP  •  %.1fs  •  Rank %s  •  Vault: %s" % [int(act["xp"]), dur, rank_roman, GameData.format_number(owned)],
		11, UiTheme.TEXT_SOFT
	)
	meta_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_col.add_child(meta_l)

	var out_def: Dictionary = GameData.get_item(out_id)
	var out_stats: String = _describe_item_stats(out_def)
	if not out_stats.is_empty():
		var os_l := UiTheme.make_label(out_stats, 11, UiTheme.ACCENT_CYAN)
		os_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(os_l)

	if act.has("inputs"):
		var parts: Array[String] = []
		var inputs: Dictionary = act["inputs"]
		for iid in inputs.keys():
			var need: int = int(inputs[iid])
			var have: int = GameState.get_item_count(String(iid))
			var iname: String = String(GameData.get_item(String(iid)).get("name", iid))
			parts.append("%s (%d/%d)" % [iname, have, need])
		var req_l := UiTheme.make_label("Needs: " + ", ".join(parts), 11, UiTheme.ACCENT_EMERALD if has_mats else UiTheme.ACCENT_CRIMSON)
		req_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(req_l)

	var btn := Button.new()
	if not unlocked:
		btn.text = "LOCKED (Lv %d)" % req_lvl
		btn.disabled = true
		UiTheme.style_button(btn, UiTheme.BORDER_SLATE, 12, false, 7, 10, 5)
	elif is_active:
		btn.text = "ACTIVE — STOP"
		UiTheme.style_button(btn, UiTheme.BORDER_GOLD, 12, true, 7, 10, 5)
	elif not has_mats:
		btn.text = "NEED MATERIALS"
		btn.disabled = true
		UiTheme.style_button(btn, UiTheme.BORDER_SLATE, 12, false, 7, 10, 5)
	else:
		btn.text = String(GameData.SKILLS[skill_id]["verb"]).to_upper()
		UiTheme.style_button(btn, accent, 12, true, 7, 10, 5)

	btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.start_skill(skill_id, aid)
	)
	v.add_child(btn)
	return card


# --- BATTLE REALMS WORKSPACE ---

func _build_combat_view() -> void:
	var hdr := UiTheme.make_label("BATTLE REALMS & KNIGHT STANCE", 18, UiTheme.ACCENT_GOLD, true)
	_view_content.add_child(hdr)

	var stance_panel := PanelContainer.new()
	stance_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_PANEL, UiTheme.BORDER_SLATE, 10, 1, 0, 12, 8
	))
	_view_content.add_child(stance_panel)

	var sh := HFlowContainer.new()
	sh.add_theme_constant_override("h_separation", 8)
	sh.add_theme_constant_override("v_separation", 6)
	stance_panel.add_child(sh)
	sh.add_child(UiTheme.make_label("Knight Stance:", 12, UiTheme.TEXT_MUTED))

	for pair in [["focused", "Focused (PRC)"], ["fierce", "Fierce (MGT)"], ["guarded", "Guarded (FTD)"], ["knightly", "Knightly (All)"]]:
		var st_id: String = String(pair[0])
		var b := Button.new()
		b.text = String(pair[1])
		UiTheme.style_button(b, UiTheme.BORDER_CYAN, 12, GameState.combat_style == st_id, 6, 9, 4)
		b.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			GameState.set_combat_style(st_id)
		)
		sh.add_child(b)

	var stat_lbl := UiTheme.make_label(
		"Max Hit: %d  •  [D] Keystrike: %d  •  Accuracy: %d  •  Evasion: %d  •  Mitigation: %d%%  •  Auto-Ration: Tier %d" % [
			GameState.get_player_max_hit(),
			GameState.get_click_combat_damage(),
			GameState.get_player_accuracy(),
			GameState.get_player_evasion(),
			int(round(GameState.get_player_dr() * 100.0)),
			GameState.get_upgrade_level("auto_ration"),
		],
		12, UiTheme.ACCENT_CYAN
	)
	stat_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_view_content.add_child(stat_lbl)

	var zone_flow := HFlowContainer.new()
	zone_flow.add_theme_constant_override("h_separation", 6)
	zone_flow.add_theme_constant_override("v_separation", 6)
	_view_content.add_child(zone_flow)

	for z in GameData.COMBAT_ZONES:
		var zid: String = String(z["id"])
		var zb := Button.new()
		zb.text = "%s (%s)" % [String(z["name"]), String(z["tier"])]
		UiTheme.style_button(zb, UiTheme.BORDER_GOLD, 12, _selected_zone_id == zid, 7, 10, 5)
		zb.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_selected_zone_id = zid
			_rebuild_current_view()
		)
		zone_flow.add_child(zb)

	var zone: Dictionary = GameData.get_zone(_selected_zone_id)
	var m_grid := GridContainer.new()
	m_grid.columns = _compute_grid_columns()
	m_grid.add_theme_constant_override("h_separation", 10)
	m_grid.add_theme_constant_override("v_separation", 10)
	m_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view_content.add_child(m_grid)

	if not zone.is_empty():
		for mon in zone["monsters"]:
			m_grid.add_child(_make_monster_card(_selected_zone_id, mon))

	_append_battle_log_panel()


func _append_battle_log_panel() -> void:
	var log_panel := PanelContainer.new()
	log_panel.custom_minimum_size = Vector2(0, 124)
	log_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_PANEL, UiTheme.BORDER_SLATE, 10, 1, 0, 12, 8
	))
	_view_content.add_child(log_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 4)
	log_panel.add_child(lv)
	lv.add_child(UiTheme.make_label("CHRONICLE BATTLE LOG", 11, UiTheme.ACCENT_GOLD, true))

	_combat_log_vbox = VBoxContainer.new()
	_combat_log_vbox.add_theme_constant_override("separation", 2)
	lv.add_child(_combat_log_vbox)

	var start_i: int = maxi(0, GameState.combat_log.size() - 6)
	for i in range(start_i, GameState.combat_log.size()):
		var entry: Dictionary = GameState.combat_log[i]
		_combat_log_vbox.add_child(UiTheme.make_label(String(entry["text"]), 12, entry["color"]))


func _make_monster_card(zone_id: String, mon: Dictionary) -> PanelContainer:
	var mid: String = String(mon["id"])
	var fighting_this: bool = (GameState.in_combat and not GameState.in_dungeon and GameState.combat_monster_id == mid)
	var col: Color = mon.get("col", UiTheme.BORDER_CRIMSON)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_CARD_ALT if fighting_this else UiTheme.BG_CARD,
		UiTheme.ACCENT_GOLD if fighting_this else col.darkened(0.25),
		10, 2 if fighting_this else 1, 0, 12, 10
	))

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	card.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)
	var nl := UiTheme.make_label(String(mon["name"]), 14, col.lightened(0.15), true)
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(nl)
	hdr.add_child(UiTheme.make_label("Threat %d" % int(mon["cb"]), 12, UiTheme.ACCENT_GOLD))

	var st := UiTheme.make_label(
		"HP: %d  •  Max Hit: %d  •  XP: %d  •  Coin: %d–%d" % [
			int(mon["hp"]), int(mon["max_hit"]), int(mon["xp"]), int(mon["gold_min"]), int(mon["gold_max"])
		],
		11, UiTheme.TEXT_SOFT
	)
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(st)

	var drop_names: Array[String] = []
	for d in mon["drops"]:
		var item: Dictionary = GameData.get_item(String(d["item"]))
		drop_names.append(String(item.get("name", d["item"])))
	var dl := UiTheme.make_label("Spoils: " + ", ".join(drop_names), 11, UiTheme.TEXT_MUTED)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(dl)

	var btn := Button.new()
	btn.text = "ENGAGED (DISENGAGE)" if fighting_this else "ENGAGE FOE"
	UiTheme.style_button(btn, UiTheme.ACCENT_CRIMSON if fighting_this else UiTheme.BORDER_GOLD, 12, true, 7, 10, 5)
	btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		if fighting_this:
			GameState.stop_combat()
		else:
			GameState.start_combat(zone_id, mid)
	)
	v.add_child(btn)
	return card


# --- MULTI-WAVE GAUNTLET DUNGEONS WORKSPACE ---

func _build_dungeons_view() -> void:
	var hdr_row := HBoxContainer.new()
	_view_content.add_child(hdr_row)
	var title := UiTheme.make_label("GAUNTLET DUNGEONS & BOSS RELIQUARIES", 18, Color("#FF9A4D"), true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(title)
	hdr_row.add_child(UiTheme.make_label("Cleared: %d  •  Chests Opened: %d" % [GameState.dungeons_cleared, GameState.chests_opened], 12, UiTheme.ACCENT_GOLD))

	var sub := UiTheme.make_label(
		"Fight through consecutive monster waves and vanquish the Dungeon Boss for guaranteed Treasure Chests containing exclusive Legendary Relics!",
		12, UiTheme.TEXT_SOFT
	)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_view_content.add_child(sub)

	if GameState.in_dungeon:
		var live_card := PanelContainer.new()
		live_card.add_theme_stylebox_override("panel", UiTheme.make_panel(
			Color(0.20, 0.11, 0.18, 0.94), UiTheme.ACCENT_GOLD, 10, 2, 8, 14, 10
		))
		_view_content.add_child(live_card)
		var lh := HBoxContainer.new()
		lh.add_theme_constant_override("separation", 10)
		live_card.add_child(lh)
		var mon: Dictionary = GameState.get_active_monster_def()
		var lbl := UiTheme.make_label(
			"🔥 ACTIVE GAUNTLET: %s  —  Battling %s (%d / %d HP)" % [
				GameState.get_dungeon_wave_label(),
				String(mon.get("name", "Foe")),
				GameState.monster_hp,
				GameState.monster_max_hp,
			],
			13, UiTheme.ACCENT_GOLD, true
		)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lh.add_child(lbl)

		var flee_b := Button.new()
		flee_b.text = "RETREAT"
		UiTheme.style_button(flee_b, UiTheme.ACCENT_CRIMSON, 12, true, 7, 12, 5)
		flee_b.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			GameState.stop_combat()
		)
		lh.add_child(flee_b)

	var grid := GridContainer.new()
	grid.columns = mini(2, _compute_grid_columns())
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view_content.add_child(grid)

	for dung in GameData.DUNGEONS:
		grid.add_child(_make_dungeon_card(dung))

	_append_battle_log_panel()


func _make_dungeon_card(dung: Dictionary) -> PanelContainer:
	var did: String = String(dung["id"])
	var active_here: bool = (GameState.in_combat and GameState.in_dungeon and GameState.active_dungeon_id == did)
	var acc: Color = dung.get("accent", UiTheme.BORDER_GOLD)
	var waves: Array = dung["waves"]
	var boss: Dictionary = dung["boss"]
	var chest_id: String = String(dung["chest_item"])
	var chest_def: Dictionary = GameData.get_item(chest_id)
	var chests_owned: int = GameState.get_item_count(chest_id)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_CARD_ALT if active_here else UiTheme.BG_CARD,
		UiTheme.ACCENT_GOLD if active_here else acc.darkened(0.22),
		12, 2 if active_here else 1, 6 if active_here else 0, 14, 11
	))

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)
	var nl := UiTheme.make_label(String(dung["name"]), 15, acc, true)
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(nl)
	hdr.add_child(UiTheme.make_label(String(dung["tier"]), 12, UiTheme.ACCENT_GOLD, true))

	var boss_l := UiTheme.make_label(
		"%d Waves + Boss: %s (HP %s  •  Max Hit %d  •  +%s XP)" % [
			waves.size(),
			String(boss["name"]),
			GameData.format_number(int(boss["hp"])),
			int(boss["max_hit"]),
			GameData.format_number(int(boss["xp"])),
		],
		12, UiTheme.TEXT_SOFT
	)
	boss_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(boss_l)

	# Guaranteed Treasure Chest Preview Row with Vector ItemIcon
	var rew_h := HBoxContainer.new()
	rew_h.add_theme_constant_override("separation", 8)
	v.add_child(rew_h)
	rew_h.add_child(_make_item_icon(chest_id, 34.0))

	var rew_v := VBoxContainer.new()
	rew_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rew_v.add_theme_constant_override("separation", 1)
	rew_h.add_child(rew_v)
	rew_v.add_child(UiTheme.make_label("Guaranteed: %s (Vault: %d)" % [String(chest_def.get("name", chest_id)), chests_owned], 12, UiTheme.ACCENT_GOLD, true))
	var desc_c := UiTheme.make_label(String(chest_def.get("desc", "")), 11, UiTheme.TEXT_MUTED)
	desc_c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rew_v.add_child(desc_c)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 6)
	v.add_child(btn_row)

	var enter_btn := Button.new()
	enter_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enter_btn.text = "IN GAUNTLET — RETREAT" if active_here else "ENTER DUNGEON GAUNTLET"
	UiTheme.style_button(enter_btn, UiTheme.ACCENT_CRIMSON if active_here else acc, 12, true, 7, 10, 6)
	enter_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		if active_here:
			GameState.stop_combat()
		else:
			GameState.start_dungeon(did)
	)
	btn_row.add_child(enter_btn)

	if chests_owned > 0:
		var open_btn := Button.new()
		open_btn.text = "OPEN CHEST (%d)" % chests_owned
		UiTheme.style_button(open_btn, UiTheme.BORDER_EMERALD, 12, true, 7, 10, 6)
		open_btn.pressed.connect(func() -> void:
			GameState.open_chest(chest_id)
		)
		btn_row.add_child(open_btn)

	return card


# --- KNIGHT GEAR & STATS WORKSPACE ---

func _build_equipment_view() -> void:
	_view_content.add_child(UiTheme.make_label("D-ARK KNIGHT ARMORY & [D] GLYPH MATRIX", 18, UiTheme.ACCENT_GOLD, true))

	var st_panel := PanelContainer.new()
	st_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_PANEL, UiTheme.BORDER_CYAN, 10, 1, 0, 14, 10
	))
	_view_content.add_child(st_panel)
	var eq_s: Dictionary = GameState.get_equipment_stats()
	var st_txt: String = (
		"Health: %d / %d  •  Max Hit: %d  •  Swing: %.2fs  •  Accuracy: %d  •  Evasion: %d  •  Mitigation: %d%%\n"
		+ "[D] Keystrike: %d dmg  •  Skill Surge: +%d%%  •  Max D-Chain: +%d%%  •  Gear [D] Bonus: +%d  •  Global XP: +%d%%"
	) % [
		GameState.player_hp, GameState.get_max_hp(),
		GameState.get_player_max_hit(),
		GameState.get_player_attack_interval(),
		GameState.get_player_accuracy(),
		GameState.get_player_evasion(),
		int(round(GameState.get_player_dr() * 100.0)),
		GameState.get_click_combat_damage(),
		int(round(GameState.get_click_skill_surge_fraction() * 100.0)),
		int(round(GameState.get_d_chain_max_bonus() * 100.0)),
		int(eq_s["click_bonus"]),
		int(round((GameState.get_global_xp_multiplier() - 1.0) * 100.0)),
	]
	var st_l := UiTheme.make_label(st_txt, 13, UiTheme.TEXT_IVORY)
	st_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	st_panel.add_child(st_l)

	var grid := GridContainer.new()
	grid.columns = _compute_grid_columns()
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view_content.add_child(grid)

	for slot in GameData.EQUIP_SLOTS:
		var iid: String = String(GameState.equipment.get(slot, ""))
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var item: Dictionary = GameData.get_item(iid) if not iid.is_empty() else {}
		var col: Color = item.get("color", UiTheme.BORDER_SLATE)
		card.add_theme_stylebox_override("panel", UiTheme.make_panel(
			UiTheme.BG_CARD, col if not item.is_empty() else UiTheme.BORDER_SLATE, 10, 1, 0, 12, 10
		))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 5)
		card.add_child(v)

		var slot_label: String = "[D] KEYCAP GLYPH" if slot == "glyph" else slot.to_upper()
		v.add_child(UiTheme.make_label(slot_label, 11, UiTheme.ACCENT_CYAN if slot == "glyph" else UiTheme.TEXT_MUTED, true))

		if item.is_empty():
			v.add_child(UiTheme.make_label("Empty Slot", 14, UiTheme.TEXT_MUTED))
			var hint: String = "Enchant [D] Glyphs in the Enchanting tab!" if slot == "glyph" else "Forge, Artifice, or loot gear in Realms & Dungeons."
			var hl := UiTheme.make_label(hint, 11, UiTheme.TEXT_MUTED)
			hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(hl)
		else:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			v.add_child(row)
			row.add_child(_make_item_icon(iid, 38.0))
			var iv := VBoxContainer.new()
			iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(iv)
			iv.add_child(UiTheme.make_label(String(item["name"]), 13, col, true))
			var sl := UiTheme.make_label(_describe_item_stats(item), 11, UiTheme.TEXT_SOFT)
			sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			iv.add_child(sl)

			var un_btn := Button.new()
			un_btn.text = "UNEQUIP"
			UiTheme.style_button(un_btn, UiTheme.BORDER_SLATE, 11, false, 6, 8, 4)
			un_btn.pressed.connect(func() -> void: GameState.unequip_slot(slot))
			v.add_child(un_btn)
		grid.add_child(card)

	_view_content.add_child(UiTheme.make_label("READY IN VAULT (GEAR, GLYPHS, CHESTS, RATIONS & TONICS)", 13, UiTheme.ACCENT_EMERALD, true))
	var eq_grid := GridContainer.new()
	eq_grid.columns = _compute_grid_columns()
	eq_grid.add_theme_constant_override("h_separation", 8)
	eq_grid.add_theme_constant_override("v_separation", 8)
	eq_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view_content.add_child(eq_grid)

	var found_any: bool = false
	for iid in GameState.bank.keys():
		var item: Dictionary = GameData.get_item(String(iid))
		var cat: String = String(item.get("cat", ""))
		if cat in ["equipment", "food", "potion", "chest"]:
			found_any = true
			eq_grid.add_child(_make_vault_item_card(String(iid), int(GameState.bank[iid])))
	if not found_any:
		_view_content.add_child(UiTheme.make_label("No gear, glyphs, rations, or tonics in Vault yet — try Provisioning, Forging, or Enchanting!", 13, UiTheme.TEXT_MUTED))


# --- KNIGHT'S VAULT WORKSPACE ---

func _build_bank_view() -> void:
	var total_val: int = 0
	for iid in GameState.bank.keys():
		var item: Dictionary = GameData.get_item(String(iid))
		total_val += int(item.get("value", 1)) * int(GameState.bank[iid])

	var hdr := HBoxContainer.new()
	_view_content.add_child(hdr)
	var title := UiTheme.make_label("KNIGHT'S VAULT (%d stacks)" % GameState.bank.size(), 18, UiTheme.ACCENT_GOLD, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)
	hdr.add_child(UiTheme.make_label("Value: %s Coin" % GameData.format_number(total_val), 13, UiTheme.ACCENT_GOLD))

	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 6)
	tabs.add_theme_constant_override("v_separation", 5)
	_view_content.add_child(tabs)
	for pair in [["all", "All"], ["chest", "Chests"], ["equipment", "Armory & Glyphs"], ["resource", "Materials"], ["food", "Rations"], ["potion", "Tonics"], ["loot", "Spoils"]]:
		var cat_id: String = String(pair[0])
		var b := Button.new()
		b.text = String(pair[1])
		UiTheme.style_button(b, UiTheme.BORDER_GOLD, 12, _bank_filter == cat_id, 6, 10, 4)
		b.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_bank_filter = cat_id
			_rebuild_current_view()
		)
		tabs.add_child(b)

	var grid := GridContainer.new()
	grid.columns = _compute_grid_columns()
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view_content.add_child(grid)

	var keys: Array = GameState.bank.keys()
	keys.sort()
	var shown: int = 0
	for k in keys:
		var iid: String = String(k)
		var qty: int = int(GameState.bank[k])
		var item: Dictionary = GameData.get_item(iid)
		if _bank_filter != "all" and String(item.get("cat", "")) != _bank_filter:
			continue
		shown += 1
		grid.add_child(_make_vault_item_card(iid, qty))

	if shown == 0:
		_view_content.add_child(UiTheme.make_label("No items in this Vault wing yet — gather resources, battle foes, or conquer Dungeons!", 13, UiTheme.TEXT_MUTED))


func _make_vault_item_card(iid: String, qty: int) -> PanelContainer:
	var item: Dictionary = GameData.get_item(iid)
	var col: Color = item.get("color", UiTheme.TEXT_IVORY)
	var cat: String = String(item.get("cat", "resource"))

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_CARD, UiTheme.ACCENT_GOLD if cat == "chest" else col.darkened(0.35), 9, 2 if cat == "chest" else 1, 0, 10, 8
	))

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	card.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	v.add_child(hdr)
	hdr.add_child(_make_item_icon(iid, 34.0))

	var head_v := VBoxContainer.new()
	head_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_v.add_theme_constant_override("separation", 1)
	hdr.add_child(head_v)

	var top_r := HBoxContainer.new()
	head_v.add_child(top_r)
	var nl := UiTheme.make_label(String(item.get("name", iid)), 13, col, true)
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top_r.add_child(nl)
	top_r.add_child(UiTheme.make_label("×%s" % GameData.format_number(qty), 13, UiTheme.TEXT_IVORY))

	var info_txt: String = _describe_item_stats(item)
	if info_txt.is_empty():
		info_txt = "Worth %d Coin" % int(item.get("value", 1))
	else:
		info_txt += "  •  %dc" % int(item.get("value", 1))
	var il := UiTheme.make_label(info_txt, 11, UiTheme.TEXT_SOFT)
	il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head_v.add_child(il)

	var act_h := HBoxContainer.new()
	act_h.add_theme_constant_override("separation", 5)
	v.add_child(act_h)

	if cat == "chest":
		var open_btn := Button.new()
		open_btn.text = "OPEN CHEST"
		open_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiTheme.style_button(open_btn, UiTheme.BORDER_GOLD, 11, true, 6, 6, 4)
		open_btn.pressed.connect(func() -> void: GameState.open_chest(iid))
		act_h.add_child(open_btn)
	elif cat in ["equipment", "food", "potion"]:
		var use_btn := Button.new()
		use_btn.text = "EQUIP" if cat == "equipment" else ("SLOT RATION" if cat == "food" else "QUAFF")
		use_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiTheme.style_button(use_btn, UiTheme.BORDER_EMERALD, 11, true, 6, 6, 4)
		use_btn.pressed.connect(func() -> void: GameState.equip_item(iid))
		act_h.add_child(use_btn)

	var sell1 := Button.new()
	sell1.text = "Sell 1"
	UiTheme.style_button(sell1, UiTheme.BORDER_GOLD, 11, false, 6, 7, 4)
	sell1.pressed.connect(func() -> void: GameState.sell_item(iid, 1))
	act_h.add_child(sell1)

	var sell_all := Button.new()
	sell_all.text = "Sell All"
	UiTheme.style_button(sell_all, UiTheme.BORDER_SLATE, 11, false, 6, 7, 4)
	sell_all.pressed.connect(func() -> void: GameState.sell_item(iid, qty))
	act_h.add_child(sell_all)

	return card


func _describe_item_stats(item: Dictionary) -> String:
	var parts: Array[String] = []
	if item.has("heal"):
		parts.append("Restores +%d HP" % int(item["heal"]))
	if int(item.get("atk", 0)) > 0:
		parts.append("+%d PRC" % int(item["atk"]))
	if int(item.get("str", 0)) > 0:
		parts.append("+%d MGT" % int(item["str"]))
	if int(item.get("def", 0)) > 0:
		parts.append("+%d FTD" % int(item["def"]))
	if float(item.get("dr", 0.0)) > 0.0:
		parts.append("+%d%% Mit" % int(round(float(item["dr"]) * 100.0)))
	if int(item.get("hp_bonus", 0)) > 0:
		parts.append("+%d HP" % int(item["hp_bonus"]))
	if int(item.get("click_bonus", 0)) > 0:
		parts.append("+%d [D]-Dmg" % int(item["click_bonus"]))
	if float(item.get("skill_speed", 0.0)) > 0.0:
		parts.append("+%d%% Speed" % int(round(float(item["skill_speed"]) * 100.0)))
	if float(item.get("crit_bonus", 0.0)) > 0.0:
		parts.append("+%d%% Crit" % int(round(float(item["crit_bonus"]) * 100.0)))
	if float(item.get("overdrive_mult", 0.0)) > 0.0:
		parts.append("+%d%% OD Rate" % int(round(float(item["overdrive_mult"]) * 100.0)))
	if float(item.get("od_heal", 0.0)) > 0.0:
		parts.append("OD Heals +%d%%" % int(round(float(item["od_heal"]) * 100.0)))
	if float(item.get("gold_mult", 0.0)) > 0.0:
		parts.append("+%d%% Coin" % int(round(float(item["gold_mult"]) * 100.0)))
	if parts.is_empty() and item.has("desc"):
		parts.append(String(item["desc"]))
	return ", ".join(parts)


# --- CITADEL MARKET WORKSPACE ---

func _build_shop_view() -> void:
	var hdr := HBoxContainer.new()
	_view_content.add_child(hdr)
	var title := UiTheme.make_label("CITADEL MARKET", 18, UiTheme.ACCENT_GOLD, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)
	hdr.add_child(UiTheme.make_label("Purse: %s Coin" % GameData.format_number(GameState.gold), 14, UiTheme.ACCENT_GOLD, true))

	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 6)
	_view_content.add_child(tabs)
	for pair in [["clicker", "Keystrike & [D] Key"], ["skills", "Guild Tools"], ["combat", "Knight & Auto-Ration"], ["all", "All Upgrades"]]:
		var cid: String = String(pair[0])
		var b := Button.new()
		b.text = String(pair[1])
		UiTheme.style_button(b, UiTheme.BORDER_PURPLE, 12, _shop_filter == cid, 6, 10, 5)
		b.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_shop_filter = cid
			_rebuild_current_view()
		)
		tabs.add_child(b)

	var grid := GridContainer.new()
	grid.columns = _compute_grid_columns()
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view_content.add_child(grid)

	for u in GameData.SHOP_UPGRADES:
		if _shop_filter != "all" and String(u["cat"]) != _shop_filter:
			continue
		grid.add_child(_make_shop_card(u))


func _make_shop_card(u: Dictionary) -> PanelContainer:
	var uid: String = String(u["id"])
	var cur: int = GameState.get_upgrade_level(uid)
	var max_lv: int = int(u["max_level"])
	var maxed: bool = cur >= max_lv
	var cost: int = GameData.get_upgrade_cost(uid, cur)
	var afford: bool = (not maxed) and (GameState.gold >= cost)
	var acc: Color = u["accent"]

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_CARD, UiTheme.ACCENT_EMERALD if afford else acc.darkened(0.35), 10, 2 if afford else 1, 0, 12, 10
	))

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)
	var nl := UiTheme.make_label(String(u["name"]), 14, acc, true)
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(nl)
	hdr.add_child(UiTheme.make_label("Rank %d / %d" % [cur, max_lv], 12, UiTheme.ACCENT_CYAN if maxed else UiTheme.TEXT_SOFT))

	var dl := UiTheme.make_label(String(u["desc"]), 12, UiTheme.TEXT_SOFT)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(dl)

	var btn := Button.new()
	if maxed:
		btn.text = "MAXED ★"
		btn.disabled = true
		UiTheme.style_button(btn, UiTheme.BORDER_CYAN, 12, false, 7, 10, 6)
	else:
		btn.text = "BUY — %s Coin" % GameData.format_number(cost)
		btn.disabled = not afford
		UiTheme.style_button(btn, UiTheme.BORDER_EMERALD if afford else UiTheme.BORDER_SLATE, 13, afford, 7, 10, 6)
	btn.pressed.connect(func() -> void: GameState.buy_upgrade(uid))
	v.add_child(btn)
	return card


# --- COLLECTIBLE COMPANIONS WORKSPACE ---

func _build_companions_view() -> void:
	var hdr := HBoxContainer.new()
	_view_content.add_child(hdr)
	var title := UiTheme.make_label("CITADEL MENAGERIE — COMPANIONS", 18, UiTheme.ACCENT_EMERALD, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)
	hdr.add_child(UiTheme.make_label("Befriended: %d / %d" % [GameState.unlocked_companions.size(), GameData.COMPANIONS.size()], 13, UiTheme.ACCENT_GOLD, true))

	var info := UiTheme.make_label(
		"Every Companion you discover grants its passive blessing permanently (and persists through D-Ark Ascensions!). Summon your favorite Companion to fly beside your Knight on the live Stage.",
		12, UiTheme.TEXT_SOFT
	)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_view_content.add_child(info)

	var grid := GridContainer.new()
	grid.columns = _compute_grid_columns()
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view_content.add_child(grid)

	for c in GameData.COMPANIONS:
		grid.add_child(_make_companion_card(c))


func _make_companion_card(c: Dictionary) -> PanelContainer:
	var cid: String = String(c["id"])
	var owned: bool = GameState.has_companion(cid)
	var is_active: bool = (GameState.active_companion_id == cid)
	var col: Color = c["col"]

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_CARD_ALT if is_active else UiTheme.BG_CARD,
		UiTheme.ACCENT_GOLD if is_active else (col.darkened(0.2) if owned else Color("#282138")),
		10, 2 if is_active else 1, 0, 12, 10
	))

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	v.add_child(hdr)

	var badge := ColorRect.new()
	badge.custom_minimum_size = Vector2(24, 24)
	badge.color = col if owned else Color("#2A2438")
	hdr.add_child(badge)

	var nl := UiTheme.make_label(String(c["name"]) if owned else "??? (Undiscovered)", 14, col if owned else UiTheme.TEXT_MUTED, owned)
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(nl)
	hdr.add_child(UiTheme.make_label("ACTIVE ★" if is_active else ("OWNED" if owned else "LOCKED"), 11, UiTheme.ACCENT_GOLD if is_active else (UiTheme.ACCENT_EMERALD if owned else UiTheme.TEXT_MUTED)))

	var bl := UiTheme.make_label(String(c["bonus_desc"]), 12, UiTheme.TEXT_IVORY if owned else UiTheme.TEXT_MUTED)
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(bl)

	var src_lbl := UiTheme.make_label(_companion_source_hint(String(c["source"])), 11, UiTheme.ACCENT_CYAN if not owned else UiTheme.TEXT_SOFT)
	src_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(src_lbl)

	var btn := Button.new()
	if not owned:
		btn.text = "DISCOVER IN-GAME"
		btn.disabled = true
		UiTheme.style_button(btn, UiTheme.BORDER_SLATE, 11, false, 6, 8, 5)
	elif is_active:
		btn.text = "FOLLOWING KNIGHT ON STAGE ★"
		btn.disabled = true
		UiTheme.style_button(btn, UiTheme.BORDER_GOLD, 11, true, 6, 8, 5)
	else:
		btn.text = "SUMMON ON STAGE"
		UiTheme.style_button(btn, col, 11, true, 6, 8, 5)
		btn.pressed.connect(func() -> void: GameState.equip_companion(cid))
	v.add_child(btn)
	return card


func _companion_source_hint(src: String) -> String:
	match src:
		"combat": return "Source: Vanquishing monsters in Battle Realms"
		"dungeon": return "Source: Clearing Gauntlet Dungeons & opening Chests"
		"clicker": return "Source: Unleashing D-Ark Overdrives via [D] Keystrikes"
		"artificing": return "Source: Training Artificing or Enchanting"
		_:
			var s: Dictionary = GameData.get_skill(src)
			return "Source: Training %s" % String(s.get("name", src.capitalize()))


# --- CHRONICLE ACHIEVEMENTS & D-ARK ASCENSION WORKSPACE ---

func _build_chronicle_view() -> void:
	# 1. D-ARK ASCENSION PRESTIGE PANEL
	var asc_panel := PanelContainer.new()
	asc_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.14, 0.08, 0.22, 0.94), Color("#DE6BFF"), 12, 2, 10, 16, 12
	))
	_view_content.add_child(asc_panel)

	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 8)
	asc_panel.add_child(av)

	var ahdr := HBoxContainer.new()
	av.add_child(ahdr)
	var atitle := UiTheme.make_label("👑 D-ARK ASCENSION & ASTRAL BLESSINGS", 17, Color("#DE6BFF"), true)
	atitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ahdr.add_child(atitle)
	ahdr.add_child(UiTheme.make_label("Ascensions: %d  •  Astral Crowns: %d 👑" % [GameState.ascension_count, GameState.astral_crowns], 13, UiTheme.ACCENT_GOLD, true))

	var pending_crowns: int = GameState.get_pending_ascension_crowns()
	var desc_txt: String = (
		"Ascend your D-Ark Knight to earn permanent Astral Crowns! Resets Skill Levels, Coin, Vault, Gear, and Citadel Market Upgrades — "
		+ "while PERMANENTLY keeping Astral Crowns, Ascension Blessings, Companions, Chronicle Achievements, and Lifetime Stats."
	)
	var adesc := UiTheme.make_label(desc_txt, 12, UiTheme.TEXT_SOFT)
	adesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	av.add_child(adesc)

	var asc_row := HBoxContainer.new()
	asc_row.add_theme_constant_override("separation", 10)
	av.add_child(asc_row)

	var status_txt: String = (
		"Ready to Ascend for +%d Astral Crowns!" % pending_crowns
		if pending_crowns > 0 else
		"Reach Total Skill Level %d (currently %d) OR clear 1 Dungeon to unlock Ascension." % [GameState.ASCENSION_MIN_TOTAL_LEVEL, GameState.get_total_level()]
	)
	var ast := UiTheme.make_label(status_txt, 13, UiTheme.ACCENT_CYAN if pending_crowns > 0 else UiTheme.TEXT_MUTED, pending_crowns > 0)
	ast.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	asc_row.add_child(ast)

	var asc_btn := Button.new()
	if pending_crowns <= 0:
		asc_btn.text = "LOCKED (Need Lv %d)" % GameState.ASCENSION_MIN_TOTAL_LEVEL
		asc_btn.disabled = true
		UiTheme.style_button(asc_btn, UiTheme.BORDER_SLATE, 12, false, 8, 12, 6)
	elif _ascend_confirm_pending:
		asc_btn.text = "CONFIRM ASCEND (+%d 👑)!" % pending_crowns
		UiTheme.style_button(asc_btn, UiTheme.ACCENT_CRIMSON, 13, true, 8, 14, 7)
	else:
		asc_btn.text = "ASCEND (+%d 👑)" % pending_crowns
		UiTheme.style_button(asc_btn, Color("#DE6BFF"), 13, true, 8, 14, 7)
	asc_btn.pressed.connect(func() -> void:
		if pending_crowns <= 0:
			return
		if not _ascend_confirm_pending:
			SfxPlayer.play_ui_click()
			_ascend_confirm_pending = true
			_show_toast("Click CONFIRM ASCEND again to prestige for +%d Astral Crowns!" % pending_crowns, Color("#DE6BFF"))
			_rebuild_current_view()
		else:
			_ascend_confirm_pending = false
			GameState.perform_ascension()
	)
	asc_row.add_child(asc_btn)

	# 6 Permanent Ascension Blessings Grid
	var b_grid := GridContainer.new()
	b_grid.columns = _compute_grid_columns()
	b_grid.add_theme_constant_override("h_separation", 10)
	b_grid.add_theme_constant_override("v_separation", 10)
	b_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	av.add_child(b_grid)

	for b in GameData.ASCENSION_BLESSINGS:
		b_grid.add_child(_make_blessing_card(b))

	# 2. CHRONICLE ACHIEVEMENTS (20 MILESTONES)
	var ach_hdr := HBoxContainer.new()
	_view_content.add_child(ach_hdr)
	var ach_title := UiTheme.make_label("🏅 CHRONICLE ACHIEVEMENTS (%d / %d)" % [GameState.unlocked_achievements.size(), GameData.ACHIEVEMENTS.size()], 17, UiTheme.ACCENT_GOLD, true)
	ach_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ach_hdr.add_child(ach_title)
	var global_pct: int = int(round((GameState.get_global_xp_multiplier() - 1.0) * 100.0))
	ach_hdr.add_child(UiTheme.make_label("Total Global XP Bonus: +%d%% (+2%% per Achievement)" % global_pct, 12, UiTheme.ACCENT_EMERALD, true))

	var a_grid := GridContainer.new()
	a_grid.columns = _compute_grid_columns()
	a_grid.add_theme_constant_override("h_separation", 9)
	a_grid.add_theme_constant_override("v_separation", 9)
	a_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view_content.add_child(a_grid)

	for a in GameData.ACHIEVEMENTS:
		a_grid.add_child(_make_achievement_card(a))


func _make_blessing_card(b: Dictionary) -> PanelContainer:
	var bid: String = String(b["id"])
	var cur: int = GameState.get_blessing_level(bid)
	var max_lv: int = int(b["max_level"])
	var maxed: bool = cur >= max_lv
	var cost: int = GameData.get_blessing_cost(bid, cur)
	var afford: bool = (not maxed) and (GameState.astral_crowns >= cost)
	var acc: Color = b["accent"]

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_CARD, UiTheme.ACCENT_GOLD if afford else acc.darkened(0.3), 10, 2 if afford else 1, 0, 11, 9
	))

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	card.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)
	var nl := UiTheme.make_label(String(b["name"]), 13, acc, true)
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(nl)
	hdr.add_child(UiTheme.make_label("Rank %d/%d" % [cur, max_lv], 11, UiTheme.ACCENT_CYAN if maxed else UiTheme.TEXT_SOFT))

	var dl := UiTheme.make_label(String(b["desc"]), 11, UiTheme.TEXT_SOFT)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(dl)

	var btn := Button.new()
	if maxed:
		btn.text = "ETERNAL MAX ★"
		btn.disabled = true
		UiTheme.style_button(btn, UiTheme.BORDER_CYAN, 11, false, 6, 8, 5)
	else:
		btn.text = "BLESS — %d 👑" % cost
		btn.disabled = not afford
		UiTheme.style_button(btn, UiTheme.BORDER_GOLD if afford else UiTheme.BORDER_SLATE, 12, afford, 6, 8, 5)
	btn.pressed.connect(func() -> void: GameState.buy_blessing(bid))
	v.add_child(btn)
	return card


func _make_achievement_card(a: Dictionary) -> PanelContainer:
	var aid: String = String(a["id"])
	var unlocked: bool = bool(GameState.unlocked_achievements.get(aid, false))
	var claimed: bool = bool(GameState.claimed_achievements.get(aid, false))
	var cur_val: int = GameState.get_achievement_stat_value(String(a["stat"]))
	var target: int = int(a["target"])
	var reward: int = int(a["reward_coin"])

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var border: Color = UiTheme.ACCENT_GOLD if (unlocked and not claimed) else (UiTheme.BORDER_EMERALD if claimed else Color("#282138"))
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_CARD_ALT if (unlocked and not claimed) else UiTheme.BG_CARD,
		border, 9, 2 if (unlocked and not claimed) else 1, 0, 11, 8
	))

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	card.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)
	var nl := UiTheme.make_label(String(a["name"]), 13, UiTheme.ACCENT_GOLD if unlocked else UiTheme.TEXT_IVORY, unlocked)
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(nl)
	hdr.add_child(UiTheme.make_label("+2% XP", 11, UiTheme.ACCENT_EMERALD if unlocked else UiTheme.TEXT_MUTED))

	var dl := UiTheme.make_label(String(a["desc"]), 11, UiTheme.TEXT_SOFT)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(dl)

	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = float(maxi(1, target))
	bar.value = float(mini(cur_val, target))
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 7)
	UiTheme.style_progress_bar(bar, UiTheme.ACCENT_GOLD if unlocked else UiTheme.ACCENT_CYAN, 3)
	v.add_child(bar)

	if unlocked and not claimed:
		var claim_btn := Button.new()
		claim_btn.text = "CLAIM +%s COIN" % GameData.format_number(reward)
		UiTheme.style_button(claim_btn, UiTheme.BORDER_GOLD, 11, true, 6, 8, 4)
		claim_btn.pressed.connect(func() -> void: GameState.claim_achievement(aid))
		v.add_child(claim_btn)
	elif claimed:
		v.add_child(UiTheme.make_label("CLAIMED ★ (+%s Coin)" % GameData.format_number(reward), 11, UiTheme.ACCENT_EMERALD))
	else:
		v.add_child(UiTheme.make_label("Progress: %s / %s  •  Reward: %s Coin" % [
			GameData.format_number(cur_val),
			GameData.format_number(target),
			GameData.format_number(reward),
		], 11, UiTheme.TEXT_MUTED))

	return card


# ==============================================================================
# LIVE UI SYNCHRONIZATION & FEEDBACK
# ==============================================================================

func _on_state_changed() -> void:
	_header_dirty = true
	_view_dirty = true


func _on_bank_changed() -> void:
	_header_dirty = true
	if _current_view in ["bank", "equipment", "combat", "dungeons", "provisioning", "forging", "brewcraft", "artificing", "enchanting"]:
		_view_dirty = true


func _on_equipment_changed() -> void:
	_header_dirty = true
	_view_dirty = true


func _on_click_pulse(payload: Dictionary) -> void:
	_d_key_flash = 1.0
	if bool(payload.get("is_overdrive", false)):
		_overdrive_shader_pulse = 1.0
	_update_d_key_visual()
	if String(payload.get("mode", "")) == "gold_tap":
		_header_dirty = true


func _on_combat_log_entry(text: String, col: Color) -> void:
	if _combat_log_vbox == null or not is_instance_valid(_combat_log_vbox):
		return
	_combat_log_vbox.add_child(UiTheme.make_label(text, 12, col))
	while _combat_log_vbox.get_child_count() > 6:
		_combat_log_vbox.get_child(0).queue_free()


func _refresh_header_and_ribbon() -> void:
	if _gold_lbl == null:
		return

	_gold_lbl.text = "%s Coin" % GameData.format_number(GameState.gold)
	if _crowns_lbl != null:
		_crowns_lbl.visible = (GameState.ascension_count > 0 or GameState.astral_crowns > 0)
		_crowns_lbl.text = "👑 %d" % GameState.astral_crowns

	_total_lv_lbl.text = "Total Lv: %d" % GameState.get_total_level()
	_combat_lv_lbl.text = "Knight: %d" % GameState.get_combat_level()

	if GameState.in_combat:
		var mon: Dictionary = GameState.get_active_monster_def()
		if GameState.in_dungeon:
			_activity_lbl.text = "🏰 %s" % GameState.get_dungeon_wave_label()
			_activity_lbl.add_theme_color_override("font_color", Color("#FF9A4D"))
		else:
			_activity_lbl.text = "⚔ vs %s" % String(mon.get("name", "Foe"))
			_activity_lbl.add_theme_color_override("font_color", UiTheme.ACCENT_CRIMSON)
	elif not GameState.active_skill_id.is_empty():
		var act: Dictionary = GameData.get_action(GameState.active_skill_id, GameState.active_action_id)
		_activity_lbl.text = "★ %s %s" % [String(GameData.SKILLS[GameState.active_skill_id]["verb"]), String(act.get("name", ""))]
		_activity_lbl.add_theme_color_override("font_color", GameData.SKILLS[GameState.active_skill_id]["color"])
	else:
		_activity_lbl.text = "Campfire Idle"
		_activity_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)

	if not GameState.active_potion_id.is_empty() and GameState.active_potion_charges > 0:
		var pot: Dictionary = GameData.get_item(GameState.active_potion_id)
		_potion_lbl.text = "🧪 %s (%d)" % [String(pot.get("name", "Tonic")), GameState.active_potion_charges]
		_potion_lbl.visible = true
	else:
		_potion_lbl.visible = false

	var has_chests: bool = _has_any_vault_chest()
	var unclaimed_ach: int = GameState.get_unclaimed_achievements_count()
	var asc_ready: bool = GameState.get_pending_ascension_crowns() > 0

	for vid in _nav_buttons.keys():
		var btn: Button = _nav_buttons[vid]
		var selected: bool = (_current_view == vid)
		if vid == "combat":
			btn.text = "⚔ Battle%s" % (" ●" if (GameState.in_combat and not GameState.in_dungeon) else "")
			UiTheme.style_button(btn, UiTheme.BORDER_CRIMSON, 12, selected, 7, 9, 4)
		elif vid == "dungeons":
			btn.text = "🏰 Dungeons%s" % (" ●" if GameState.in_dungeon else "")
			UiTheme.style_button(btn, Color("#FF9A4D"), 12, selected, 7, 9, 4)
		elif vid == "equipment":
			var eq_cnt: int = 0
			for s in GameData.EQUIP_SLOTS:
				if not String(GameState.equipment.get(s, "")).is_empty():
					eq_cnt += 1
			btn.text = "🛡 Knight (%d/%d)" % [eq_cnt, GameData.EQUIP_SLOTS.size()]
			UiTheme.style_button(btn, UiTheme.BORDER_CYAN, 12, selected, 7, 9, 4)
		elif vid == "bank":
			btn.text = "📦 Vault (%d)%s" % [GameState.bank.size(), " ★" if has_chests else ""]
			UiTheme.style_button(btn, UiTheme.BORDER_GOLD, 12, selected, 7, 9, 4)
		elif vid == "shop":
			var can_buy: bool = _can_afford_any_shop_upgrade()
			btn.text = "⚖ Market%s" % (" ★" if can_buy else "")
			UiTheme.style_button(btn, UiTheme.BORDER_GOLD if can_buy else UiTheme.BORDER_PURPLE, 12, selected, 7, 9, 4)
		elif vid == "companions":
			btn.text = "🐾 Pets (%d/%d)" % [GameState.unlocked_companions.size(), GameData.COMPANIONS.size()]
			UiTheme.style_button(btn, UiTheme.BORDER_EMERALD, 12, selected, 7, 9, 4)
		elif vid == "chronicle":
			var alert_mark: String = " ★" if (unclaimed_ach > 0 or asc_ready) else ""
			btn.text = "👑 Chronicle%s" % alert_mark
			UiTheme.style_button(btn, UiTheme.BORDER_GOLD if (unclaimed_ach > 0) else Color("#DE6BFF"), 12, selected, 7, 9, 4)
		elif GameData.SKILLS.has(vid):
			var sdef: Dictionary = GameData.SKILLS[vid]
			var active_mark: String = " ●" if GameState.active_skill_id == vid else ""
			btn.text = "%s %d%s" % [String(sdef["name"]), GameState.get_skill_level(vid), active_mark]
			UiTheme.style_button(btn, sdef["color"], 12, selected, 7, 9, 4)

	for cid in _combat_stat_labels.keys():
		var sdef: Dictionary = GameData.SKILLS[cid]
		(_combat_stat_labels[cid] as Label).text = "%s: Lv %d" % [String(sdef["name"]), GameState.get_skill_level(cid)]

	if _analytics_pet_lbl != null:
		if not GameState.active_companion_id.is_empty():
			var pdef: Dictionary = GameData.get_companion(GameState.active_companion_id)
			_analytics_pet_lbl.text = "🐾 %s" % String(pdef.get("name", "Pet"))
			_analytics_pet_lbl.add_theme_color_override("font_color", pdef.get("col", UiTheme.ACCENT_EMERALD))
		else:
			_analytics_pet_lbl.text = "🐾 No Pet"
			_analytics_pet_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)

	_refresh_quick_ration_and_stop()


func _has_any_vault_chest() -> bool:
	for k in GameState.bank.keys():
		if int(GameState.bank[k]) > 0:
			var item: Dictionary = GameData.get_item(String(k))
			if String(item.get("cat", "")) == "chest":
				return true
	return false


func _refresh_quick_ration_and_stop() -> void:
	if _quick_ration_btn != null:
		var fid: String = GameState.equipped_food_id
		var qty: int = GameState.get_item_count(fid)
		if not fid.is_empty() and qty > 0:
			var item: Dictionary = GameData.get_item(fid)
			_quick_ration_btn.text = "🍖 %s (+%d HP) [%d]" % [String(item["name"]), int(item["heal"]), qty]
			_quick_ration_btn.disabled = (GameState.player_hp >= GameState.get_max_hp())
			UiTheme.style_button(_quick_ration_btn, UiTheme.BORDER_EMERALD, 12, true, 7, 10, 5)
		else:
			_quick_ration_btn.text = "No Rations Slotted"
			_quick_ration_btn.disabled = true
			UiTheme.style_button(_quick_ration_btn, UiTheme.BORDER_SLATE, 12, false, 7, 10, 5)

	if _quick_stop_btn != null:
		var busy: bool = GameState.in_combat or not GameState.active_skill_id.is_empty()
		_quick_stop_btn.disabled = not busy
		_quick_stop_btn.text = "FLEE" if GameState.in_combat else "STOP"


func _can_afford_any_shop_upgrade() -> bool:
	for u in GameData.SHOP_UPGRADES:
		var uid: String = String(u["id"])
		var cur: int = GameState.get_upgrade_level(uid)
		if cur < int(u["max_level"]) and GameState.gold >= GameData.get_upgrade_cost(uid, cur):
			return true
	return false


func _update_live_bars() -> void:
	if _d_chain_lbl != null:
		_d_chain_lbl.text = "D-CHAIN: %d (×%.2f)" % [GameState.d_chain, GameState.get_d_chain_multiplier()]
		_d_cps_lbl.text = "%.1f D/s" % GameState.get_recent_cps()
		_d_overdrive_bar.value = GameState.overdrive_charge
		if GameState.in_combat:
			_d_power_lbl.text = "Strike: %d dmg  •  OD %d%%" % [GameState.get_click_combat_damage(), int(round(GameState.overdrive_charge))]
		elif not GameState.active_skill_id.is_empty():
			_d_power_lbl.text = "Surge: +%d%%  •  OD %d%%" % [int(round(GameState.get_click_skill_surge_fraction() * 100.0)), int(round(GameState.overdrive_charge))]
		else:
			_d_power_lbl.text = "Idle Coin Tap  •  OD %d%%" % int(round(GameState.overdrive_charge))

	if _analytics_xp_lbl != null:
		_analytics_xp_lbl.text = "XP/hr: %s" % GameData.format_number(GameState.get_live_xp_per_hour())
	if _analytics_dps_lbl != null:
		_analytics_dps_lbl.text = "DPS: %.1f" % GameState.get_live_dps()

	if _live_cycle_bar != null:
		if GameState.in_combat:
			var mon: Dictionary = GameState.get_active_monster_def()
			var swing_ratio: float = GameState.player_attack_timer / maxf(0.1, GameState.get_player_attack_interval())
			_live_cycle_bar.value = clampf(swing_ratio, 0.0, 1.0)
			var prefix: String = GameState.get_dungeon_wave_label() + "  •  " if GameState.in_dungeon else ""
			_live_cycle_lbl.text = "⚔ %s%s  •  HP %d/%d  (Mash [D]!)" % [
				prefix, String(mon.get("name", "Foe")), GameState.player_hp, GameState.get_max_hp()
			]
		elif not GameState.active_skill_id.is_empty() and not GameState.active_action_id.is_empty():
			var act: Dictionary = GameData.get_action(GameState.active_skill_id, GameState.active_action_id)
			var dur: float = maxf(0.1, GameState.skill_duration)
			_live_cycle_bar.value = clampf(GameState.skill_progress / dur, 0.0, 1.0)
			_live_cycle_lbl.text = "%s %s  •  %.1fs / %.1fs  (Mash [D]!)" % [
				String(GameData.SKILLS[GameState.active_skill_id]["verb"]),
				String(act.get("name", "")),
				minf(GameState.skill_progress, dur),
				dur,
			]
		else:
			_live_cycle_bar.value = 0.0
			_live_cycle_lbl.text = "Idle at Citadel Campfire — pick a Discipline, Dungeon, or mash [D]!"

	if GameData.SKILLS.has(_current_view) and _skill_xp_bar != null:
		var prog: Dictionary = GameData.xp_progress_in_level(GameState.get_skill_xp(_current_view))
		_skill_xp_bar.value = float(prog["ratio"])
		if _skill_lvl_lbl != null:
			_skill_lvl_lbl.text = "%s  —  Level %d / 100" % [String(GameData.SKILLS[_current_view]["name"]), int(prog["level"])]
		if _skill_xp_lbl != null:
			_skill_xp_lbl.text = "XP: %s / %s" % [GameData.format_number(float(prog["current"])), GameData.format_number(float(prog["needed"]))]


func _update_d_key_visual() -> void:
	if _d_key_btn == null:
		return
	var is_hot: bool = GameState.overdrive_charge >= 80.0
	_d_key_btn.modulate = Color.WHITE.lerp(Color(1.25, 1.22, 1.42, 1.0), _d_key_flash * 0.65)
	_d_key_btn.text = ("[ D ]   KEYSTRIKE! ⚡" if _d_key_flash > 0.2 else "[ D ]   KEYSTRIKE")
	if is_hot != _d_key_hot_styled:
		_d_key_hot_styled = is_hot
		UiTheme.style_button(_d_key_btn, UiTheme.ACCENT_GOLD if is_hot else UiTheme.BORDER_GOLD, 20, true, 12, 16, 10)


func _update_fullscreen_btn() -> void:
	if _fullscreen_btn == null:
		return
	var is_fs: bool = (GameState.get_synced_display_mode() != GameState.DisplayMode.WINDOWED)
	_fullscreen_btn.text = "WINDOWED" if is_fs else "FULLSCREEN"


func _show_toast(text: String, col: Color) -> void:
	if _toast_panel == null or _toast_lbl == null:
		return
	_toast_lbl.text = text
	_toast_lbl.add_theme_color_override("font_color", col)
	_toast_panel.visible = true
	_toast_timer = 2.8


func _open_settings() -> void:
	SfxPlayer.play_ui_click()
	if is_instance_valid(_settings_modal):
		return
	var modal: SettingsModal = SETTINGS_MODAL_SCRIPT.new() as SettingsModal
	modal.show_reset_button = true
	modal.closed.connect(func() -> void: _settings_modal = null)
	modal.reset_requested.connect(func() -> void:
		_switch_view("forestry")
		_show_toast("Fresh D-Ark Knight forged!", UiTheme.ACCENT_CYAN)
	)
	add_child(modal)
	_settings_modal = modal


func _show_offline_modal() -> void:
	var rep: Dictionary = GameState.pending_offline_report
	if rep.is_empty():
		return
	GameState.pending_offline_report = {}

	_offline_overlay = Control.new()
	_offline_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_offline_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_offline_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.04, 0.78)
	_offline_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_offline_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(440, 260)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_PANEL, UiTheme.BORDER_GOLD, 16, 2, 18, 26, 22
	))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var title := UiTheme.make_label("CHRONICLE REPORT", 24, UiTheme.ACCENT_GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	var mins: int = maxi(1, int(round(float(rep.get("elapsed", 60.0)) / 60.0)))
	var sub := UiTheme.make_label("While away for %d min (%s):" % [mins, String(rep.get("activity", "Idle"))], 13, UiTheme.ACCENT_CYAN)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub)

	var body := UiTheme.make_label(String(rep.get("summary", "")), 15, UiTheme.TEXT_IVORY)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(body)

	var ok_btn := Button.new()
	ok_btn.text = "CLAIM SPOILS!"
	ok_btn.custom_minimum_size = Vector2(0, 44)
	UiTheme.style_button(ok_btn, UiTheme.BORDER_EMERALD, 15, true, 9, 14, 8)
	ok_btn.pressed.connect(func() -> void:
		SfxPlayer.play_shop_buy()
		_offline_overlay.queue_free()
		_offline_overlay = null
	)
	v.add_child(ok_btn)
