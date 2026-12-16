extends Control
## Main Roguelike Controller for Kings Chamber.
## Manages Doorways, Random Keyring, Arcane Buff Cards, Hidden True Resonance,
## Odds Resolution, Chamber Spoils Drafting, Second Chance Seal, and Run Over Summary.

const BACKDROP_SHADER := preload("res://shaders/chamber_backdrop.gdshader")

# Run state
var _depth: int = 1
var _door: Dictionary = {}
var _keyring: Array[Dictionary] = []
var _hand: Array[Dictionary] = []
var _selected_key_uid: int = -1
var _targeting_card_uid: int = -1
var _run_tokens: int = 0
var _run_unlocks: int = 0
var _run_snaps: int = 0
var _run_resonances: int = 0
var _second_chance_left: int = 0
var _run_over: bool = false
var _event_log: Array[String] = []
var _pending_attempt: Dictionary = {}

# Shader backdrop
var _bg_mat: ShaderMaterial
var _shader_time: float = 0.0

# HUD & Stage nodes
var _door_title_lbl: Label
var _best_lbl: Label
var _run_tok_lbl: Label
var _bank_tok_lbl: Label
var _seal_badge: PanelContainer

var _lock_name_lbl: Label
var _lock_desc_lbl: Label
var _lock_stats_box: VBoxContainer
var _resonance_lbl: Label
var _log_box: VBoxContainer

var _door_stage: DoorStage
var _action_prompt_lbl: Label
var _turn_key_btn: Button
var _cancel_target_btn: Button

var _insp_name_lbl: Label
var _insp_rarity_badge: PanelContainer
var _insp_chance_lbl: Label
var _insp_badges_flow: HFlowContainer
var _insp_desc_lbl: Label
var _insp_odds_box: VBoxContainer

var _keyring_title_lbl: Label
var _keyring_row: HBoxContainer
var _hand_title_lbl: Label
var _hand_row: HBoxContainer

var _left_panel: PanelContainer
var _right_panel: PanelContainer
var _bot_row: HBoxContainer
var _active_modal_panel: PanelContainer
var _active_modal_kind: String = ""

var _overlay_layer: Control
var _modal_open: bool = false
var _last_key_click_uid: int = -1
var _last_key_click_ms: int = 0


func _ready() -> void:
	_build_ui()
	_update_responsive_layout()
	resized.connect(_update_responsive_layout)
	GameState.tokens_changed.connect(_on_tokens_changed)
	_start_new_run()


func _exit_tree() -> void:
	if GameState.tokens_changed.is_connected(_on_tokens_changed):
		GameState.tokens_changed.disconnect(_on_tokens_changed)


func _on_tokens_changed(_val: int) -> void:
	_update_top_hud()


func _process(delta: float) -> void:
	_shader_time += delta
	if _bg_mat != null:
		_bg_mat.set_shader_parameter("time_sec", _shader_time)
		var tension := 1.0 if (_door_stage != null and _door_stage.is_animating()) else 0.0
		_bg_mat.set_shader_parameter("tension", tension)


func _unhandled_input(event: InputEvent) -> void:
	if _modal_open or _run_over:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and _targeting_card_uid != -1:
			_targeting_card_uid = -1
			SfxPlayer.play_ui_click()
			_refresh_all()
		elif (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER) and not event.alt_pressed and not event.ctrl_pressed and not event.meta_pressed and _targeting_card_uid == -1:
			if _door_stage != null and not _door_stage.is_animating():
				_on_turn_key_pressed()


func _update_responsive_layout() -> void:
	var vp := get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	var side_w := clampf(vp.x * 0.215, 240.0, 360.0)
	if _left_panel != null:
		_left_panel.custom_minimum_size = Vector2(side_w, 0.0)
	if _right_panel != null:
		_right_panel.custom_minimum_size = Vector2(side_w + 6.0, 0.0)
	if _bot_row != null:
		var bot_h := clampf(vp.y * 0.295, 198.0, 236.0)
		_bot_row.custom_minimum_size = Vector2(0.0, bot_h)
	_update_active_modal_size()


func _update_active_modal_size() -> void:
	if _active_modal_panel == null or not is_instance_valid(_active_modal_panel):
		return
	var vp := get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	var max_w := maxf(440.0, vp.x - 32.0)
	var max_h := maxf(360.0, vp.y - 32.0)
	if _active_modal_kind == "spoils":
		var w := clampf(vp.x * 0.68, minf(740.0, max_w), minf(980.0, max_w))
		var h := clampf(vp.y * 0.78, minf(480.0, max_h), minf(660.0, max_h))
		_active_modal_panel.custom_minimum_size = Vector2(w, h)
	elif _active_modal_kind == "run_over":
		var w := clampf(vp.x * 0.48, minf(520.0, max_w), minf(660.0, max_w))
		var h := clampf(vp.y * 0.68, minf(420.0, max_h), minf(540.0, max_h))
		_active_modal_panel.custom_minimum_size = Vector2(w, h)


# ============================================================================
# UI CONSTRUCTION
# ============================================================================

func _build_ui() -> void:
	# Animated gothic dungeon backdrop
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_mat = ShaderMaterial.new()
	_bg_mat.shader = BACKDROP_SHADER
	bg.material = _bg_mat
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	var main_v := VBoxContainer.new()
	main_v.add_theme_constant_override("separation", 10)
	margin.add_child(main_v)

	# --- 1. TOP HUD BAR ---
	var top_panel := PanelContainer.new()
	top_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_OBSIDIAN, UiThemeFactory.BORDER_GOLD, 12, 2, 6, 14, 7
	))
	main_v.add_child(top_panel)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	top_panel.add_child(top_row)

	_door_title_lbl = UiThemeFactory.make_label("DOORWAY 1  •  OAK VAULT DOOR", 18, UiThemeFactory.ACCENT_GOLD, true)
	top_row.add_child(_door_title_lbl)

	_best_lbl = UiThemeFactory.make_label("Best: 0", 12, UiThemeFactory.TEXT_MUTED)
	top_row.add_child(_best_lbl)

	_seal_badge = UiThemeFactory.make_badge("♥ SEAL READY", UiThemeFactory.ACCENT_CRIMSON, 11)
	_seal_badge.visible = false
	top_row.add_child(_seal_badge)

	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(top_spacer)

	_run_tok_lbl = UiThemeFactory.make_label("Run: +0 ♛", 15, UiThemeFactory.ACCENT_EMERALD, true)
	top_row.add_child(_run_tok_lbl)

	var sep_lbl := UiThemeFactory.make_label("|", 14, UiThemeFactory.BORDER_IRON)
	top_row.add_child(sep_lbl)

	_bank_tok_lbl = UiThemeFactory.make_label("Vault: 0 ♛", 15, UiThemeFactory.ACCENT_GOLD, true)
	top_row.add_child(_bank_tok_lbl)

	var codex_btn := Button.new()
	codex_btn.text = "Codex"
	UiThemeFactory.style_secondary_button(codex_btn, UiThemeFactory.BORDER_GOLD, 12, 8, 10, 5)
	codex_btn.pressed.connect(_open_codex)
	top_row.add_child(codex_btn)

	var set_btn := Button.new()
	set_btn.text = "Settings"
	UiThemeFactory.style_secondary_button(set_btn, UiThemeFactory.BORDER_IRON, 12, 8, 10, 5)
	set_btn.pressed.connect(_open_settings)
	top_row.add_child(set_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Menu"
	UiThemeFactory.style_secondary_button(menu_btn, UiThemeFactory.ACCENT_CRIMSON, 12, 8, 10, 5)
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	top_row.add_child(menu_btn)

	# --- 2. MIDDLE 3-COLUMN STAGE ---
	var mid_row := HBoxContainer.new()
	mid_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_row.add_theme_constant_override("separation", 12)
	main_v.add_child(mid_row)

	# LEFT COLUMN: Lock Intel & Chronicle
	_left_panel = PanelContainer.new()
	_left_panel.custom_minimum_size = Vector2(276, 0)
	_left_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_IRON, 12, 2, 8, 13, 11
	))
	mid_row.add_child(_left_panel)

	var left_v := VBoxContainer.new()
	left_v.add_theme_constant_override("separation", 8)
	_left_panel.add_child(left_v)

	left_v.add_child(UiThemeFactory.make_label("CHAMBER LOCK INTEL", 12, UiThemeFactory.ACCENT_GOLD, true))
	_lock_name_lbl = UiThemeFactory.make_label("Oak Vault Door", 17, UiThemeFactory.TEXT_IVORY, true)
	left_v.add_child(_lock_name_lbl)

	_lock_desc_lbl = UiThemeFactory.make_label("", 12, UiThemeFactory.TEXT_WARM)
	_lock_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_v.add_child(_lock_desc_lbl)

	_lock_stats_box = VBoxContainer.new()
	_lock_stats_box.add_theme_constant_override("separation", 4)
	left_v.add_child(_lock_stats_box)

	var res_panel := PanelContainer.new()
	res_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color(0.14, 0.08, 0.22, 0.90), UiThemeFactory.ACCENT_VIOLET.darkened(0.2), 8, 1, 0, 9, 6
	))
	left_v.add_child(res_panel)
	_resonance_lbl = UiThemeFactory.make_label("", 12, UiThemeFactory.ACCENT_VIOLET.lightened(0.28))
	_resonance_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	res_panel.add_child(_resonance_lbl)

	var log_sep := HSeparator.new()
	left_v.add_child(log_sep)
	left_v.add_child(UiThemeFactory.make_label("CHRONICLE", 11, UiThemeFactory.TEXT_MUTED))
	_log_box = VBoxContainer.new()
	_log_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_box.add_theme_constant_override("separation", 3)
	left_v.add_child(_log_box)

	# CENTER COLUMN: DoorStage + Action Bar
	var center_v := VBoxContainer.new()
	center_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_v.add_theme_constant_override("separation", 6)
	mid_row.add_child(center_v)

	_door_stage = DoorStage.new()
	_door_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_door_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_door_stage.keyhole_clicked.connect(_on_turn_key_pressed)
	_door_stage.attempt_animation_finished.connect(_on_attempt_animation_finished)
	center_v.add_child(_door_stage)

	var action_panel := PanelContainer.new()
	action_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_OBSIDIAN, UiThemeFactory.BORDER_GOLD, 12, 2, 8, 12, 7
	))
	center_v.add_child(action_panel)

	var act_v := VBoxContainer.new()
	act_v.add_theme_constant_override("separation", 5)
	action_panel.add_child(act_v)

	_action_prompt_lbl = UiThemeFactory.make_label("Select a Key below, buff it with Cards, and turn the lock!", 12, UiThemeFactory.TEXT_WARM)
	_action_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	act_v.add_child(_action_prompt_lbl)

	var act_btn_row := HBoxContainer.new()
	act_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	act_btn_row.add_theme_constant_override("separation", 10)
	act_v.add_child(act_btn_row)

	_turn_key_btn = Button.new()
	_turn_key_btn.text = "TURN KEY"
	_turn_key_btn.custom_minimum_size = Vector2(240, 42)
	UiThemeFactory.style_primary_button(_turn_key_btn, UiThemeFactory.ACCENT_GOLD, 16, 10, 20, 8)
	_turn_key_btn.pressed.connect(_on_turn_key_pressed)
	act_btn_row.add_child(_turn_key_btn)

	_cancel_target_btn = Button.new()
	_cancel_target_btn.text = "Cancel Card"
	_cancel_target_btn.custom_minimum_size = Vector2(118, 42)
	_cancel_target_btn.visible = false
	UiThemeFactory.style_secondary_button(_cancel_target_btn, UiThemeFactory.ACCENT_CRIMSON, 13, 10, 12, 8)
	_cancel_target_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_targeting_card_uid = -1
		_refresh_all()
	)
	act_btn_row.add_child(_cancel_target_btn)

	# RIGHT COLUMN: Selected Key Inspector & Odds Math
	_right_panel = PanelContainer.new()
	_right_panel.custom_minimum_size = Vector2(282, 0)
	_right_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_IRON, 12, 2, 8, 13, 11
	))
	mid_row.add_child(_right_panel)

	var right_v := VBoxContainer.new()
	right_v.add_theme_constant_override("separation", 7)
	_right_panel.add_child(right_v)

	right_v.add_child(UiThemeFactory.make_label("SELECTED KEY ODDS", 12, UiThemeFactory.ACCENT_GOLD, true))

	var r_hdr := HBoxContainer.new()
	r_hdr.add_theme_constant_override("separation", 6)
	right_v.add_child(r_hdr)
	_insp_name_lbl = UiThemeFactory.make_label("—", 16, UiThemeFactory.TEXT_IVORY, true)
	_insp_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_hdr.add_child(_insp_name_lbl)
	_insp_rarity_badge = UiThemeFactory.make_badge("Common", UiThemeFactory.TEXT_MUTED, 10)
	r_hdr.add_child(_insp_rarity_badge)

	_insp_chance_lbl = UiThemeFactory.make_label("0%", 28, UiThemeFactory.ACCENT_EMERALD, true)
	right_v.add_child(_insp_chance_lbl)

	_insp_badges_flow = HFlowContainer.new()
	_insp_badges_flow.add_theme_constant_override("h_separation", 5)
	_insp_badges_flow.add_theme_constant_override("v_separation", 4)
	right_v.add_child(_insp_badges_flow)

	_insp_desc_lbl = UiThemeFactory.make_label("", 12, UiThemeFactory.TEXT_WARM)
	_insp_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_v.add_child(_insp_desc_lbl)

	right_v.add_child(HSeparator.new())
	right_v.add_child(UiThemeFactory.make_label("ODDS BREAKDOWN", 11, UiThemeFactory.TEXT_MUTED))

	_insp_odds_box = VBoxContainer.new()
	_insp_odds_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_insp_odds_box.add_theme_constant_override("separation", 3)
	right_v.add_child(_insp_odds_box)

	# --- 3. BOTTOM TRAY: KEYRING (LEFT) + BUFF CARDS (RIGHT) ---
	_bot_row = HBoxContainer.new()
	_bot_row.custom_minimum_size = Vector2(0, 212)
	_bot_row.add_theme_constant_override("separation", 12)
	main_v.add_child(_bot_row)

	# Keyring Tray
	var key_panel := PanelContainer.new()
	key_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	key_panel.size_flags_stretch_ratio = 1.28
	key_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_OBSIDIAN, UiThemeFactory.BORDER_GOLD.darkened(0.25), 12, 2, 8, 12, 8
	))
	_bot_row.add_child(key_panel)

	var key_v := VBoxContainer.new()
	key_v.add_theme_constant_override("separation", 6)
	key_panel.add_child(key_v)

	_keyring_title_lbl = UiThemeFactory.make_label("YOUR KEYRING (0 / 6)  —  Click to Select • Double-Click to Turn", 12, UiThemeFactory.ACCENT_GOLD, true)
	key_v.add_child(_keyring_title_lbl)

	var key_scroll := ScrollContainer.new()
	key_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	key_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	key_v.add_child(key_scroll)

	_keyring_row = HBoxContainer.new()
	_keyring_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_keyring_row.add_theme_constant_override("separation", 8)
	key_scroll.add_child(_keyring_row)

	# Card Hand Tray
	var card_panel := PanelContainer.new()
	card_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_panel.size_flags_stretch_ratio = 1.0
	card_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_OBSIDIAN, UiThemeFactory.ACCENT_VIOLET.darkened(0.25), 12, 2, 8, 12, 8
	))
	_bot_row.add_child(card_panel)

	var card_v := VBoxContainer.new()
	card_v.add_theme_constant_override("separation", 6)
	card_panel.add_child(card_v)

	_hand_title_lbl = UiThemeFactory.make_label("ARCANE BUFF CARDS (0 / 5)  —  Click Card to Empower Keys", 12, UiThemeFactory.ACCENT_VIOLET.lightened(0.22), true)
	card_v.add_child(_hand_title_lbl)

	var card_scroll := ScrollContainer.new()
	card_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_v.add_child(card_scroll)

	_hand_row = HBoxContainer.new()
	_hand_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hand_row.add_theme_constant_override("separation", 8)
	card_scroll.add_child(_hand_row)

	# Modal overlay layer
	_overlay_layer = Control.new()
	_overlay_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay_layer)


# ============================================================================
# RUN LIFECYCLE
# ============================================================================

func _start_new_run() -> void:
	_clear_overlays()
	_depth = 1
	_run_tokens = 0
	_run_unlocks = 0
	_run_snaps = 0
	_run_resonances = 0
	_second_chance_left = GameState.get_second_chance_charges()
	_run_over = false
	_targeting_card_uid = -1
	_event_log.clear()
	_keyring.clear()
	_hand.clear()

	# Roll starting keyring: guarantee at least one Brass/Silver+ so turn 1 always feels great
	var start_k: int = GameState.get_starting_keys()
	var ls_tier: int = GameState.get_locksmith_tier()
	_keyring.append(GameData.roll_random_key(ls_tier, GameData.Rarity.UNCOMMON, 1))
	for _i in range(start_k - 1):
		_keyring.append(GameData.roll_random_key(ls_tier, GameData.Rarity.COMMON, 1))

	# Roll starting hand of distinct buff cards
	var used_ids: Array[String] = []
	for _i in range(GameState.get_starting_cards()):
		var c := GameData.roll_random_card(used_ids)
		used_ids.append(String(c["id"]))
		_hand.append(c)

	_selected_key_uid = int(_keyring[0]["uid"])
	_add_log("Entered the King's Chamber with %d keys & %d cards." % [_keyring.size(), _hand.size()])
	_setup_doorway(1, false)


func _setup_doorway(depth: int, animate_enter: bool = true) -> void:
	_depth = depth
	_door = GameData.build_doorway(depth)
	_targeting_card_uid = -1
	_assign_resonance()

	# Update backdrop torch color to match door mood
	if _bg_mat != null:
		var gc: Color = _door["glow"]
		_bg_mat.set_shader_parameter("torch_col", gc)

	if bool(_door["is_boss"]):
		SfxPlayer.play_boss_door()
		_add_log("BOSS DOORWAY %d: %s (2 Bolts!)" % [_depth, String(_door["name"])])
	else:
		_add_log("Arrived at Doorway %d: %s." % [_depth, String(_door["name"])])

	# Sovereign's Intuition permanent buff auto-reveal roll
	var auto_rev := GameState.get_auto_reveal_chance()
	if auto_rev > 0 and randi_range(1, 100) <= auto_rev and int(_door["resonant_uid"]) != -1:
		_door["resonance_revealed"] = true
		_add_log("Sovereign's Intuition revealed the Resonant Key!")

	_ensure_valid_selection()
	_door_stage.set_door(_door, animate_enter)
	_refresh_all()


func _assign_resonance() -> void:
	if _keyring.is_empty():
		_door["resonant_uid"] = -1
		return
	var pick := _keyring[randi() % _keyring.size()]
	_door["resonant_uid"] = int(pick["uid"])


func _find_key_idx(uid: int) -> int:
	for i in range(_keyring.size()):
		if int(_keyring[i]["uid"]) == uid:
			return i
	return -1


func _find_card_idx(uid: int) -> int:
	for i in range(_hand.size()):
		if int(_hand[i]["uid"]) == uid:
			return i
	return -1


func _ensure_valid_selection() -> void:
	if _keyring.is_empty():
		_selected_key_uid = -1
		return
	if _find_key_idx(_selected_key_uid) == -1:
		_selected_key_uid = int(_keyring[0]["uid"])


func _add_log(line: String) -> void:
	_event_log.push_front(line)
	if _event_log.size() > 6:
		_event_log.resize(6)


# ============================================================================
# TURN KEY & RESOLUTION
# ============================================================================

func _on_turn_key_pressed() -> void:
	if _modal_open or _run_over or _door_stage.is_animating():
		return

	# If currently targeting a Key-Buff Card, apply it to the selected key!
	if _targeting_card_uid != -1:
		if _selected_key_uid != -1:
			_apply_card_to_key(_targeting_card_uid, _selected_key_uid)
		return

	var k_idx := _find_key_idx(_selected_key_uid)
	if k_idx == -1:
		return

	var key: Dictionary = _keyring[k_idx]
	var odds: Dictionary = GameData.calculate_key_odds(key, _door, GameState.get_luck_bonus(), true)
	var chance: int = int(odds["chance"])
	var is_double: bool = bool(key.get("double_roll", false))
	var is_resonant: bool = bool(odds["is_resonant"])

	var roll_a: float = randf()
	var roll_b: float = randf()
	var threshold: float = float(chance) / 100.0
	var win_a: bool = roll_a < threshold
	var win_b: bool = is_double and (roll_b < threshold)
	var succeeded: bool = win_a or win_b

	# Reveal resonance if player guessed it!
	if is_resonant and not bool(_door["resonance_revealed"]):
		_door["resonance_revealed"] = true

	# Determine if failed key survives via Durability, Shield, or Tempered Steel
	var key_saved: bool = false
	var save_reason: String = ""
	if not succeeded:
		var is_fragile: bool = bool(key.get("fragile", false))
		if not is_fragile:
			if int(key.get("shields", 0)) > 0:
				key_saved = true
				save_reason = "shield"
			elif int(key.get("durability", 1)) > 1:
				key_saved = true
				save_reason = "durability"
			elif GameState.get_steel_save_chance() > 0 and randi_range(1, 100) <= GameState.get_steel_save_chance():
				key_saved = true
				save_reason = "steel"

	var is_bolt_only: bool = succeeded and int(_door["bolts_left"]) > 1

	_pending_attempt = {
		"key_uid": int(key["uid"]),
		"key_snapshot": key.duplicate(true),
		"chance": chance,
		"succeeded": succeeded,
		"key_saved": key_saved,
		"save_reason": save_reason,
		"is_resonant": is_resonant,
		"is_bolt_only": is_bolt_only,
	}

	_turn_key_btn.disabled = true
	_door_stage.play_attempt(key, chance, succeeded, roll_a, roll_b, is_double, key_saved, is_resonant, is_bolt_only)


func _on_attempt_animation_finished() -> void:
	if _pending_attempt.is_empty():
		return
	var res := _pending_attempt
	_pending_attempt = {}

	var k_uid: int = int(res["key_uid"])
	var k_idx: int = _find_key_idx(k_uid)
	var snap: Dictionary = res["key_snapshot"]
	var succeeded: bool = bool(res["succeeded"])
	var is_resonant: bool = bool(res["is_resonant"])

	if succeeded:
		_run_unlocks += 1
		if is_resonant:
			_run_resonances += 1

		# Check if key is retained or consumed by the lock
		var is_glass: bool = String(snap.get("trait", "")) == "glass"
		var retained: bool = false
		if not is_glass:
			if bool(snap.get("retain", false)):
				retained = true
				_add_log("%s returned via Keychain Tether!" % String(snap["name"]))
			elif GameState.get_retain_chance() > 0 and randi_range(1, 100) <= GameState.get_retain_chance():
				retained = true
				_add_log("%s returned via King's Retention!" % String(snap["name"]))

		if not retained and k_idx != -1:
			_keyring.remove_at(k_idx)

		# Boss multi-bolt check
		if bool(res["is_bolt_only"]):
			_door["bolts_left"] = int(_door["bolts_left"]) - 1
			_door_stage.door_data["bolts_left"] = _door["bolts_left"]
			_add_log("Bolt 1 unlocked! 1 Royal Bolt remains on this door!")
			# Reassign resonance if resonant key was consumed
			if _find_key_idx(int(_door["resonant_uid"])) == -1:
				_assign_resonance()
				_door["resonance_revealed"] = false
			_check_zero_keys_rescue()
			_ensure_valid_selection()
			_refresh_all()
			return

		# DOOR CLEARED! Compute Royal Tokens & open Spoils Draft
		var tok_info := _calculate_door_tokens(snap, is_resonant)
		var earned: int = int(tok_info["total"])
		_run_tokens += earned
		GameState.add_tokens(earned)
		SfxPlayer.play_token_earn()

		var extra_card_bonus: bool = (String(snap.get("trait", "")) == "jester")
		_add_log("Doorway %d cleared! Earned +%d Royal Tokens." % [_depth, earned])
		_show_spoils_modal(tok_info, extra_card_bonus)
	else:
		# FAILED ATTEMPT
		if bool(res["key_saved"]) and k_idx != -1:
			var reason: String = String(res["save_reason"])
			if reason == "shield":
				_keyring[k_idx]["shields"] = maxi(0, int(_keyring[k_idx]["shields"]) - 1)
				_add_log("Iron Ward absorbed the jam — %s survived!" % String(snap["name"]))
			elif reason == "durability":
				_keyring[k_idx]["durability"] = maxi(1, int(_keyring[k_idx]["durability"]) - 1)
				_add_log("%s held firm (Durability spent)!" % String(snap["name"]))
			else:
				_add_log("Tempered Steel saved %s from snapping!" % String(snap["name"]))
		else:
			_run_snaps += 1
			_door["snaps_on_door"] = int(_door["snaps_on_door"]) + 1
			if k_idx != -1:
				_keyring.remove_at(k_idx)
			_add_log("%s snapped! (+4%% Tumbler Insight on this door)" % String(snap["name"]))

			# Echoing Split card trigger!
			if bool(snap.get("echo", false)):
				for _e in range(2):
					if _keyring.size() < GameState.get_max_keyring():
						_keyring.append(GameData.create_key_instance("brass_skeleton"))
				_add_log("Echoing Split forged 2 Brass Skeleton keys!")
				_door_stage.spawn_floating_text("ECHO +2 KEYS!", UiThemeFactory.ACCENT_CYAN, Vector2(0, 26))

			# Reassign resonance if resonant key broke and keys remain
			if int(_door["resonant_uid"]) == k_uid and not _keyring.is_empty():
				_assign_resonance()
				_door["resonance_revealed"] = false

		_check_zero_keys_rescue()
		_ensure_valid_selection()
		_refresh_all()


func _check_zero_keys_rescue() -> void:
	if not _keyring.is_empty():
		return
	# 1. Second Chance Seal permanent buff
	if _second_chance_left > 0:
		_second_chance_left -= 1
		var rescue_key := GameData.create_key_instance("gilded_royal")
		rescue_key["bonus_chance"] = 10
		_keyring.append(rescue_key)
		_selected_key_uid = int(rescue_key["uid"])
		_assign_resonance()
		SfxPlayer.play_resonance()
		_door_stage.trigger_buff_burst(UiThemeFactory.ACCENT_GOLD)
		_door_stage.spawn_floating_text("SECOND CHANCE SEAL!", UiThemeFactory.ACCENT_GOLD, Vector2(0, -18))
		_add_log("SECOND CHANCE SEAL forged a Gilded Royal Key (+10%%)!")
		return

	# 2. Does player hold Master's Blueprint in hand?
	for c in _hand:
		if String(c["id"]) == "masters_blueprint":
			_add_log("0 keys left — play Master's Blueprint to forge 2 keys!")
			return

	# 3. Run Over!
	_trigger_run_over()


func _calculate_door_tokens(winning_key: Dictionary, is_resonant: bool) -> Dictionary:
	var base: int = int(_door["base_tokens"])
	var lines: Array[String] = ["Doorway %d Base: +%d ♛" % [_depth, base]]
	var subtotal: float = float(base)

	if String(winning_key.get("trait", "")) == "glass":
		subtotal += 3.0
		lines.append("Glass Phantom Bonus: +3 ♛")

	if is_resonant:
		var bonus := int(ceil(subtotal * 0.50))
		subtotal += float(bonus)
		lines.append("True Resonance (+50%%): +%d ♛" % bonus)

	if String(winning_key.get("trait", "")) == "jester":
		var j_bon := int(ceil(subtotal * 1.50))
		subtotal += float(j_bon)
		lines.append("Jester's Jackpot (+150%%): +%d ♛" % j_bon)

	if bool(winning_key.get("midas", false)):
		var m_bon := int(ceil(subtotal))
		subtotal += float(m_bon)
		lines.append("Royal Minting (2x): +%d ♛" % m_bon)

	var trib_mul := GameState.get_token_multiplier()
	var total := int(round(subtotal * trib_mul))
	if trib_mul > 1.01:
		lines.append("Royal Tribute (x%.2f): Total %d ♛" % [trib_mul, total])

	return {
		"total": maxi(1, total),
		"lines": lines,
	}


# ============================================================================
# CARD PLAY & KEY BUFF APPLICATION
# ============================================================================

func _on_card_clicked(card_uid: int) -> void:
	if _modal_open or _run_over or _door_stage.is_animating():
		return
	var c_idx := _find_card_idx(card_uid)
	if c_idx == -1:
		return
	var card: Dictionary = _hand[c_idx]
	if String(card["target"]) == "global":
		_play_global_card(c_idx)
	else:
		SfxPlayer.play_ui_click()
		if _targeting_card_uid == card_uid:
			_targeting_card_uid = -1
		else:
			_targeting_card_uid = card_uid
		_refresh_all()


func _play_global_card(c_idx: int) -> void:
	var card: Dictionary = _hand[c_idx]
	var cid: String = String(card["id"])
	var accent: Color = card["accent"]
	_targeting_card_uid = -1

	match cid:
		"skeleton_oil":
			_door["penalty_cleared"] = true
			_door["oil_bonus"] = int(_door["oil_bonus"]) + 8
			_add_log("Skeleton Oil: Lock resistance cleared & +8%% to all keys!")
			_door_stage.spawn_floating_text("LOCK OILED +8%!", accent)
		"diviners_monocle":
			if int(_door["resonant_uid"]) == -1 and not _keyring.is_empty():
				_assign_resonance()
			_door["resonance_revealed"] = true
			var r_idx := _find_key_idx(int(_door["resonant_uid"]))
			var r_name := String(_keyring[r_idx]["name"]) if r_idx != -1 else "Unknown"
			_add_log("Diviner's Lens revealed Resonant Key: %s!" % r_name)
			_door_stage.spawn_floating_text("TRUE KEY REVEALED!", accent)
		"forge_ambition":
			if _keyring.is_empty():
				return
			var weak_idx := 0
			var weak_val := 999
			for i in range(_keyring.size()):
				var c := int(_keyring[i]["base_chance"]) + int(_keyring[i]["bonus_chance"])
				if c < weak_val:
					weak_val = c
					weak_idx = i
			var old_k: Dictionary = _keyring[weak_idx]
			var next_id := GameData.get_next_upgrade_key_id(String(old_k["id"]))
			var upgraded := GameData.create_key_instance(next_id)
			upgraded["uid"] = int(old_k["uid"])
			upgraded["bonus_chance"] = int(old_k["bonus_chance"]) + 10
			upgraded["shields"] = int(old_k["shields"])
			upgraded["double_roll"] = bool(old_k["double_roll"])
			upgraded["retain"] = bool(old_k["retain"])
			upgraded["midas"] = bool(old_k["midas"])
			upgraded["echo"] = bool(old_k["echo"])
			_keyring[weak_idx] = upgraded
			_selected_key_uid = int(upgraded["uid"])
			_add_log("Anvil reforged %s -> %s (+10%%)!" % [String(old_k["name"]), String(upgraded["name"])])
			_door_stage.spawn_floating_text("REFORGED!", accent)
		"crowns_decree":
			for k in _keyring:
				k["bonus_chance"] = int(k["bonus_chance"]) + 15
			_add_log("Crown's Decree blessed ALL keys with +15%% chance!")
			_door_stage.spawn_floating_text("ALL KEYS +15%!", accent)
		"masters_blueprint":
			var forged := 0
			var max_k := GameState.get_max_keyring()
			for _i in range(2):
				var nk := GameData.roll_random_key(GameState.get_locksmith_tier(), GameData.Rarity.UNCOMMON, _depth)
				if _keyring.size() < max_k:
					_keyring.append(nk)
					forged += 1
				else:
					GameState.add_tokens(3)
					_run_tokens += 3
			if int(_door["resonant_uid"]) == -1 and not _keyring.is_empty():
				_assign_resonance()
			_add_log("Master's Blueprint forged %d Silver+ keys!" % forged)
			_door_stage.spawn_floating_text("+%d RARE KEYS!" % forged, accent)

	_hand.remove_at(c_idx)
	SfxPlayer.play_card_buff()
	_door_stage.trigger_buff_burst(accent)
	_ensure_valid_selection()
	_refresh_all()


func _apply_card_to_key(card_uid: int, key_uid: int) -> void:
	var c_idx := _find_card_idx(card_uid)
	var k_idx := _find_key_idx(key_uid)
	if c_idx == -1 or k_idx == -1:
		_targeting_card_uid = -1
		_refresh_all()
		return

	var card: Dictionary = _hand[c_idx]
	var key: Dictionary = _keyring[k_idx]
	var cid: String = String(card["id"])
	var accent: Color = card["accent"]
	var kname: String = String(key["name"])

	match cid:
		"gilded_polish":
			key["bonus_chance"] = int(key["bonus_chance"]) + 18
			_add_log("Gilded Polish: %s gained +18%% chance!" % kname)
			_door_stage.spawn_floating_text("+18% CHANCE!", accent)
		"iron_ward":
			key["shields"] = int(key["shields"]) + 1
			key["fragile"] = false
			_add_log("Iron Ward shielded %s (+1 Shield)!" % kname)
			_door_stage.spawn_floating_text("+1 SHIELD!", accent)
		"lucky_clover":
			key["double_roll"] = true
			_add_log("Lucky Clover blessed %s with DOUBLE ROLL!" % kname)
			_door_stage.spawn_floating_text("DOUBLE ROLL!", accent)
		"keychain_tether":
			key["retain"] = true
			_add_log("Keychain Tether attached RETAIN to %s!" % kname)
			_door_stage.spawn_floating_text("RETAIN ADDED!", accent)
		"royal_minting":
			key["bonus_chance"] = int(key["bonus_chance"]) + 10
			key["midas"] = true
			_add_log("Royal Minting gave %s +10%% & 2x Tokens!" % kname)
			_door_stage.spawn_floating_text("MIDAS 2x!", accent)
		"gamblers_gambit":
			key["bonus_chance"] = int(key["bonus_chance"]) + 30
			key["fragile"] = true
			key["shields"] = 0
			_add_log("Gambler's Gambit gave %s +30%% (Fragile)!" % kname)
			_door_stage.spawn_floating_text("+30% GAMBIT!", accent)
		"echoing_ward":
			key["echo"] = true
			_add_log("Echoing Split imbued %s (splits into 2 on snap)!" % kname)
			_door_stage.spawn_floating_text("ECHO IMBUED!", accent)
		"mirror_key":
			if _keyring.size() < GameState.get_max_keyring():
				var clone := GameData.clone_key_instance(key)
				_keyring.append(clone)
				_add_log("Mirror Mold cloned %s with all buffs!" % kname)
				_door_stage.spawn_floating_text("KEY CLONED!", accent)
			else:
				key["bonus_chance"] = int(key["bonus_chance"]) + 15
				_add_log("Keyring full — Mirror Mold empowered %s (+15%%) instead!" % kname)
				_door_stage.spawn_floating_text("+15% OVERFLOW!", accent)
		"sovereigns_mercy":
			key["bonus_chance"] = int(key["bonus_chance"]) + 65
			key["retain"] = true
			_add_log("Sovereign's Mercy blessed %s with 99%% & RETAIN!" % kname)
			_door_stage.spawn_floating_text("SOVEREIGN BLESSING!", accent)

	_hand.remove_at(c_idx)
	_targeting_card_uid = -1
	_selected_key_uid = key_uid
	SfxPlayer.play_card_buff()
	_door_stage.trigger_buff_burst(accent)
	_refresh_all()


# ============================================================================
# REFRESH UI
# ============================================================================

func _refresh_all() -> void:
	_update_top_hud()
	_update_lock_panel()
	_update_inspector()
	_rebuild_keyring()
	_rebuild_hand()
	_update_action_bar()


func _update_top_hud() -> void:
	var boss_tag := "  [BOSS VAULT]" if bool(_door.get("is_boss", false)) else ""
	_door_title_lbl.text = "DOORWAY %d  •  %s%s" % [_depth, String(_door.get("name", "")).to_upper(), boss_tag]
	_door_title_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CRIMSON if bool(_door.get("is_boss", false)) else UiThemeFactory.ACCENT_GOLD)
	_best_lbl.text = "Best: Door %d" % maxi(GameState.best_doorway, _depth)
	_run_tok_lbl.text = "Run: +%d ♛" % _run_tokens
	_bank_tok_lbl.text = "Vault: %d ♛" % GameState.tokens
	_seal_badge.visible = _second_chance_left > 0
	if _second_chance_left > 0:
		var lbl := _seal_badge.get_child(0) as Label
		if lbl != null:
			lbl.text = "♥ SEAL x%d" % _second_chance_left


func _update_lock_panel() -> void:
	_lock_name_lbl.text = String(_door.get("name", ""))
	_lock_desc_lbl.text = String(_door.get("desc", ""))

	for ch in _lock_stats_box.get_children():
		ch.queue_free()

	var pen: int = int(_door.get("total_penalty", 0))
	var pen_txt := "Cleared (Skeleton Oil +%d%%)" % int(_door.get("oil_bonus", 0)) if bool(_door.get("penalty_cleared", false)) else ("-%d%% Lock Resistance" % pen if pen > 0 else "0% Resistance")
	var pen_col := UiThemeFactory.ACCENT_EMERALD if bool(_door.get("penalty_cleared", false)) else (UiThemeFactory.ACCENT_CRIMSON if pen > 0 else UiThemeFactory.TEXT_WARM)
	_lock_stats_box.add_child(UiThemeFactory.make_label("• " + pen_txt, 12, pen_col))
	_lock_stats_box.add_child(UiThemeFactory.make_label("• Base Reward: +%d Royal Tokens" % int(_door.get("base_tokens", 2)), 12, UiThemeFactory.ACCENT_GOLD))

	if int(_door.get("bolts_total", 1)) > 1:
		_lock_stats_box.add_child(UiThemeFactory.make_label(
			"• Bolts Remaining: %d / %d" % [int(_door["bolts_left"]), int(_door["bolts_total"])],
			12, UiThemeFactory.ACCENT_AMBER, true
		))

	if int(_door.get("snaps_on_door", 0)) > 0:
		var insight := int(_door["snaps_on_door"]) * 4
		_lock_stats_box.add_child(UiThemeFactory.make_label("• Tumbler Insight: +%d%% (from %d snaps)" % [insight, int(_door["snaps_on_door"])], 12, UiThemeFactory.ACCENT_CYAN))

	# Resonance indicator
	var res_bonus := 35 if String(_door.get("id", "")) == "whisper_mirror" else 25
	if bool(_door.get("resonance_revealed", false)):
		var r_idx := _find_key_idx(int(_door.get("resonant_uid", -1)))
		if r_idx != -1:
			_resonance_lbl.text = "✦ TRUE RESONANCE: %s (+%d%% & +50%% Tokens!)" % [String(_keyring[r_idx]["name"]), res_bonus]
		else:
			_resonance_lbl.text = "✦ Resonance shifted to another key."
	else:
		_resonance_lbl.text = "✦ Hidden Resonance: 1 key on your keyring secretly holds +%d%% & +50%% Tokens!" % res_bonus

	# Chronicle log
	for ch in _log_box.get_children():
		ch.queue_free()
	for i in range(_event_log.size()):
		var col := UiThemeFactory.TEXT_IVORY if i == 0 else UiThemeFactory.TEXT_MUTED
		var l := UiThemeFactory.make_label("› " + _event_log[i], 11, col)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_log_box.add_child(l)


func _update_inspector() -> void:
	for ch in _insp_badges_flow.get_children():
		ch.queue_free()
	for ch in _insp_odds_box.get_children():
		ch.queue_free()

	var k_idx := _find_key_idx(_selected_key_uid)
	if k_idx == -1:
		_insp_name_lbl.text = "No Key Selected"
		_insp_chance_lbl.text = "—"
		_insp_desc_lbl.text = "Forge keys with a Card or start a new run."
		_door_stage.set_preview_key({}, 0, false)
		return

	var key: Dictionary = _keyring[k_idx]
	var r: int = int(key["rarity"])
	var rcol: Color = GameData.RARITY_COLORS[r]
	var odds: Dictionary = GameData.calculate_key_odds(key, _door, GameState.get_luck_bonus(), false)
	var chance: int = int(odds["chance"])
	var is_double: bool = bool(key.get("double_roll", false))

	_insp_name_lbl.text = String(key["name"])
	var r_lbl := _insp_rarity_badge.get_child(0) as Label
	if r_lbl != null:
		r_lbl.text = String(GameData.RARITY_NAMES[r])
		r_lbl.add_theme_color_override("font_color", rcol.lightened(0.25))
	var r_bg := rcol.darkened(0.70)
	r_bg.a = 0.95
	_insp_rarity_badge.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(r_bg, rcol, 6, 1, 0, 7, 2))

	var ch_col := _chance_color(chance)
	if is_double:
		_insp_chance_lbl.text = "%d%%  (2x → %d%%)" % [chance, int(odds["effective_with_double"])]
	else:
		_insp_chance_lbl.text = "%d%% Unlock" % chance
	_insp_chance_lbl.add_theme_color_override("font_color", ch_col)
	_insp_desc_lbl.text = String(key["desc"])

	# Buff & status badges
	if int(key.get("durability", 1)) > 1:
		_insp_badges_flow.add_child(UiThemeFactory.make_badge("DUR %d" % int(key["durability"]), UiThemeFactory.ACCENT_CYAN, 10))
	if int(key.get("shields", 0)) > 0:
		_insp_badges_flow.add_child(UiThemeFactory.make_badge("SHIELD x%d" % int(key["shields"]), Color("#7EC2E6"), 10))
	if is_double:
		_insp_badges_flow.add_child(UiThemeFactory.make_badge("2x ROLL", UiThemeFactory.ACCENT_EMERALD, 10))
	if bool(key.get("retain", false)):
		_insp_badges_flow.add_child(UiThemeFactory.make_badge("RETAIN", Color("#85A8FF"), 10))
	if bool(key.get("midas", false)):
		_insp_badges_flow.add_child(UiThemeFactory.make_badge("2x TOKENS", UiThemeFactory.ACCENT_GOLD, 10))
	if bool(key.get("echo", false)):
		_insp_badges_flow.add_child(UiThemeFactory.make_badge("ECHO SPLIT", Color("#5EE0D8"), 10))
	if bool(key.get("fragile", false)):
		_insp_badges_flow.add_child(UiThemeFactory.make_badge("FRAGILE", UiThemeFactory.ACCENT_CRIMSON, 10))
	if bool(_door.get("resonance_revealed", false)) and int(key["uid"]) == int(_door.get("resonant_uid", -1)):
		_insp_badges_flow.add_child(UiThemeFactory.make_badge("✦ RESONANT", UiThemeFactory.ACCENT_GOLD, 10))

	# Itemized odds rows
	var items: Array = odds["items"]
	for it in items:
		var row := HBoxContainer.new()
		_insp_odds_box.add_child(row)
		var l1 := UiThemeFactory.make_label(String(it["label"]), 12, UiThemeFactory.TEXT_WARM)
		l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l1)
		var d: int = int(it["delta"])
		var d_str := "+%d%%" % d if d > 0 else ("%d%%" % d if d < 0 else "Immune")
		var d_col := UiThemeFactory.ACCENT_EMERALD if d > 0 else (UiThemeFactory.ACCENT_CRIMSON if d < 0 else UiThemeFactory.ACCENT_GOLD)
		row.add_child(UiThemeFactory.make_label(d_str, 12, d_col, true))

	_door_stage.set_preview_key(key, chance, is_double)


func _update_action_bar() -> void:
	if _targeting_card_uid != -1:
		var c_idx := _find_card_idx(_targeting_card_uid)
		var cname := String(_hand[c_idx]["name"]) if c_idx != -1 else "Card"
		_action_prompt_lbl.text = "TARGETING: Click any Key below to apply %s — or click Apply!" % cname
		_action_prompt_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
		_turn_key_btn.text = "APPLY %s" % cname.to_upper()
		_turn_key_btn.disabled = (_find_key_idx(_selected_key_uid) == -1)
		UiThemeFactory.style_primary_button(_turn_key_btn, UiThemeFactory.ACCENT_CYAN, 15, 10, 18, 8)
		_cancel_target_btn.visible = true
		return

	_cancel_target_btn.visible = false
	var k_idx := _find_key_idx(_selected_key_uid)
	if k_idx == -1:
		_action_prompt_lbl.text = "No keys on keyring — play Master's Blueprint if available!"
		_action_prompt_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CRIMSON)
		_turn_key_btn.text = "NO KEYS"
		_turn_key_btn.disabled = true
		return

	var key: Dictionary = _keyring[k_idx]
	var odds: Dictionary = GameData.calculate_key_odds(key, _door, GameState.get_luck_bonus(), false)
	var chance: int = int(odds["chance"])
	var eff: int = int(odds["effective_with_double"])
	var dbl_txt := " (2x→%d%%)" % eff if bool(key.get("double_roll", false)) else ""
	_action_prompt_lbl.text = "Click TURN KEY, Spacebar, or click the Keyhole to test %s!" % String(key["name"])
	_action_prompt_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_WARM)
	_turn_key_btn.text = "TURN KEY  —  %d%%%s" % [chance, dbl_txt]
	_turn_key_btn.disabled = _door_stage.is_animating()
	UiThemeFactory.style_primary_button(_turn_key_btn, UiThemeFactory.ACCENT_GOLD, 16, 10, 20, 8)


func _rebuild_keyring() -> void:
	for ch in _keyring_row.get_children():
		ch.queue_free()

	var targeting := _targeting_card_uid != -1
	_keyring_title_lbl.text = (
		"SELECT A KEY TO BUFF (%d / %d Keys)" % [_keyring.size(), GameState.get_max_keyring()]
		if targeting else
		"YOUR KEYRING (%d / %d Keys)  —  Click to Select • Double-Click to Turn" % [_keyring.size(), GameState.get_max_keyring()]
	)
	_keyring_title_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN if targeting else UiThemeFactory.ACCENT_GOLD)

	for key in _keyring:
		var uid: int = int(key["uid"])
		var is_sel: bool = (uid == _selected_key_uid)
		var rcol: Color = GameData.RARITY_COLORS[int(key["rarity"])]
		var is_res_rev: bool = bool(_door.get("resonance_revealed", false)) and uid == int(_door.get("resonant_uid", -1))
		var odds: Dictionary = GameData.calculate_key_odds(key, _door, GameState.get_luck_bonus(), false)
		var chance: int = int(odds["chance"])

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(132, 160)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var brd := UiThemeFactory.ACCENT_CYAN if targeting else (UiThemeFactory.ACCENT_GOLD if (is_sel or is_res_rev) else rcol.darkened(0.25))
		var bg := Color(0.22, 0.16, 0.30, 0.98) if is_sel else UiThemeFactory.BG_CARD
		if targeting:
			bg = Color(0.11, 0.22, 0.28, 0.96)
		btn.add_theme_stylebox_override("normal", UiThemeFactory.make_panel(bg, brd, 11, 2 if (is_sel or targeting or is_res_rev) else 1, 6 if is_sel else 3, 8, 7))
		btn.add_theme_stylebox_override("hover", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD_HOVER, brd.lightened(0.22), 11, 2, 10, 8, 7))
		btn.add_theme_stylebox_override("pressed", UiThemeFactory.make_panel(UiThemeFactory.BG_OBSIDIAN, brd, 11, 2, 2, 8, 7))
		btn.add_theme_stylebox_override("focus", UiThemeFactory.make_panel(bg, brd, 11, 2, 6, 8, 7))
		btn.pressed.connect(func() -> void: _on_key_tile_clicked(uid))
		_keyring_row.add_child(btn)

		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 3)
		btn.add_child(vb)

		var top_bar := HBoxContainer.new()
		top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(top_bar)
		var pct_lbl := UiThemeFactory.make_label("%d%%" % chance, 18, _chance_color(chance), true)
		pct_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_bar.add_child(pct_lbl)
		if is_res_rev:
			top_bar.add_child(UiThemeFactory.make_label("✦", 16, UiThemeFactory.ACCENT_GOLD, true))
		elif bool(key.get("double_roll", false)):
			top_bar.add_child(UiThemeFactory.make_label("2x", 12, UiThemeFactory.ACCENT_EMERALD, true))

		var kv := KeyVisual.new()
		kv.custom_minimum_size = Vector2(112, 54)
		kv.setup(key, is_res_rev, is_sel or targeting)
		vb.add_child(kv)

		var n_lbl := UiThemeFactory.make_label(String(key["name"]), 12, UiThemeFactory.TEXT_IVORY, true)
		n_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n_lbl.clip_text = true
		vb.add_child(n_lbl)

		# Compact buff summary line
		var tags: Array[String] = []
		if int(key.get("shields", 0)) > 0:
			tags.append("SHD")
		if int(key.get("durability", 1)) > 1:
			tags.append("DUR%d" % int(key["durability"]))
		if bool(key.get("retain", false)):
			tags.append("RET")
		if bool(key.get("midas", false)):
			tags.append("2x♛")
		if bool(key.get("echo", false)):
			tags.append("ECHO")
		if bool(key.get("fragile", false)):
			tags.append("FRG")
		if String(key.get("trait", "")) == "jester":
			tags.append("JACKPOT")
		var sub_txt := " • ".join(tags) if not tags.is_empty() else String(GameData.RARITY_NAMES[int(key["rarity"])])
		var sub_lbl := UiThemeFactory.make_label(sub_txt, 10, rcol if tags.is_empty() else UiThemeFactory.ACCENT_CYAN)
		sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub_lbl.clip_text = true
		vb.add_child(sub_lbl)


func _on_key_tile_clicked(uid: int) -> void:
	if _modal_open or _run_over or _door_stage.is_animating():
		return
	if _targeting_card_uid != -1:
		_apply_card_to_key(_targeting_card_uid, uid)
		return

	var now_ms := Time.get_ticks_msec()
	if uid == _last_key_click_uid and (now_ms - _last_key_click_ms) < 380:
		_selected_key_uid = uid
		_last_key_click_uid = -1
		_on_turn_key_pressed()
		return

	_last_key_click_uid = uid
	_last_key_click_ms = now_ms
	_selected_key_uid = uid
	SfxPlayer.play_key_select()
	_refresh_all()


func _rebuild_hand() -> void:
	for ch in _hand_row.get_children():
		ch.queue_free()

	_hand_title_lbl.text = "ARCANE BUFF CARDS (%d / %d)  —  Click Card to Empower Keys" % [_hand.size(), GameState.get_max_hand()]

	if _hand.is_empty():
		var empty_lbl := UiThemeFactory.make_label("No Buff Cards in hand — clear this doorway to draft more in Chamber Spoils!", 12, UiThemeFactory.TEXT_MUTED)
		empty_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_hand_row.add_child(empty_lbl)
		return

	for card in _hand:
		var uid: int = int(card["uid"])
		var is_targeting: bool = (uid == _targeting_card_uid)
		var acc: Color = card["accent"]
		var is_global: bool = String(card["target"]) == "global"

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(126, 160)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var brd := UiThemeFactory.ACCENT_CYAN if is_targeting else acc
		var bg := acc.darkened(0.68) if is_targeting else UiThemeFactory.BG_CARD
		bg.a = 0.96
		btn.add_theme_stylebox_override("normal", UiThemeFactory.make_panel(bg, brd, 11, 2 if is_targeting else 1, 8 if is_targeting else 4, 7, 7))
		btn.add_theme_stylebox_override("hover", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD_HOVER, acc.lightened(0.30), 11, 2, 10, 7, 7))
		btn.add_theme_stylebox_override("pressed", UiThemeFactory.make_panel(UiThemeFactory.BG_OBSIDIAN, acc, 11, 2, 2, 7, 7))
		btn.add_theme_stylebox_override("focus", UiThemeFactory.make_panel(bg, brd, 11, 2, 6, 7, 7))
		btn.tooltip_text = "%s\n%s" % [String(card["name"]), String(card["desc"])]
		btn.pressed.connect(func() -> void: _on_card_clicked(uid))
		_hand_row.add_child(btn)

		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 3)
		btn.add_child(vb)

		var kind_lbl := UiThemeFactory.make_label("INSTANT" if is_global else "KEY BUFF", 10, acc.lightened(0.28), true)
		kind_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(kind_lbl)

		var cv := CardVisual.new()
		cv.custom_minimum_size = Vector2(54, 52)
		cv.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cv.setup(String(card["sigil"]), acc)
		vb.add_child(cv)

		var cname := UiThemeFactory.make_label(String(card["name"]), 12, UiThemeFactory.TEXT_IVORY, true)
		cname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cname.clip_text = true
		vb.add_child(cname)

		var short_lbl := UiThemeFactory.make_label(String(card["short"]), 11, acc.lightened(0.25))
		short_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		short_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(short_lbl)


func _chance_color(chance: int) -> Color:
	if chance >= 70:
		return UiThemeFactory.ACCENT_EMERALD
	elif chance >= 45:
		return UiThemeFactory.ACCENT_GOLD
	return UiThemeFactory.ACCENT_CRIMSON


# ============================================================================
# CHAMBER SPOILS MODAL (BETWEEN DOORWAYS)
# ============================================================================

func _show_spoils_modal(tok_info: Dictionary, jester_bonus_card: bool) -> void:
	_clear_overlays()
	_modal_open = true
	_overlay_layer.mouse_filter = Control.MOUSE_FILTER_STOP

	# Determine fresh keys granted after clearing this doorway
	var key_count: int = 2 + GameState.get_extra_draft_keys()
	if String(_door["id"]) == "gilded_treasury" or bool(_door["is_boss"]):
		key_count += 1

	var ls_tier := GameState.get_locksmith_tier()
	var min_r := GameData.Rarity.UNCOMMON if bool(_door["is_boss"]) else GameData.Rarity.COMMON
	var new_keys: Array[Dictionary] = []
	var overflow_tokens: int = 0
	for i in range(key_count):
		var nk := GameData.roll_random_key(ls_tier, min_r if i == 0 else GameData.Rarity.COMMON, _depth + 1)
		if _keyring.size() < GameState.get_max_keyring():
			_keyring.append(nk)
			new_keys.append(nk)
		else:
			overflow_tokens += 2

	if overflow_tokens > 0:
		_run_tokens += overflow_tokens
		GameState.add_tokens(overflow_tokens)

	# Bonus random card if Jester's Trick Key unlocked the door!
	var jester_card_name := ""
	if jester_bonus_card and _hand.size() < GameState.get_max_hand():
		var jc := GameData.roll_random_card()
		_hand.append(jc)
		jester_card_name = String(jc["name"])

	# Roll 3 distinct Buff Card draft options
	var choices: Array[Dictionary] = []
	var used: Array[String] = []
	for _i in range(3):
		var c := GameData.roll_random_card(used)
		used.append(String(c["id"]))
		choices.append(c)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.01, 0.04, 0.80)
	_overlay_layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(780, 520)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_OBSIDIAN, UiThemeFactory.BORDER_GOLD, 16, 2, 20, 24, 20
	))
	center.add_child(panel)
	_active_modal_panel = panel
	_active_modal_kind = "spoils"
	_update_active_modal_size()

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	var title := UiThemeFactory.make_label("♛  DOORWAY %d CLEARED — CHAMBER SPOILS!" % _depth, 24, UiThemeFactory.ACCENT_GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	# Token breakdown summary
	var tok_panel := PanelContainer.new()
	tok_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		Color(0.16, 0.12, 0.06, 0.94), UiThemeFactory.ACCENT_GOLD, 10, 1, 4, 14, 8
	))
	v.add_child(tok_panel)
	var tok_txt := "  |  ".join(tok_info["lines"])
	if overflow_tokens > 0:
		tok_txt += "  |  Full Keyring Bonus: +%d ♛" % overflow_tokens
	var tl := UiThemeFactory.make_label("BANKED +%d ROYAL TOKENS  (%s)" % [int(tok_info["total"]) + overflow_tokens, tok_txt], 13, UiThemeFactory.ACCENT_GOLD, true)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tok_panel.add_child(tl)

	# Fresh Keys Claimed strip
	var keys_hdr := UiThemeFactory.make_label("FRESH KEYS ADDED TO KEYRING (%d / %d):" % [_keyring.size(), GameState.get_max_keyring()], 13, UiThemeFactory.ACCENT_CYAN, true)
	keys_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(keys_hdr)

	var keys_row := HFlowContainer.new()
	keys_row.alignment = FlowContainer.ALIGNMENT_CENTER
	keys_row.add_theme_constant_override("h_separation", 10)
	keys_row.add_theme_constant_override("v_separation", 8)
	v.add_child(keys_row)

	for nk in new_keys:
		var rcol: Color = GameData.RARITY_COLORS[int(nk["rarity"])]
		var kp := PanelContainer.new()
		kp.custom_minimum_size = Vector2(150, 74)
		kp.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, rcol, 9, 1, 4, 8, 5))
		keys_row.add_child(kp)
		var kv_box := VBoxContainer.new()
		kv_box.add_theme_constant_override("separation", 2)
		kp.add_child(kv_box)
		var kvis := KeyVisual.new()
		kvis.custom_minimum_size = Vector2(110, 36)
		kvis.setup(nk, false, false)
		kv_box.add_child(kvis)
		var kl := UiThemeFactory.make_label("%s (%d%%)" % [String(nk["name"]), int(nk["base_chance"])], 11, UiThemeFactory.TEXT_IVORY, true)
		kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		kv_box.add_child(kl)

	if not jester_card_name.is_empty():
		var jl := UiThemeFactory.make_label("✦ Jester's Trick Bonus Card added to hand: %s!" % jester_card_name, 12, UiThemeFactory.ACCENT_EMERALD, true)
		jl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(jl)

	# Draft 1 of 3 Buff Cards
	var hand_full: bool = _hand.size() >= GameState.get_max_hand()
	var draft_hdr := UiThemeFactory.make_label(
		"HAND FULL (%d / %d) — Claim +3 Bonus Tokens & Proceed!" % [_hand.size(), GameState.get_max_hand()]
		if hand_full else
		"CHOOSE 1 ARCANE BUFF CARD FOR DOORWAY %d:" % (_depth + 1),
		14, UiThemeFactory.ACCENT_VIOLET.lightened(0.25), true
	)
	draft_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(draft_hdr)

	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_row.add_theme_constant_override("separation", 14)
	v.add_child(cards_row)

	for c in choices:
		var acc: Color = c["accent"]
		var rcol: Color = GameData.RARITY_COLORS[int(c["rarity"])]
		var cbtn := Button.new()
		cbtn.custom_minimum_size = Vector2(200, 185)
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbtn.disabled = hand_full
		cbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cbtn.add_theme_stylebox_override("normal", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, acc, 12, 2, 8, 12, 10))
		cbtn.add_theme_stylebox_override("hover", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD_HOVER, acc.lightened(0.32), 12, 2, 12, 12, 10))
		cbtn.add_theme_stylebox_override("pressed", UiThemeFactory.make_panel(UiThemeFactory.BG_OBSIDIAN, acc, 12, 2, 2, 12, 10))
		cbtn.add_theme_stylebox_override("disabled", UiThemeFactory.make_panel(Color(0.11, 0.09, 0.14, 0.65), UiThemeFactory.BORDER_IRON, 12, 1, 0, 12, 10))
		var chosen_card := c
		cbtn.pressed.connect(func() -> void:
			SfxPlayer.play_card_play()
			_hand.append(chosen_card)
			_add_log("Drafted card: %s." % String(chosen_card["name"]))
			_clear_overlays()
			_setup_doorway(_depth + 1, true)
		)
		cards_row.add_child(cbtn)

		var cvb := VBoxContainer.new()
		cvb.set_anchors_preset(Control.PRESET_FULL_RECT)
		cvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_theme_constant_override("separation", 5)
		cbtn.add_child(cvb)

		var c_top := HBoxContainer.new()
		c_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c_top.alignment = BoxContainer.ALIGNMENT_CENTER
		c_top.add_theme_constant_override("separation", 6)
		cvb.add_child(c_top)
		var t_lbl := "INSTANT" if String(c["target"]) == "global" else "KEY BUFF"
		c_top.add_child(UiThemeFactory.make_badge(t_lbl, acc, 10))
		c_top.add_child(UiThemeFactory.make_badge(String(GameData.RARITY_NAMES[int(c["rarity"])]), rcol, 10))

		var cvis := CardVisual.new()
		cvis.custom_minimum_size = Vector2(56, 56)
		cvis.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cvis.setup(String(c["sigil"]), acc)
		cvb.add_child(cvis)

		var cn := UiThemeFactory.make_label(String(c["name"]), 15, UiThemeFactory.TEXT_IVORY, true)
		cn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cvb.add_child(cn)

		var cd := UiThemeFactory.make_label(String(c["desc"]), 11, UiThemeFactory.TEXT_WARM)
		cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cvb.add_child(cd)

	# Skip card for +3 Tokens button
	var skip_btn := Button.new()
	skip_btn.text = "Skip Card  (+3 Bonus Royal Tokens)  & Enter Doorway %d" % (_depth + 1)
	skip_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if hand_full:
		UiThemeFactory.style_primary_button(skip_btn, UiThemeFactory.ACCENT_GOLD, 14, 10, 20, 9)
	else:
		UiThemeFactory.style_secondary_button(skip_btn, UiThemeFactory.BORDER_GOLD, 13, 9, 18, 7)
	skip_btn.pressed.connect(func() -> void:
		SfxPlayer.play_token_earn()
		_run_tokens += 3
		GameState.add_tokens(3)
		_clear_overlays()
		_setup_doorway(_depth + 1, true)
	)
	v.add_child(skip_btn)


# ============================================================================
# RUN OVER MODAL (CHAMBER SEALED)
# ============================================================================

func _trigger_run_over() -> void:
	_run_over = true
	var is_new_record: bool = _depth > GameState.best_doorway
	GameState.record_run_result(_depth, _run_unlocks, _run_snaps, _run_resonances)
	SfxPlayer.play_run_over()

	_clear_overlays()
	_modal_open = true
	_overlay_layer.mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.01, 0.04, 0.86)
	_overlay_layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 440)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_OBSIDIAN, UiThemeFactory.ACCENT_CRIMSON, 16, 2, 22, 26, 22
	))
	center.add_child(panel)
	_active_modal_panel = panel
	_active_modal_kind = "run_over"
	_update_active_modal_size()

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	var title := UiThemeFactory.make_label("THE CHAMBER SEALS SHUT", 26, UiThemeFactory.ACCENT_CRIMSON, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	var sub_txt := "Your final key snapped at Doorway %d (%s)." % [_depth, String(_door.get("name", ""))]
	var sub := UiThemeFactory.make_label(sub_txt, 14, UiThemeFactory.TEXT_WARM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)

	if is_new_record:
		var rec := UiThemeFactory.make_badge("★ NEW PERSONAL RECORD — DOORWAY %d! ★" % _depth, UiThemeFactory.ACCENT_GOLD, 13)
		rec.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(rec)

	# Stats box
	var stat_panel := PanelContainer.new()
	stat_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_CARD, UiThemeFactory.BORDER_GOLD, 12, 1, 4, 18, 12
	))
	v.add_child(stat_panel)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 8)
	stat_panel.add_child(grid)

	var pairs := [
		["Doorway Reached:", "Doorway %d" % _depth],
		["Locks Unlocked:", "%d" % _run_unlocks],
		["Keys Snapped:", "%d" % _run_snaps],
		["Resonances Found:", "%d" % _run_resonances],
		["Tokens Earned This Run:", "+%d ♛" % _run_tokens],
		["Total Banked Vault Tokens:", "%d ♛" % GameState.tokens],
	]
	for p in pairs:
		var k_l := UiThemeFactory.make_label(String(p[0]), 14, UiThemeFactory.TEXT_WARM)
		k_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(k_l)
		var v_col := UiThemeFactory.ACCENT_GOLD if String(p[1]).contains("♛") else UiThemeFactory.TEXT_IVORY
		var v_l := UiThemeFactory.make_label(String(p[1]), 15, v_col, true)
		v_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(v_l)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)

	# Action buttons
	var vault_btn := Button.new()
	vault_btn.text = "♛  KING'S TREASURY — BUY PERMANENT BUFFS (%d ♛)" % GameState.tokens
	UiThemeFactory.style_primary_button(vault_btn, UiThemeFactory.ACCENT_GOLD, 15, 10, 18, 10)
	vault_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		var shop := VaultShopModal.new()
		shop.closed.connect(func() -> void:
			vault_btn.text = "♛  KING'S TREASURY — BUY PERMANENT BUFFS (%d ♛)" % GameState.tokens
		)
		_overlay_layer.add_child(shop)
	)
	v.add_child(vault_btn)

	var bot_btns := HBoxContainer.new()
	bot_btns.add_theme_constant_override("separation", 12)
	v.add_child(bot_btns)

	var retry_btn := Button.new()
	retry_btn.text = "DESCEND AGAIN (NEW RUN)"
	retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_primary_button(retry_btn, UiThemeFactory.ACCENT_EMERALD, 14, 10, 14, 9)
	retry_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_start_new_run()
	)
	bot_btns.add_child(retry_btn)

	var main_btn := Button.new()
	main_btn.text = "MAIN MENU"
	main_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(main_btn, UiThemeFactory.BORDER_GOLD, 14, 10, 14, 9)
	main_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	bot_btns.add_child(main_btn)


# ============================================================================
# UTILITY MODALS
# ============================================================================

func _open_codex() -> void:
	if _modal_open:
		return
	SfxPlayer.play_ui_click()
	_modal_open = true
	_overlay_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var m := CodexModal.new()
	m.closed.connect(func() -> void:
		_modal_open = false
		_overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	)
	_overlay_layer.add_child(m)


func _open_settings() -> void:
	if _modal_open:
		return
	SfxPlayer.play_ui_click()
	_modal_open = true
	_overlay_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var m := SettingsModal.new()
	m.closed.connect(func() -> void:
		_modal_open = false
		_overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	)
	_overlay_layer.add_child(m)


func _clear_overlays() -> void:
	for ch in _overlay_layer.get_children():
		ch.queue_free()
	_active_modal_panel = null
	_active_modal_kind = ""
	_modal_open = false
	_overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
